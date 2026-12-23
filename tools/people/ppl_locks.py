"""Hair as solid locks. A lock is a closed, tapered form with a point; it cannot tear and has no holes, near or far. Only the finest ends are painted strips.

    beard(body, folk, tris, moves, chance)        folk["beard"]: {"form": "full" | "handlebar", "long": dm, "locks": n}
    hair(body, folk, chance)                      folk["hair"]:  {"cut": "curls" | "combed", ...}
Space of the source: decimetres, y up, looking to +z (see ppl_hair).
"""
import numpy as np

import ppl_body
from ppl_hair import PLACES, Skull, cap, net_of, scalp, smooth, strips, unit
from ppl_drape import nearest
from ppl_net import join


def lock(q, over, wide, thick, light, sides=6, place="full", number=0.5, turns=1.0):
    """q [n, k, 3] lines, over [n, k, 3] what looks away from the skin, wide / thick [n, k] -> what net_of takes. Cut across, a lock is a lens with a ridge."""
    n, k = q.shape[:2]
    along = unit(np.gradient(q, axis=1))
    side = unit(np.cross(over, along))
    up = np.cross(along, side)
    a = np.linspace(0, 2 * np.pi, sides + 1)
    c, s = np.cos(a), np.sin(a)
    p = q[:, :, None] + side[:, :, None] * (c[None, None, :, None] * wide[:, :, None, None] * 0.5) + up[:, :, None] * (np.where(s > 0, s, s * 0.6)[None, None, :, None] * thick[:, :, None, None] * 0.5)
    slope = np.gradient(wide, axis=1) / np.maximum(np.linalg.norm(np.gradient(q, axis=1), axis=2), 1e-6)
    m = unit(side[:, :, None] * (c * 0.8)[None, None, :, None] + up[:, :, None] * (s * 1.0)[None, None, :, None] - along[:, :, None] * (slope[:, :, None, None] * 0.5))
    x0, y0, x1, y1 = PLACES[place]
    num = np.broadcast_to(number, n)
    u = np.abs((np.linspace(0, turns, sides + 1)[None] * 0.5 + num[:, None] * 7.31) % 2 - 1)
    v = np.linspace(0.04, 0.96, k)
    uv = np.stack(np.broadcast_arrays((x0 + (x1 - x0) * (0.03 + 0.94 * u))[:, None], (y0 + (y1 - y0) * v)[None, :, None]), -1)
    col = np.ones((n, k, sides + 1, 4))
    col[..., 0] = light[:, :, None] * (0.72 + 0.28 * np.maximum(s, 0))[None, None]
    col[..., 2] = np.linspace(0, 1, k)[None, :, None]
    w = sides + 1
    i = ((np.arange(n)[:, None, None] * k + np.arange(k - 1)[None, :, None]) * w + np.arange(sides)[None, None]).reshape(-1, 1)
    tris = np.concatenate([i, i + 1, i + w + 1, i, i + w + 1, i + w], 1).reshape(-1, 3)
    pp = p.reshape(-1, 3)
    area = np.linalg.norm(np.cross(pp[tris[:, 1]] - pp[tris[:, 0]], pp[tris[:, 2]] - pp[tris[:, 0]]), axis=1)
    return pp, tris[area > 1e-9], uv.reshape(-1, 2), col.reshape(-1, 4), m.reshape(-1, 3)


def push_out(q, points, normal, least, rounds=2):
    """Moves lines out of the skin: at least `least` before it."""
    flat = q.reshape(-1, 3)
    far = np.broadcast_to(least, q.shape[:2]).reshape(-1)
    for _ in range(rounds):
        i = nearest(flat, points, 4, 0.9, 0.5)
        d = ((flat[:, None] - points[i]) ** 2).sum(2)
        w = 1 / (d + 1e-5)
        w /= w.sum(1, keepdims=True)
        n = unit(np.einsum("nk,nkc->nc", w, normal[i]))
        gap = np.einsum("nk,nkc,nc->n", w, flat[:, None] - points[i], n) - far
        flat = flat - n * (np.minimum(gap, 0) * (np.sqrt(d.min(1)) < 0.9))[:, None]
    return flat.reshape(q.shape)


def rows_even(points, count, chance):
    """`count` of the points, as far from each other as they can be."""
    keep = [int(chance.integers(len(points)))]
    far = np.linalg.norm(points - points[keep[0]], axis=1)
    for _ in range(min(count, len(points)) - 1):
        i = int(np.argmax(far * chance.uniform(0.85, 1.0, len(points))))
        keep.append(i)
        far = np.minimum(far, np.linalg.norm(points - points[i], axis=1))
    return np.array(keep)


def beard(body, folk, tris, moves, chance):
    from ppl_paint import beard_zone
    opt = folk["beard"]
    p, plain = body.raw, body.base.points
    skull, normal_ = Skull(body), ppl_body.normals(body.raw, body.base_tris)
    bar = opt["form"] == "handlebar"
    zone = lambda q: beard_zone(q[:, 0], q[:, 1], q[:, 2], None) * (((q[:, 1] > 6.60) & (np.abs(q[:, 0]) < 0.27)) if bar else 1.0)
    much = zone(plain)
    out = []
    # the ground: a closed layer on the skin, so nothing bare is ever seen between the locks
    near = tris[(much[tris].max(1) > 0.05) & (plain[tris][:, :, 2].min(1) > 0.15)]
    i, back = np.unique(near, return_inverse=True)
    x0, y0, x1, y1 = PLACES["full"]
    uv = np.stack([x0 + (x1 - x0) * (0.02 + 0.96 * np.abs((np.arctan2(plain[i, 0], plain[i, 2] - 0.4) * 2.2) % 2 - 1)), y0 + (y1 - y0) * np.clip((7.3 - plain[i, 1]) / 1.5, 0.02, 0.98)], 1)
    c = np.ones((len(i), 4))
    c[:, 0], c[:, 2], c[:, 3] = 0.42, 0.1, smooth(0.15, 0.9, much[i]) * 0.95
    ground = net_of(skull, (p[i] + normal_[i] * (0.02 + 0.03 * smooth(0.3, 0.9, much[i]))[:, None], back.reshape(-1, 3), uv, c, normal_[i]))
    ground.moves = {name: m[i] for name, m in moves.items()}
    out.append(ground)
    # roots, evenly over the zone
    t = tris[(much[tris].min(1) > 0.35) & (plain[tris][:, :, 2].min(1) > 0.15)]
    q = p[t]
    size = np.linalg.norm(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]), axis=1)
    many = chance.choice(len(t), 2600, p=size / size.sum())
    b = chance.dirichlet([1, 1, 1], len(many))
    at = np.einsum("nk,nkc->nc", b, plain[t[many]])
    pick = rows_even(np.einsum("nk,nkc->nc", b, q[many]), int(opt.get("locks", 150)), chance)
    many, b, at = many[pick], b[pick], at[pick]
    corner = t[many]
    root, normal = np.einsum("nk,nkc->nc", b, p[corner]), unit(np.einsum("nk,nkc->nc", b, normal_[corner]))
    n = len(root)
    ax, sgn = np.abs(at[:, 0]), np.sign(at[:, 0] + 1e-6)
    lip = (at[:, 1] > 6.60) & (ax < 0.27)
    chin = smooth(0.62, 0.05, ax) * smooth(6.95, 6.35, at[:, 1])
    skin_p, skin_n = p[np.unique(body.base_tris)], normal_[np.unique(body.base_tris)]
    skin_ok = (skin_p[:, 1] > 5.0)
    skin_p, skin_n = skin_p[skin_ok], skin_n[skin_ok]
    if bar:
        return join(out + handlebar(skull, opt, chance, root, normal, at, corner, b, moves))
    k = 9
    s = np.linspace(0, 1, k)
    long = opt.get("long", 0.9) * np.where(lip, 0.24 + 0.55 * ax, 0.62 + 0.62 * chin) * chance.uniform(0.80, 1.15, n)
    # every lock flows from the skin down to a common wedge below the chin
    goal = np.stack([at[:, 0] * 0.42 + chance.normal(0, 0.025, n), at[:, 1] * 0 + 1, np.zeros(n)], 1)
    down = np.stack([(goal[:, 0] - at[:, 0]) * 0.75, np.full(n, -1.0), 0.18 + 0.25 * chin], 1)
    down[lip] = np.stack([sgn[lip] * (1.0 + 1.6 * ax[lip]), np.full(lip.sum(), -0.62), np.full(lip.sum(), 0.10)], 1)
    f = unit(down - normal * (down * normal).sum(1, keepdims=True) * 0.75 + normal * 0.18)
    line = [root - normal * 0.02]
    sway, beat, off = chance.uniform(0.012, 0.045, n), chance.uniform(0.9, 1.5, n), chance.uniform(0, 6.28, n)
    pull = np.stack([np.where(lip, sgn * 0.10, -at[:, 0] * 0.22), np.where(lip, -0.16, -0.40), np.full(n, -0.03)], 1)
    for j in range(k - 1):
        f = unit(f + pull * 0.55)
        line.append(line[-1] + f * (long / (k - 1))[:, None])
    q = np.stack(line, 1)
    across = unit(np.cross(normal, f))
    q = q + across[:, None] * (sway[:, None] * np.sin(off[:, None] + s[None] * 6.28 * beat[:, None]) * s[None])[..., None]
    height = 0.030 + (0.045 + 0.05 * chin[:, None]) * chance.random(n)[:, None] * np.sin(np.pi * np.clip(s * 0.9 + 0.08, 0, 1))[None]
    q = push_out(q, skin_p, skin_n, height * np.where(lip, 0.75, 1.0)[:, None])
    w0 = chance.uniform(0.085, 0.165, n) * np.where(lip, 0.62, 0.80 + 0.25 * chin)
    shape = np.interp(s, [0, 0.15, 0.40, 0.75, 1.0], [0.35, 0.85, 1.0, 0.62, 0.02])
    wide = w0[:, None] * shape[None]
    thick = wide * 0.42
    over = unit(normal[:, None] * (1 - 0.6 * s[None, :, None]) + np.array([0, 0.05, 0.75]) * s[None, :, None] + np.stack([at[:, 0] * 0.8, np.zeros(n), np.zeros(n)], 1)[:, None] * s[None, :, None])
    light = 0.62 + 0.38 * np.clip(chance.random(n)[:, None] * 0.7 + s[None] * 0.5, 0, 1)
    net = net_of(skull, lock(q, over, wide, thick, light, 5, "full", chance.random(n)))
    net.moves = {name: np.repeat(np.einsum("nk,nkc->nc", b, m[corner]), k * 6, 0) for name, m in moves.items()}
    out.append(net)
    # fine ends: single strands that left their lock
    pick = chance.integers(0, n, int(opt.get("wisps", 110)))
    qq = q[pick] + chance.normal(0, 0.030, (len(pick), 1, 3)) + (unit(over[pick]) * (0.03 + 0.05 * s[None, :, None]))
    qq[:, 5:] += (chance.normal(0, 0.05, (len(pick), 1, 3)) + [0, -0.04, 0]) * np.linspace(0, 1, k - 5)[None, :, None]
    parts = strips(qq, np.cross(over[pick], unit(np.gradient(qq, axis=1))), np.full((len(pick), k), 0.17), over[pick], ["wisp"] * len(pick), np.full((len(pick), k), 0.95), np.broadcast_to(s, (len(pick), k)), columns=2, round_=0.0)
    fine = net_of(skull, parts)
    fine.light = None
    fine.moves = {name: np.repeat(np.einsum("nk,nkc->nc", b[pick], m[corner[pick]]), k * 2, 0) for name, m in moves.items()}
    out.append(fine)
    return join(out)


def handlebar(skull, opt, chance, root, normal, at, corner, b, moves):
    """A moustache: from the middle outward, each side one bundle that ends in a turned-up point."""
    sgn = np.sign(at[:, 0] + 1e-6)
    ax = np.abs(at[:, 0])
    order = np.argsort(ax)
    n, k = len(root), 13
    s = np.linspace(0, 1, k)
    mouth = {sd: root[sgn == sd][np.argmax(ax[sgn == sd])] for sd in (-1, 1)}
    middle = root[order[:8]].mean(0)
    size = opt.get("long", 0.30)
    lines = np.empty((n, k, 3))
    for i in range(n):
        end = mouth[sgn[i]]
        way = np.array([sgn[i], 0, 0])
        # the spine all hairs of a side follow: over the lip, down past the corner, up again to the point
        spine = np.array([middle + [sgn[i] * 0.03, 0.03, 0.05], middle + (end - middle) * 0.5 + [0, 0.02, 0.09], end + [0, -0.06, 0.09], end + way * size * 0.42 + [0, -0.125, 0.02], end + way * size * 0.80 + [0, -0.05, -0.03], end + way * size * 1.0 + [0, 0.09, -0.04], end + way * size * 0.90 + [0, 0.17, -0.02]])
        far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(spine, axis=0), axis=1))])
        begin = np.clip(ax[i] / max(ax.max(), 1e-6), 0, 1) * far[2] / far[-1]
        tt = (begin + (1 - begin) * s * chance.uniform(0.86, 1.0)) * far[-1]
        run = np.stack([np.interp(tt, far, spine[:, c]) for c in range(3)], 1)
        for _ in range(3):
            run[1:-1] = (run[:-2] + 2 * run[1:-1] + run[2:]) / 4
        away_ = root[i] - run[0]
        lines[i] = run + away_ * ((1 - smooth(0.0, 0.75, s))[:, None]) + normal[i] * (0.03 + 0.05 * np.sin(np.pi * s))[:, None] * (1 - s)[:, None]
    lines[:, 0] = root - normal * 0.02
    over = unit(normal[:, None] + np.array([0, 0.5, 0.6]) * s[None, :, None])
    w0 = chance.uniform(0.075, 0.11, n)
    wide = w0[:, None] * np.interp(s, [0, 0.15, 0.6, 0.9, 1.0], [0.6, 1.0, 0.85, 0.42, 0.04])[None]
    light = 0.6 + 0.4 * chance.random(n)[:, None] * np.ones(k)[None]
    net = net_of(skull, lock(lines, over, wide, wide * 0.75, light, 5, "full", chance.random(n)))
    net.moves = {name: np.repeat(np.einsum("nk,nkc->nc", b, m[corner]), k * 6, 0) for name, m in moves.items()}
    return [net]


def roots(skull, chance, line, count, least=0.02):
    d = unit(chance.normal(size=(9000, 3)))
    d = d[line(skull.look(d)[1]) > least]
    return d[rows_even(d, count, chance)]


def hair(body, folk, chance):
    from ppl_hair import flow, opened
    opt, skull = opened(folk), Skull(body)
    line = lambda p: scalp(p, opt["back"], opt["sides"], opt["burns"])
    if opt["cut"] == "curls":
        return curls(skull, opt, chance, line)
    out = [cap(skull, line, 0.05, "full", "back", opt, fade=0.22, light=0.55, rings=22, sides=36)]      # combed back with water: flat locks, one beside the other
    n, k = int(opt.get("locks", 120)), 9
    d = roots(skull, chance, line, n, 0.05)
    n = len(d)
    long, s = chance.uniform(1.0, 1.7, n), np.linspace(0, 1, k)
    turn = chance.normal(0, 0.07, n)
    P, N = [], []
    high = chance.uniform(0.045, 0.12, n)
    for j in range(k):
        r, plain = skull.look(d)
        P.append(skull.c + d * (r + high * np.sin(np.pi * np.clip(s[j] * 0.75 + 0.10, 0, 1)) + 0.015)[:, None])
        N.append(d)
        f = flow("back", d, plain, opt)
        f = unit(f * np.cos(turn)[:, None] + np.cross(d, f) * np.sin(turn)[:, None])
        short = 0.45 + 0.55 * smooth(6.6, 7.6, plain[:, 1])
        d = unit(d * r[:, None] + f * (long * short / (k - 1))[:, None])
    q, over = np.stack(P, 1), np.stack(N, 1)
    wide = chance.uniform(0.15, 0.27, n)[:, None] * np.interp(s, [0, 0.2, 0.7, 1], [0.25, 0.9, 1.0, 0.06])[None]
    light = 0.62 + 0.38 * chance.random(n)[:, None] * np.ones(k)[None]
    out.append(net_of(skull, lock(q, over, wide, wide * 0.42, light, 5, "full", chance.random(n))))
    from ppl_hair import locks
    edge = lambda p: np.where((line(p) > -0.05) & (line(p) < 0.10), 0.1, -1.0)      # fine down over the hairline
    out.append(locks(skull, chance, opt, 150, (0.30, 0.60), (0.012, 0.05), (0.16, 0.28), ["wisp", "thin", "wisp"], edge, "back", 2, 0.02, 0.25, light=(0.8, 1.0), columns=2))
    for net in out:
        net.light = None
    return join(out)


def curls(skull, opt, chance, line):
    """Every curl is a ribbon wound around its own line. The line leaves the head, bends and hangs."""
    out = [cap(skull, line, 0.10, "coil", "whorl", opt, fade=0.12, light=0.25, rings=20, sides=32)]
    n, k = int(opt.get("locks", 210)), 22
    s = np.linspace(0, 1, k)
    d = roots(skull, chance, line, n, 0.03)
    n = len(d)
    r, plain = skull.look(d)
    root = skull.c + d * r[:, None]
    top = smooth(7.3, 8.1, plain[:, 1])
    front = smooth(0.4, 1.1, plain[:, 2])
    long = opt.get("long", 1.25) * chance.uniform(0.75, 1.15, n) * (1 - 0.30 * front * top)
    lift = 0.34 + 0.22 * top
    q = root[:, None] + d[:, None] * (lift * long * 0.62)[:, None, None] * np.sin(np.clip(s * 1.9, 0, np.pi / 2 * 1.25))[None, :, None]
    q[..., 1] -= (long * 0.92)[:, None] * s[None] ** 1.7 * (1 - 0.30 * top)[:, None]
    q[..., 2] -= (front * 0.55 * long)[:, None] * s[None] ** 1.2                      # combed out of the face
    q[..., 0] += (np.sign(d[:, 0]) * front * 0.28 * long)[:, None] * s[None]
    q[..., 2] -= (0.12 * long)[:, None] * s[None]
    dd = q - skull.c                                     # not into the head
    dist = np.linalg.norm(dd, axis=2)
    rr = skull.look(dd / dist[..., None])[0]
    need = rr + 0.13 * smooth(0.0, 0.2, s)[None]
    q = skull.c + dd / dist[..., None] * np.where(dd[..., 1] > -1.3, np.maximum(dist, need), dist)[..., None]
    along = unit(np.gradient(q, axis=1))
    a = unit(np.cross(along, np.array([0.13, 0.31, 0.94]) + d[:, None] * 0.2))
    b = np.cross(along, a)
    turns = chance.uniform(2.1, 3.3, n) * long / opt.get("long", 1.25)
    ang = chance.uniform(0, 6.28, n)[:, None] + np.sign(chance.random(n) - 0.5)[:, None] * 6.28 * turns[:, None] * s[None]
    rad = chance.uniform(0.075, 0.125, n)[:, None] * np.interp(s, [0, 0.15, 0.8, 1], [0.15, 1.0, 0.9, 0.35])[None]
    way = a * np.cos(ang)[..., None] + b * np.sin(ang)[..., None]
    path = q + way * rad[..., None]
    wide = chance.uniform(0.115, 0.165, n)[:, None] * np.interp(s, [0, 0.1, 0.8, 1], [0.6, 1.0, 0.8, 0.03])[None]
    over = unit(way + d[:, None] * 0.25)
    light = np.clip(0.42 + 0.40 * s[None] + 0.35 * chance.random(n)[:, None], 0, 1)
    out.append(net_of(skull, lock(path, over, wide, wide * 0.38, light, 4, "full", chance.random(n))))
    from ppl_hair import locks
    edge = lambda p: np.where((line(p) > -0.06) & (line(p) < 0.08), 0.1, -1.0)
    out.append(locks(skull, chance, opt, 160, (0.22, 0.45), (0.012, 0.06), (0.16, 0.28), ["wisp", "thin", "curl"], edge, "back", 2, 0.05, 0.6, light=(0.7, 1.0), columns=2))
    for net in out:
        net.light = None
    return join(out)
