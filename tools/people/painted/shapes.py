"""Closed sculpted shapes: tubes laid around a body, locks of hair, lumps of clay. Every one is a Piece with its own places on the picture.

Piece: p [n, 3] metres in the rest pose, tris [m, 3], uv [m, 3, 2] metres on the picture, chart [m], w [n, bones], way [n, 3] the way of the brush, moves {shape: [n, 3]}
"""
import numpy as np

import ppl_body
from ppl_body import BONE, normals

smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


class Piece:
    def __init__(self, p, tris, uv, w, style, colour, way=None, chart=None, moves=None, want=None, dense=1.0, flag=0.0, n=None, **more):
        self.p, self.tris = np.asarray(p, float), np.asarray(tris, int)
        uv = np.asarray(uv, float)
        self.uv = uv[self.tris] if uv.ndim == 2 else uv
        self.w = np.asarray(w, float)
        self.style, self.colour = style, colour
        self.way = np.tile([0, -1.0, 0], (len(self.p), 1)) if way is None else np.broadcast_to(np.asarray(way, float), self.p.shape).copy()
        self.chart = np.zeros(len(self.tris), int) if chart is None else chart
        self.moves = moves or {}
        self.want, self.dense, self.flag, self.more = want, dense, flag, more
        self.n = n

    def __getattr__(self, key):
        if key != "more" and key in self.__dict__.get("more", {}):
            return self.more[key]
        raise AttributeError(key)

    def normals(self):
        if self.n is not None:
            return self.n
        return welded(self.p, self.tris)


def welded(p, tris, far=2e-5):
    _, back = np.unique(np.round(p / far).astype(np.int64), axis=0, return_inverse=True)
    back = back.reshape(-1)
    n = np.zeros((back.max() + 1, 3))
    q = p[tris]
    f = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
    a = [unit(q[:, (k + 1) % 3] - q[:, k]) for k in range(3)]
    for k in range(3):                                   # weighed by the angle, so that long thin triangles do not pull
        ang = np.arccos(np.clip((a[k] * -a[(k + 2) % 3]).sum(1), -1, 1))
        np.add.at(n, back[tris[:, k]], unit(f) * ang[:, None])
    return unit(n)[back]


def weights(count, much):
    """{"bone": value or [n]} -> [n, 27]"""
    w = np.zeros((count, 27))
    for k, v in much.items():
        w[:, BONE[k]] = v
    return w / np.maximum(w.sum(1, keepdims=True), 1e-9)


class Round:
    """How thick the body is around an axis: radius(t, a) from the skin; t in metres from the start of the axis, a = 0 in front, 90 degrees to `out`."""

    def __init__(self, body, start, way, some, front=(0, 0, -1.0), more=None):
        self.o, self.d = np.asarray(start, float), unit(np.asarray(way, float))
        f = np.asarray(front, float)
        self.f = unit(f - self.d * (f @ self.d))
        self.s = np.cross(self.d, self.f)
        v = body.rest[some] - self.o
        if more is not None:
            v = np.concatenate([v, more - self.o])
        self.t = v @ self.d
        self.a = np.arctan2(v @ self.s, v @ self.f)
        self.r = np.hypot(v @ self.s, v @ self.f)

    def radius(self, t, a, reach=0.018, wide=0.22, top=True):
        t, a = np.broadcast_arrays(np.asarray(t, float), np.asarray(a, float))
        out = np.empty(t.shape)
        flat = out.reshape(-1)
        for i, (x, y) in enumerate(zip(t.ravel(), a.ravel())):
            da = (self.a - y + np.pi) % (2 * np.pi) - np.pi
            w = np.exp(-((self.t - x) / reach) ** 2 - (da / wide) ** 2)
            if w.max() < 0.05:
                w = np.exp(-((self.t - x) / (reach * 3)) ** 2 - (da / (wide * 3)) ** 2)
            flat[i] = (w * self.r ** (9 if top else 1)).sum() / max(w.sum(), 1e-12)
            if top:                                      # nearer to the largest than to the mean
                flat[i] = flat[i] ** (1 / 9)
        return out

    def at(self, t, a, r):
        return self.o + self.d * np.asarray(t)[..., None] + (self.f * np.cos(a)[..., None] + self.s * np.sin(a)[..., None]) * np.asarray(r)[..., None]


def tube(R, rows, sides, radius, w, style, colour, close=True, **more):
    """A shape around an axis. rows: list of (t, out in metres) from one rim over the outside to the other; radius(t, a) -> the skin below. w(t, a) -> weights."""
    a = np.linspace(-np.pi, np.pi, sides + 1)            # the seam lies behind
    t = np.array([r[0] for r in rows])[:, None] + (rows[0][2] if len(rows[0]) > 2 else 0) * 0
    T, A = np.broadcast_arrays(t, a[None])
    base = radius(T, A)
    r = base + np.array([x[1] for x in rows])[:, None]
    p = R.at(T, A, r)
    k = sides + 1
    q = p.reshape(-1, 3)
    i = (np.arange(len(rows) - 1)[:, None] * k + np.arange(sides)[None]).reshape(-1, 1)
    tris = np.concatenate([i, i + k, i + k + 1, i, i + k + 1, i + 1], 1).reshape(-1, 3)
    far = np.concatenate([[0], np.cumsum(np.hypot(np.diff(t[:, 0]), np.diff([x[1] for x in rows])))])
    size = float(r.mean())
    uv = np.stack(np.broadcast_arrays(A * size, far[:, None]), -1).reshape(-1, 2)
    f = np.cross(q[tris[:, 1]] - q[tris[:, 0]], q[tris[:, 2]] - q[tris[:, 0]])
    out = q[tris].mean(1) - (R.o + R.d * ((q[tris].mean(1) - R.o) @ R.d)[:, None])
    mid = len(rows) // 2
    band = slice((mid - 1) * sides * 2, mid * sides * 2)
    if (f[band] * out[band]).sum() < 0:
        tris = tris[:, [0, 2, 1]]
    ring = np.gradient(p, axis=1).reshape(-1, 3)
    return Piece(q, tris, uv, w(T.ravel(), A.ravel()), style, colour, unit(ring), **more)


def rim(t0, t1, high, thick=0.006, n=3, bulge=0.0, lip=0.0, inner=0.0):
    """The rows of a band from t0 to t1 with a rounded edge on both sides; lip: edges stand out a little more."""
    s = 1 if t1 > t0 else -1
    e = thick * 0.45 * s
    rows = [(t0 + e, high - thick + inner), (t0, high - thick * 0.35 + lip), (t0 + e, high + lip)]
    for i in range(1, n):
        x = i / n
        rows.append((t0 + (t1 - t0) * x, high + bulge * np.sin(np.pi * x)))
    return rows + [(t1 - e, high + lip), (t1, high - thick * 0.35 + lip), (t1 - e, high - thick + inner)]


SECTION = np.array([(-1.0, 0.0), (-0.72, 0.52), (-0.18, 0.96), (0.22, 1.0), (0.70, 0.50), (1.0, 0.0), (0.45, -0.42), (-0.45, -0.42)])      # a leaf with a crest beside the middle


SIMPLE = np.array([(-1.0, 0.0), (-0.45, 0.80), (0.25, 0.95), (1.0, 0.0), (0.35, -0.42), (-0.40, -0.42)])


def lock(line, out, wide, thick, w, style, colour, steps=9, taper=0.75, root=0.35, twist=0.0, flip=False, moves=None, dense=1.5, simple=False, blunt=False, **more):
    """One lock of hair as a closed leaf along a line [k, 3]. out [3] or [k, 3]: which side is the crest. wide, thick in metres at the widest place."""
    line = np.asarray(line, float)
    k0 = len(line)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    x = (np.append(np.linspace(0, 0.992, steps - 1), 1.0) if blunt else np.linspace(0, 1, steps) ** 0.92) * s[-1]
    out = np.broadcast_to(np.asarray(out, float), (k0, 3))
    P = np.stack([_curve(x, s, line[:, i]) for i in range(3)], 1)
    O = np.stack([np.interp(x, s, out[:, i]) for i in range(3)], 1)
    along = unit(np.gradient(P, axis=0))
    O = unit(O - along * (O * along).sum(1, keepdims=True))
    t = x / s[-1]
    if twist:
        S = np.cross(along, O)
        c, d = np.cos(twist * t)[:, None], np.sin(twist * t)[:, None]
        O = O * c + S * d
    side = np.cross(along, O)
    much = (root + (1 - root) * smooth(0, 0.28, t)) * (1 - smooth(1 - taper, 1.0, t) ** 1.5)
    much[-1] = 0.0
    sec = (SIMPLE if simple else SECTION) * [-1 if flip else 1, 1]
    if flip:
        sec = sec[::-1]
    m = len(sec)
    p = P[:, None] + side[:, None] * (sec[None, :, :1] * (wide / 2 * much)[:, None, None]) + O[:, None] * (sec[None, :, 1:] * (thick * much ** 0.8)[:, None, None])
    p = p[:-1].reshape(-1, 3)
    p = np.concatenate([p, P[-1:], P[:1] - along[:1] * 0.002])
    tip, end = len(p) - 2, len(p) - 1
    rows = steps - 1
    tris, uv = [], []
    girth = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(np.concatenate([sec, sec[:1]]) * [wide / 2, thick], axis=0), axis=1))])
    for i in range(rows - 1):
        for j in range(m):
            q = (j + 1) % m
            a, b, c, d = i * m + j, i * m + q, (i + 1) * m + q, (i + 1) * m + j
            tris += [(a, b, c), (a, c, d)]
            uv += [((girth[j], x[i]), (girth[j + 1], x[i]), (girth[j + 1], x[i + 1])), ((girth[j], x[i]), (girth[j + 1], x[i + 1]), (girth[j], x[i + 1]))]
    i = rows - 1
    for j in range(m):
        q = (j + 1) % m
        mid = (girth[j] + girth[j + 1]) / 2
        tris += [(i * m + j, i * m + q, tip), (q, j, end)]
        uv += [((girth[j], x[i]), (girth[j + 1], x[i]), (mid, x[-1])), ((girth[j + 1], 0.0), (girth[j], 0.0), (mid, -0.003))]
    tris = np.array(tris)
    f = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]])
    mid_ = p[tris].mean(1)
    near = np.abs(((mid_[:, None] - P[None]) ** 2).sum(-1)).argmin(1)
    if (f * (mid_ - P[near])).sum() < 0:
        tris = tris[:, [0, 2, 1]]
        uv = [(a, c, b) for a, b, c in uv]
    T = np.concatenate([np.repeat(t[:-1], m), [1.0, 0.0]])
    if callable(w):
        W = w(T)
    else:
        W = np.tile(np.asarray(w, float), (len(p), 1))
    way = np.concatenate([np.repeat(along[:-1], m, 0), along[-1:], along[:1]])
    mv = {n: np.broadcast_to(d, (len(p), 3)) * 1.0 if np.ndim(d) == 1 else np.stack([np.interp(T, [0, 1], [d[0][i], d[1][i]]) for i in range(3)], 1) for n, d in (moves or {}).items()}
    crest = np.concatenate([np.tile(np.clip(sec[:, 1], 0, 1), len(t) - 1), [0.6, 0.0]])
    return Piece(p, tris, np.array(uv), W, style, colour, way, moves=mv, dense=dense, tip=T, crest=crest, **more)


def _curve(x, s, v):
    """A soft line through few points (Catmull-Rom)."""
    if len(s) < 3:
        return np.interp(x, s, v)
    m = np.gradient(v, s)
    i = np.clip(np.searchsorted(s, x, "right") - 1, 0, len(s) - 2)
    h = s[i + 1] - s[i]
    t = np.clip((x - s[i]) / h, 0, 1)
    return (2 * t ** 3 - 3 * t ** 2 + 1) * v[i] + (t ** 3 - 2 * t ** 2 + t) * h * m[i] + (3 * t ** 2 - 2 * t ** 3) * v[i + 1] + (t ** 3 - t ** 2) * h * m[i + 1]


def clay(field, lo, hi, cell):
    """The surface where field(points) = 0 (< 0 inside), as a net: surface nets. -> p, tris"""
    lo, hi = np.asarray(lo, float), np.asarray(hi, float)
    n = np.ceil((hi - lo) / cell).astype(int) + 1
    g = np.stack(np.meshgrid(*[lo[i] + np.arange(n[i]) * cell for i in range(3)], indexing="ij"), -1)
    f = field(g.reshape(-1, 3)).reshape(n)
    s = f < 0
    corners = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    cut = lambda a, o: a[o[0]:n[0] - 1 + o[0], o[1]:n[1] - 1 + o[1], o[2]:n[2] - 1 + o[2]]
    many = sum(cut(s, o).astype(int) for o in corners)
    mixed = (many > 0) & (many < 8)
    total, count = np.zeros(mixed.shape + (3,)), np.zeros(mixed.shape)
    for a in corners:
        for ax in range(3):
            if a[ax] == 0:
                b = tuple(1 if i == ax else a[i] for i in range(3))
                fa, fb = cut(f, a), cut(f, b)
                x = (fa < 0) != (fb < 0)
                t = np.where(x, fa / np.where(x, fa - fb, 1), 0)
                place = np.array(a, float)[None, None, None] + t[..., None] * np.eye(3)[ax]
                total += place * x[..., None]
                count += x
    index = np.full(mixed.shape, -1)
    index[mixed] = np.arange(mixed.sum())
    base = np.stack(np.meshgrid(*[np.arange(k - 1) for k in n], indexing="ij"), -1)
    p = lo + (base[mixed] + total[mixed] / count[mixed][:, None]) * cell
    quads = []
    for ax in range(3):
        u, v = (ax + 1) % 3, (ax + 2) % 3
        sl = [slice(1, n[i] - 1) for i in range(3)]
        sl[ax] = slice(0, n[ax] - 1)
        a = s[tuple(sl)]
        up = list(sl)
        up[ax] = slice(1, n[ax])
        b = s[tuple(up)]
        for flip, x in ((False, a & ~b), (True, ~a & b)):
            at = np.argwhere(x) + [1 if i != ax else 0 for i in range(3)]
            if len(at) == 0:
                continue
            e = np.eye(3, dtype=int)
            c = [at - e[u] - e[v], at - e[v], at, at - e[u]]
            q = np.stack([index[tuple(k.T)] for k in c], 1)
            quads.append(q[:, ::-1] if flip else q)
    q = np.concatenate(quads)
    q = q[(q >= 0).all(1)]
    tris = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
    c = p[tris]
    f_ = np.cross(c[:, 1] - c[:, 0], c[:, 2] - c[:, 0])
    g0 = field(c.mean(1) + unit(f_) * cell * 0.5) - field(c.mean(1) - unit(f_) * cell * 0.5)
    if g0.sum() < 0:
        tris = tris[:, [0, 2, 1]]
    return p, tris


def soft_min(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def ball(p, c, r):
    """About the distance to an egg with the half axes r."""
    q = (p - c) / r
    k = np.linalg.norm(q, axis=1)
    return (k - 1) * np.min(r) * np.clip(k, 0.6, 1.4) ** 0


def rod(p, a, b, r0, r1):
    ab = b - a
    t = np.clip((p - a) @ ab / (ab @ ab), 0, 1)
    return np.linalg.norm(p - a - ab * t[:, None], axis=1) - (r0 + (r1 - r0) * t)


def split(tris):
    """Every triangle in four: -> new points as pairs of old ones, new triangles, for each new triangle its old one and its corners there."""
    e = np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]])
    k = np.sort(e, 1)
    pairs, back = np.unique(k, axis=0, return_inverse=True)
    back = back.reshape(3, -1)
    m = tris.max() + 1
    a, b, c = tris.T
    ab, bc, ca = back + m
    return pairs, np.concatenate([np.stack(x, 1) for x in ((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca))])
