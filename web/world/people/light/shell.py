"""One clean closed skin round everything that can be seen of a person: no hidden layers, no loose cards, no holes.
A block of space is carved away from all sides until only the person is left; the skin of what stays is the shell."""
import numpy as np
from scipy import ndimage
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree


def sides():
    """Directions to look from: all round, hardly from below (else the carving would run up into sleeves and coats)."""
    d = []
    for up, n in ((-12, 10), (12, 12), (38, 8), (65, 6), (90, 1)):
        for i in range(n):
            a, e = 2 * np.pi * (i + 0.5 * (up == 12)) / n, np.radians(up)
            d.append((np.cos(e) * np.sin(a), np.sin(e), np.cos(e) * np.cos(a)))
    return np.array(d, np.float32)


class Views:
    """For every direction a picture of how far away the first thing is."""

    def __init__(self, pos, dot=0.004):
        self.dot, self.v = dot, []
        self.pos = pos.astype(np.float32)
        for d in sides():
            up = np.array([0, 1, 0]) if abs(d[1]) < 0.9 else np.array([0, 0, 1])
            x = np.cross(up, d)
            x /= np.linalg.norm(x)
            y = np.cross(d, x)
            m = np.stack([x, y, -d]).astype(np.float32)          # third: grows away from the one who looks
            q = self.pos @ m.T
            lo = q[:, :2].min(0) - 1.5 * dot
            n = np.ceil((q[:, :2].max(0) - lo) / dot).astype(int) + 3
            i = ((q[:, :2] - lo) / dot).astype(np.int32)
            z = np.full(n[0] * n[1], 9.0, np.float32)
            np.minimum.at(z, i[:, 0] * n[1] + i[:, 1], q[:, 2])
            z = ndimage.grey_opening(z.reshape(n), (3, 3))                # no dot fell there by chance: no hole
            self.v.append((m, lo, n, z.ravel(), ndimage.minimum_filter(z, 11).ravel()))

    def ahead(self, k, p, wide=False):
        """How far each place lies in front of the first thing seen from side k (below 0: behind it).
        wide: in front of all things near that place, for blocks of 2 cm."""
        m, lo, n, z, all_ = self.v[k]
        z = all_ if wide else z
        m = m / np.array([[self.dot], [self.dot], [1.0]], np.float32)
        u = p[:, 0] * m[0, 0] + p[:, 1] * m[0, 1] + p[:, 2] * m[0, 2] - lo[0] / self.dot
        v = p[:, 0] * m[1, 0] + p[:, 1] * m[1, 1] + p[:, 2] * m[1, 2] - lo[1] / self.dot
        r = (np.clip(u, 0, n[0] - 1).astype(np.int32) * np.int32(n[1]) + np.clip(v, 0, n[1] - 1).astype(np.int32))
        return z[r] - (p @ m[2])             # the rim of every picture is empty: 9 metres away


def thin(pos, cell, back=False):
    """One dot for every small cell."""
    k = np.floor(pos / cell).astype(np.int64)
    k -= k.min(0)
    s = k.max(0) + 1
    return np.unique((k[:, 0] * s[1] + k[:, 1]) * s[2] + k[:, 2], return_index=True, return_inverse=back)[1:][slice(None) if back else 0]


def nets(f, lo, h):
    """Skin where the field changes its sign: one point in every cell on the border, four-cornered faces cut in two."""
    s = f < 0
    n = np.array(f.shape)
    cell = np.zeros(n - 1, np.int8)
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                cell += s[a:n[0] - 1 + a, b:n[1] - 1 + b, c:n[2] - 1 + c]
    at = np.nonzero((cell > 0) & (cell < 8))
    num = np.full(n - 1, -1, np.int32)
    num[at] = np.arange(len(at[0]))
    at = np.stack(at, 1)
    tot, cnt = np.zeros((len(at), 3)), np.zeros(len(at))
    for ax in range(3):
        o = [i for i in range(3) if i != ax]
        for u in (0, 1):
            for v in (0, 1):
                p = at.copy()
                p[:, o[0]] += u
                p[:, o[1]] += v
                q = p.copy()
                q[:, ax] += 1
                fa, fb = f[tuple(p.T)], f[tuple(q.T)]
                m = (fa < 0) != (fb < 0)
                t = fa[m] / (fa[m] - fb[m])
                r = p[m].astype(float)
                r[:, ax] += t
                tot[m] += r
                cnt[m] += 1
    pos = lo + tot / cnt[:, None] * h
    tris = []
    for ax in range(3):
        u, v = (ax + 1) % 3, (ax + 2) % 3
        a = [slice(None)] * 3
        b = [slice(None)] * 3
        a[ax], b[ax] = slice(0, -1), slice(1, None)
        ch = s[tuple(a)] != s[tuple(b)]
        e = np.stack(np.nonzero(ch), 1)
        e = e[(e[:, u] > 0) & (e[:, v] > 0) & (e[:, u] < n[u] - 1) & (e[:, v] < n[v] - 1)]
        inside = s[tuple(e.T)]
        g = lambda du, dv: num[tuple((e - np.eye(3, dtype=int)[u] * du - np.eye(3, dtype=int)[v] * dv).T)]
        q = np.stack([g(1, 1), g(0, 1), g(0, 0), g(1, 0)], 1)
        q = np.where(inside[:, None], q, q[:, ::-1])
        d1 = np.linalg.norm(pos[q[:, 0]] - pos[q[:, 2]], axis=1) <= np.linalg.norm(pos[q[:, 1]] - pos[q[:, 3]], axis=1)
        tris += [np.where(d1[:, None], q[:, [0, 1, 2]], q[:, [0, 1, 3]]), np.where(d1[:, None], q[:, [0, 2, 3]], q[:, [1, 2, 3]])]
    return pos, np.concatenate(tris)


def links(tri, n):
    e = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]])
    m = coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (n, n)).tocsr()
    m = m + m.T
    m.data[:] = 1
    return m


def soften(pos, tri, rounds=6, a=0.5, b=-0.52, much=None):
    """Evens out small steps without making the body thinner."""
    m = links(tri, len(pos))
    d = np.maximum(np.asarray(m.sum(1)).ravel(), 1)[:, None]
    k = 1.0 if much is None else much[:, None]
    for _ in range(rounds):
        for s in (a, b):
            pos = pos + (m @ pos / d - pos) * s * k
    return pos


def normals(pos, tri):
    n = np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]])
    out = np.zeros_like(pos)
    for i in range(3):
        np.add.at(out, tri[:, i], n)
    return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)


def clean(pos, tri, least=0.02):
    """Without crumbs and without points nobody uses."""
    _, l = connected_components(links(tri, len(pos)), False)
    c = np.bincount(l[tri[:, 0]])
    tri = tri[c[l[tri[:, 0]]] > least * len(tri)]
    used, inv = np.unique(tri, return_inverse=True)
    return pos[used], inv.reshape(-1, 3)


def build(pos, normal, h=0.004, fill=None, low_from=0.0, steep=99.0, high_to=99.0, cards=None):
    """pos, normal: the dots. fill: list of (rule for places, metres): gaps narrower than twice that are closed there.
    low_from: views from below count only above this height. steep: views from higher than this many degrees do not count;
    high_to: and those from above only below this height (so nobody looks into trousers that are open at the top).
    cards: dots of loose cards, which may face either way; all others face outward already.
    Returns the field and, for every dot, whether it can be seen from outside, with its normal turned outward."""
    few, back = thin(pos, 0.0022, True)
    views = Views(pos[few])
    up = np.degrees(np.arcsin([v[0][2][1] * -1 for v in views.v]))
    count = [k for k in np.random.default_rng(1).permutation(len(up)) if up[k] < steep]
    normal = normal.astype(np.float32)
    P, N = pos[few].astype(np.float32), normal[few]
    seen, side = np.zeros(len(P), np.int16), np.zeros(len(P), np.int16)
    left = np.arange(len(P))
    for t, k in enumerate(count):
        a = views.ahead(k, P[left])
        s = a > np.where(N[left] @ -views.v[k][0][2] > 0, -0.0035, -0.0008)      # its back must be seen for sure, not through a thin plate
        if up[k] < 0:
            s &= P[left, 1] > low_from
        elif up[k] > 3:
            s &= P[left, 1] < high_to
        i = left[s]
        seen[i] += 1
        side[i] += np.sign(N[i] @ -views.v[k][0][2]).astype(np.int16)
        if t % 4 == 3:
            left = left[seen[left] < 3]                    # seen three times is enough
    N = np.where((side < 0)[:, None] & (True if cards is None else cards[few][:, None]), -N, N)
    out = np.where(((normal * N[back]).sum(1) < 0)[:, None] & (True if cards is None else cards[:, None]), -normal, normal)
    vis = seen[back] > 0
    # carve: first in coarse blocks, then finely where something is left
    lo = (pos.min(0) - 6 * h).astype(np.float32)
    B = 5
    m = np.ceil((pos.max(0) + 6 * h - lo) / (h * B)).astype(int) + 1
    n = m * B
    at = lambda i, s, o: np.stack([lo[0] + (i // (s[1] * s[2]) * o + (o - 1) / 2) * h, lo[1] + (i // s[2] % s[1] * o + (o - 1) / 2) * h, lo[2] + (i % s[2] * o + (o - 1) / 2) * h], 1).astype(np.float32)
    left = np.arange(m.prod())
    for k in count:
        q = at(left, m, B)
        g = views.ahead(k, q, True) > 0.0035 + B * h * 0.87
        if up[k] < 0:
            g &= q[:, 1] > low_from + B * h
        elif up[k] > 3:
            g &= q[:, 1] < high_to - B * h
        left = left[~g]
    i, j, l = left // (m[1] * m[2]) * B, left // m[2] % m[1] * B, left % m[2] * B
    o = np.stack(np.meshgrid(*[np.arange(B)] * 3, indexing="ij"), -1).reshape(-1, 3)
    left = (((i[:, None] + o[:, 0]) * n[1] + j[:, None] + o[:, 1]) * n[2] + l[:, None] + o[:, 2]).reshape(-1)
    solid = np.zeros(n.prod(), bool)
    for k in count:
        q = at(left, n, 1)
        g = views.ahead(k, q) > 0.0035
        if up[k] < 0:
            g &= q[:, 1] > low_from
        elif up[k] > 3:
            g &= q[:, 1] < high_to
        left = left[~g]
    solid[left] = True
    ax = [lo[i] + np.arange(n[i]) * h for i in range(3)]
    solid = solid.reshape(n)
    # exact distance near the visible dots
    vp = np.nonzero(vis)[0]
    vp = vp[thin(pos[vp], 0.0016)]
    # thin plates (peak of a cap, hems) get at least 7 mm, else they fall through the net
    all_ = thin(pos, 0.002)
    dn, wn = cKDTree(pos[all_]).query(pos[vp], 16, workers=-1, distance_upper_bound=0.007)
    wn = all_[np.where(np.isfinite(dn), wn, 0)]
    deep = -((pos[wn] - pos[vp][:, None]) * out[vp][:, None]).sum(2)
    deep[~np.isfinite(dn) | ((out[wn] * out[vp][:, None]).sum(2) > -0.6) | (deep < 0.0003)] = 0.007
    at_ = pos[vp] + out[vp] * np.maximum(0.007 - deep.min(1), 0)[:, None] / 2
    tree = cKDTree(at_)
    band = ndimage.binary_dilation(solid, iterations=2) & ~ndimage.binary_erosion(solid, iterations=3)
    b = np.stack(np.nonzero(band), 1)
    q = lo + b * h
    d, w = tree.query(q, 5, workers=-1, distance_upper_bound=0.016)
    none = ~np.isfinite(d)
    d[none], w[none] = 0.016, 0
    s = np.where(solid[tuple(b.T)], -1.0, 1.0)
    k = np.exp(-(d / 0.004) ** 2) * ~none + 1e-9
    pw, ow = at_[w], out[vp][w]
    flat = ((q[:, None] - pw) * ow).sum(2)
    # dots that look the other way: across a gap they say nothing here; on the back of a thin plate (peak of a cap) the farther side counts
    other = (ow * ow[:, :1]).sum(2) < -0.2
    behind = other & (((pw - pw[:, :1]) * ow[:, :1]).sum(2) < 0.001) & ~none
    kb = k * behind
    back_ = (flat * kb).sum(1) / np.maximum(kb.sum(1), 1e-12)
    k = np.where(other, 0, k) + 1e-12
    flat = (flat * k).sum(1) / k.sum(1)
    plate = behind.any(1)
    flat[plate] = np.maximum(flat, back_)[plate]
    t = np.clip((d[:, 0] - 0.005) / 0.003, 0, 1)
    f = np.where(solid, -4 * h, 4 * h).astype(np.float32)
    f[tuple(b.T)] = np.clip(flat, -d[:, 0], d[:, 0]) * (1 - t) + s * d[:, 0] * t
    f = Field(f, ax, h)
    for rule, r in fill or []:
        f = f.filled(r, rule)
    return f, vis, out


def tunnels(s):
    """Pieces less tunnels plus hollows of a block of small cubes: 1 for one lump without a hole through it."""
    s = np.pad(s, 1)
    n = int(s.sum())

    def both(a, ax):
        b = np.moveaxis(a, ax, 0)
        return np.moveaxis(b[1:] | b[:-1], 0, ax)
    f = [both(s, i) for i in range(3)]
    e = sum(int(both(f[i], j).sum()) for i, j in ((0, 1), (1, 2), (0, 2)))
    return int(both(both(f[0], 1), 2).sum()) - e + sum(int(x.sum()) for x in f) - n


def touch(s):
    """Fills up where two cubes only touch along an edge or at a corner: there the skin would meet itself."""
    for _ in range(12):
        add = np.zeros_like(s)
        for a, b in ((0, 1), (1, 2), (0, 2)):
            v, w = np.moveaxis(s, (a, b), (0, 1)), np.moveaxis(add, (a, b), (0, 1))
            for p, q, r, t in (((0, 0), (1, 1), (0, 1), (1, 0)), ((0, 1), (1, 0), (0, 0), (1, 1))):
                at = lambda x, c: x[c[0]:len(x) - 1 + c[0], c[1]:x.shape[1] - 1 + c[1]]
                m = at(v, p) & at(v, q) & ~at(v, r) & ~at(v, t)
                at(w, r)[m] = True
                at(w, t)[m] = True
        n = np.array(s.shape)
        for c in ((0, 0, 0), (0, 0, 1), (0, 1, 0), (1, 0, 0)):      # corner to corner, filled or empty
            c = np.array(c)
            g = lambda x, o: x[tuple(slice(i, k - 1 + i) for i, k in zip(o, n))]
            all_ = [np.array(o) for o in np.ndindex(2, 2, 2)]
            rest = [o for o in all_ if tuple(o) not in (tuple(c), tuple(1 - c))]
            a, b = g(s, c), g(s, 1 - c)
            m = a & b
            k = ~a & ~b
            for o in rest:
                m &= ~g(s, o)
                k &= g(s, o)
            if m.any():
                for o in rest:
                    g(add, o)[m] = True
            if k.any():
                g(add, c)[k] = True
        if not (add & ~s).any():
            return s
        s = s | add
    return s


def closed(s, h):
    """Without holes that go right through somewhere (under the peak of a cap, behind a cord, in a hood): the smallest filling that closes them."""
    s = touch(s)
    for r in (0.008, 0.014, 0.022):
        if tunnels(s) >= 1:
            break
        away = ndimage.distance_transform_edt(~s) * h
        shut = ndimage.distance_transform_edt(np.pad(away <= r, 9, mode="edge"))[9:-9, 9:-9, 9:-9] * h > r
        l, n = ndimage.label(shut & ~s, np.ones((3, 3, 3)))
        for i, box in enumerate(ndimage.find_objects(l)):
            box = tuple(slice(max(b.start - 2, 0), b.stop + 2) for b in box)
            old, new = s[box], s[box] | (l[box] == i + 1)
            if tunnels(new) > tunnels(old):
                s[box] = new
        s = touch(s)
    return s


class Field:
    """How far every place of the block is from the skin; inside counts below 0."""

    def __init__(self, f, ax, h):
        self.f, self.ax, self.h = f, ax, h

    def coarse(self):
        """The same with double steps."""
        f = ndimage.uniform_filter(self.f, 2)
        return Field(f[1::2, 1::2, 1::2], [a[1::2] - self.h / 2 for a in self.ax], self.h * 2)

    def filled(self, r, rule=None):
        """Gaps narrower than 2 r are closed, where the rule says so."""
        f = self.f
        near = f < r + self.h
        if rule is not None:
            near &= rule(self.ax[0][:, None, None], self.ax[1][None, :, None], self.ax[2][None, None, :])
        n = int(np.ceil(r / self.h)) + 3
        box = tuple(slice(max(v.min() - n, 0), v.max() + n + 1) for v in np.nonzero(near))
        fb = f[box]
        away = ndimage.distance_transform_edt(fb > 0) * self.h
        back = ndimage.distance_transform_edt(away <= r) * self.h
        new = r - back
        out = f.copy()
        out[box] = np.where((near[box] if rule is not None else True) & (fb > 0) & (new < fb), np.maximum(new, -self.h), fb)
        return Field(out, self.ax, self.h)

    def skin(self, blur=0.6, rounds=3):
        g = ndimage.gaussian_filter(self.f, blur)
        shut = closed(g < 0, self.h)
        g[shut & (g >= 0)] = -0.3 * self.h
        p, tri = nets(g, np.array([a[0] for a in self.ax]), self.h)
        # only what is one piece with the body; bubbles inside go
        p, tri = clean(p, tri)
        c = (p[tri[:, 0]] * np.cross(p[tri[:, 1]], p[tri[:, 2]])).sum(1)
        _, l = connected_components(links(tri, len(p)), False)
        v = np.bincount(l[tri[:, 0]], c)
        tri = tri[v[l[tri[:, 0]]] > 0]
        used, inv = np.unique(tri, return_inverse=True)
        p, tri = p[used], inv.reshape(-1, 3)
        return soften(p, tri, rounds), tri
