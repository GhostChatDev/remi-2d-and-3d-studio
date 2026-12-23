"""A net: points with skin weights, picture places, colours and shapes that move them. Clothes are cut out of it along clean lines.

    net = Net(p, tris, w, uv=..., color=..., moves={"blink_l": dp})
    net = net.cut(height)               keeps the side where the number of a point is > 0; the edge runs exactly where it is 0
    net = join([net, other])            net.surface("skin") -> what ppl_glb takes
"""
import numpy as np

unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


class Net:
    def __init__(self, p, tris, w, uv=None, color=None, moves=None, n=None):
        k = len(p)
        self.p = np.asarray(p, float)
        self.tris = np.asarray(tris, int).reshape(-1, 3)
        self.w = np.asarray(w, float)
        self.uv = np.zeros((k, 2)) if uv is None else np.asarray(uv, float)
        self.color = np.ones((k, 4)) if color is None else np.asarray(color, float)
        self.moves = {} if moves is None else moves
        self.n = n
        self.light = None                                # the triangles for phones; None: all of them

    def each(self, f):
        """The same done to every list of the points."""
        return Net(f(self.p), self.tris, f(self.w), f(self.uv), f(self.color), {k: f(v) for k, v in self.moves.items()}, None if self.n is None else f(self.n))

    def tidy(self):
        used, back = np.unique(self.tris, return_inverse=True)
        out = self.each(lambda a: a[used])
        out.tris = back.reshape(-1, 3)
        return out

    def only(self, keep):
        """Only these triangles."""
        out = self.each(lambda a: a)
        out.tris = self.tris[keep]
        return out.tidy()

    def cut(self, side, exact=None):
        """side: a number for each point. Triangles that cross 0 are divided there; exact(p, w) gives the number between the points, for round edges."""
        side = np.where(np.abs(side) < 1e-7, 1e-7, side)
        s = side[self.tris] > 0
        many = s.sum(1)
        done = [self.tris[many == 3]]
        new_a, new_b, new_t, at = [], [], [], {}

        def on(a, b):
            key = (min(a, b), max(a, b))
            if key not in at:
                at[key] = len(self.p) + len(new_a)
                new_a.append(key[0])
                new_b.append(key[1])
                new_t.append(side[key[0]] / (side[key[0]] - side[key[1]]))
            return at[key]
        more = []
        for t, k, m in zip(self.tris, s, many):
            if m == 1:
                i = int(np.argmax(k))
                a, b, c = t[i], t[(i + 1) % 3], t[(i + 2) % 3]
                more.append((a, on(a, b), on(a, c)))
            elif m == 2:
                i = int(np.argmin(k))
                a, b, c = t[i], t[(i + 1) % 3], t[(i + 2) % 3]
                x, y = on(a, b), on(a, c)
                more += [(x, b, c), (x, c, y)]
        if new_a:
            t = np.array(new_t)
            if exact:
                a, b = np.zeros(len(t)), np.ones(len(t))
                fa = side[new_a]
                for _ in range(7):                       # halves the way until the edge is found
                    m = (a + b) / 2
                    v = exact(self.p[new_a] * (1 - m)[:, None] + self.p[new_b] * m[:, None], self.w[new_a] * (1 - m)[:, None] + self.w[new_b] * m[:, None])
                    same = (v > 0) == (fa > 0)
                    a, b = np.where(same, m, a), np.where(same, b, m)
                t = (a + b) / 2
            shape = lambda a: t.reshape((-1,) + (1,) * (a.ndim - 1))
            out = self.each(lambda a: np.concatenate([a, a[new_a] * (1 - shape(a)) + a[new_b] * shape(a)]))
        else:
            out = self.each(lambda a: a)
        out.tris = np.concatenate(done + [np.array(more, int).reshape(-1, 3)])
        return out.tidy()

    def finer(self, exact, near, long, times=6):
        """Halves edges longer than `long` that come `near` to the line where exact(p, w) is 0; so what is cut there is a clean line."""
        e = np.sort(np.concatenate([self.tris[:, [0, 1]], self.tris[:, [1, 2]], self.tris[:, [2, 0]]]), 1)
        both, back = np.unique(e, axis=0, return_inverse=True)
        i, j = both.T
        split = np.linalg.norm(self.p[i] - self.p[j], axis=1) > long
        side = exact(self.p, self.w)
        three = np.stack([side[i], side[j], exact((self.p[i] + self.p[j]) / 2, (self.w[i] + self.w[j]) / 2)])
        split &= (np.abs(three).min(0) < near) | ((three > 0).any(0) & (three < 0).any(0))
        if not split.any() or times == 0:
            return self
        new = np.where(split, len(self.p) + np.cumsum(split) - 1, -1)[back.reshape(-1)].reshape(3, -1).T      # of the edges ab, bc, ca
        out = []
        for (a, b, c), m in zip(self.tris.tolist(), new.tolist()):
            n = sum(x >= 0 for x in m)
            if n == 0:
                out.append((a, b, c))
                continue
            k = next(i for i in range(3) if m[i] >= 0 and (n != 2 or m[(i + 1) % 3] >= 0))      # turned so that ab is cut, and with two also bc
            a, b, c, x, y, z = ([a, b, c] * 2)[k:k + 3] + (m * 2)[k:k + 3]
            out += [(a, x, c), (x, b, c)] if n == 1 else [(x, b, y), (a, x, c), (x, y, c)] if n == 2 else [(a, x, z), (x, b, y), (z, y, c), (x, y, z)]
        i, j = i[split], j[split]
        net = self.each(lambda v: np.concatenate([v, (v[i] + v[j]) / 2]))
        net.tris = np.array(out, int).reshape(-1, 3)
        return net.finer(exact, near, long, times - 1)

    def same(self, far=2e-5):
        """Points at one place get one number."""
        _, back = np.unique(np.round(self.p / far).astype(np.int64), axis=0, return_inverse=True)
        return back.reshape(-1)

    def edge(self):
        """The open edges: pairs of points, the net on their left."""
        id_ = self.same()
        e = np.concatenate([self.tris[:, [0, 1]], self.tris[:, [1, 2]], self.tris[:, [2, 0]]])
        k = id_[e]
        code = np.sort(k, 1) @ [len(self.p) + 1, 1]
        _, first, count = np.unique(code, return_index=True, return_counts=True)
        return e[first[count == 1]]

    def smooth_normals(self, p=None):
        id_ = self.same()
        p = self.p if p is None else p
        n = np.zeros((id_.max() + 1, 3))
        q = p[self.tris]
        f = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
        for k in range(3):
            np.add.at(n, id_[self.tris[:, k]], f)
        n = n[id_]
        return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)

    def surface(self, name):
        n = self.n if self.n is not None else self.smooth_normals()
        at = np.argsort(-self.w, 1, kind="stable")[:, :4]
        moves = {}
        for k, dp in self.moves.items():
            if np.abs(dp).max(initial=0) > 1e-5:
                moves[k] = (dp, self.smooth_normals(self.p + dp) - self.smooth_normals() if name != "hair" else None)
        return {"name": name, "p": self.p, "n": n, "uv": self.uv, "color": self.color, "joint": np.where(np.take_along_axis(self.w, at, 1) > 1e-4, at, 0), "weight": np.maximum(np.take_along_axis(self.w, at, 1), 0) + [1e-9, 0, 0, 0], "tris": self.tris, "light": self.tris if self.light is None else self.light, "moves": moves}


def join(nets, colour=True):
    nets = [n for n in nets if n is not None and len(n.tris)]
    names = {k for n in nets for k in n.moves}
    most = max(n.w.shape[1] for n in nets)               # some hang on more bones than others
    wide = [np.pad(n.w, ((0, 0), (0, most - n.w.shape[1]))) for n in nets]
    at, tris, light = 0, [], []
    for n in nets:
        tris.append(n.tris + at)
        light.append((n.tris if n.light is None else n.light) + at)
        at += len(n.p)
    c = np.concatenate
    own = [n.n if n.n is not None else n.smooth_normals() for n in nets]
    out = Net(c([n.p for n in nets]), c(tris), c(wide), c([n.uv for n in nets]), c([n.color for n in nets]) if colour else None,
              {k: c([n.moves.get(k, np.zeros_like(n.p)) for n in nets]) for k in names}, c(own))
    out.light = c(light)
    out.color = out.color if colour else None
    return out


def of_points(body, tris, tri_uv, uv, moves):
    """A piece of the source body as a net; a point is there once for each of its picture places."""
    pair = tris.astype(np.int64) * (len(uv) + 1) + tri_uv
    used, back = np.unique(pair, return_inverse=True)
    i, t = used // (len(uv) + 1), used % (len(uv) + 1)
    return Net(body.rest[i], back.reshape(-1, 3), body.weight[i], uv[t], None, {k: v[i] for k, v in moves.items()})
