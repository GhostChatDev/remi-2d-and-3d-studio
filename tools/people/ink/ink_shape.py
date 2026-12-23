"""Closed soft shapes: hair, beard and gloves as big forms instead of cards. Each lock is a stroke with a width and a thickness; where two meet runs an ink line.

    s = Shape(cell=0.006); s.lock(points [k,3], wide [k], thick [k], out=normals [k,3]); net = s.net()     metres
    net.color: green = width of the line around it, blue = 0..1 number of its lock; net.uv2 = (way along the lock 0..1, metres to the next lock)
"""
import numpy as np

from ink_base import unit
from ppl_net import Net


class Shape:
    def __init__(self, cell=0.006, melt=0.004):
        self.cell, self.melt, self.locks = cell, melt, []

    def lock(self, points, wide, thick=None, out=None, own=None, first=0.0, last=1.0):
        p = np.asarray(points, float)
        k = len(p)
        w = np.broadcast_to(np.asarray(wide, float), k).copy()
        h = w if thick is None else np.broadcast_to(np.asarray(thick, float), k).copy()
        n = np.tile([0, 0, -1.0], (k, 1)) if out is None else unit(np.broadcast_to(np.asarray(out, float), (k, 3)))
        far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
        self.locks.append((p, w, h, n, first + (last - first) * far / max(far[-1], 1e-9), len(self.locks) if own is None else own))

    def _one(self, lock, q):
        """Distance of places to one lock, and where along it."""
        p, w, h, n, along, _ = lock
        best, at = np.full(len(q), 9.0), np.zeros(len(q))
        for i in range(len(p) - 1):
            a, d = p[i], p[i + 1] - p[i]
            t = np.clip(((q - a) @ d) / (d @ d + 1e-12), 0, 1)
            v = q - a - t[:, None] * d
            nn = unit(n[i] + (n[i + 1] - n[i]) * t[:, None])
            r_w, r_h = w[i] + (w[i + 1] - w[i]) * t, h[i] + (h[i + 1] - h[i]) * t
            up = (v * nn).sum(1)
            side2 = np.maximum((v * v).sum(1) - up * up, 0)
            e = np.sqrt(side2 / (r_w * r_w + 1e-12) + up * up / (r_h * r_h + 1e-12))
            dist = np.where(e > 1e-6, np.sqrt(side2 + up * up) * (1 - 1 / np.maximum(e, 1e-6)), -np.minimum(r_w, r_h))
            less = dist < best
            best, at = np.where(less, dist, best), np.where(less, along[i] + (along[i + 1] - along[i]) * t, at)
        return best, at

    def field(self, q, more=False):
        n = len(q)
        d1, d2 = np.full(n, 1.0), np.full(n, 1.0)
        own, at = np.full(n, -1), np.zeros(n)
        for lock in self.locks:
            p, w = lock[0], lock[1]
            m = max(w.max(), lock[2].max()) + 0.03
            some = np.flatnonzero(((q > p.min(0) - m) & (q < p.max(0) + m)).all(1))
            if len(some) == 0:
                continue
            d, t = self._one(lock, q[some])
            same = own[some] == lock[5]
            less = d < d1[some]
            i = some[less]
            d2[i] = np.where(own[i] == lock[5], d2[i], d1[i])
            d1[i], own[i], at[i] = d[less], lock[5], t[less]
            j = some[~less & ~same]
            d2[j] = np.minimum(d2[j], d[~less & ~same])
        k = self.melt
        h = np.clip(0.5 + 0.5 * (d2 - d1) / k, 0, 1)
        out = d1 - k * h * (1 - h) * 0 - np.where(d2 - d1 < k, (k - (d2 - d1)) ** 2 / (4 * k), 0)
        return (out, d2 - d1, own, at) if more else out

    def net(self, trim=None, polish=1):
        """trim(q) > 0 is cut away. -> a Net without weights."""
        pts = np.concatenate([np.concatenate([p - np.maximum(w, h)[:, None], p + np.maximum(w, h)[:, None]]) for p, w, h, *_ in self.locks])
        c = self.cell
        lo = np.floor(pts.min(0) / c) * c - 2 * c
        size = np.ceil((pts.max(0) - lo) / c).astype(int) + 3
        g = np.stack(np.meshgrid(*[np.arange(s) for s in size], indexing="ij"), -1).reshape(-1, 3) * c + lo

        def value(q):
            v = self.field(q)
            return v if trim is None else np.maximum(v, trim(q))
        v = value(g).reshape(size)
        p, tris = surface_net(v, lo, c)
        for _ in range(polish + 1):                       # onto the true surface
            e = 0.0012
            n = np.stack([value(p + np.eye(3)[k] * e) - value(p - np.eye(3)[k] * e) for k in range(3)], 1) / (2 * e)
            p = p - n * np.clip(value(p), -c, c)[:, None] / np.maximum((n * n).sum(1, keepdims=True), 0.3)
        _, gap, own, at = self.field(p, True)
        net = Net(p, tris, np.zeros((len(p), 1)))
        net.color[:, 2] = (own * 0.381966) % 1.0
        net.uv2 = np.stack([at, np.clip(gap, 0, 0.05)], 1)
        net.own = own
        return net


def surface_net(v, lo, c):
    """The surface where a grid of numbers goes through 0: one point in every cell it crosses."""
    s = v < 0
    nx, ny, nz = v.shape
    corner = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    cube = lambda a, i, j, k: a[i:nx - 1 + i, j:ny - 1 + j, k:nz - 1 + k]
    many = sum(cube(s, *q).astype(int) for q in corner)
    some = np.flatnonzero(((many > 0) & (many < 8)).ravel())
    shape = (nx - 1, ny - 1, nz - 1)
    x, y, z = np.unravel_index(some, shape)
    total, count = np.zeros((len(some), 3)), np.zeros(len(some))
    for a in corner:
        for ax in range(3):
            if a[ax]:
                continue
            b = list(a)
            b[ax] = 1
            va, vb = v[x + a[0], y + a[1], z + a[2]], v[x + b[0], y + b[1], z + b[2]]
            hit = (va < 0) != (vb < 0)
            t = va / np.where(hit, va - vb, 1)
            q = np.tile(np.array(a, float), (len(some), 1))
            q[:, ax] = t
            total += q * hit[:, None]
            count += hit
    p = lo + (np.stack([x, y, z], 1) + total / count[:, None]) * c
    number = np.full(shape, -1)
    number.ravel()[some] = np.arange(len(some))
    tris = []
    for ax in range(3):
        o = [k for k in range(3) if k != ax]
        lo_, hi_ = [slice(None)] * 3, [slice(None)] * 3
        lo_[ax], hi_[ax] = slice(0, -1), slice(1, None)
        a, b = s[tuple(lo_)], s[tuple(hi_)]
        i = np.argwhere(a != b)
        i = i[(i[:, o[0]] > 0) & (i[:, o[1]] > 0) & (i[:, o[0]] < shape[o[0]]) & (i[:, o[1]] < shape[o[1]]) & (i[:, ax] < shape[ax])]
        q = []
        for d0, d1 in ((0, 0), (1, 0), (1, 1), (0, 1)):
            j = i.copy()
            j[:, o[0]] -= d0
            j[:, o[1]] -= d1
            q.append(number[j[:, 0], j[:, 1], j[:, 2]])
        q = np.stack(q, 1)
        inside = a[tuple(i.T)]
        flip = inside if ax != 1 else ~inside
        q = np.where(flip[:, None], q, q[:, ::-1])
        tris.append(np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]))
    t = np.concatenate(tris)
    return p, t[(t >= 0).all(1)]
