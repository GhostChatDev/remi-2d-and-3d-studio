"""Clothes that fall (ppl_drape) and things made by hand: guards, belts, plates, mitts, cuffs, cords. Every piece is one closed form with one clean edge.

    net = PIECE[one["piece"]](body, at, folk, one, colours, done)       done: the nets made so far, a belt lies on them
"""
import numpy as np

import ppl_atlas
import ppl_drape
from ppl_body import BONE, SIDES, arm_dir, normals
from ppl_drape import borrow, dense, even, fall, finer
from ppl_net import Net, join

smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def paint(net, folk, colours, one, colour, weave, name, fold=0.5):
    import ppl_wear
    net.color[:, 0] = ppl_wear.slot(folk, colours, colour, weave, name) / 15
    for k in ("wet", "worn", "thin", "strip", "rough", "sheen", "threads"):
        if k in one and colours[-1]["name"] == name and len(colours) - 1 == round(net.color[0, 0] * 15):
            colours[-1][k] = one[k]
    net.color[:, 3] = fold
    return net


# ---- what falls

def cloth(body, at, one, legs):
    """The suit of the source, four times as fine, cut to the piece: before it falls."""
    import ppl_wear
    b = body.base
    t, _ = ppl_atlas.tris4(b.faces["helper-tights"], b.face_uv["helper-tights"])
    i, back = np.unique(t, return_inverse=True)
    q = np.concatenate([body.rest, body.weight], 1)[i]
    q, tt = finer(q, back.reshape(-1, 3))
    net = Net(q[:, :3], tt, q[:, 3:])
    edge = lambda p, w: ppl_wear.inside(at, one, p, w)
    return net.cut(edge(net.p, net.w), edge)


def sides_apart(w, side, much=1.0):
    """What hangs on one leg does not hear of the other. much: 0..1 for each point."""
    w = w.copy()
    much = np.broadcast_to(much, len(w))[:, None]
    for s, own, other in ((-1, 19, 23), (1, 23, 19)):
        k = side == s
        go = w[np.ix_(k, range(other, other + 4))] * much[k]
        w[np.ix_(k, range(own, own + 4))] += go
        w[np.ix_(k, range(other, other + 4))] -= go
    return w


def settle(body, net, x, n=None):
    p, _, w = dense(body)
    net.p = x
    net.w = even(borrow(x, p, w), net.same()[net.tris], 3, 0.5) if (net.same() == np.arange(len(x))).all() else borrow(x, p, w, 10)
    net.w = net.w / net.w.sum(1, keepdims=True)
    net.n = net.smooth_normals() if n is None else n
    return net


def legs(body, at, folk, one, colours, done):
    """Shorts and trousers. loose: how much wider than the leg at (hip, knee, hem); long: how much too long."""
    import ppl_wear
    net = cloth(body, at, one, True)
    p, n, _ = dense(body)
    lo, hi = one["cut"]
    metre = lambda a: np.interp(a, range(9), at.y)
    h = at.height(net.p)
    top = net.p[:, 1] > metre(hi) - 0.022
    wide = one.get("loose", (0.04, 0.14, 0.20))
    share = lambda y: np.interp(at.height(np.stack([y * 0, y, y * 0], 1)), [lo, (lo + 3) / 2, 3.1, hi], [wide[2], wide[1], wide[0], 0.0])
    extra_long = one.get("long", (0.01, 0.02, 0.03))
    extra_long = [extra_long] * 3 if np.isscalar(extra_long) else extra_long
    longer = lambda y: np.interp(at.height(np.stack([y * 0, y, y * 0], 1)), [lo, (lo + 3) / 2, 3.1, hi], [extra_long[2], extra_long[1], extra_long[0], 0.0])

    def rest(q, e):
        d = q[e[:, 1]] - q[e[:, 0]]
        l = np.linalg.norm(d, axis=1)
        up = np.abs(d[:, 1]) / np.maximum(l, 1e-9)
        s = share((q[e[:, 1], 1] + q[e[:, 0], 1]) / 2) * (0.15 + 0.85 * smooth(0.035, 0.10, np.abs(q[e[:, 1], 0] + q[e[:, 0], 0]) / 2))      # little to spare between the legs
        return l * (1 + s * (1 - up ** 2) + longer((q[e[:, 1], 1] + q[e[:, 0], 1]) / 2) * up ** 2)
    start = net.p + net.smooth_normals() * (0.010 * share(net.p[:, 1]) / 0.2 * smooth(3.9, 3.2, h))[:, None]
    i = ppl_drape.nearest(start, p, 4)
    m = unit(n[i].mean(1))
    gap = np.einsum("nkc,nc->nk", start[:, None] - p[i], m).mean(1)
    start = np.where(top[:, None], start + m * (one.get("top_off", 0.007) - gap)[:, None], start)
    net_y = net.p[:, 1].copy()
    e = ppl_drape.edges(net.tris)                         # where the two legs of the cloth meet
    over = np.sign(net.p[e[:, 0], 0]) != np.sign(net.p[e[:, 1], 0])
    fork = min(net.p[e[over], 1].min(), at.y[3]) if over.any() else at.y[3]
    side = np.where(net.p[:, 1] < fork - 0.001, np.sign(net.p[:, 0]), 0)

    def extra(x):                                        # the two legs do not go through each other
        x[:, 0] = np.where(side < 0, np.minimum(x[:, 0], -0.004), np.where(side > 0, np.maximum(x[:, 0], 0.004), x[:, 0]))
        x[:, 1] = np.maximum(x[:, 1], net_y - max(extra_long) * (metre(hi) - net_y) - 0.018 * smooth(0.0, 0.25, metre(hi) - net_y) - 0.004)      # threads do not stretch
        if one.get("stop"):                              # stands on the shoe
            x[:, 1] = np.maximum(x[:, 1], one["stop"])
        return x
    x = fall(start, net.tris, p, n, rest, top, one.get("off", 0.0045), one.get("steps", 150), 10, one.get("stiff", 0.10), extra=extra)
    x = even(x, net.tris, 1, 0.35, top)
    x = clean_edge(net, x, ~top)
    far = ppl_wear.inside(at, one, net.p, net.w)
    settle(body, net, x)
    net.w = sides_apart(net.w, side, smooth(fork, fork - 0.07, net_y))
    both = ((1 - smooth(0.0, 0.085, np.abs(net.p[:, 0]))) * smooth(fork - 0.085, fork - 0.01, net_y) * smooth(at.y[3] + 0.12, at.y[3] + 0.02, net_y))[:, None]
    half = (net.w[:, 19:23] + net.w[:, 23:27]) / 2       # the fork hangs on both legs and on the hips: no tear when one goes ahead
    net.w[:, 19:23] += (half - net.w[:, 19:23]) * both
    net.w[:, 23:27] += (half - net.w[:, 23:27]) * both
    net.w[:, BONE["hips"]] += (net.w[:, 19:27] * both * 0.45).sum(1)
    net.w[:, 19:27] *= 1 - both * 0.45
    net.w = even(net.w, net.tris, 3, 0.5)
    net.color[:, 1], net.color[:, 2] = 1.0, 0.9 * smooth(0.010, 0.0, far) * (h < hi - 0.3)
    net = ppl_wear.metric(net, body)
    parts = []
    if "stripe" in one:
        s = 0.019 - np.abs(net.p[:, 2] - 0.004)
        s = np.where(np.abs(net.p[:, 0]) > at.body.bones[BONE["thigh_r"], 0] + 0.02, s, -1.0)
        parts.append(paint(net.cut(s), folk, colours, one, one["stripe"], "cloth", "stripe", one.get("folds", 0.42)))
        net = net.cut(-s)
    parts.insert(0, paint(net, folk, colours, one, one["colour"], one.get("weave", "cloth"), one.get("name", one["piece"]), one.get("folds", 0.42)))
    return rim(join(parts), 0.004)


def rim(net, thick, piping=0.0):
    """The edge turned in: thick cloth, one clean line."""
    import ppl_wear
    return ppl_wear.hem(net, net.n if net.n is not None else net.smooth_normals(), thick)


def vest(body, at, folk, one, colours, done):
    import ppl_wear
    net = cloth(body, at, one, False)
    p, n, _ = dense(body)
    h = at.height(net.p)
    low = (h < one["cut"][0] + 0.15) | (net.p[:, 1] > at.y[6] - 0.035)      # tucked in below, and it hangs on the shoulders

    def rest(q, e):
        d = q[e[:, 1]] - q[e[:, 0]]
        l = np.linalg.norm(d, axis=1)
        up = np.abs(d[:, 1]) / np.maximum(l, 1e-9)
        return l * (1 + one.get("loose", 0.03) * (1 - up ** 2) + one.get("long", 0.025) * up ** 2)
    start = net.p + net.smooth_normals() * 0.0045
    i = ppl_drape.nearest(start, p, 4)
    m = unit(n[i].mean(1))
    gap = np.einsum("nkc,nc->nk", start[:, None] - p[i], m).mean(1)
    start = np.where((h < one["cut"][0] + 0.15)[:, None], start + m * (0.0015 - gap)[:, None], start)      # what is tucked in lies on the skin
    x = fall(start, net.tris, p, n, rest, low, 0.0060, one.get("steps", 60), 10, 0.06, weight=2.0, grip=0.2)
    x = even(x, net.tris, 1, 0.3, low)
    settle(body, net, x)
    net.w = borrow(x, p, dense(body)[2], 3)                 # goes exactly with the skin under it: nothing comes through
    far = ppl_wear.inside(at, one, net.p, net.w)
    net.color[:, 1], net.color[:, 2] = 1.0, 0.0
    net = ppl_wear.metric(net, body)
    paint(net, folk, colours, one, one["colour"], one.get("weave", "knit"), "vest", 0.46)
    out = [net]
    if "piping" in one:                                  # a cord sewn around the neck and the arms
        for loop in loops(net):
            q = net.p[loop]
            if q[:, 1].mean() < at.y[4]:
                continue
            m = max(24, int(np.linalg.norm(np.diff(q, axis=0), axis=1).sum() / 0.016))
            q, w, nn = (ring(v, m) for v in (even_loop(q, 3), net.w[loop], net.n[loop]))
            c = cord(q + nn * 0.0015, 0.0042, 6, w, closed=True)
            out.append(paint(c, folk, colours, {}, one["piping"], "cloth", "piping"))
    return join(out)


def loops(net):
    """The open edges as closed rings of points."""
    e = net.edge()
    id_ = net.same()
    follow = {id_[b]: (id_[a], a) for a, b in e}
    out, seen = [], set()
    for start in list(follow):
        if start in seen:
            continue
        loop, x = [], start
        while x in follow and x not in seen:
            seen.add(x)
            x, point = follow[x]
            loop.append(point)
        if len(loop) > 7:
            out.append(np.array(loop))
    return out


def even_loop(q, rounds):
    for _ in range(rounds):
        q = (np.roll(q, 1, 0) + 2 * q + np.roll(q, -1, 0)) / 4
    return q


def clean_edge(net, x, some, rounds=14, wide=0.03):
    """A hem is a calm line: evens every open edge along itself; what lies near follows it."""
    x = x.copy()
    for loop in loops(net):
        if not some[loop].all():
            continue
        new = even_loop(x[loop], rounds)
        move = new - x[loop]
        d = np.linalg.norm(net.p[:, None] - net.p[loop][None], axis=2)
        k = np.exp(-(d / (wide * 0.3)) ** 2) + 1e-12
        share = np.exp(-(d.min(1) / wide * 2.0) ** 2)
        x += (k @ move / k.sum(1, keepdims=True)) * share[:, None]
        x[loop] = new
    return x


def ring(v, m):
    """A closed line of values with m even steps."""
    return np.stack([np.interp(np.linspace(0, len(v), m, endpoint=False), np.arange(len(v) + 1), np.append(v[:, k], v[0, k])) for k in range(v.shape[1])], 1)


def skirt(body, at, folk, one, colours, done):
    """A cloth wrapped around the hips: it goes around once and a piece farther, its end lies in front, open to the side."""
    import ppl_wear
    p, n, w = dense(body)
    trunk_ = w[:, 5:19].sum(1) < 0.3                     # arms hang down beside the hips; the cloth does not see them
    p, n = p[trunk_], n[trunk_]
    metre = lambda a: np.interp(a, range(9), at.y)
    lo, hi = (metre(a) for a in one["cut"])
    rows, cols, more = one.get("rows", 38), one.get("cols", 84), one.get("over", 14)
    turn = 2 * np.pi / cols
    a = one.get("from", -0.55) + turn * np.arange(cols + more + 1)       # 0 = in front, to his right
    y = np.linspace(hi, lo, rows)
    some = (np.abs(p[:, 1] - hi) < 0.03)
    c = p[some].mean(0) * [0, 0, 1]
    v = p - c
    angle, far = np.arctan2(v[:, 0], -v[:, 2]), np.hypot(v[:, 0], v[:, 2])
    r = np.zeros((rows, len(a)))
    widest = np.zeros(len(a))
    legs_ = p[:, 1] > lo - 0.02
    for i in range(rows):                                # outside of everything that lies above: cloth hangs, it does not go in again
        for j in range(cols):
            near = legs_ & (np.abs(p[:, 1] - y[i]) < 0.022) & (np.abs((angle - a[j] + np.pi) % (2 * np.pi) - np.pi) < 0.16)
            here = far[near].max() if near.any() else 0
            widest[j] = max(widest[j], here)
            r[i, j] = widest[j]
        r[i] = r[i, np.arange(len(a)) % cols]
        for _ in range(6):
            k = r[i, :cols]
            r[i, :cols] = np.maximum(k * 0.5 + 0.25 * (np.roll(k, 1) + np.roll(k, -1)), k * (i < 3))
        r[i] = r[i, np.arange(len(a)) % cols]
    t = np.linspace(0, 1, rows)[:, None]
    over = (np.arange(len(a)) >= cols)[None]
    fold_ = one.get("flare", 0.16)
    r = r * (1 + fold_ * t * 0.35) + 0.007 + 0.010 * over + 0.006 * t * np.sin(a * 11 + 2 * np.sin(a * 3))
    x = np.stack([c[0] + np.sin(a) * r, np.broadcast_to(y[:, None], r.shape), c[2] - np.cos(a) * r], -1)
    m = len(a)
    i = (np.arange(rows - 1)[:, None] * m + np.arange(m - 1)[None]).reshape(-1)
    tris = np.concatenate([np.stack([i, i + m, i + m + 1], 1), np.stack([i, i + m + 1, i + 1], 1)])
    X = x.reshape(-1, 3)
    nn = normals(X, tris)
    if (nn * unit(X - c)).sum(1).mean() < 0:
        tris = tris[:, [0, 2, 1]]
    row, col = np.divmod(np.arange(len(X)), m)

    def rest(q, e):
        l = np.linalg.norm(q[e[:, 1]] - q[e[:, 0]], axis=1)
        side = (row[e[:, 0]] == row[e[:, 1]])
        return l * np.where(side, 1 + fold_ * (row[e[:, 0]] / rows) ** 0.7, 1.0)
    pin = row < 2
    lapped = np.flatnonzero(col >= cols)

    def extra(q):                                        # the end lies over the beginning
        o = q[lapped]
        u = q[lapped - cols]
        out = unit((o - c) * [1, 0, 1])
        q[:, 1] = np.maximum(q[:, 1], y[row] - 0.010 * row / rows)      # threads do not stretch
        gap = ((o - u) * out).sum(1)
        need = np.maximum(0.006 - gap, 0)
        q[lapped] = o + out * (need * 0.6)[:, None] * ~pin[lapped][:, None]
        q[lapped - cols] = u - out * (need * 0.4)[:, None] * ~pin[lapped][:, None]
        return q
    x = fall(X, tris, p, n, rest, pin, np.where(col >= cols, 0.013, 0.007), one.get("steps", 170), 12, 0.05, extra=extra)
    x = even(x, tris, 1, 0.3, pin)
    net = Net(x, tris, np.zeros((len(x), 27)))
    # the front goes with the leg it hangs over; between the legs with both
    w = np.zeros((len(x), 27))
    apron = smooth(0.12, 0.03, np.abs(x[:, 0])) * (x[:, 2] < c[2])                    # what hangs between the legs in front hangs; legs push the rest
    down = (0.88 - 0.55 * apron) * smooth(hi - 0.02, at.y[3] - 0.10, x[:, 1])
    s = smooth(-0.13, 0.13, x[:, 0])
    w[:, BONE["hips"]] = 1 - down
    w[:, BONE["thigh_r"]], w[:, BONE["thigh_l"]] = down * s, down * (1 - s)
    net.w = w
    net.n = normals(x, tris)
    step = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(X.reshape(rows, m, 3)[rows // 2], axis=0), axis=1))])
    u, v_ = step[col], (row / (rows - 1)) * (hi - lo)
    net.uv = np.stack([u, v_], 1) / 4
    net.color = np.ones((len(x), 4))
    border = one.get("border", 0.075)
    side = np.minimum((hi - lo) - border - v_, (step[-1] - border * 0.8) - u)      # > 0 inside, < 0 on the border
    net.color[:, 2] = 0.48 * row / (rows - 1) + 0.5 * (col >= cols)          # for the shader: how far below the belt, and whether it is the sheet that lies on top
    trim = net.cut(-side)
    main = net.cut(side)
    # the border has its pattern across: v runs from its inner line
    trim.uv = np.stack([np.where(trim.uv[:, 1] * 4 > (hi - lo) - border, trim.uv[:, 0], trim.uv[:, 1]), np.maximum(trim.uv[:, 1] - ((hi - lo) - border) / 4, trim.uv[:, 0] - (step[-1] - border * 0.8) / 4)], 1)
    paint(main, folk, colours, one, one["colour"], "cloth", "skirt", 0.60)
    paint(trim, folk, colours, one, one["trim"], "printed", "trim", 0.5)
    net = join([main, trim])
    net = ppl_wear.hem(net, net.n if net.n is not None else net.smooth_normals(), 0.004, False)
    net.swing = True
    return net


# ---- what is made by hand

def cord(line, radius, sides, w, closed=False, v=0.0):
    """A round line. radius: one or per point."""
    k = len(line)
    along = unit(np.roll(line, -1, 0) - np.roll(line, 1, 0)) if closed else unit(np.gradient(line, axis=0))
    s = unit(np.cross(along[0], [0.31, 0.9, 0.22]))
    side = np.zeros_like(line)
    for i in range(k):
        s = unit(s - along[i] * (s @ along[i]))
        side[i] = s
    over = np.cross(side, along)
    a = np.linspace(0, 2 * np.pi, sides + 1)
    n = np.cos(a)[None, :, None] * side[:, None] + np.sin(a)[None, :, None] * over[:, None]
    q = line[:, None] + n * np.broadcast_to(radius, k)[:, None, None]
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    uv = np.stack(np.broadcast_arrays(far[:, None], a[None] * np.mean(radius)), -1) / 4 + v
    m = sides + 1
    rows = np.arange(k if closed else k - 1)
    i = (rows[:, None] * m + np.arange(sides)[None]).reshape(-1)
    j = ((rows + 1)[:, None] % k * m + np.arange(sides)[None]).reshape(-1)
    tris = np.concatenate([np.stack([i, i + 1, j + 1], 1), np.stack([i, j + 1, j], 1)])
    net = Net(q.reshape(-1, 3), tris, np.repeat(w, m, 0), uv.reshape(-1, 2), None, None, n.reshape(-1, 3))
    f = np.cross(net.p[tris[0, 1]] - net.p[tris[0, 0]], net.p[tris[0, 2]] - net.p[tris[0, 0]])
    if f @ net.n[tris[0, 0]] < 0:
        net.tris = tris[:, [0, 2, 1]]
    net.color[:, 3] = 0.5
    net.color[:, 2] = 0.3
    return net


class Limb:
    """A line through a limb or the trunk, and how far it is from there to the outside at each height and angle."""

    def __init__(self, points, weights, o, d, front, rows, cols, window=0.012):
        self.o, self.d, self.rows, self.cols = o, d, np.asarray(rows, float), cols
        self.front = unit(front - d * (front @ d))
        self.side = np.cross(d, self.front)
        v = points - o
        s = v @ d
        v = v - s[:, None] * d
        self.a = np.linspace(0, 2 * np.pi, cols, endpoint=False)
        angle, far = np.arctan2(v @ self.side, v @ self.front), np.linalg.norm(v, axis=1)
        r = np.full((len(rows), cols), np.nan)
        for i, t in enumerate(self.rows):
            k = np.abs(s - t) < window
            for j, b in enumerate(self.a):
                m = k & (np.abs((angle - b + np.pi) % (2 * np.pi) - np.pi) < 3.0 / cols + 0.08)
                if m.any():
                    r[i, j] = far[m].max()
        r = np.where(np.isnan(r), np.nanmean(r, 1, keepdims=True), r)
        self.r = r

    def calm(self, waves=4, rows=2, least=True):
        """Without dents: what lies on a limb does not follow every hollow."""
        raw, q = self.r, self.r
        for turn in range(6 if least else 1):            # bridges what is hollow, never cuts into what stands out
            f = np.fft.rfft(np.maximum(q, raw) if least else q, axis=1)
            f[:, waves + 1:] = 0
            q = np.fft.irfft(f, self.cols, axis=1)
            if turn < 2 or not least:
                for _ in range(rows):
                    q = np.concatenate([q[:1], (q[:-2] + 2 * q[1:-1] + q[2:]) / 4, q[-1:]])
        self.r = q + 0.0008
        return self

    def at(self, t, a, up=0.0):
        """Places at height t (metres along) and angle a, `up` above."""
        t, a = np.broadcast_arrays(np.asarray(t, float), np.asarray(a, float))
        i = np.clip(np.interp(t, self.rows, np.arange(len(self.rows))), 0, len(self.rows) - 1.001)
        j = (a / (2 * np.pi) * self.cols) % self.cols
        i0, j0 = i.astype(int), j.astype(int)
        f, g = i - i0, j - j0
        j1 = (j0 + 1) % self.cols
        i1 = np.minimum(i0 + 1, len(self.rows) - 1)
        r = (self.r[i0, j0] * (1 - g) + self.r[i0, j1] * g) * (1 - f) + (self.r[i1, j0] * (1 - g) + self.r[i1, j1] * g) * f + up
        return self.o + t[..., None] * self.d + r[..., None] * (np.cos(a)[..., None] * self.front + np.sin(a)[..., None] * self.side)


def shell(limb, profile, cols, weigh, first=0.0, turn=2 * np.pi, tilt=None):
    """A form turned around a limb: profile [(t, up, light, worn)] from one edge to the other. turn < 2 pi: only a piece of it, a plate."""
    round_ = turn > 6.28
    a = first + np.linspace(0, turn, cols + 1)
    t, up, light, worn = (np.array(v, float) for v in zip(*profile))
    T = t[:, None] + (tilt(a)[None] if tilt else 0) * np.ones((1, len(a)))
    q = limb.at(T, a[None], up[:, None])
    k, m = len(t), cols + 1
    i = (np.arange(k - 1)[:, None] * m + np.arange(cols)[None]).reshape(-1)
    tris = np.concatenate([np.stack([i, i + 1, i + m + 1], 1), np.stack([i, i + m + 1, i + m], 1)])
    p = q.reshape(-1, 3)
    f = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]])
    out = p[tris].mean(1) - limb.o
    out = out - (out @ limb.d)[:, None] * limb.d
    if (f * out).sum() < 0:
        tris = tris[:, [0, 2, 1]]
    far = np.concatenate([[0], np.cumsum(np.hypot(np.diff(t), np.diff(up)))])
    uv = np.stack(np.broadcast_arrays((a[None] - first) * limb.r.mean(), far[:, None]), -1) / 4 + 0.05
    net = Net(p, tris, weigh(p), uv.reshape(-1, 2), np.stack(np.broadcast_arrays(0.0, light[:, None], worn[:, None], np.full((k, m), 0.5)), -1).reshape(-1, 4))
    net.n = net.smooth_normals()
    return net


def band_profile(t0, t1, thick, inner=0.0, lip=0.0):
    """A strap or a shell with rounded edges."""
    e = min(0.004, (t1 - t0) * 0.2)
    return [(t0 + e, inner, 0.25, 0.0), (t0, inner + thick * 0.5, 0.55, 0.9), (t0 + e * 0.6, inner + thick + lip, 0.95, 1.0), (t0 + 2.2 * e, inner + thick + lip * 0.4, 1.0, 0.25)] + \
           [(t0 + (t1 - t0) * f, inner + thick, 1.0, 0.0) for f in (0.35, 0.5, 0.65)] + \
           [(t1 - 2.2 * e, inner + thick + lip * 0.4, 1.0, 0.25), (t1 - e * 0.6, inner + thick + lip, 0.95, 1.0), (t1, inner + thick * 0.5, 0.55, 0.9), (t1 - e, inner, 0.25, 0.0)]


def forearm(body, s, side, rows=30, cols=32, lo=0.0, hi=1.0, pad=0.0):
    """The line of a fore arm from elbow to wrist."""
    r = body.bones
    a, b = r[BONE["farm" + s]], r[BONE["hand" + s]]
    p, _, w = dense(body)
    some = w[:, [BONE["farm" + s], BONE["uarm" + s], BONE["hand" + s]]].sum(1) > 0.5
    d = unit(b - a)
    return Limb(p[some], w[some], a, d, np.array([0, 0, -1.0]), np.linspace(lo - 0.1, hi + 0.12, rows) * np.linalg.norm(b - a), cols), np.linalg.norm(b - a)


def near_skin(body, k=8):
    p, _, w = dense(body)
    return lambda q: borrow(q, p, w, k)


def guard(body, at, folk, one, colours, done):
    """Leather around the fore arm: a shell with rolled edges, a plate of steel on the outer side, three straps with buckles."""
    out = []
    for s, _, side in SIDES:
        if one.get("sides", "both") not in ("both", s[1]):
            continue
        limb, long = forearm(body, s, side)
        limb.calm(3, 3)
        lo, hi = (v * long for v in one.get("on", (0.36, 0.97)))
        w = near_skin(body, 14)
        out.append(paint(shell(limb, band_profile(lo, hi, 0.0050, 0.0008, 0.0022), 30, w), folk, colours, one, one["colour"], "leather", "guard"))
        back = np.pi if False else (np.pi / 2 if side > 0 else -np.pi / 2)
        # which way is outside: away from the body
        outward = np.array([side, 0.35, 0.0])
        first = np.arctan2(outward @ limb.side, outward @ limb.front)
        if "plate" in one:
            wide = 1.15
            pr = [(lo + 0.022, 0.0052, 0.5, 0.4), (lo + 0.020, 0.0085, 0.9, 1.0), (lo + 0.030, 0.0105, 1, 0.6)] + [(lo + 0.03 + (hi - lo - 0.06) * f, 0.0112, 1, 0.05) for f in (0.25, 0.5, 0.75)] + [(hi - 0.030, 0.0105, 1, 0.6), (hi - 0.020, 0.0085, 0.9, 1.0), (hi - 0.022, 0.0052, 0.5, 0.4)]
            net = shell(limb, pr, 8, w, first - wide / 2, wide)
            a = np.tile(np.linspace(-1, 1, 9), len(pr))
            net.p -= unit(net.p - limb.o - ((net.p - limb.o) @ limb.d)[:, None] * limb.d) * (np.abs(a) ** 6 * 0.005)[:, None]
            net.n = net.smooth_normals()
            net.color[:, 2] = np.maximum(net.color[:, 2], np.abs(a) ** 8)
            out.append(paint(net, folk, colours, {"worn": 0.5}, one["plate"], "metal", "plate"))
        straps = one.get("straps", 3)
        for k in range(straps):
            t = lo + (hi - lo) * ((k + 0.5) / straps * 0.84 + 0.08)
            out.append(paint(shell(limb, band_profile(t - 0.0085, t + 0.0085, 0.0030, 0.0100 if "plate" in one else 0.0055), 28, w), folk, colours, {"worn": 0.9}, one.get("strap", one["colour"]), "leather", "strap"))
            ang = first + 0.95
            mid = limb.at(t, ang, 0.0150 if "plate" in one else 0.0105)
            turn = np.stack([unit(np.cross(limb.d, limb.at(t, ang, 1.0) - mid)), limb.d, unit(limb.at(t, ang, 1.0) - mid)])
            out.append(paint(buckle(mid, 0.0125, 0.0125, turn, w(mid[None])[0]), folk, colours, {"worn": 0.4}, one.get("buckle", "9a8f80"), "metal", "buckle"))
    return join(out)


def buckle(mid, wide, high, turn, w, thick=0.0022):
    """An open frame of wire with its tongue."""
    a = np.linspace(0, 2 * np.pi, 13)[:-1]
    sq = lambda v: np.sign(v) * np.abs(v) ** 0.45
    line = mid + (sq(np.cos(a)) * wide)[:, None] * turn[0] + (sq(np.sin(a)) * high)[:, None] * turn[1]
    tongue = mid + np.linspace(-1, 1.1, 4)[:, None] * wide * turn[0] + turn[2] * 0.0012
    return join([cord(line, thick, 6, np.tile(w, (12, 1)), True), cord(tongue, thick * 0.7, 5, np.tile(w, (4, 1)))])


def trunk(body, done, y0, y1, rows, cols, over=()):
    p, _, w = dense(body)
    some = (w[:, 6:19].sum(1) < 0.3) & (p[:, 1] > y0 - 0.05) & (p[:, 1] < y1 + 0.05)
    pts, ws = [p[some]], [w[some]]
    for net in done:
        k = (net.p[:, 1] > y0 - 0.05) & (net.p[:, 1] < y1 + 0.05) & (net.w[:, 6:19].sum(1) < 0.3)
        pts.append(net.p[k])
        ws.append(net.w[k][:, :27])
    pts = np.concatenate(pts)
    c = np.array([0, 0, (pts[:, 2].min() + pts[:, 2].max()) / 2])
    return Limb(pts, np.concatenate(ws), c, np.array([0, 1.0, 0]), np.array([0, 0, -1.0]), np.linspace(y0, y1, rows), cols, 0.014)


def girdle(body, at, folk, one, colours, done):
    """A broad belt that lies on what is under it, lower in front, with a round plate or a frame."""
    metre = lambda a: np.interp(a, range(9), at.y)
    y, high = metre(one["at"]), one.get("high", 0.09)
    dip = one.get("dip", 0.02)
    limb = trunk(body, done, y - high / 2 - 0.05, y + high / 2 + 0.05, 16, 64).calm(7, 1)
    w = near_skin(body, 14)
    tilt = lambda a: -dip * np.cos(a)
    thick = one.get("thick", 0.007)
    out = [paint(shell(limb, band_profile(y - high / 2, y + high / 2, thick, 0.001, one.get("lip", 0.002)), 64, w, tilt=tilt), folk, colours, one, one["colour"], one.get("weave", "leather"), one.get("name", "belt"))]
    if one.get("double"):                                # a narrow strap with a frame over the broad one
        h = one["double"]
        out.append(paint(shell(limb, band_profile(y - h / 2, y + h / 2, 0.004, thick + 0.0012), 64, w, tilt=tilt), folk, colours, {"worn": 0.9}, one.get("strap", one["colour"]), "leather", "strap"))
    mid = limb.at(y - dip, 0.0, thick + (0.006 if one.get("double") else 0.001))
    ww = w(mid[None])[0]
    turn = np.array([[-1.0, 0, 0], [0, 1.0, 0], [0, 0, -1.0]])
    if one.get("plate"):
        out.append(paint(disc(mid, one.get("size", 0.058), turn, ww), folk, colours, {"worn": 0.5}, one["plate"], "metal", "plate"))
    if one.get("frame"):
        out.append(paint(buckle(mid + turn[2] * 0.003, one.get("size", 0.03), high * 0.60, turn, ww, 0.0042), folk, colours, {"worn": 0.4}, one["frame"], "metal", "buckle"))
    if one.get("knot"):
        out += knot(body, folk, one, colours, limb, y, dip, thick, w)
    return join(out)


def knot(body, folk, one, colours, limb, y, dip, thick, w):
    """A sash is tied at the side: a knot and two ends that hang."""
    a0 = one.get("knot_at", 0.62)
    mid = limb.at(y - dip * np.cos(a0), a0, thick + 0.010)
    out_ = unit(limb.at(y, a0, 1.0) - limb.at(y, a0, 0.0))
    ww = w(mid[None])[0]
    right = np.cross([0, 1.0, 0], out_)
    t = np.linspace(0, np.pi, 9)
    out = []
    for q in (0.0, 1.05, -1.0):                          # three turns over each other
        line = mid + (np.cos(t)[:, None] * (right * np.cos(q) + np.array([0, 1.0, 0]) * np.sin(q)) * 0.030) + np.sin(t)[:, None] * out_ * 0.022
        out.append(cord(line, 0.013 * np.sin(np.linspace(0.6, np.pi - 0.6, 9)) + 0.003, 8, np.tile(ww, (9, 1))))
    legs_ = np.zeros(27)
    legs_[BONE["hips"]], legs_[BONE["thigh_r" if a0 > 0 else "thigh_l"]] = 0.35, 0.65
    for k, (lean, long) in enumerate(((0.10, 0.36), (-0.13, 0.29))):
        t = np.linspace(0, 1, 12)
        x = np.linspace(-1, 1, 7)
        base = mid + (t * long)[:, None] * np.array([0, -1.0, 0]) + right * (lean * t * long + 0.012 * (1 if k else -1))[:, None] + out_ * (0.012 + 0.02 * np.sin(np.pi * np.minimum(t * 1.5, 1)) - 0.004 * k)[:, None]
        wide = 0.040 * (0.40 + 0.60 * smooth(0, 0.35, t))
        q = base[:, None] + (x * wide[:, None])[..., None] * right + (0.007 * np.sin(x * 5 + t[:, None] * 3 + k * 2) * (0.4 + t[:, None]))[..., None] * out_
        i = (np.arange(11)[:, None] * 7 + np.arange(6)[None]).reshape(-1)
        tris = np.concatenate([np.stack([i, i + 7, i + 8], 1), np.stack([i, i + 8, i + 1], 1)])
        p = q.reshape(-1, 3)
        f = np.cross(p[tris[0, 1]] - p[tris[0, 0]], p[tris[0, 2]] - p[tris[0, 0]])
        tris = tris if f @ out_ > 0 else tris[:, [0, 2, 1]]
        s = np.repeat(smooth(0.0, 0.5, t), 7)[:, None]
        net = Net(p, tris, ww[None] * (1 - s) + legs_[None] * s, np.stack([np.tile(x * 0.04, 12), np.repeat(t * long, 7)], 1) / 4 + 0.03)
        net.color[:, 3], net.color[:, 2] = 0.6, 0
        net.n = net.smooth_normals()
        out.append(rim(net, 0.003))
    return [paint(join(out), folk, colours, one, one["colour"], one.get("weave", "cloth"), one.get("name", "belt"), 0.58)]


def disc(mid, size, turn, w):
    """A round plate of metal with a rim and a boss, as if beaten."""
    line = [(0.0, 0.52), (0.16, 0.50), (0.30, 0.40), (0.40, 0.26), (0.46, 0.22), (0.72, 0.20), (0.78, 0.30), (0.86, 0.32), (0.93, 0.28), (1.0, 0.12), (1.0, -0.05)]
    sides = 28
    a = np.linspace(0, 2 * np.pi, sides + 1)
    q = np.array([[mid + size * (r * np.cos(b) * turn[0] + r * np.sin(b) * turn[1]) + size * h * 0.42 * turn[2] - turn[2] * (size * r * np.cos(b)) ** 2 * 3.2 for b in a] for r, h in line])
    m, k = sides + 1, len(line)
    i = (np.arange(k - 1)[:, None] * m + np.arange(sides)[None]).reshape(-1)
    tris = np.concatenate([np.stack([i, i + m, i + m + 1], 1), np.stack([i, i + m + 1, i + 1], 1)])[:]
    p = q.reshape(-1, 3)
    f = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]).sum(0)
    tris = tris if f @ turn[2] > 0 else tris[:, [0, 2, 1]]
    r = np.repeat([x for x, _ in line], m)
    net = Net(p, tris, np.tile(w, (len(p), 1)), np.stack([r * np.tile(np.cos(a), k), r * np.tile(np.sin(a), k)], 1) * size / 4 + 0.1)
    net.color[:, 3] = 0.5
    net.color[:, 1] = np.where((r > 0.42) & (r < 0.75), 0.75, 1.0)
    net.color[:, 2] = np.where((r > 0.76) & (r < 0.96), 0.9, 0.1)
    net.n = net.smooth_normals()
    return net


def cuff(body, at, folk, one, colours, done):
    """A folded top of a boot, or a band around a leg: it covers the cut below it."""
    out = []
    metre = lambda a: np.interp(a, range(9), at.y)
    p, _, w = dense(body)
    for s, _, side in SIDES:
        k = w[:, [BONE["shin" + s], BONE["thigh" + s], BONE["foot" + s]]].sum(1) > 0.6
        pts = [p[k]] + [net.p[net.p[:, 0] * side > 0] for net in done]
        y, high = metre(one["at"]), one["high"]
        r = body.bones[BONE["shin" + s]]
        limb = Limb(np.concatenate(pts), None, np.array([r[0], 0, r[2]]), np.array([0, 1.0, 0]), np.array([0, 0, -1.0]), np.linspace(y - high / 2 - 0.03, y + high / 2 + 0.03, 12), 28, 0.014).calm(3, 2)
        wa = near_skin(body, 16)
        ww = lambda q, side=side: sides_apart(wa(q), np.full(len(q), side))
        pr = band_profile(y - high / 2, y + high / 2, one.get("thick", 0.006), one.get("out", 0.002), one.get("lip", 0.002))
        flare = one.get("flare", 0.0)
        pr = [(t, up + flare * smooth(y - high / 2, y + high / 2, t), l, q) for t, up, l, q in pr]
        out.append(paint(shell(limb, pr, 28, ww), folk, colours, one, one["colour"], one.get("weave", "leather"), one.get("name", "cuff")))
    return join(out)


def band(body, at, folk, one, colours, done):
    """A band around the fore arm at a place 0 (elbow) .. 1 (wrist)."""
    out = []
    for s, _, side in SIDES:
        if one.get("sides", "both") not in ("both", s[1]):
            continue
        limb, long = forearm(body, s, side)
        limb.calm(3, 3)
        t, h = one["at"] * long, one["high"]
        if one.get("beads"):
            m = one["beads"]
            a = np.arange(m) / m * 2 * np.pi
            q = limb.at(np.full(m, t), a, one["high"] * 0.4)
            out.append(paint(beads(q, h / 2, near_skin(body, 14)(q)), folk, colours, one, one["colour"], one.get("weave", "plain"), "beads"))
            continue
        out.append(paint(shell(limb, band_profile(t - h / 2, t + h / 2, one.get("thick", 0.004), 0.001, 0.001), 28, near_skin(body, 14)), folk, colours, one, one["colour"], one.get("weave", "leather"), one.get("name", "band")))
    return join(out)


def beads(at, size, w):
    out = []
    for q, ww in zip(at, w):
        t, a = np.meshgrid(np.linspace(0, np.pi, 6), np.linspace(0, 2 * np.pi, 9), indexing="ij")
        d = np.stack([np.sin(t) * np.cos(a), np.cos(t), np.sin(t) * np.sin(a)], -1).reshape(-1, 3)
        i = (np.arange(5)[:, None] * 9 + np.arange(8)[None]).reshape(-1)
        tris = np.concatenate([np.stack([i, i + 10, i + 9], 1), np.stack([i, i + 1, i + 10], 1)])
        out.append(Net(q + d * size, tris, np.tile(ww, (len(d), 1)), d[:, :2] * 0.01 + 0.2, None, None, d))
    net = join(out)
    f = np.cross(net.p[net.tris[:, 1]] - net.p[net.tris[:, 0]], net.p[net.tris[:, 2]] - net.p[net.tris[:, 0]])
    if (f * net.n[net.tris[:, 0]]).sum() < 0:
        net.tris = net.tris[:, [0, 2, 1]]
    net.color[:, 3], net.color[:, 2] = 0.5, 0.2
    return net


def bandage(body, at, folk, one, colours, done):
    """Strips of linen wound around a fore arm (on: from, to; 0 elbow, 1 wrist) or a leg (cut: heights by joints)."""
    out = []
    w = near_skin(body, 8)
    p, _, wt = dense(body)
    for s, _, side in SIDES:
        if one.get("sides", "both") not in ("both", s[1]):
            continue
        if "on" in one:
            limb, long = forearm(body, s, side, 40, 32)
            lo, hi = (v * long for v in one["on"])
        else:
            k = wt[:, [BONE["shin" + s], BONE["foot" + s]]].sum(1) > 0.6
            r = body.bones[BONE["shin" + s]]
            lo, hi = (np.interp(a, range(9), at.y) for a in one["cut"])
            limb = Limb(p[k], None, np.array([r[0], 0, r[2]]), np.array([0, 1.0, 0]), np.array([0, 0, -1.0]), np.linspace(lo - 0.02, hi + 0.02, 30), 32)
        limb.calm(6, 1)
        strip = one.get("strip", 0.040)
        rows = max(6, int((hi - lo) / 0.007))
        t = np.linspace(lo, hi, rows)
        cols = 30
        a = np.linspace(0, 2 * np.pi, cols + 1)
        T = np.broadcast_to(t[:, None], (rows, cols + 1))
        lap = T / strip + a[None] / (2 * np.pi)
        f = lap % 1
        up = 0.0022 + 0.0024 * (1 - f) ** 0.7 * smooth(0, 0.06, f) + 0.0008 * np.sin(a[None] * 5 + np.floor(lap) * 2.1)
        up = up * smooth(lo - 0.004, lo + 0.006, T) * smooth(hi + 0.004, hi - 0.006, T) + 0.0006
        q = limb.at(T, a[None], up).reshape(-1, 3)
        m = cols + 1
        i = (np.arange(rows - 1)[:, None] * m + np.arange(cols)[None]).reshape(-1)
        tris = np.concatenate([np.stack([i, i + 1, i + m + 1], 1), np.stack([i, i + m + 1, i + m], 1)])
        fc = np.cross(q[tris[:, 1]] - q[tris[:, 0]], q[tris[:, 2]] - q[tris[:, 0]])
        o = q[tris].mean(1) - limb.o
        o = o - (o @ limb.d)[:, None] * limb.d
        if (fc * o).sum() < 0:
            tris = tris[:, [0, 2, 1]]
        net = Net(q, tris, w(q) if "on" in one else sides_apart(w(q), np.full(len(q), side)), np.stack([np.broadcast_to(a[None] / (2 * np.pi) * 0.24, T.shape), T + 1.0], -1).reshape(-1, 2) / 4)
        net.color[:, 1], net.color[:, 2], net.color[:, 3] = 1.0, 0.0, 0.5
        net.n = net.smooth_normals()
        out.append(rim(net, 0.0025))
    one = dict(one, strip=one.get("strip", 0.040))
    return paint(join(out), folk, colours, one, one["colour"], "bandage", "bandage")


def mitts(body, at, folk, one, colours, done):
    """Boxing gloves of leather, padded, with a thumb, a seam, a cuff and laces. They hang on the hand; no finger is needed inside."""
    k = body.look["hands"] * body.look["height"] / 1.78 * one.get("size", 1.0) * 0.01
    ell = lambda q, c, r: (np.linalg.norm((q - c) / r, axis=-1) - 1) * np.min(r)

    def cap(q, a, b, r):
        a, b = np.array(a, float), np.array(b, float)
        t = np.clip((q - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
        return np.linalg.norm(q - a - t[..., None] * (b - a), axis=-1) - r

    def join_(a, b, s):
        h = np.clip(0.5 + 0.5 * (b - a) / s, 0, 1)
        return b * (1 - h) + a * h - s * h * (1 - h)

    def form(q):                                         # centimetres: along the arm, to the thumb, to the palm
        d = join_(ell(q, [10.5, 0.2, 0.2], np.array([8.6, 6.3, 5.3])), ell(q, [14.2, 0.0, -1.0], np.array([6.6, 6.5, 5.4])), 2.0)
        d = join_(d, ell(q, [12.6, -0.4, 3.2], np.array([5.6, 5.6, 3.9])), 1.0)
        d = join_(d, cap(q, [-8.0, 0, 0], [4.0, 0, 0], 4.7), 2.2)
        d = join_(d, cap(q, [5.0, 5.0, 2.2], [11.6, 6.6, 3.0], 2.35), 0.55)
        return d
    # rays: first across the arm, then fanned over the front
    along = [-7.0, -6.4, -5.0, -3.5, -2.2, -1.2, 0.2, 1.8, 3.4, 5.0, 6.6, 8.2, 9.8, 11.4]
    fan = np.radians([10, 21, 32, 43, 54, 65, 76, 85, 90])
    cols = 34
    a = np.linspace(0, 2 * np.pi, cols + 1)
    way = np.stack([0 * a, np.cos(a), np.sin(a)], -1)
    o = np.array([[x, 0, 0.4] for x in along] + [[along[-1], 0, 0.4]] * len(fan), float)
    lift = np.concatenate([np.zeros(len(along)), fan])
    d = np.cos(lift)[:, None, None] * way[None] + np.sin(lift)[:, None, None] * np.array([1.0, 0, 0])
    far = np.full(d.shape[:2], 16.0)
    for _ in range(90):
        far = far - np.clip(form(o[:, None] + d * far[..., None]), -1.0, 3.0) * 0.55
    q = o[:, None] + d * far[..., None]
    rows = len(o)
    m = cols + 1
    out = []
    for s, _, side in SIDES:
        r = body.bones[BONE["hand" + s]]
        x, thumb = arm_dir(side), np.array([0, 0, -1.0])
        palm = np.array([side * x[1], -side * x[0], 0.0])
        M = np.stack([x, thumb, palm])
        p = r + (q.reshape(-1, 3) * k) @ M
        i = (np.arange(rows - 1)[:, None] * m + np.arange(cols)[None]).reshape(-1)
        tris = np.concatenate([np.stack([i, i + 1, i + m + 1], 1), np.stack([i, i + m + 1, i + m], 1)])
        f = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]])
        if (f * (p[tris].mean(1) - r - x * 0.05)).sum() < 0:
            tris = tris[:, [0, 2, 1]]
        w = np.zeros((len(p), 27))
        t = smooth(-6.5, 0.5, q[..., 0].reshape(-1))
        w[:, BONE["hand" + s]], w[:, BONE["farm" + s]] = 0.15 + 0.85 * t, 0.85 * (1 - t)
        far_ = np.concatenate([np.zeros((1, m)), np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=-1), 0)]) * k
        uv = np.stack([np.broadcast_to(a[None] * 6.0 * k, far_.shape), far_], -1).reshape(-1, 2) / 4 + 0.02
        net = Net(p, tris, w, uv)
        n = net.smooth_normals()
        # hollows: at the root of the thumb, where the fingers roll in
        dent = np.clip(form(q + n.reshape(rows, m, 3) @ np.linalg.inv(M) * 1.6) / 1.6, 0, 1).reshape(-1)
        net.color[:, 1] = np.clip(0.25 + 0.75 * dent ** 1.2, 0, 1)
        knuck = smooth(12.0, 17.0, q[..., 0].reshape(-1)) * smooth(2.5, -1.0, q[..., 2].reshape(-1))
        net.color[:, 2], net.color[:, 3] = knuck * 0.55, 0.5
        net.n = n
        cut_ = q[..., 0].reshape(-1) + 1.4
        main, white = net.cut(cut_), net.cut(-cut_)
        white.color[:, 2] = 0.2
        out.append(paint(main, folk, colours, one, one["colour"], "leather", "gloves", 0.5))
        out.append(paint(rim(white, 0.004), folk, colours, {"worn": 0.5, "rough": 0.6}, one.get("cuff", "d8cdb6"), "leather", "cuff"))
        W = lambda n_: np.tile(w[0] * 0 + w[m * 4], (n_, 1))
        for row, rad in ((0, 0.0032), (5, 0.0026)):      # piping at the edge and where the cuff begins
            line = r + ((o[row] + d[row] * (far[row] + 0.05)[:, None])[:-1] * k) @ M
            out.append(paint(cord(line, rad, 6, np.tile(w[m * row], (len(line), 1)), True), folk, colours, one, one.get("seam", "3a0d0a"), "leather", "seam"))
        for col in (0, cols // 2):                       # the seam over the thumb side and the other side, to the tip
            line = r + ((o + d[:, col] * (far[:, col] + 0.03)[:, None])[6:] * k) @ M
            out.append(paint(cord(line, 0.0018, 5, w.reshape(rows, m, 27)[6:, col]), folk, colours, one, one.get("seam", "3a0d0a"), "leather", "seam"))
        lace = []                                        # laces on the inner side of the wrist
        for j in range(5):
            x0 = -5.6 + j * 1.25
            for z in (-1, 1):
                pts = np.array([[x0, z * -1.5, 0], [x0 + 0.6, 0, 0], [x0 + 1.25, z * 1.5, 0]])
                pts = np.stack([np.interp(np.linspace(0, 2, 7), [0, 1, 2], pts[:, c]) for c in range(3)], 1)
                pts[:, 2] = np.sqrt(np.maximum(4.7 ** 2 - pts[:, 1] ** 2, 0)) + 0.4 + 0.12 * (1 + z * np.sin(np.linspace(0, np.pi, 7)))
                lace.append(cord(r + (pts * k) @ M, 0.0021, 5, np.tile(w[m * 3], (7, 1))))
        out.append(paint(join(lace), folk, colours, {"worn": 0.2}, one.get("cuff", "d8cdb6"), "cloth", "lace"))
    return join(out)


def braces(body, at, folk, one, colours, done):
    """Two straps from the trousers over the shoulders, crossed behind."""
    metre = lambda a: np.interp(a, range(9), at.y)
    p, n, w = dense(body)
    pts, ns = [p], [n]
    for net in done:
        pts.append(net.p)
        ns.append(net.n if net.n is not None else net.smooth_normals())
    pts, ns = np.concatenate(pts), np.concatenate(ns)
    some = (pts[:, 1] > metre(3.4)) & (np.abs(pts[:, 0]) < 0.2)
    pts, ns = pts[some], ns[some]
    top = at.y[6] + 0.03
    y0 = metre(one.get("at", 4.15))
    out = []
    for side in (-1.0, 1.0):
        x0, x1, x2 = side * 0.085, side * one.get("out", 0.102), side * -0.055
        k = 40
        t = np.linspace(0, 1, k)
        # around the trunk in the plane of the strap: from the front, over the shoulder, down the back
        a = np.interp(t, [0, 0.42, 0.58, 1], [0, 0.34 * np.pi, 0.66 * np.pi, np.pi])
        c = np.array([0, (y0 + top) / 2, 0.0])
        x = np.interp(t, [0, 0.45, 0.58, 1], [x0, x1, x1 * 0.9, x2])
        q = np.stack([x, y0 + (top + 0.2 - y0) * np.sin(a), -0.35 * np.cos(a)], 1)
        inner = np.stack([x, np.interp(t, [0, 0.42, 0.58, 1], [y0, top - 0.10, top - 0.10, y0]), np.zeros(k)], 1)
        d = unit(inner - q)
        far = np.zeros(k)
        for i in range(k):                               # the first cloth or skin that the ray meets
            v = pts - q[i]
            s = v @ d[i]
            off = np.linalg.norm(v - s[:, None] * d[i], axis=1)
            ok = off < 0.014
            far[i] = s[ok].min() if ok.any() else np.nan
        good = ~np.isnan(far)
        far = np.interp(t, t[good], far[good])
        line = q + d * far[:, None]
        for _ in range(4):
            line[1:-1] = (line[:-2] + 2 * line[1:-1] + line[2:]) / 4
        along = unit(np.gradient(line, axis=0))
        near = ppl_drape.nearest(line, pts, 12)
        up = unit(ns[near].mean(1))
        up = unit(up - along * (up * along).sum(1, keepdims=True))
        gap = np.einsum("nkc,nc->nk", line[:, None] - pts[near[:, :8]], up).min(1)      # it lies on, it does not hover
        gap = np.convolve(np.pad(gap, 1, mode="edge"), [0.25, 0.5, 0.25], "valid")
        line = line - up * np.maximum(gap - 0.0005, 0)[:, None]
        right = np.cross(along, up)
        wide, th = one.get("wide", 0.017), 0.0026
        shape = [(-1, -0.3), (-1, 0.7), (-0.86, 1), (0, 1.05), (0.86, 1), (1, 0.7), (1, -0.3)]
        lift = 0.0035
        P = np.stack([line + right * (a_ * wide) + up * (lift + b * th) for a_, b in shape], 1)
        m = len(shape)
        i = (np.arange(k - 1)[:, None] * m + np.arange(m - 1)[None]).reshape(-1)
        tris = np.concatenate([np.stack([i, i + 1, i + m + 1], 1), np.stack([i, i + m + 1, i + m], 1)])
        Q = P.reshape(-1, 3)
        f = np.cross(Q[tris[:, 1]] - Q[tris[:, 0]], Q[tris[:, 2]] - Q[tris[:, 0]])
        if (f * np.repeat(up[:-1], m - 1, 0).repeat(1, 0)[np.tile(np.arange((k - 1) * (m - 1)), 2)]).sum() < 0:
            tris = tris[:, [0, 2, 1]]
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
        net = Net(Q, tris, near_skin(body, 14)(Q), np.stack([np.tile([a_ * wide for a_, _ in shape], k), np.repeat(s, m)], 1) / 4 + 0.03)
        net.n = net.smooth_normals()
        net.color[:, 1] = np.tile([0.5, 0.9, 1, 1, 1, 0.9, 0.5], k)
        net.color[:, 2], net.color[:, 3] = np.tile([0, 0.9, 0.5, 0, 0.5, 0.9, 0], k), 0.5
        out.append(paint(net, folk, colours, one, one["colour"], one.get("weave", "leather"), "braces"))
        i = 7
        turn = np.stack([right[i], along[i], up[i]])
        out.append(paint(buckle(line[i] + up[i] * 0.0085, wide * 1.12, 0.014, turn, net.w[i * m], 0.0024), folk, colours, {"worn": 0.3}, one.get("buckle", "b8975a"), "metal", "buckle"))
    return join(out)


PIECE = {"legs": legs, "singlet": vest, "wrap_skirt": skirt, "guard": guard, "girdle": girdle, "cuff": cuff, "wristband": band, "bandage": bandage, "mitts": mitts, "braces": braces}
