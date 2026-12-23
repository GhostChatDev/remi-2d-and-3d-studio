"""What people wear: makers of clothes that read their data from the folk. Cloth that lies on the body is the suit of the source, cut on a clean line, set off and folded; bands, belts, gloves and the skirt are shapes of their own."""
import numpy as np

import hero
import ppl_atlas
import ppl_wear
import relief
from ppl_body import BONE, arm_dir, normals
from ppl_net import Net
from ppl_wear import Places
from shapes import Piece, Round, ball, clay, lock, rim, rod, smooth, soft_min, split, tube, unit, weights, welded

F, B = 1, -1

## Folds: side, height in mm, width in dm, line in the space of the plain body
TROUSERS = [
    (F, 11, .24, [(0.10, -0.10), (0.75, 0.22), (1.55, 0.36)]), (F, 11, .24, [(0.18, -0.42), (0.9, -0.20), (1.85, -0.02)]), (F, 9, .24, [(0.35, -0.85), (1.0, -0.78), (1.9, -0.62)]),
    (F, 9, .30, [(1.55, 0.7), (1.58, -1.0), (1.35, -2.5)]), (F, 12, .22, [(0.80, -2.55), (1.25, -2.92), (1.95, -2.66)]), (F, 11, .22, [(1.95, -3.62), (1.45, -3.76), (0.90, -3.50)]),
    (F, 9, .26, [(1.95, -3.95), (1.50, -4.55), (1.15, -5.00)]), (F, 10, .22, [(1.12, -5.45), (1.55, -5.72), (2.05, -5.50)]), (F, 12, .20, [(2.10, -5.92), (1.60, -6.15), (1.15, -5.98)]), (F, 12, .19, [(1.10, -6.42), (1.6, -6.62), (2.10, -6.40)]),
    (B, 11, .26, [(0.15, -0.75), (0.95, -1.05), (1.95, -0.65)]), (B, 9, .26, [(0.30, -1.25), (1.0, -1.65), (1.95, -1.35)]), (B, 12, .20, [(0.85, -2.95), (1.35, -3.10), (1.95, -2.90)]), (B, 13, .20, [(1.95, -3.35), (1.4, -3.45), (0.9, -3.30)]), (B, 10, .22, [(0.95, -3.75), (1.5, -3.95), (2.0, -3.7)]),
    (B, 9, .26, [(2.1, -4.7), (1.6, -5.3), (1.15, -5.5)]), (B, 12, .20, [(1.12, -5.85), (1.6, -6.08), (2.1, -5.9)]), (B, 12, .19, [(2.1, -6.3), (1.6, -6.52), (1.12, -6.32)]),
]
SHORTS = [
    (F, 10, .17, [(0.42, 1.75), (0.50, 0.9), (0.62, 0.25)]), (F, 11, .18, [(0.86, 1.75), (0.98, 0.8), (1.12, -0.2)]), (F, 10, .18, [(1.32, 1.7), (1.45, 0.6), (1.55, -0.6)]), (F, 9, .18, [(1.75, 1.6), (1.90, 0.4), (1.95, -0.8)]),
    (F, 12, .24, [(0.10, -0.15), (0.7, 0.05), (1.3, 0.12)]), (F, 11, .24, [(0.22, -0.60), (0.9, -0.50), (1.5, -0.62)]),
    (F, 14, .24, [(0.66, -1.1), (0.72, -2.0), (0.70, -2.9)]), (F, 15, .24, [(1.15, -1.0), (1.22, -2.0), (1.20, -2.9)]), (F, 14, .24, [(1.70, -0.9), (1.75, -2.0), (1.80, -2.9)]),
    (B, 11, .22, [(0.55, 1.6), (0.6, 0.8), (0.7, 0.2)]), (B, 11, .22, [(1.30, 1.6), (1.4, 0.8), (1.5, 0.1)]), (B, 13, .26, [(0.15, -0.8), (0.9, -1.0), (1.9, -0.7)]),
    (B, 14, .24, [(0.75, -1.4), (0.8, -2.2), (0.8, -2.9)]), (B, 14, .24, [(1.4, -1.4), (1.45, -2.2), (1.45, -2.9)]),
]
VEST = [(F, 7, .20, [(1.75, 2.35), (1.1, 1.95), (0.35, 1.72)]), (F, 6, .18, [(1.75, 1.95), (1.2, 1.62), (0.6, 1.50)]), (F, 6, .20, [(1.7, 2.85), (1.2, 2.55), (0.7, 2.25)]), (F, 5, .20, [(1.75, 4.1), (1.3, 3.75), (0.9, 3.6)]),
        (B, 7, .22, [(1.6, 2.5), (0.9, 2.1), (0.2, 1.9)]), (B, 6, .20, [(1.6, 2.0), (0.9, 1.7), (0.3, 1.6)]), (B, 6, .22, [(1.6, 3.6), (1.0, 3.1), (0.5, 2.9)])]
BOOTS = [(F, 7, .15, [(1.05, -6.55), (1.5, -6.75), (2.0, -6.55)]), (F, 7, .14, [(2.0, -6.95), (1.55, -7.08), (1.1, -6.92)]), (B, 7, .15, [(1.05, -6.75), (1.5, -6.9), (2.0, -6.7)]), (F, 6, .2, [(1.1, -5.6), (1.5, -6.0), (1.9, -6.2)]), (B, 6, .2, [(1.9, -5.4), (1.5, -5.8), (1.1, -6.0)])]


def _signed(x, y, line):
    """Distance to a line of points, above it more than 0; and how far along."""
    d, at = relief._along(x, y, line)
    s = np.ones(x.shape)
    best = np.full(x.shape, 1e9)
    for (x0, y0), (x1, y1) in zip(line[:-1], line[1:]):
        if x1 < x0:
            x0, y0, x1, y1 = x1, y1, x0, y0
        t = np.clip(((x - x0) * (x1 - x0) + (y - y0) * (y1 - y0)) / ((x1 - x0) ** 2 + (y1 - y0) ** 2 + 1e-12), 0, 1)
        e = np.hypot(x - x0 - t * (x1 - x0), y - y0 - t * (y1 - y0))
        near = e < best
        best = np.where(near, e, best)
        s = np.where(near, np.sign((x1 - x0) * (y - y0) - (y1 - y0) * (x - x0)), s)
    return d * s, at


class Near:
    """The skin in boxes, so that the nearest points of it are found fast."""

    def __init__(self, p, n, cell=0.035):
        self.p, self.n, self.cell = p, n, cell
        key = np.floor(p / cell).astype(int)
        self.box = {}
        for i, k in enumerate(map(tuple, key)):
            self.box.setdefault(k, []).append(i)

    def gap(self, q, n=None, many=4):
        """How far each point is off the skin: the least of its nearest skin points that look the same way (the other leg does not count)."""
        key = np.floor(q / self.cell).astype(int)
        cells, back = np.unique(key, axis=0, return_inverse=True)
        back = back.reshape(-1)
        order = np.argsort(back, kind="stable")
        cut = np.concatenate([[0], np.cumsum(np.bincount(back, minlength=len(cells)))])
        out = np.full(len(q), 1.0)
        for c, k in enumerate(cells):
            for far in (1, 3):
                near = [i for x in range(-far, far + 1) for y in range(-far, far + 1) for z in range(-far, far + 1) for i in self.box.get((k[0] + x, k[1] + y, k[2] + z), ())]
                if len(near) >= many:
                    break
            if len(near) < many:
                continue
            i, near = order[cut[c]:cut[c + 1]], np.array(near)
            d = ((q[i][:, None] - self.p[near][None]) ** 2).sum(-1)
            j = near[np.argpartition(d, many - 1, axis=1)[:, :many]]
            g = np.einsum("nkc,nkc->nk", q[i][:, None] - self.p[j], self.n[j])
            if n is not None:
                g = np.where(np.einsum("nc,nkc->nk", n[i], self.n[j]) > 0.35, g, 1.0)
            out[i] = g.min(1)
        return out


def off(near, id_, tris, p, n, least):
    """At least so far from the skin. What one point is pushed its neighbours are too, so that nothing is ragged."""
    gap = np.maximum(near.gap(p, n), least - 0.025)
    push, lowest = np.maximum(least - gap, 0), 0.0015 - gap
    e = id_[np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]])]
    first = np.unique(id_, return_index=True)[1]
    push, need = push[first], push[first] * 0.7
    for _ in range(4):
        total, count = np.zeros(len(push)), np.full(len(push), 1e-9)
        for a, b in ((0, 1), (1, 0)):
            np.add.at(total, e[:, a], push[e[:, b]])
            np.add.at(count, e[:, a], 1)
        push = np.maximum(0.4 * push + 0.6 * total / count, need)
    return p + n * np.maximum(push[id_], lowest)[:, None]


class Closet:
    def __init__(self, body, folk):
        b = body.base
        self.body, self.folk = body, folk
        body.skin_points = np.unique(b.faces["body"])
        body.skin_normals = body.n[body.skin_points]
        self.at = Places(body)
        self.near = Near(body.rest[body.skin_points], body.skin_normals)
        t, _ = ppl_atlas.tris4(b.faces["helper-tights"], b.face_uv["helper-tights"])
        self.i, back = np.unique(t, return_inverse=True)
        self.tris = back.reshape(-1, 3)
        self.q, self.p, self.w = b.points[self.i], body.rest[self.i], body.weight[self.i]
        self.pn = normals(self.q, self.tris)             # normals of the plain suit: front or back
        self.pieces = []

    def y(self, h):
        return float(np.interp(h, range(9), self.at.y))

    def add(self, piece):
        self.pieces.append(piece)
        return piece

    def cloth(self, inside, loose, folds, style, colour, want, thick=0.005, trim=None, least=0.004, crisp=1.0, dense=1.0, gather=1.0, sole=None, bulk=None, level=1, moves=None, flag=0.0):
        """A piece of the suit. inside(p, w) > 0 is kept; loose(p, h) metres off the skin."""
        body = self.body
        net = Net(self.p, self.tris, self.w, uv=self.q[:, :2], color=np.concatenate([self.q[:, 2:], self.pn], 1))
        net = net.cut(inside(net.p, net.w), inside)
        for _ in range(level):
            pairs, t = split(net.tris)
            net = net.each(lambda a: np.concatenate([a, a[pairs].mean(1)]))
            net.tris = t
        q = np.concatenate([net.uv, net.color[:, :1]], 1)
        face = unit(net.color[:, 1:4])
        edge = np.zeros(len(net.p), bool)
        e = net.edge()
        edge[np.unique(e)] = True
        id_ = net.same()
        hem_id = np.isin(id_, id_[edge])
        p = net.p.copy()
        links = np.concatenate([net.tris[:, [0, 1]], net.tris[:, [1, 2]], net.tris[:, [2, 0]]])

        def soften(v, much, times):
            for _ in range(times):
                s, c = np.zeros((id_.max() + 1,) + v.shape[1:]), np.zeros(id_.max() + 1)
                for a, b_ in ((0, 1), (1, 0)):
                    np.add.at(s, id_[links[:, a]], v[links[:, b_]])
                    np.add.at(c, id_[links[:, a]], 1)
                m = s / np.maximum(c, 1).reshape((-1,) + (1,) * (v.ndim - 1))
                v = np.where((hem_id if v.ndim == 1 else hem_id[:, None]), v, v * (1 - much) + m[id_] * much)
            return v
        p = soften(p, 0.5, 2)
        # where the legs part the cloth goes over from one to the other in a broad saddle
        mid = p[(np.abs(q[:, 0]) < 0.004) & (net.w[:, 19:27].sum(1) > 0.02), 1]
        fork = smooth(0.105, 0.035, np.hypot(p[:, 0], (p[:, 1] - mid.min()) * 0.7)) if len(mid) else np.zeros(len(p))
        net.w = net.w * (1 - fork[:, None]) + soften(net.w, 0.6, 24) * fork[:, None]
        n = net.smooth_normals(p)
        h = self.at.height(p)
        low = np.zeros(len(p))
        for side, mm, wide, line in folds:               # a big fold: broad and round above, steep below, a furrow under it
            s = smooth(-0.35, 0.25, face[:, 2] * side)
            d, at = _signed(np.abs(q[:, 0]), q[:, 1], line)
            low += mm * (np.where(d > 0, np.exp(-(d / (1.5 * wide)) ** 2), np.exp(-(d / (0.62 * wide)) ** 2)) - 0.45 * np.exp(-((d + 1.25 * wide) / (0.55 * wide)) ** 2)) * np.sin(np.pi * np.clip(at * 0.86 + 0.07, 0, 1)) ** 0.8 * s
        out = loose(p, h) + low * 0.001 * gather
        p = p + n * out[:, None]
        if bulk is not None:
            p = bulk(p, q, n)
        p = off(self.near, id_, net.tris, p, n, least)
        if len(e):                                       # the hem is one calm line, however restless the skin under it is
            a, b_ = id_[e[:, 0]], id_[e[:, 1]]
            many = id_.max() + 1
            for turn in range(4):
                g, k_ = np.zeros((many, 3)), np.zeros(many)
                np.add.at(g, id_, p)
                np.add.at(k_, id_, 1)
                g /= np.maximum(k_, 1)[:, None]
                for much in [0.5, -0.52] * 9:
                    m, c_ = np.zeros((many, 3)), np.zeros(many)
                    for x_, y_ in ((a, b_), (b_, a)):
                        np.add.at(m, x_, g[y_])
                        np.add.at(c_, x_, 1)
                    some = c_ > 0
                    g[some] += (m[some] / c_[some][:, None] - g[some]) * much
                p = np.where(hem_id[:, None], g[id_], p)
                p = off(self.near, id_, net.tris, p, n, least * (0.8 if turn < 3 else 0.6))
        left, right = net.w[:, 19:23].sum(1) > 0.8, net.w[:, 23:27].sum(1) > 0.8
        p[:, 0] = np.where(left, np.minimum(p[:, 0], -0.003), np.where(right, np.maximum(p[:, 0], 0.003), p[:, 0]))
        if fork.any():
            for _ in range(3):
                p = p * (1 - fork[:, None]) + soften(p, 0.6, 8) * fork[:, None]
        if sole is not None:
            p = sole(p, net.smooth_normals(p))
        if crisp > 0:
            w_, first, back = np.unique(id_, return_index=True, return_inverse=True)
            care = np.where(hem_id[first], 0.0, crisp)
            p = hero.planar(p[first], back[net.tris], care, size=0.016, sharp=0.55, rounds=5, steps=8, snap=0)[back]
        n = welded(p, net.tris)
        # the hem: the cloth turns in, as thick as it is
        i, back = np.unique(e, return_inverse=True)
        back = back.reshape(-1, 2)
        k = len(i)
        tris = net.tris
        uv, chart = self.limbs(p, net.w, tris)
        ways = self.down(p, net.w)
        w = net.w
        if k and thick > 0:
            far = len(p)
            p2 = p[i] - n[i] * thick
            p = np.concatenate([p, p[i], p2])
            w = np.concatenate([w, w[i], w[i]])
            ways = np.concatenate([ways, unit(np.gradient(p[:far], axis=0))[i] * 0 + np.array([1.0, 0, 0]), np.tile([1.0, 0, 0], (k, 1))])
            strip = np.concatenate([[(b_, a, a + k), (b_, a + k, b_ + k)] for a, b_ in back]).reshape(-1, 3) + far
            long = np.concatenate([[(np.linalg.norm(p[i[a]] - p[i[b_]]),) * 2] for a, b_ in back]).reshape(-1)
            run = np.cumsum(long) / 2
            suv = np.zeros((len(strip), 3, 2))
            x0 = (run - long)[::2]
            for m in range(len(back)):
                x, l_ = x0[m] % 0.9, long[2 * m]
                suv[2 * m] = [(x, 0), (x + l_, 0), (x + l_, thick)]
                suv[2 * m + 1] = [(x, 0), (x + l_, thick), (x, thick)]
            tris = np.concatenate([tris, strip])
            uv = np.concatenate([uv, suv])
            chart = np.concatenate([chart, np.full(len(strip), 9)])
        rimmed = np.zeros(len(p))
        rimmed[:len(net.p)] = inside(net.p, net.w)
        one = Piece(p, tris, uv, w, style, colour, ways, chart, want=want, dense=dense, flag=flag, edge=rimmed, trim=trim, height=self.at.height(p), low=np.concatenate([low, np.zeros(len(p) - len(low))]), fork=np.concatenate([fork, np.zeros(len(p) - len(fork))]))
        one.solid = len(net.p)
        return self.add(one)

    def limbs(self, p, w, tris):
        """Around each limb and along it, metres; one chart for each limb."""
        r = self.body.bones
        limb = np.stack([w[:, :5].sum(1) + w[:, [5, 12]].sum(1), w[:, 6:12].sum(1), w[:, 13:19].sum(1), w[:, 19:23].sum(1), w[:, 23:27].sum(1)], 1)
        of = limb[tris].sum(1).argmax(1)
        m = p[tris].mean(1)                              # trunk and legs part on a plain line, not where weights change
        low = m[:, 1] < r[BONE["thigh_l"]][1] - 0.035
        of = np.where(np.isin(of, [0, 3, 4]), np.where(low, np.where(m[:, 0] < 0, 3, 4), 0), of)
        corner = np.zeros((len(tris), 3, 2))
        for k, (bone, size, d) in enumerate(((0, 0.15, None), (6, 0.055, arm_dir(-1.0)), (13, 0.055, arm_dir(1.0)), (19, 0.080, None), (23, 0.080, None))):
            some = of == k
            q = p[tris[some]] - (r[bone] if k else [0, 0, 0])
            d = np.array([0, 1.0, 0]) if d is None else -d
            a = unit(np.cross(d, [0, 0, 1.0]))
            angle = np.arctan2(q @ a, -(q @ np.cross(a, d)))
            angle = angle[:, :1] + (angle - angle[:, :1] + np.pi) % (2 * np.pi) - np.pi
            corner[some] = np.stack([angle * size, -(q @ d)], -1)
        # a foot is a sheet of its own, seen from above
        foot = (w[:, [21, 22, 25, 26]].sum(1)[tris].mean(1) > 0.6) & (np.ptp(p[tris][:, :, 1], axis=1) < 0.05)
        return corner, of

    def down(self, p, w):
        """The way cloth hangs or runs along a limb."""
        d = np.tile([0, -1.0, 0], (len(p), 1))
        for s, k in ((-1.0, slice(6, 12)), (1.0, slice(13, 19))):
            d = np.where(w[:, k].sum(1)[:, None] > 0.5, arm_dir(s), d)
        return d

    # ---- bands and other shapes
    def arm(self, s, more=None):
        i = BONE["farm" + s]
        r = self.body.bones
        sk = self.body.skin_points
        some = sk[(self.body.weight[sk][:, i] + self.body.weight[sk][:, BONE["hand" + s]] + self.body.weight[sk][:, BONE["uarm" + s]]) > 0.6]
        return Round(self.body, r[i], r[i + 1] - r[i], some, more=more), np.linalg.norm(r[i + 1] - r[i])

    def upper(self, s):
        i = BONE["uarm" + s]
        r = self.body.bones
        sk = self.body.skin_points
        return Round(self.body, r[i], r[i + 1] - r[i], sk[self.body.weight[sk][:, i] > 0.4]), np.linalg.norm(r[i + 1] - r[i])

    def leg(self, s):
        i = BONE["shin" + s]
        r = self.body.bones
        sk = self.body.skin_points
        return Round(self.body, r[i], r[i + 1] - r[i], sk[(self.body.weight[sk][:, i] + self.body.weight[sk][:, i - 1]) > 0.6]), np.linalg.norm(r[i + 1] - r[i])

    def over(self, bone, piece, side=None):
        """The round of a piece of cloth around a bone, for what is worn over it."""
        i = BONE[bone]
        r = self.body.bones
        p = piece.p if side is None else piece.p[piece.p[:, 0] * side > 0]
        return Round(self.body, r[i], r[i + 1] - r[i], [], more=p)

    def trunk(self, y, more=None):
        sk = self.body.skin_points
        w = self.body.weight[sk]
        return Round(self.body, [0, y, 0.0], [0, -1.0, 0], sk[w[:, 5:19].sum(1) < 0.3], more=more)

    def bracer(self, s, t0, t1, colour, strap, metal):
        R, long = self.arm(s)
        name = "farm" + s
        rows = rim(t0 * long, t1 * long, 0.0085, 0.009, 7, 0.001, 0.0025)
        flare = lambda T, A: R.radius(T, A) + 0.010 * smooth(0.5, 0, (T / long - t0) / (t1 - t0)) ** 2
        w = lambda t, a: weights(len(t), {name: 1.0})
        self.add(tube(R, rows, 20, flare, w, "leather", colour, want=None, dense=1.3, band=(t0 * long, t1 * long)))
        for x in (0.24, 0.72):
            t = (t0 + (t1 - t0) * x) * long
            self.add(tube(R, rim(t - 0.011, t + 0.011, 0.0145, 0.007, 2, 0.0, 0.0), 20, flare, w, "strap", strap, dense=1.3))
            a = 0.9 if s == "_r" else -0.9
            self.add(self.stud(R, t, a, float(flare(np.array([t]), np.array([a]))[0]) + 0.016, metal, {name: 1.0}))

    def stud(self, R, t, a, r, colour, w, size=(0.016, 0.013, 0.006)):
        """A small buckle."""
        c = R.at(np.array([t]), np.array([a]), np.array([r]))[0]
        out = unit(c - R.o - R.d * ((c - R.o) @ R.d))
        side = np.cross(R.d, out)
        T = np.stack([side, R.d, out])
        s = np.array(size)

        def field(p):
            q = (p - c) @ T.T
            d = np.abs(q) - s
            box = np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(1), 0) - 0.003
            hole = np.linalg.norm(np.maximum(np.abs(q) - s * [0.45, 0.45, 9], 0), axis=1) + np.minimum((np.abs(q) - s * [0.45, 0.45, 9]).max(1), 0)
            return np.maximum(box, -hole)
        p, tris = clay(field, c - 0.026, c + 0.026, 0.0045)
        return Piece(p, tris, self.around_uv(p, tris, c, T), weights(len(p), w), "metal", colour, dense=1.6, want=110)

    def around_uv(self, p, tris, c, T, size=None):
        """Six sides of a box: a place on the picture for a lump. -> uv corners and charts in one: sides lie beside each other."""
        q = (p - c) @ T.T
        f = np.cross(q[tris[:, 1]] - q[tris[:, 0]], q[tris[:, 2]] - q[tris[:, 0]])
        ax = np.abs(f).argmax(1)
        sg = f[np.arange(len(f)), ax] > 0
        wide = np.ptp(q, axis=0).max() * 1.08
        uv = np.zeros((len(tris), 3, 2))
        for k in range(3):
            u, v = [(1, 2), (0, 2), (0, 1)][k]
            some = ax == k
            uv[some] = q[tris[some]][:, :, [u, v]]
        uv[:, :, 0] += wide * (ax * 2 + sg)[:, None]
        return uv

    def belt(self, h, high, colour, style="leather", thick=0.010, out=0.004, bones=(("hips", 0.75), ("spine", 0.25)), more=None, dip=0.02, wide_front=0.0, dense=1.2):
        y = self.y(h)
        R = self.trunk(y, more)
        T0, T1 = -high / 2, high / 2
        rows = rim(T0, T1, out + thick, thick, 4, 0.002, 0.0015)
        sk = self.body.skin_points
        near = sk[(np.abs(self.body.rest[sk][:, 1] - y) < high * 0.6) & (self.body.weight[sk][:, 6:19].sum(1) < 0.2)]
        a_ = np.arctan2(-self.body.rest[near][:, 0], -self.body.rest[near][:, 2])

        def w(t, a):                                     # like the skin below, evened out around
            out_ = np.zeros((len(t), 27))
            for v in np.unique(np.round(a, 5)):
                d = np.cos(a_ - v)
                k = np.exp((d - 1) * 3)
                out_[np.abs(a - v) < 1e-4] = (self.body.weight[near] * k[:, None]).sum(0) / k.sum()
            legs = out_[:, 19:].sum(1)
            out_[:, 19:] = 0
            out_[:, 0] += legs
            return out_ / out_.sum(1, keepdims=True)
        bare = self.trunk(y)

        def around(T, A):                                # both edges turn in until they lie on the skin: no gap to look into
            r = self._snug(R, T, A).copy()
            for k in (0, -1):
                r[k] = np.minimum(r[k], bare.radius(T[k] + (0.012 if k else -0.012), A[k], 0.012, 0.16) - out - 0.014)
            return r
        one = tube(R, rows, 36, around, w, style, colour, dense=dense, band=(T0, T1))
        d = one.p - [0, y, 0]
        one.p[:, 1] += dip * -d[:, 2] / 0.15 * -1.0 + (one.p[:, 1] - y) * wide_front * smooth(0.0, -0.10, one.p[:, 2])
        self.R = R
        return self.add(one), R, y

    def _snug(self, R, T, A):
        """Between a stiff hoop and the skin: it leans where the body leans."""
        a = A[0]
        rows = np.array([self._even(R, np.full((2, len(a)), t), np.broadcast_to(a, (2, len(a))))[0] for t in T[:, 0]])
        return rows * 0.75 + self._even(R, T, A) * 0.25

    def _even(self, R, T, A):
        """A belt is stretched over hollows: the largest radius of the whole band, softened around."""
        a = A[0]
        r = np.max([R.radius(np.full_like(a, t), a, 0.02, 0.28) for t in np.linspace(T.min(), T.max(), 4)], 0)
        x, y = r * np.cos(a), r * np.sin(a)
        for _ in range(2):
            m = (np.roll(r[:-1], 1) + np.roll(r[:-1], -1)) / 2
            r[:-1] = np.maximum(r[:-1], m * 0.972)
            r[-1] = r[0]
        return np.broadcast_to(r, T.shape)


def boxing_glove(c, s, colour, cuff):
    """An old leather glove as one lump on the fist: a mitten, a thumb across it, a cuff. It hangs on the hand alone."""
    b = c.body
    side = -1.0 if s == "_l" else 1.0
    i = BONE["hand" + s]
    k = b.look["height"] / 1.78
    d = arm_dir(side)
    thumb = np.array([0, 0, -1.0])
    palm = np.array([side * d[1], -side * d[0], 0.0])
    o = b.bones[i]
    P = lambda x, y, z: o + (d * x + thumb * y + palm * z) * k          # along the arm, to the thumb, into the palm

    def egg(p, at, r):
        q = (p - at) @ np.stack([d, thumb, palm]).T / (np.array(r) * k)
        l_ = np.linalg.norm(q, axis=1)
        return (l_ - 1) * min(r) * k

    def field(p):
        f = egg(p, P(0.088, -0.004, 0.012), (0.082, 0.070, 0.056))
        f = soft_min(f, egg(p, P(0.128, -0.006, 0.030), (0.050, 0.066, 0.050)), 0.03)
        f = soft_min(f, egg(p, P(0.090, 0.000, 0.052), (0.052, 0.058, 0.034)), 0.02)
        t = rod(p, P(0.035, 0.052, 0.030), P(0.108, 0.058, 0.058), 0.026 * k, 0.024 * k)
        f = soft_min(f, t, 0.008)
        f = soft_min(f, rod(p, P(-0.050, 0, 0.0), P(0.035, 0, 0.006), 0.047 * k, 0.046 * k), 0.022)
        return f
    p, tris = clay(field, P(0.05, 0, 0.02) - 0.17 * k, P(0.05, 0, 0.02) + 0.17 * k, 0.011)
    p = hero.planar(p, tris, np.full(len(p), 1.0), size=0.02, sharp=0.35, rounds=5, steps=6, snap=0.15)
    t = (p - o) @ d / k
    w = weights(len(p), {"hand" + s: 1.0})
    back = smooth(-0.004, -0.045, t)
    w[:, BONE["hand" + s]], w[:, BONE["farm" + s]] = 1 - back, back
    T = np.stack([thumb, d, palm])
    # wound around the arm: one seam under the palm
    q = (p - P(0.05, 0, 0.014))
    ang = np.arctan2(q @ thumb, -(q @ palm))
    f = tris
    A = ang[f]
    A = A[:, :1] + (A - A[:, :1] + np.pi) % (2 * np.pi) - np.pi
    r = 0.058 * k
    pole = np.arccos(np.clip(unit(q) @ d, -1, 1))
    along = np.where(t > 0.09, 0.09 * k + (np.linalg.norm(q - np.outer(q @ d, d), axis=1) * -1 + 0.075 * k) * 0.9 + 0.02, t * k)
    uv = np.stack([A * r, along[f]], -1)
    ways = np.cross(np.broadcast_to(d, p.shape), welded(p, tris))
    glove = c.add(Piece(p, tris, uv, w, "glove", colour, unit(ways + d * 0.3), want=620, dense=1.3, place=np.stack([t, (p - o) @ thumb / k, (p - o) @ palm / k], 1)))
    R, long = c.arm(s, more=None)
    R2 = Round(b, o, d, [], more=p)
    rows = rim(-0.074 * k, -0.030 * k, 0.006, 0.009, 4, 0.002, 0.003)
    c.add(tube(R2, rows, 20, lambda T, A: np.full(T.shape, 0.050 * k), lambda t_, a: weights(len(t_), {"farm" + s: smooth(-0.02, -0.06, t_ / k), "hand" + s: 1 - smooth(-0.02, -0.06, t_ / k) + 1e-6}), "strap", cuff, dense=1.3))
    return glove


def skirt(c, colour, trim):
    """A wrapped skirt: one sheet laid around the hips, its end over its beginning, in deep folds; it hangs on a ring of chains that the legs push."""
    b = c.body
    y0, y1 = c.y(3.80), c.y(1.62)
    R = c.trunk(y0)
    long = y0 - y1
    rows, cols = 13, 92
    start, over = -0.62, 0.62                            # the end lies on the front of the left thigh
    t = np.linspace(0, 1, rows) ** 0.9
    A = np.linspace(0, 1, cols)
    T, U = np.meshgrid(t, A, indexing="ij")
    ang = start + (2 * np.pi + over) * U - 0.30 * smooth(0.0, 1.0, T) * smooth(0.86, 1.0, U) + 0.22 * smooth(0, 1, T) * smooth(0.10, 0.0, U)
    a = ang
    waist = c._even(R, np.broadcast_to([[-0.02], [0.05]], (2, cols)), np.broadcast_to(a[:1], (2, cols)))[0]
    hip = R.radius(np.full(cols, 0.16), a[0], 0.05, 0.25)
    r0 = waist + 0.008
    ell = lambda x, z, q: 1 / np.sqrt((np.sin(q) / x) ** 2 + (np.cos(q) / z) ** 2)
    k = b.look["height"] / 1.78
    r1 = ell(0.315 * k, 0.285 * k, a)
    r = r0[None] + (np.maximum(hip + 0.022, 0)[None] - r0[None]) * smooth(0, 0.26, T) + (r1 - np.maximum(hip + 0.022, 0)[None]) * smooth(0.16, 1.0, T)
    phase = a * 10 + 1.1 * np.sin(a * 3 + 0.7) + 0.7 * np.sin(a * 5) + 0.35 * T * np.sin(a * 2)
    wave = np.sin(phase)
    fold = np.sign(wave) * np.abs(wave) ** 0.75
    deep = (0.007 + 0.030 * T ** 0.85) * k * (0.75 + 0.25 * np.sin(a * 2.0 + 1.0))
    under = smooth(0.125, 0.085, U)                       # the beginning lies flat under the end
    fold = fold * (1 - 0.75 * under)
    r = r + fold * deep + 0.012 * smooth(0.90, 0.93, U) - (0.004 + 0.022 * T) * under
    p = R.at(T * long, a, r)
    p[..., 1] += 0.030 * smooth(0.5, 1.0, T) * np.sin(a * 1.0 + 0.8) + 0.012 * T * np.sin(phase)
    p[..., 1] += 0.10 * k * smooth(0.55, 1.0, T) * smooth(0.90, 1.0, U)      # the corner of the end is drawn up
    x = np.concatenate([np.zeros((rows, 1)), np.cumsum(np.linalg.norm(np.diff(p, axis=1), axis=2), 1)], 1).mean(0)[None] * np.ones((rows, 1))
    uv = np.stack([x, T * long], -1).reshape(-1, 2)
    i = (np.arange(rows - 1)[:, None] * cols + np.arange(cols - 1)[None]).reshape(-1, 1)
    tris = np.concatenate([i, i + cols, i + cols + 1, i, i + cols + 1, i + 1], 1).reshape(-1, 3)
    q = p.reshape(-1, 3)
    n = welded(q, tris)
    out = q - [0, 0, 0]
    if (n * unit(q * [1, 0, 1])).sum() < 0:
        tris, n = tris[:, [0, 2, 1]], -n
    chains = 14
    names = []
    at = np.linspace(0, 2 * np.pi, chains, endpoint=False)
    parts = 3
    rc = lambda tt, aa: np.interp(aa % (2 * np.pi), np.sort(a[0] % (2 * np.pi)), r0[np.argsort(a[0] % (2 * np.pi))]) * (1 - tt) + ell(0.315 * k, 0.285 * k, aa) * tt
    places = []
    for j in range(chains):
        for s in range(parts + 1):
            tt = 0.06 + 0.94 * s / parts
            places.append(R.at(np.array([tt * long]), np.array([at[j]]), np.array([rc(tt, at[j])]))[0])
    places = np.array(places).reshape(chains, parts + 1, 3)
    extra = [("skirt_%d_%d" % (j, s), 0, places[j, s]) for j in range(chains) for s in range(parts)]
    W = np.zeros((len(q), 27 + len(extra)))
    f = (a.ravel() % (2 * np.pi)) / (2 * np.pi) * chains
    j0 = np.floor(f).astype(int) % chains
    g = smooth(0, 1, f - np.floor(f)) * 0.5 + (f - np.floor(f)) * 0.5
    s = np.clip((T.ravel() - 0.06) / 0.94 * parts - 0.5, 0, parts - 1 - 1e-6)
    s0 = np.floor(s).astype(int)
    h = s - s0
    hold = smooth(0.13, 0.02, T.ravel())
    for jj, gg in ((j0, 1 - g), ((j0 + 1) % chains, g)):
        for ss, hh in ((s0, 1 - h), (np.minimum(s0 + 1, parts - 1), h)):
            np.add.at(W, (np.arange(len(q)), 27 + jj * parts + ss), gg * hh * (1 - hold))
    W[:, BONE["hips"]] += hold
    # inside: the same sheet, a little within, and the edges closed
    m = len(q)
    thick = 0.006
    rim_i = np.concatenate([np.arange(cols - 1) + (rows - 1) * cols])
    P = np.concatenate([q, q - n * thick])
    inner = tris[:, [0, 2, 1]] + m
    grid = np.arange(m).reshape(rows, cols)
    loop = np.concatenate([grid[:, 0], grid[-1, 1:], grid[::-1, -1][1:]])
    e = np.stack([loop[:-1], loop[1:]], 1)
    strip = np.concatenate([[(x_, y_, y_ + m), (x_, y_ + m, x_ + m)] for x_, y_ in e])
    mid = P[strip].mean(1)
    fn = np.cross(P[strip[:, 1]] - P[strip[:, 0]], P[strip[:, 2]] - P[strip[:, 0]])
    away = mid - q.reshape(rows, cols, 3)[rows // 2, cols // 2] * [0, 1, 0]
    d_ = np.where(np.abs(mid[:, 1:2] - y1) < 0.10, [[0, -1.0, 0]], np.cross([0, 1.0, 0], unit(mid * [1, 0, 1])) * np.where(np.arange(len(mid)) < 2 * rows, 1, -1)[:, None])
    bad = (fn * d_).sum(1) < 0
    strip[bad] = strip[bad][:, [0, 2, 1]]
    long_e = np.linalg.norm(q[e[:, 0]] - q[e[:, 1]], axis=1)
    run = np.concatenate([[0], np.cumsum(long_e)])
    suv = np.zeros((len(strip), 3, 2))
    for z in range(len(e)):
        suv[2 * z] = [(run[z], 0), (run[z + 1], 0), (run[z + 1], thick)]
        suv[2 * z + 1] = [(run[z], 0), (run[z + 1], thick), (run[z], thick)]
    suv[bad] = suv[bad][:, [0, 2, 1]]
    all_t = np.concatenate([tris, inner, strip])
    UV = np.concatenate([uv[tris], uv[inner - m] * [1, 1], suv])
    chart = np.concatenate([np.zeros(len(tris), int), np.ones(len(inner), int), np.full(len(strip), 2)])
    edge = np.tile(np.minimum(long * (1 - T.ravel()), np.minimum(x.ravel(), x.max() - x.ravel()) + 0.0), 2)
    ways = np.gradient(p, axis=0).reshape(-1, 3)
    one = Piece(P, all_t, UV, np.concatenate([W, W]), "skirt", colour, unit(np.concatenate([ways, ways])), chart, want=None, flag=1.0, edge=edge, trim=trim, run=np.tile(x.ravel(), 2), low=np.tile((fold * deep).ravel() * 1000, 2), inside=np.repeat([0.0, 1.0], m), rowt=np.tile(T.ravel(), 2),
                **{"round": np.tile((a.ravel() / (2 * np.pi)) % 1.0, 2), "layer": np.tile(0.5 + 0.5 * smooth(0.87, 0.92, U).ravel() - 0.5 * under.ravel(), 2)})
    c.add(one)
    return extra, places, y0


def brace(c, under, sgn, y0, colour, wide=0.034, thick=0.006, off_=0.0045):
    """A strap that is pulled taut from the belt in front over the shoulder to the belt behind: the outline of the body in the plane of the strap, hollows bridged."""
    b = c.body
    sk = b.skin_points
    sk = sk[(b.weight[sk][:, 6:12].sum(1) + b.weight[sk][:, 13:19].sum(1) < 0.75) & (b.rest[sk][:, 1] < b.bones[BONE["neck"]][1] + 0.05)]
    pts = np.concatenate([b.rest[sk], under.p[:under.solid]])
    line = lambda z: np.interp(z, [-0.16, -0.06, 0.0, 0.06, 0.15], [0.084, 0.098, 0.106, 0.092, 0.040])
    some = pts[(np.abs(pts[:, 0] * sgn - line(pts[:, 2])) < 0.016) & (pts[:, 1] > y0 - 0.01)]
    q = some[:, [2, 1]]                                  # z ahead is less than 0, y up
    q = q[np.lexsort((q[:, 1], q[:, 0]))]
    up = []                                              # the taut line: only the outer turn of the hull, from the front over the top to the back
    left, right = q[q[:, 1] < y0 + 0.03], q[q[:, 1] < y0 + 0.03]
    first, last = left[left[:, 0].argmin()], right[right[:, 0].argmax()]
    mid = np.array([0.0, y0 + 0.15])
    a = np.arctan2(q[:, 0] - mid[0], q[:, 1] - mid[1])   # -: ahead, 0: above, +: behind
    order = np.argsort(a)
    q, a = q[order], a[order]
    at = lambda v: np.arctan2(v[0] - mid[0], v[1] - mid[1])
    q = np.concatenate([[first], q[(a > at(first) + 0.04) & (a < at(last) - 0.04)], [last]])
    for p in q:
        while len(up) > 1 and np.cross(np.append(up[-1] - up[-2], 0), np.append(p - up[-1], 0))[2] >= 0:
            up.pop()
        up.append(p)
    up = np.array([[first[0] + 0.004, y0 - 0.012]] + up + [[last[0] - 0.012, y0 - 0.012]])
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(up, axis=0), axis=1))])
    x = np.linspace(0, s[-1], 34)
    z, y = np.interp(x, s, up[:, 0]), np.interp(x, s, up[:, 1])
    for _ in range(3):
        z[1:-1], y[1:-1] = (z[:-2] + 2 * z[1:-1] + z[2:]) / 4, (y[:-2] + 2 * y[1:-1] + y[2:]) / 4
    P = np.stack([line(z) * sgn, y, z], 1)
    along = unit(np.gradient(P, axis=0))
    side = np.array([1.0, 0, 0]) - along * along[:, :1]
    side = unit(side)
    out = np.cross(side, along)
    out *= np.sign((out * (P - [0, mid[1], 0])).sum())
    P = P + out * (off_ + 0.002)
    sec = np.array([(-0.5, 0.0), (-0.5, 0.6), (-0.40, 1.0), (0.0, 1.05), (0.40, 1.0), (0.5, 0.6), (0.5, 0.0)]) * [wide, thick]
    lean = np.zeros(len(P))                              # the strap lies flat on what is under it from side to side
    for i in range(len(P)):
        d = pts - P[i]
        near = (np.abs(d @ along[i]) < 0.02) & (np.abs(d @ side[i]) < 0.024) & (d @ out[i] > -0.05)
        if near.sum() > 8:
            u, v = d[near] @ side[i], d[near] @ out[i]
            lean[i] = np.clip(np.polyfit(u, v, 1)[0], -0.7, 0.7)
    lean = np.convolve(np.pad(lean, 3, mode="edge"), np.ones(7) / 7, "valid")
    side2 = unit(side + out * lean[:, None])
    out2 = unit(out - side * lean[:, None])
    p = (P[:, None] + side2[:, None] * sec[None, :, :1] + out2[:, None] * sec[None, :, 1:])
    m = len(sec)
    p = p.reshape(-1, 3)
    girth = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(sec, axis=0), axis=1))])
    uv = np.stack([np.tile(girth, len(P)), np.repeat(x, m)], 1)
    i = (np.arange(len(P) - 1)[:, None] * m + np.arange(m - 1)[None]).reshape(-1, 1)
    tris = np.concatenate([i, i + 1, i + m + 1, i, i + m + 1, i + m], 1).reshape(-1, 3)
    f = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]])
    if (f * np.repeat(np.repeat(out2[:-1], m - 1, 0), 2, 0)).sum() < 0:
        tris = tris[:, [0, 2, 1]]
    d = ((p[:, None] - b.rest[sk][None]) ** 2).sum(-1)
    j = np.argpartition(d, 12, axis=1)[:, :12]
    w = b.weight[sk][j].mean(1)
    for up_, body_ in ((6, "chest"), (13, "chest")):     # an arm that is lifted does not take the strap with it
        w[:, BONE[body_]] += w[:, up_] * 0.6
        w[:, up_] *= 0.4
    return Piece(p, tris, uv, w / w.sum(1, keepdims=True), "strap", colour, np.repeat(along, m, 0), dense=1.3)


def legs(body):
    """How thick the legs are and how far their middle lies off the bone: what pushes a skirt. [bone, along it, places to the right and ahead, thickness]"""
    sk = np.unique(body.base.faces["body"])
    p, w = body.rest[sk], body.weight[sk]
    out = []
    for side, s in ((-1, "_l"), (1, "_r")):
        for name, places in (("thigh", (0.02, 0.5, 1.0)), ("shin", (0.0, 0.33, 0.92))):
            i = BONE[name + s]
            a, d = body.bones[i], body.bones[i + 1] - body.bones[i]
            q = p - a
            t = q @ d / (d @ d)
            for t0 in places:
                m = (np.abs(t - t0) < 0.06) & (p[:, 0] * side > 0) & (w[:, i - 1:i + 2].sum(1) > 0.4)
                x, z = q[m][:, 0] - d[0] * t[m], q[m][:, 2] - d[2] * t[m]
                r = max(np.ptp(x), np.ptp(z)) / 2 * 1.02
                knee = (name == "thigh") == (t0 == 1.0) and t0 in (0.0, 1.0)      # a bent knee stands out in front
                if knee:
                    r, z = r * 1.13, z - (z.max() + z.min()) * 0.45
                out.append([i, t0, round(float((x.max() + x.min()) / 2), 4), round(float((z.max() + z.min()) / 2), 4), round(float(r), 4)])
    return out


# ---- what can be worn. Every maker gets the closet and its own line of data from the folk; it adds pieces and says which skin they cover.
#      cover(p, w) > 0: this skin is under cloth and is left out. Heights are those of Places: 1 ankle, 2 knee, 4 waist, 7 neck, as in ppl_wear.
ARM = lambda w: w[:, 6:12].sum(1) + w[:, 13:19].sum(1)
SIDES = (("_l", -1.0), ("_r", 1.0))


def slack(start, steps):
    """How loose cloth hangs: metres off the skin, more between two heights. steps: [[from, to, metres], ...]"""
    return lambda p, h: start + sum((m * smooth(a, b, h) for a, b, m in steps), np.zeros(len(h)))


def pants(c, d):
    """Shorts or trousers: from the waist down to `to`."""
    lo, hi, rise = c.y(d["to"]), c.y(d["top"]), d.get("rise", 0.0)      # rise: the hem is higher on the outside
    keep = lambda p, w: np.where(ARM(w) > 0.3, -1, np.minimum(p[:, 1] - lo + rise * np.maximum(np.abs(p[:, 0]) - 0.10, -0.1), hi - p[:, 1]))
    c.pants = c.cloth(keep, slack(*d["loose"]), FOLDS[d["folds"]], "cloth", d["colour"], d.get("want", 3600), trim=d.get("trim"), least=d.get("least", 0.008), gather=d.get("gather", 1.5))
    c.tuck.append(c.pants.p[c.pants.height > d["top"] - 0.42])
    c.cover.append(lambda p, w: np.where(ARM(w) > 0.3, -1, np.minimum(p[:, 1] - lo - 0.015, hi - 0.02 - p[:, 1])))


def boots(c, d):
    """Boots or shoes with a sole; `cuff`: a roll at the top, `straps`: how far below the top bands go around."""
    top = c.y(d["top"])
    keep = lambda p, w: np.where(ARM(w) > 0.3, -1, top - p[:, 1])
    one = c.cloth(keep, slack(d["loose"][0], d["loose"][1]), FOLDS[d["folds"]] if d.get("folds") else [], "leather", d["colour"], d.get("want", 2200), least=d.get("least", 0.007), sole=sole(d.get("sole", 0.020)), dense=1.05)
    c.cover.append(lambda p, w: top - d.get("under", 0.05) - p[:, 1])
    for s, side in SIDES:
        R = c.over("shin" + s, one, side)
        hold = lambda t, a, s=s: weights(len(t), {"shin" + s: 1.0})
        t0 = c.body.bones[BONE["shin" + s]][1] - top
        if d.get("cuff"):
            c.add(tube(R, rim(t0 - 0.014, t0 + 0.046, 0.009, 0.013, 4, 0.004, 0.003), 22, lambda T, A, R=R, t0=t0: R.radius(np.full_like(T, t0 + 0.02), A, 0.03, 0.3), hold, "fur", d["cuff"], dense=1.2))
        for x in d.get("straps", ()):
            t = t0 + x
            c.add(tube(R, rim(t - 0.013, t + 0.013, 0.0055, 0.009, 2), 22, lambda T, A, R=R, t=t: R.radius(np.full_like(T, t), A, 0.018, 0.3), hold, "strap", d["strap"], dense=1.2))


def bracers(c, d):
    t0, t1 = d.get("at", (0.40, 0.93))
    for s, _ in SIDES:
        c.bracer(s, t0, t1, d["colour"], d["strap"], d["metal"])
        R, long = c.arm(s)
        c.cover.append(lambda p, w, R=R, long=long, s=s: np.where(w[:, BONE["farm" + s]] > 0.55, np.minimum((p - R.o) @ R.d - (t0 + 0.04) * long, (t1 - 0.05) * long - (p - R.o) @ R.d), -1))


def belt(c, d):
    """A belt or a wound sash over what was put on before it; `buckle`: a round shield in front, `studs`: small buttons at these places."""
    more = np.concatenate(c.tuck) if c.tuck else None
    k = {n: d[n] for n in ("thick", "out", "dip", "dense") if n in d}
    if "hold" in d:
        k["bones"] = tuple(d["hold"].items())
    one, R, y = c.belt(d["at"], d["high"], d["colour"], d.get("style", "leather"), more=more, **k)
    c.belted = one, R
    hold = d.get("hold", {"hips": 0.75, "spine": 0.25})
    if d.get("buckle"):
        front = one.p[np.abs(one.p[:, 0]) < 0.02]
        z = front[:, 2].min()
        c.add(plate(c, np.array([0, float(front[front[:, 2] < z + 0.02][:, 1].mean()), z - 0.004]), d.get("round", 0.062), d["buckle"]))
    for x in d.get("studs", ()):
        f = one.p[(np.abs(one.p[:, 0] - x) < 0.02) & (one.p[:, 2] < 0)]
        c.add(lump(c, np.array([x, y + 0.002, f[:, 2].min() - 0.002]), unit(np.array([np.sign(x) * 0.3, 0, -1.0])), (0.011, 0.011, 0.006), "metal", d["stud"], hold, 0.005, 60))


def knot(c, d):
    """The knot of a sash and its two ends, that hang and swing."""
    one, R = c.belted
    a = d.get("at", 1.05)
    knot_ = R.at(np.array([0.0]), np.array([a]), np.array([np.linalg.norm((one.p[np.abs(np.arctan2(one.p[:, 0], -one.p[:, 2]) - a) < 0.2] * [1, 0, 1]), axis=1).max()]))[0]
    out = unit((knot_ - R.o) * [1, 0, 1])
    c.add(tied(c, knot_ + out * 0.010, out, d["colour"], {"hips": 0.75, "spine": 0.25}))
    for j, (lean, long) in enumerate(d.get("ends", ((-0.10, 0.36), (0.13, 0.30)))):
        side = np.cross([0, 1.0, 0], out)
        a0 = knot_ + out * 0.018 + [0, -0.02, 0]
        line = np.array([a0, a0 + out * 0.030 + side * lean * 0.3 + [0, -0.09, 0], a0 + out * 0.035 + side * lean * 0.7 + [0, -long * 0.6, 0], a0 + out * 0.040 + side * lean + [0, -long, 0]])
        name = "hang_%d" % len(c.sway)
        c.extra.append((name, 0, a0))
        c.sway.append({"name": name, "parent": "hips", "place": a0.tolist(), "tip": line[-1].tolist(), "stiff": 0.05})
        col = 27 + len(c.extra) - 1

        def W(tt, col=col):
            w = np.zeros((len(tt), col + 1))
            w[:, col] = smooth(0.0, 0.12, tt)
            w[:, 0] = 1 - w[:, col]
            return w
        c.add(lock(line, unit(out + side * lean * 1.5), 0.074, 0.011, W, "sash", d["colour"], steps=10, taper=0.02, root=0.50, blunt=True, dense=1.0, trim=d.get("trim")))


def wraps(c, d):
    """Cord wound around both arms or both legs, between two places along the limb."""
    bone = {"arm": "farm", "leg": "shin"}[d["on"]]
    for s, _ in SIDES:
        R, long = (c.arm if d["on"] == "arm" else c.leg)(s)
        hold = lambda t, a, s=s: weights(len(t), {bone + s: 1.0})
        c.add(tube(R, rim(d["at"][0] * long, d["at"][1] * long, 0.009, 0.0085, 5, 0.003, 0.002), 20, lambda T, A, R=R: R.radius(T, A), hold, "wrap", d["colour"], dense=1.25))


def wrapskirt(c, d):
    ex, places, y0 = skirt(c, d["colour"], d["trim"])
    c.extra += ex
    c.info["legs"] = legs(c.body)
    c.info["skirt"] = {"chains": int(places.shape[0]), "parts": int(places.shape[1] - 1), "places": np.round(places, 4).tolist()}
    p = c.pieces[-1].p
    c.tuck.append(p[p[:, 1] > y0 - 0.07])
    hip = c.body.bones[BONE["thigh_l"]][1]
    c.cover.append(lambda p, w: np.where(ARM(w) > 0.3, -1, np.minimum(p[:, 1] - hip + 0.02 + 0.12 * smooth(-0.02, 0.05, p[:, 2]), c.y(3.80) - p[:, 1])))


def vest(c, d):
    """An undershirt: a line for the arm, a line for the neck, nothing that asks the weights. `braces`: two straps over the shoulders."""
    b = c.body
    sh = b.bones[BONE["uarm_r"]]
    top, pit, neck_y, low = sh[1] + 0.05, sh[1] - 0.120, c.at.y[7], c.y(d.get("to", 3.95))
    nz = b.bones[BONE["neck"], 2]

    def inside(p, w):
        x, y = np.abs(p[:, 0]), p[:, 1]
        k = np.clip((top - y) / (top - pit), 0, 1.6)
        hole = (0.116 + 0.17 * k ** 3.2 - x) * 0.85
        hole = np.where(y < pit - 0.05, 9.0, hole)
        hole = np.where((x > 0.24) | ((ARM(w) > 0.5) & (y < pit - 0.02)), -1.0, hole)
        dip = np.where(p[:, 2] < 0, d.get("dip", 0.105), 0.045)
        v = np.minimum(y - neck_y - 0.01, -1e-4)
        neck = np.where(y > neck_y + 0.01, x - 0.074, (np.hypot(x / 0.074, v / dip) - 1) * 0.074)
        round_ = (np.hypot(x, p[:, 2] - nz) - 0.074 + (neck_y - y) * 1.1) / 1.5
        return np.minimum(np.minimum(hole, y - low), np.minimum(neck, round_))
    one = c.cloth(inside, slack(0.0, [[5.6, 4.6, 0.006], [3.9, 4.3, 0.006]]), VEST, "linen", d["colour"], 2600, least=0.0055, thick=0.005, crisp=0.8, gather=1.4)
    for up in ("uarm_l", "uarm_r"):                      # an arm that is lifted does not take the whole armhole with it
        one.w[:, BONE["chest"]] += one.w[:, BONE[up]] * 0.25
        one.w[:, BONE[up]] *= 0.75
    c.tuck.append(one.p[one.height < 4.3])
    # a lifted arm opens the armhole: skin stays for a hand's breadth under it
    c.cover.append(lambda p, w: np.minimum(inside(p, w) - 0.009, np.where(np.abs(p[:, 0]) > 0.085, pit - 0.115 - p[:, 1], 1.0)))
    if d.get("braces"):
        for sgn in (-1, 1):
            c.add(brace(c, one, sgn, c.y(d.get("brace_to", 3.97)), d["braces"]))


def gloves(c, d):
    for s, g in SIDES:
        boxing_glove(c, s, d["colour"], d["cuff"])
        c.cover.append(lambda p, w, s=s, g=g: np.where(w[:, BONE["hand" + s]] + w[:, BONE["farm" + s]] > 0.5, (p - c.body.bones[BONE["hand" + s]]) @ arm_dir(g) + 0.045, -1))


FOLDS = {"trousers": TROUSERS, "shorts": SHORTS, "boots": BOOTS, "vest": VEST}
MAKERS = {"pants": pants, "boots": boots, "bracers": bracers, "belt": belt, "knot": knot, "wraps": wraps, "skirt": wrapskirt, "vest": vest, "gloves": gloves}


def dress(body, folk):
    """folk["wear"] is a list of {"make": one of MAKERS, ...}, put on in this order. -> Closet with all pieces, extra bones [(name, parent, place)], what the kit needs to know of them, and a test for skin that is covered."""
    c = Closet(body, folk)
    c.extra, c.info, c.cover, c.tuck, c.sway = [], {}, [], [], []
    for d in folk.get("wear", []):
        MAKERS[d["make"]](c, d)
    if c.sway:
        c.info["sway"] = c.sway
    return c, c.extra, c.info, lambda p, w: np.max([np.full(len(p), -1.0)] + [f(p, w) for f in c.cover], 0)


def sole(high):
    def f(p, n):
        low = smooth(high * 2.2, high, p[:, 1])
        p = p.copy()
        p[:, 1] = np.where(p[:, 1] < high * 1.5, np.where(n[:, 1] < -0.35, -0.004, np.maximum(p[:, 1], 0.002)), p[:, 1])
        return p + unit(n * [1, 0, 1]) * (low * 0.007)[:, None]
    return f


def lump(c, at, out, size, style, colour, w, cell=0.0075, want=220):
    up = unit(np.array([0, 1.0, 0]) - out * out[1])
    T = np.stack([np.cross(up, out), up, out])
    s = np.array(size)

    def field(p):
        q = (p - at) @ T.T / s
        return (np.linalg.norm(np.abs(q) ** 1.0, axis=1) - 1) * s.min()
    m = s.max() * 1.35
    p, tris = clay(field, at - m, at + m, cell)
    return Piece(p, tris, c.around_uv(p, tris, at, T), weights(len(p), w), style, colour, dense=1.4, want=want)


def tied(c, at, out, colour, w, k=1.0):
    """A knot in a sash: cloth gathered from both sides in pleats, one turn laid over it."""
    up = unit(np.array([0, 1.0, 0]) - out * out[1])
    T = np.stack([np.cross(up, out), up, out])

    def egg(q, m, r):
        r = np.array(r)
        return (np.linalg.norm((q - m) / r, axis=1) - 1) * r.min()

    def field(p):
        q = (p - at) @ T.T / k
        u, v = q[:, 0], q[:, 1] + 0.22 * q[:, 0]
        f = 1e9
        for s in (-1, 1):                                # gathered cloth: pleats that run into the knot
            fan = np.arctan2(v, np.abs(u - s * 0.004) + 0.012)
            lobe = egg(q, np.array([s * 0.034, s * -0.006, -0.004]), (0.034, 0.030, 0.017)) + 0.0022 * np.cos(fan * 15)
            f = np.minimum(f, lobe) if np.ndim(f) else lobe
        core = egg(q, np.zeros(3), (0.024, 0.031, 0.025))
        turn = np.maximum(egg(q, np.zeros(3), (0.034, 0.038, 0.032)), np.abs(u + 0.30 * v) - 0.0145) + 0.0014 * np.cos((u + 0.30 * v) * 2 * np.pi / 0.0098)
        return soft_min(np.minimum(f, core), turn, 0.0015)
    m = 0.085 * k
    p, tris = clay(field, at - m, at + m, 0.0048 * k)
    return Piece(p, tris, c.around_uv(p, tris, at, T), weights(len(p), w), "sash", colour, dense=1.6, want=760)


def plate(c, at, r, colour):
    """A round buckle: a shield with a raised rim and a boss."""
    def field(p):
        q = p - at
        a = np.arctan2(q[:, 1], q[:, 0])
        d = np.hypot(q[:, 0], q[:, 1])
        face = 0.004 + 0.006 * np.exp(-((d - r * 0.90) / 0.007) ** 2) + 0.012 * np.clip(1 - (d / (r * 0.36)) ** 2, 0, 1) ** 0.6 + 0.004 * np.exp(-((d - r * 0.55) / 0.012) ** 2) * (np.cos(a * 8) > 0.0)
        z = -(q[:, 2]) - face + 0.020 * (d / r) ** 2 * 0.35
        return np.maximum(np.maximum(z, q[:, 2] - 0.012), d - r)
    p, tris = clay(field, at - [r * 1.15, r * 1.15, 0.035], at + [r * 1.15, r * 1.15, 0.03], 0.0052)
    T = np.eye(3)
    return Piece(p, tris, c.around_uv(p, tris, at, T), weights(len(p), {"hips": 0.75, "spine": 0.25}), "metal", colour, dense=1.6, want=520)
