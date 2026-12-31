"""A piece of a body as a sheet of rubber: u goes once round it, v along it. A ray for every (u, v) finds the outermost surface of the clay, so one piece
gives all four steps: a few rays are the block-out, many the sculpt, a tidy grid of rays the light net, and one for each dot of the picture the bake.
So the net runs in rings round arms, legs and neck by itself, its layout has no waste, and no fine model is ever made or stored."""
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates

norm = lambda a: a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)


class Path:
    """A line through points, with a frame that does not twist. front: which way u = 0.5 looks (the seam is behind)."""

    def __init__(self, points, front=(1, 0, 0), bend=True, away=None):
        """away: a point; then the frame always looks away from it (a lock of hair lies flat on the head)."""
        p = np.array(points, np.float32)
        n = 160
        if len(p) > 2 and bend:                                         # through the points, softly
            a = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]])
            t = np.linspace(0, len(p) - 1 - 1e-4, n)
            i, f = t.astype(int), (t % 1)[:, None]
            p0, p1, p2, p3 = a[i], a[i + 1], a[i + 2], a[i + 3]
            p = 0.5 * (2 * p1 + (p2 - p0) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f ** 2 + (3 * p1 - p0 - 3 * p2 + p3) * f ** 3)
        else:
            t = np.linspace(0, len(p) - 1 - 1e-4, n)
            i, f = t.astype(int), (t % 1)[:, None]
            p = p[i] * (1 - f) + p[i + 1] * f
        far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
        self.long = float(far[-1])
        s = np.linspace(0, self.long, n)
        self.p = np.stack([np.interp(s, far, p[:, k]) for k in range(3)], 1).astype(np.float32)
        self.t = norm(np.gradient(self.p, axis=0))
        e = np.zeros_like(self.p)
        last = np.array(front, np.float32)
        for k in range(n):
            if away is not None:
                last = self.p[k] - np.array(away, np.float32)
            last = last - self.t[k] * (last @ self.t[k])
            last = e[k] = last / np.linalg.norm(last)
        self.e = e
        self.f = np.cross(self.t, e)

    def at(self, s):
        x = np.clip(s, 0, 1) * (len(self.p) - 1)
        i = np.minimum(x.astype(int), len(self.p) - 2)
        f = (x - i)[..., None]
        return [(a[i] * (1 - f) + a[i + 1] * f) for a in (self.p, self.t, self.e, self.f)]


class Piece:
    """name, stuff: name of its material; clay: its formula (None: `form` gives the surface itself); path: a Path; round0, round1: closed there, like a finger;
    far: metres, more than its half width; net: (round, along); fine(at) -> metres of small shapes for the picture; paint(at) -> colour, rough, metal;
    bones(p, u, v) -> {bone: weight}; hem: thickness of an open edge; dense: dots of the picture for a metre, beside the others;
    reach: for a cap: how far down from the top (radians) for every u; trim(u) -> how much of its length there is at this u, for a slanted edge; mirror: the same on the other side, out of the same picture;
    look: words for whoever paints it"""

    def __init__(self, name, stuff, clay, path, far, net, fine=None, paint=None, bones=None, round0=False, round1=False, hem=0.0, dense=1.0, reach=None, form=None, density=None, trim=None, mirror=False, look=None):
        self.__dict__.update({k: v for k, v in locals().items() if k != "self"})

    def rays(self, u, v):
        a = 2 * np.pi * u + np.pi
        if self.reach is not None:                                      # a cap: all rays from one point
            tilt = np.clip(v, 0, 1.2) * self.reach(u)
            o, t, e, f = self.path.at(np.zeros_like(v))
        else:
            r = self.far * 0.8
            c0, c1 = (r if self.round0 else 0), (r if self.round1 else 0)
            all_ = c0 + self.path.long + c1
            s = v * all_ * (1.0 if self.trim is None else self.trim(u))
            tilt = np.where(s < c0, np.pi / 2 * (1 + (c0 - s) / max(c0, 1e-6)), np.where(s > c0 + self.path.long, np.pi / 2 * (1 - (s - c0 - self.path.long) / max(c1, 1e-6)), np.pi / 2))
            o, t, e, f = self.path.at((s - c0) / self.path.long)
        side = np.cos(a)[..., None] * e + np.sin(a)[..., None] * f
        return o, norm(np.cos(tilt)[..., None] * t + np.sin(tilt)[..., None] * side)

    def surface(self, u, v, start=None):
        """The outermost surface. start: a good guess of how far it is, then a few steps do."""
        if self.form is not None:
            return self.form(self, u, v), None
        o, d = self.rays(u, v)
        shape = u.shape
        o, d = o.reshape(-1, 3), d.reshape(-1, 3)
        r = np.full(len(o), self.far, np.float32) if start is None else start.reshape(-1) + 0.0015
        go = np.arange(len(o))
        for _ in range(90 if start is None else 9):
            how = self.clay(o[go] + d[go] * r[go, None])
            r[go] = np.maximum(r[go] - how * 0.85, 0.0)
            go = go[(np.abs(how) > 4e-5) & (r[go] > 0)]
            if not len(go):
                break
        return (o + d * r[:, None]).reshape(*shape, 3).astype(np.float32), r.reshape(shape)

    def turned(self):
        """+1: u, v and out make a right hand."""
        u, v = np.array([[0.3, 0.31], [0.3, 0.31]]), np.array([[0.5, 0.5], [0.51, 0.51]])
        p = self.surface(u, v)[0]
        o = self.middle(u, v)
        n = np.cross(p[0, 1] - p[0, 0], p[1, 0] - p[0, 0])
        return 1.0 if n @ (p[0, 0] - o[0, 0]) > 0 else -1.0

    def middle(self, u, v):
        return self.rays(u, v)[0]


def bake(piece, wide, high, edge, everyone):
    """The pictures of one piece, with `edge` dots round it that go on past its border, so that no seam shows."""
    u1 = (np.arange(-edge, wide + edge) + 0.5) / wide
    v1 = (np.arange(-edge, high + edge) + 0.5) / high
    keep_v = np.clip(v1, 0.5 / high, 1 - 0.5 / high)
    u, v = np.meshgrid(u1, keep_v)
    small = 4
    if piece.form is None:                                              # first few rays, then all of them from near by
        cu, cv = np.meshgrid(np.linspace(u1[0], u1[-1], (wide + 2 * edge) // small + 2), np.linspace(keep_v[0], keep_v[-1], (high + 2 * edge) // small + 2))
        _, r = piece.surface(cu, cv)
        gy = (keep_v - keep_v[0]) / (keep_v[-1] - keep_v[0]) * (r.shape[0] - 1)
        gx = (u1 - u1[0]) / (u1[-1] - u1[0]) * (r.shape[1] - 1)
        guess = map_coordinates(r, np.meshgrid(gy, gx, indexing="ij"), order=1).astype(np.float32)
        p, _ = piece.surface(u, v, guess)
    else:
        p, _ = piece.surface(u, v)
    flip = piece.turned()
    du, dv = np.gradient(p, axis=1), np.gradient(p, axis=0)
    dv[:edge + 1], dv[-edge - 1:] = dv[edge + 1], dv[-edge - 2]
    n = norm(np.cross(du, dv)) * flip
    size_u, size_v = np.linalg.norm(du, axis=-1), np.linalg.norm(dv, axis=-1)
    at = Spot(piece, p, n, u, v, size_u, size_v)
    h = piece.fine(at).astype(np.float32) if piece.fine else np.zeros(u.shape, np.float32)
    at.h = h
    slope_u, slope_v = np.gradient(h, axis=1) / np.maximum(size_u, 1e-5), np.gradient(h, axis=0) / np.maximum(size_v, 1e-5)
    slope_v[:edge + 1] = slope_v[-edge - 1:] = 0
    tu, tv = norm(du), norm(dv)
    k = np.minimum(1.0, 1.6 / np.maximum(np.hypot(slope_u, slope_v), 1e-6))
    fine_n = norm(n - tu * (slope_u * k)[..., None] - tv * (slope_v * k)[..., None])
    # worn where it stands out, dirty where it lies deep: the small shapes against their own surroundings, and the bend of the clay itself
    dot = float(np.median(size_v)) + 1e-6
    wide_blur = np.clip(0.004 / dot, 1, 12)
    at.out = (h - gaussian_filter(h, wide_blur, mode="nearest")) / 0.0006
    bend = -((np.gradient(n, axis=1) * tu).sum(-1) / np.maximum(size_u, 1e-5) + (np.gradient(n, axis=0) * tv).sum(-1) / np.maximum(size_v, 1e-5)) * -1
    at.bend = gaussian_filter(np.clip(bend, -400, 400), np.clip(0.0015 / dot, 0.8, 5), mode="nearest")
    at.n = fine_n
    at.open = shade(p, n, everyone, small)
    colour, rough, metal = piece.paint(at)
    hollow = np.clip(1 + at.out * 0.10, 0.72, 1.0)
    at.ao = np.clip(at.open * hollow, 0.05, 1)
    colour = colour * (0.62 + 0.38 * at.ao)[..., None]
    return {"p": p, "n": n, "fine": fine_n, "tu": tu, "flip": flip, "colour": np.clip(colour, 0, 1), "rough": np.clip(rough * np.ones(u.shape), 0.05, 1), "metal": np.clip(metal * np.ones(u.shape), 0, 1), "ao": at.ao}


class Spot:
    """What fine and paint may ask for, for every dot: p place, n way out, u v, x: metres round from the front, y: metres along, h: its small shapes,
    out: stands out (+) or lies deep (-), bend: of the clay (+ edge), open: 1 in the open, 0 in a corner."""

    def __init__(self, piece, p, n, u, v, size_u, size_v):
        self.piece, self.p, self.n, self.u, self.v = piece, p, n, u, v
        self.y = np.cumsum(size_v, axis=0)
        self.y = self.y - self.y[:1]
        self.long = self.y[-1:]
        self.round = float(np.median(size_u.sum(1)))
        self.x = (u - 0.5) * self.round
        self.xy = np.stack([self.x, self.y], -1)


def shade(p, n, everyone, small):
    """How open a place is: a few steps out along the normal, and how near everything else is there."""
    q, m = p[::small, ::small], n[::small, ::small]
    out = np.zeros(q.shape[:2], np.float32)
    lo, hi = q.reshape(-1, 3).min(0) - 0.13, q.reshape(-1, 3).max(0) + 0.13
    near = [e for e in everyone if e.clay is not None and (e.low < hi).all() and (e.high > lo).all()]
    for far, weight in ((0.006, 0.9), (0.016, 0.8), (0.036, 0.65), (0.075, 0.5)):
        at = (q + m * far).reshape(-1, 3)
        d = np.full(len(at), far, np.float32)
        for e in near:
            some = ((at > e.low - far) & (at < e.high + far)).all(1)
            if some.any():
                d[some] = np.minimum(d[some], e.clay(at[some]))
        out += weight * np.clip((far - d) / far, 0, 1).reshape(out.shape)
    out = np.exp(-0.75 * out)
    gy, gx = np.meshgrid(np.arange(p.shape[0]) / small, np.arange(p.shape[1]) / small, indexing="ij")
    return map_coordinates(gaussian_filter(out, 1.0), [gy, gx], order=1, mode="nearest").astype(np.float32)


def net(piece, round_, along, flat=False, loops=()):
    """The light net: rings of four-sided faces. Gives points, normals, tangents, u, v, faces (triangles) and the lines of its squares."""
    us, vs = np.linspace(0, 1, round_ + 1), np.linspace(0, 1, along + 1)
    if piece.density is not None and not flat:                          # closer together where more happens
        us, vs = piece.density(us, vs)
    if flat:
        us = us + 0.5 / round_
    u, v = np.meshgrid(us, vs)
    p, _ = piece.surface(u, v)
    e = 0.002
    clip = lambda a: np.clip(a, 1e-4, 1 - 1e-4)
    du = piece.surface(u + e, clip(v))[0] - piece.surface(u - e, clip(v))[0]
    dv = piece.surface(u, clip(v + e))[0] - piece.surface(u, clip(v - e))[0]
    flip = piece.turned()
    n = norm(np.cross(du, dv)) * flip
    o = piece.middle(u, v)
    for row, shut in ((0, piece.round0 or piece.reach is not None), (-1, piece.round1)):
        if shut:                                                        # all corners of this row are one point
            p[row] = p[row].mean(0)
            n[row] = norm(p[row] - o[row]) if piece.form is None else norm(n[row].mean(0))
    n[:, -1] = n[:, 0] = norm(n[:, 0] + n[:, -1])
    t = norm(du - n * (du * n).sum(-1, keepdims=True))
    if len(t) > 2:
        t[0], t[-1] = t[1], t[-2]
        t = norm(t - n * (t * n).sum(-1, keepdims=True))
    rows, uu, vv = [(p, n, t)], [u], [v]
    if piece.hem > 0 and not flat:                                      # an open edge has a thickness and goes in again
        for row, shut, s in ((0, piece.round0 or piece.reach is not None, 1), (-1, piece.round1, -1)):
            if shut:
                continue
            into = norm(p[row + s] - p[row])
            a, b = p[row] - n[row] * piece.hem, p[row] - n[row] * piece.hem + into * piece.hem * 5
            new = [(np.stack(k), np.stack(m), np.stack([t[row], t[row]])) for k, m in (((p[row], a), (norm(n[row] - into),) * 2), ((a, b), (-n[row],) * 2))]
            for k in new:
                rows.append(k if s < 0 else tuple(x[::-1] for x in k))
                uu.append(np.stack([u[row]] * 2)); vv.append(np.stack([v[row]] * 2))
    P, N, T, U, W, F, first = [], [], [], [], [], [], 0
    for (a, b, c), x, y in zip(rows, uu, vv):
        h, w = a.shape[:2]
        i = first + np.arange(h * w).reshape(h, w)
        q = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
        F.append(q if flip > 0 else q[:, ::-1])
        P.append(a.reshape(-1, 3)); N.append(b.reshape(-1, 3)); T.append(c.reshape(-1, 3)); U.append(x.ravel()); W.append(y.ravel())
        first += h * w
    P, N, T, U, W, Q = (np.concatenate(k) for k in (P, N, T, U, W, F))
    tri = np.concatenate([Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]])
    big = np.linalg.norm(np.cross(P[tri[:, 1]] - P[tri[:, 0]], P[tri[:, 2]] - P[tri[:, 0]]), axis=1) > 1e-10
    return {"p": P, "n": N, "t": T, "u": U, "v": W, "tri": tri[big], "quads": len(Q), "flip": flip}
