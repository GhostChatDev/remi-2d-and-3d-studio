"""What people wear that is not cut from a suit: belts, buckles, bands around limbs, a sash with ends that swing."""
import numpy as np

from ppl_body import BONE
from ppl_net import Net, join, smooth, unit


def around(body, at, base, side, high, thick, out=0.0, tilt=0.0):
    """A strap: the line where `side` is 0 on a net, made into a band with clean edges. `high` and `thick` in metres."""
    base.uv[:, 0] = side
    ring = base.cut(side)
    e = ring.edge()
    e = e[np.abs(ring.uv[e, 0]).max(1) < 1e-9]           # not the old edges, only the new one
    id_ = ring.same()
    follow = {id_[b]: (id_[a], a) for a, b in e}
    loops, seen = [], set()
    for start in list(follow):
        if start in seen:
            continue
        loop, x = [], start
        while x in follow and x not in seen:
            seen.add(x)
            x, point = follow[x]
            loop.append(point)
        loops.append(loop)
    nets = []
    for loop in loops:
        p, w = ring.p[loop], ring.w[loop]
        m = len(loop)
        if m < 8:
            continue
        axis = np.linalg.svd(p - p.mean(0))[2][2]
        axis = axis * np.sign(axis[np.argmax(np.abs(axis))])
        far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(np.concatenate([p, p[:1]]), axis=0), axis=1))])
        count = max(14, int(far[-1] / 0.038))
        x = np.linspace(0, far[-1], count + 1)
        pick = lambda v: np.stack([np.interp(x, far, np.append(v[:, k], v[0, k])) for k in range(v.shape[1])], 1)
        p, w = pick(p), pick(w)
        middle = p.mean(0)
        n = unit((p - middle) - axis * ((p - middle) @ axis)[:, None])
        smooth_p = p.copy()
        for _ in range(3):
            smooth_p[:-1] = (np.roll(smooth_p[:-1], 1, 0) + 2 * smooth_p[:-1] + np.roll(smooth_p[:-1], -1, 0)) / 4
            smooth_p[-1] = smooth_p[0]
        p = np.where(((p - smooth_p) * n).sum(1, keepdims=True) > 0, p, smooth_p) + n * out
        shape = [(-0.5, 0.0, -0.9), (-0.5, 0.75, -0.75), (-0.36, 1.0, 0.0), (0.36, 1.0, 0.0), (0.5, 0.75, 0.75), (0.5, 0.0, 0.9)]
        P = np.stack([p + axis * (a * high) + n * (b * thick) for a, b, _ in shape], 1)
        N = np.stack([unit(n + axis * k * 1.6) for _, _, k in shape], 1)
        j = len(shape)
        i = (np.arange(count)[:, None] * j + np.arange(j - 1)[None]).reshape(-1, 1)
        t = np.concatenate([i, i + j, i + j + 1, i, i + j + 1, i + 1], 1).reshape(-1, 3)
        q = P.reshape(-1, 3)
        f = np.cross(q[t[0, 1]] - q[t[0, 0]], q[t[0, 2]] - q[t[0, 0]])
        if f @ N.reshape(-1, 3)[t[0, 0]] < 0:
            t = t[:, [0, 2, 1]]
        uv = np.stack([np.repeat(x, j) / 4, np.tile([(a + 0.5) * high for a, _, _ in shape], count + 1) / 4 + 0.1], 1)
        c = np.ones((len(q), 4))
        c[:, 3] = 0.5
        c[:, 1] = np.tile([0.45, 0.8, 1, 1, 0.8, 0.45], count + 1)
        c[:, 2] = np.tile([0, 1.0, 0.25, 0.25, 1.0, 0], count + 1)
        nets.append(Net(q, t, np.repeat(w, j, 0), uv, c, None, N.reshape(-1, 3)))
    return join(nets)


def box(body, middle, size, turn, weight, round_=0.25):
    """A buckle, a knot, a plate: a block with broken edges. turn: its three directions."""
    g = np.array([-1, -1 + round_, 1 - round_, 1.0])
    x, y = np.meshgrid(g, g, indexing="ij")
    rim = np.maximum(np.abs(x), np.abs(y)) > 0.999
    z = np.where(rim, 0.0, 1.0)
    q = np.stack([x, y, z], -1).reshape(-1, 3)
    n = unit(np.stack([x * rim * 1.2, y * rim * 1.2, np.where(rim, 0.6, 1.0)], -1).reshape(-1, 3))
    i = (np.arange(3)[:, None] * 4 + np.arange(3)[None]).reshape(-1, 1)
    t = np.concatenate([i, i + 4, i + 5, i, i + 5, i + 1], 1).reshape(-1, 3)
    p = middle + (q * size) @ turn
    if np.linalg.det(turn) < 0:
        t = t[:, [0, 2, 1]]
    c = np.ones((16, 4))
    c[:, 3], c[:, 2] = 0.5, rim.reshape(-1) * 0.8
    return Net(p, t, np.tile(weight, (16, 1)), q[:, :2] * 0.01 + 0.2, c, None, n @ turn)


def extra(body, at, folk, one, colours):
    """What is not cut from a suit: belts, bands around limbs, a sash with ends that hang."""
    from ppl_wear import hem, slot, suit
    kind = one["piece"]
    base = suit(body, "tights")
    base.p = base.p + base.smooth_normals() * one.get("out", 0.0125 if kind in ("belt", "sash") else 0.008)
    metre = lambda a: np.interp(a, range(9), at.y)
    h = one.get("at", 3.9)
    paint = lambda net, colour, weave, name: net.color.__setitem__((slice(None), 0), slot(folk, colours, colour, weave, name) / 7)
    if kind in ("belt", "sash"):
        trunk = base.only(at.on_arm(base.w)[base.tris].max(1) < 0.2)
        d = trunk.p[:, 1] - metre(h) - one.get("tilt", 0.0) * trunk.p[:, 0] - 0.25 * (trunk.p[:, 2]) * one.get("dip", 0.4)
        high = one.get("high", 0.045)
        ring = around(body, at, trunk, d, high, one.get("thick", 0.007))
        paint(ring, one["colour"], one["weave"], one.get("name", kind))
        out = [ring]
        front = ring.p[ring.p[:, 2].argmin()]
        mid = np.array([0.0, metre(h), front[2] + 0.002])
        w = np.zeros(27)
        w[BONE["hips"]], w[BONE["spine"]] = 0.7, 0.3
        turn = np.array([[-1.0, 0, 0], [0, 1.0, 0], [0, 0, -1.0]])
        if "buckle" in one:
            b = box(body, mid, np.array([0.030, high * 0.62, 0.012]), turn, w)
            paint(b, one["buckle"], "metal", "buckle")
            out.append(b)
        if kind == "sash":
            b = box(body, mid + [0, -0.004, -0.002], np.array([0.026, high * 0.55, 0.022]), turn, w, 0.45)
            paint(b, one["colour"], one["weave"], "sash")
            out.append(b)
            out += [ends(body, one, side, mid, colours, folk) for side in (-1, 1)]
        return join(out)
    lo = one["on"]                                       # a band on a limb: "arm", "leg"
    sides = {"both": (-1, 1), "l": (-1,), "r": (1,)}[one.get("sides", "both")]
    out = []
    for s in sides:
        half = base.only(((base.p[:, 0] * s)[base.tris].min(1) > 0) & ((at.on_arm(base.w)[base.tris].min(1) > 0.5) == (lo == "arm")))
        d = (at.along(half.p) - h) * 0.27 if lo == "arm" else half.p[:, 1] - metre(h)
        out.append(around(body, at, half, d, one.get("high", 0.03), one.get("thick", 0.005)))
    net = join(out)
    paint(net, one["colour"], one["weave"], one.get("name", "band"))
    return net


def ends(body, one, side, knot, colours, folk):
    """One end of a sash on its chain of bones."""
    from ppl_wear import hem, slot
    names = [n for n, _, _ in body.chain]
    first = 27 + names.index("belt%d_0" % side)
    a, b = body.chain[first - 27][2], body.chain_end["belt%d" % side]
    t = np.linspace(0, 1, 9)
    a = a * [1, 1, 0] + [0, 0, min(a[2], knot[2]) - 0.026]
    p = a + (b - a) * t[:, None] + np.array([0, 0, -0.010]) * np.sin(np.pi * np.minimum(t * 3, 1))[:, None]
    wide = one.get("end_wide", 0.034) * (0.55 + 0.45 * smooth(0, 0.3, t))
    x = np.linspace(-1, 1, 4)
    q = p[:, None] + np.stack([x * wide[:, None], np.zeros((9, 4)), 0.006 * np.cos(x * 4 + t[:, None] * 5) * t[:, None]], -1)
    i = (np.arange(8)[:, None] * 4 + np.arange(3)[None]).reshape(-1, 1)
    tris = np.concatenate([i, i + 1, i + 5, i, i + 5, i + 4], 1).reshape(-1, 3)
    w = np.zeros((36, 27 + len(body.chain)))
    k = np.repeat(np.clip(t * 2 - 0.5, 0, 1), 4)
    w[:, first], w[:, first + 1] = 1 - k, k
    c = np.ones((36, 4))
    c[:, 0], c[:, 3] = slot(folk, colours, one["colour"], one["weave"], "sash") / 7, 0.62
    net = Net(q.reshape(-1, 3), tris, w, np.stack([np.tile(x * 0.03, 9) / 4 + 0.1, np.repeat(t, 4) * 0.1], 1), c)
    return hem(net, net.smooth_normals(), 0.004)
