"""Hair, beard, moustache and brows as big shapes. Places are given on the plain head (decimetres, looking to +z) and carried over to the head of this person."""
import hashlib
import os

import numpy as np

from ink_base import BONE, smooth, unit
from ink_paint import curve
from ink_shape import Shape
import ppl_body
import ppl_data
from ppl_body import FLIP
from ppl_net import Net


class Head:
    """Carries places from the plain head to this one."""

    def __init__(self, body, f):
        self.body = body
        skin = np.unique(f.tri[f.part == "head"])
        base = body.base.points
        self.skin = skin[base[skin, 1] > 5.8]
        self.base, self.rest = base[self.skin], body.rest[self.skin]
        self.normal = ppl_body.normals(base, f.tri)[self.skin]
        self.plain = self.base * FLIP * body.scale

    def near(self, q, k=8, points=None):
        points = self.base if points is None else points
        d = ((np.asarray(q)[:, None] - points[None]) ** 2).sum(-1)
        i = np.argpartition(d, k, 1)[:, :k]
        d = np.take_along_axis(d, i, 1)
        w = 1 / (d + 1e-4)
        return i, w / w.sum(1, keepdims=True)

    def to(self, q):
        """plain place -> metres on this head"""
        q = np.atleast_2d(np.asarray(q, float))
        i, w = self.near(q, 24)
        return q * FLIP * self.body.scale + np.einsum("nk,nkj->nj", w, (self.rest - self.plain)[i])

    def out(self, q):
        """which way is out of the skin there, on this head"""
        i, w = self.near(np.atleast_2d(np.asarray(q, float)), 6)
        return unit(np.einsum("nk,nkj->nj", w, self.normal[i]) * [-1, 1, -1])

    def skin_at(self, x, y):
        """The front of the plain head at (x, y): its z."""
        d = (self.base[:, 0][None] - np.atleast_1d(x)[:, None]) ** 2 + (self.base[:, 1][None] - np.atleast_1d(y)[:, None]) ** 2
        d = d + 9.0 * (self.base[:, 2] < 0.3)[None]
        i = np.argpartition(d, 4, 1)[:, :4]
        w = 1 / (np.take_along_axis(d, i, 1) + 1e-4)
        return (self.base[:, 2][i] * w).sum(1) / w.sum(1)

    def over(self, points, lift):
        """Places around the head -> on the skull in that direction, lifted off it."""
        c = np.array([0.0, 7.52, 0.52])
        q = np.atleast_2d(np.asarray(points, float))
        d = unit(q - c)
        some = (np.abs(self.base[:, 0]) < 0.735) & (self.base[:, 1] > 6.2)
        v = self.base[some] - c
        far = np.linalg.norm(v, axis=1)
        same = d @ (v / far[:, None]).T
        i = np.argpartition(-same, 6, 1)[:, :6]
        w = 1 / (1.0002 - np.take_along_axis(same, i, 1))
        return c + d * ((far[i] * w).sum(1) / w.sum(1) + np.broadcast_to(lift, len(q)))[:, None]

    def on(self, path, lift):
        """(x, y) seen from the front, lifted off the skin -> places in the plain space"""
        p = np.asarray(path, float)
        z = self.skin_at(p[:, 0], p[:, 1])
        q = np.stack([p[:, 0], p[:, 1], z], 1)
        i, w = self.near(q, 6)
        n = unit(np.einsum("nk,nkj->nj", w, self.normal[i]))
        return q + n * np.broadcast_to(lift, len(q))[:, None]


def smooth3(points, n=6):
    return curve(np.asarray(points, float), n)


def spread(values, n):
    v = np.atleast_1d(np.asarray(values, float))
    return np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(v)), v)


def lay(shape, head, points, wide, thick, own=None, steps=5, out=None):
    """A lock through places of the plain head. wide and thick in decimetres."""
    c = smooth3(points, steps)
    k = head.body.scale * 0.1
    shape.lock(head.to(c), spread(wide, len(c)) * k, spread(thick, len(c)) * k, head.out(c) if out is None else out, own)


def dress(net, head, moves=None, chain=None):
    """Hangs a shape on the head bone, and on the face where it moves."""
    b = head.body
    net.w = np.zeros((len(net.p), b.weight.shape[1]))
    net.w[:, BONE["head"]] = 1
    if moves:
        i, w = head.near(net.p, 10, head.rest)
        net.moves = {k: np.einsum("nk,nkj->nj", w, m[head.skin][i]) for k, m in moves.items()}
    return net


def beard_big(body, head, folk):
    """One heavy mass that ends in a few points."""
    s = Shape(0.0062, 0.002)
    for sx in (-1, 1):
        # the moustache: a heavy lock from under the nose over the corner of the mouth
        lay(s, head, head.on([(sx * 0.02, 6.80), (sx * 0.17, 6.775), (sx * 0.32, 6.68), (sx * 0.41, 6.48), (sx * 0.43, 6.22)], [0.06, 0.12, 0.15, 0.17, 0.20]), [0.06, 0.105, 0.115, 0.10, 0.012], [0.06, 0.09, 0.10, 0.085, 0.01])
        rows = [((0.715, 7.30, 0.50), (0.755, 6.98, 0.55), (0.74, 6.62, 0.66), (0.66, 6.22, 0.80), 0.135),
                ((0.665, 7.00, 0.80), (0.70, 6.70, 0.88), (0.65, 6.30, 1.02), (0.55, 5.80, 1.12), 0.180),
                ((0.545, 6.76, 1.04), (0.565, 6.46, 1.14), (0.50, 6.02, 1.30), (0.38, 5.48, 1.36), 0.190),
                ((0.33, 6.50, 1.26), (0.34, 6.24, 1.36), (0.29, 5.80, 1.48), (0.16, 5.18, 1.50), 0.185)]
        for a, b_, c, d, w in rows:
            pts = [np.array(q) * [sx, 1, 1] for q in (a, b_, c, d)]
            lay(s, head, pts, [w * 0.55, w, w * 1.0, w * 0.05], [0.06, 0.13, 0.15, 0.02], steps=6)
        lay(s, head, [np.array(q) * [sx, 1, 1] for q in ((0.52, 6.50, 0.60), (0.42, 6.22, 0.85), (0.30, 5.95, 1.10), (0.18, 5.70, 1.22))], [0.12, 0.17, 0.17, 0.08], [0.10, 0.12, 0.12, 0.05])
    lay(s, head, [(0, 6.47, 1.38), (0, 6.36, 1.44), (0.0, 6.10, 1.52), (0.02, 5.60, 1.60), (0.05, 5.02, 1.56)], [0.07, 0.15, 0.19, 0.16, 0.01], [0.04, 0.09, 0.13, 0.13, 0.02], steps=6)
    return s


def moustache(body, head, folk):
    s = Shape(0.0032, 0.002)
    for sx in (-1, 1):
        lay(s, head, head.on([(sx * 0.012, 6.782), (sx * 0.12, 6.772), (sx * 0.245, 6.715), (sx * 0.36, 6.700), (sx * 0.44, 6.775), (sx * 0.445, 6.865)], [0.045, 0.075, 0.075, 0.075, 0.085, 0.095]), [0.034, 0.068, 0.064, 0.042, 0.026, 0.008], [0.04, 0.060, 0.055, 0.038, 0.025, 0.008], own=0 if sx < 0 else 1, steps=7)
    return s


def brows(body, head, folk):
    b = folk.get("brows", {})
    thick, tilt = b.get("thick", 1.0), b.get("tilt", 0.0)
    s = Shape(0.0030, 0.002)
    for sx in (-1, 1):
        path = [(0.105, 7.415), (0.20, 7.470), (0.34, 7.525), (0.47, 7.500), (0.565, 7.425)]
        path = [(sx * x, y + tilt * (x - 0.3) * 0.25) for x, y in path]
        lay(s, head, head.on(path, [0.030, 0.045, 0.040, 0.030, 0.02]), np.array([0.034, 0.052, 0.046, 0.034, 0.008]) * thick, np.array([0.03, 0.045, 0.04, 0.03, 0.01]) * (0.6 + 0.4 * thick), own=0 if sx < 0 else 1, steps=6)
    return s


def hair_line(base):
    """> 0 where hair grows on the plain head, decimetres from its edge."""
    x, y, z = base.T
    low = np.interp(z, [-0.4, 0.0, 0.25, 0.44, 0.60, 0.78, 0.98, 1.18, 1.45], [6.72, 6.88, 7.02, 7.32, 7.42, 7.62, 7.80, 7.88, 7.93])
    return (y - low) * 0.8


def beard_line(base):
    """> 0 where the big beard grows."""
    x, y, z = np.abs(base[:, 0]), base[:, 1], base[:, 2]
    high = np.interp(x, [0.0, 0.10, 0.20, 0.30, 0.42, 0.55, 0.66, 0.74], [6.46, 6.47, 6.55, 6.72, 6.70, 6.80, 7.02, 7.30])
    d = np.minimum(high - y, y - 5.98)
    return np.minimum(d, z - 0.40)


def on_the_skin(paper, folk):
    """The skin under hair and beard is dark: no gap between two locks shows it."""
    base = np.stack([paper.x, paper.y, paper.z], 1)
    if folk["hair"]["cut"] != "bald":
        some = paper.head & ((np.abs(paper.x) < 0.735) | (paper.y > 7.44))
        paper.sign[some] = np.maximum(paper.sign[some], hair_line(base[some]) - (0.13 if folk["hair"]["cut"] == "coils" else 0.03))
    if "beard" in folk and folk["beard"].get("only") != "lip":
        some = paper.head | (paper.y > 5.7)
        paper.sign[some] = np.maximum(paper.sign[some], beard_line(base[some]))


def cap(body, head, f, lift, comb, line=hair_line, wave=0.0):
    """Hair cut out of the skull like a cap: one big closed shape whose edge is the hair line. lift(base) decimetres off the skin; comb(base) -> (way along the locks, distance to the nearest groove, number of the lock)."""
    from ink_wear import finer
    from ppl_wear import hem
    skin = f.tri[f.part == "head"]
    base = body.base.points
    some = (line(base)[skin].max(1) > -0.12) & (np.abs(base[skin][:, :, 0]).max(1) < 0.80)
    i, back = np.unique(skin[some], return_inverse=True)
    net = Net(body.rest[i], back.reshape(-1, 3), np.zeros((len(i), 1)))
    net.color[:, :3] = base[i]
    net = finer(finer(net))
    ears = np.abs(net.color[:, 0]) < 0.745
    edge = lambda c: line(c[:, :3]) + wave * np.abs(np.sin(comb(c[:, :3])[2] * np.pi)) - np.where((np.abs(c[:, 0]) < 0.74) | (c[:, 1] > 7.44), 0, 9)
    # the net is cut where the line is 0
    d = edge(net.color)
    net.uv[:, 0] = d
    net = net.cut(d)
    b = net.color[:, :3].copy()
    d = np.maximum(net.uv[:, 0], 0)
    n = net.smooth_normals()
    round_ = np.sqrt(np.clip(d / 0.10, 0, 1) * (2 - np.clip(d / 0.10, 0, 1)))
    out = 0.018 + lift(b, round_)
    net.p = net.p + n * out[:, None] * body.scale * 0.1
    net.color = np.concatenate([b, np.ones((len(b), 1))], 1)
    net = light(net, 5200)
    # every triangle belongs to the top or to a side: there the net is parted
    b = net.color[:, :3]
    side = comb(b[net.tris].mean(1))[3]
    u, back = np.unique(net.tris.ravel() * 2 + np.repeat(side, 3), return_inverse=True)
    tris = back.reshape(-1, 3)
    net = net.each(lambda a: a[u // 2])
    net.tris = tris
    way, k, metres = comb(net.color[:, :3], u % 2)[4]
    # where the locks run together no triangle may count several of them: it would crumble
    kk = k[net.tris]
    bad = np.flatnonzero(kk.max(1) - kk.min(1) > 1.2)
    n0, own_ = len(net.p), net.tris[bad].ravel()
    net = net.each(lambda a: np.concatenate([a, a[own_]]))
    net.tris = net.tris.copy()
    net.tris[bad] = n0 + np.arange(len(own_)).reshape(-1, 3)
    way, metres = np.concatenate([way, way[own_]]), np.concatenate([metres, metres[own_]])
    k = np.concatenate([k, np.repeat(np.floor(np.median(kk[bad], 1)) + 0.5, 3)])
    net.uv2, net.uv = np.stack([way, k], 1), np.stack([metres, np.zeros(len(k))], 1)
    net.color = np.tile([0.0, 1.0, 0.5, 1.0], (len(net.p), 1))       # red 0: UV2.y counts the locks, UV.x says how wide one is
    return net


def slick(body, head, f, folk):
    """Combed back with oil: a wave over the brow, a parting on his left, broad smooth locks to the nape."""
    part = 0.30                                          # x of the parting

    def comb(b, side=None):
        x, y, z = b.T
        a = np.arctan2(x, np.maximum(y - 7.05, 0.05))    # over the top: from the brow to the nape
        many = 9.0
        k = a * many / np.pi * 2 + 0.5
        top_way = np.clip((1.42 - z) / 2.0 + np.clip(7.9 - y, 0, 1) * 0.3 * (z < 0.3), 0, 1)
        gap = np.abs(k - np.round(k)) / many * np.pi / 2 * 0.09
        own = np.round(k) + 40
        # the sides are combed back and a little down
        q = (y + 0.30 * (z - 0.4)) * 5.5
        gs = np.abs(q - np.round(q)) / 5.5 * 0.1
        s = smooth(0.50, 0.62, np.abs(x)) * smooth(8.1, 7.85, y)
        own_side = (s > 0.5).astype(int) if side is None else side
        run = np.where(own_side == 1, np.clip((1.05 - z) / 1.3, 0, 1), top_way), np.where(own_side == 1, q + 7, k + 40), np.where(own_side == 1, 0.1 / 5.5, np.pi / 2 * 0.09 / many * 1.0)
        return np.where(s > 0.5, np.clip((1.05 - z) / 1.3, 0, 1), top_way), np.where(s > 0.5, gs, gap), np.where(s > 0.5, np.round(q) + 7, own), own_side, run

    def lift(b, r):
        x, y, z = b.T
        way, gap, own = comb(b)[:3]
        top = smooth(7.75, 8.15, y)
        wave_ = np.exp(-((x + 0.10) / 0.46) ** 4) * smooth(0.35, 1.15, z) * smooth(7.72, 7.98, y)
        up = 0.05 + 0.07 * top + 0.36 * wave_
        up = up - 0.06 * np.exp(-((x - part) / 0.035) ** 2) * top * smooth(0.0, 0.5, z)
        groove = np.exp(-(gap / 0.0016) ** 2) * 0.030 * (0.5 + 0.5 * top)
        return (up - groove) * r
    return cap(body, head, f, lift, comb, wave=0.030)


def curls(body, head, folk):
    """A crown of curls: each a fat comma, high on top, short at the sides. Few and big: a drawing has no single hairs."""
    s = Shape(0.0070, 0.002)
    chance = np.random.default_rng(5)
    centre = np.array([0.0, 7.52, 0.52])
    n = 100
    for k in range(n):
        h = 1 - 2 * (k + 0.5) / 170
        a = k * 2.399963
        d = np.array([np.sqrt(1 - h * h) * np.cos(a), h, np.sqrt(1 - h * h) * np.sin(a)])
        root = head.over(centre + d, 0.0)[0]
        if hair_line(root[None])[0] < 0.03 or abs(root[0]) > 0.745:
            continue
        top = float(smooth(7.55, 8.25, root[1]))
        big = (0.115 + 0.060 * top) * chance.uniform(0.9, 1.15)
        side = unit(np.cross(d, [0.3, 0.2, 1.0]) * (1 if chance.random() < 0.7 else -1) + chance.normal(size=3) * 0.25)
        up = unit(d + [0, 0.35 * top, 0.0])
        pts = [root + up * (0.02 + 0.10 * top), root + up * (0.10 + 0.24 * top) + side * big * 0.35, root + up * (0.13 + 0.30 * top) + side * big * 1.15, root + up * (0.04 + 0.20 * top) + side * big * 1.75]
        lay(s, head, pts, [big * 0.95, big * 1.05, big * 0.80, big * 0.30], [big * 0.95, big * 1.05, big * 0.80, big * 0.30], steps=3)
    return s


def split(shape, net):
    """Every triangle knows two locks: the one it belongs to and the one that may lie over it. The shader draws the seam where both are equally near: a clean line through the triangles, not along them.

    uv2 = [where along the first, how much nearer it is than the second, metres], uv.x = where along the second, color blue and alpha = their numbers."""
    own = np.array([lock[5] for lock in shape.locks])
    names, group = np.unique(own, return_inverse=True)
    m = len(names)
    d, t = np.full((len(net.p), m), 9.0), np.zeros((len(net.p), m))
    for k, lock in enumerate(shape.locks):
        some = np.flatnonzero(((net.p > lock[0].min(0) - 0.07) & (net.p < lock[0].max(0) + 0.07)).all(1))
        if len(some):
            a, at = shape._one(lock, net.p[some])
            less = a < d[some, group[k]]
            d[some[less], group[k]], t[some[less], group[k]] = a[less], at[less]
    three = d[net.tris]                                  # [triangle, corner, lock]
    first = three.sum(1).argmin(1)
    rows = np.arange(len(first))
    over = (three - three[rows, :, first][:, :, None]).min(1)
    over[rows, first] = 99.0
    second = over.argmin(1)
    net.n = net.n if net.n is not None else net.smooth_normals()
    key = np.stack([net.tris.ravel(), np.repeat(first, 3), np.repeat(second, 3)], 1)
    u, back = np.unique(key, axis=0, return_inverse=True)
    i, one, two = u.T
    out = net.each(lambda a: a[i])
    out.tris = back.reshape(-1, 3)
    out.uv2 = np.stack([t[i, one], np.clip(d[i, two] - d[i, one], -0.05, 0.05)], 1)
    out.uv = np.stack([t[i, two], np.zeros(len(i))], 1)
    out.color[:, 2], out.color[:, 3] = names[one] * 0.381966 % 1.0, names[two] * 0.381966 % 1.0
    return out


def light(net, want):
    """Fewer triangles; what is left stays where it is."""
    if len(net.tris) <= want:
        return net
    from ppl_thin import thin
    key = hashlib.sha1(net.p.round(7).tobytes() + net.tris.astype(np.int64).tobytes() + b"%d" % want).hexdigest()[:20]
    kept = os.path.join(ppl_data.home(), "thin_%s.npy" % key)
    if os.path.exists(kept):
        t = np.load(kept)
    else:
        t = thin([net.p], net.tris, net.tris, want)[0]
        np.save(kept, t)
    used, back = np.unique(t, return_inverse=True)
    uv2 = getattr(net, "uv2", np.zeros((len(net.p), 2)))[used]
    net.n = net.smooth_normals()
    net = net.each(lambda a: a[used])
    net.tris, net.uv2 = back.reshape(-1, 3), uv2
    return net


def big_light(net, much, reach=0.035):
    """The light sees the mass and not each lock: normals lean towards those of the whole shape."""
    n = net.n if net.n is not None else net.smooth_normals()
    big = np.zeros_like(n)
    for a in range(0, len(n), 800):
        d = ((net.p[a:a + 800, None] - net.p[None]) ** 2).sum(-1)
        big[a:a + 800] = np.exp(-d / (2 * reach ** 2)) @ n
    net.n = unit(n * (1 - much) + unit(big) * much)
    return net


def scale_line(net, much):
    net.color[:, 1] = much
    return net


def big_shape(shape, body, head, want, moves=None):
    return dress(split(shape, light(shape.net(), want)), head, moves)


def all_of(body, folk, moves, f):
    head = Head(body, f)
    face, hair = [], []
    cut = folk["hair"]["cut"]
    face.append((scale_line(big_shape(brows(body, head, folk), body, head, 800, moves), 0.35), "brow"))
    if folk.get("beard", {}).get("only") == "lip":
        face.append((scale_line(big_shape(moustache(body, head, folk), body, head, 1400, moves), 0.6), "beard"))
    elif "beard" in folk:
        face.append((big_light(big_shape(beard_big(body, head, folk), body, head, 5600, moves), 0.72), "beard"))
    if cut == "slick":
        hair.append((dress(slick(body, head, f, folk), head), "hair"))
    elif cut == "coils":
        hair.append((big_light(big_shape(curls(body, head, folk), body, head, 8000), 0.35), "hair"))
    for net, kind in face + hair:
        print("   ", kind, len(net.tris))
    return {"face": face, "hair": hair}
