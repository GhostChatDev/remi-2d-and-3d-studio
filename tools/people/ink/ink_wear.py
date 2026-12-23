"""Clothes for ink and light: few big shapes, every edge one clean line, folds and trims drawn, nothing worn inside of something else.

Cut from the suit of the source, but smoothed to the shape a tailor would draw; cuffs, guards and gloves are turned like a pot; the skirt is a net that the shader hangs over the legs.
Places in the cloth picture: a leg is [angle, height 0..3] in the lower left quarter, the trunk [angle, height 2.6..7.4] in the upper half, everything turned [around, along] in the lower right quarter.
"""
import numpy as np
from PIL import Image

import ink_paint
from ink_base import BONE, SIZE, arm_dir, crotch, kept, relax, smooth, unit, with_help
from ink_paint import REACH, curve, in_shape, off_line
from ink_shape import Shape
import ppl_atlas
import ppl_body
import ppl_wear
from ppl_net import Net, join
from ppl_wear import PIECES, Places, around, box

CLOTH = 1024
LEG, TRUNK, TURNED = (0.0, 0.5, 0.5, 1.0), (0.0, 0.0, 1.0, 0.5), (0.5, 0.5, 1.0, 1.0)


def under_belt(at, one, p):
    """Metres over the middle of the belt that is worn over this piece."""
    high, dip = one["belt"]
    return p[:, 1] - np.interp(high, range(9), at.y) - dip * p[:, 2]


def inside(at, one, p, w):
    """> 0 where a piece covers the body. "hole" = the arm hole of a vest as one smooth curve: [[height, metres from the middle], ...]"""
    if "belt" in one:                                    # cloth ends behind the belt: legs below it, a vest above it
        d = inside(at, {k: v for k, v in one.items() if k != "belt"}, p, w)
        return np.minimum(d, under_belt(at, one, p) * (1 if "hole" in one else -1) + 0.004)
    if "hole" not in one:
        return ppl_wear.inside(at, one, p, w)
    d = ppl_wear.inside(at, {k: v for k, v in one.items() if k not in ("arm", "strap")}, p, w)
    h = at.height(p)
    a, b = np.array(one["hole"]).T
    side = np.where(h < a[0], 0.30, np.interp(h, a, b)) - np.abs(p[:, 0])
    return np.where((at.on_arm(w) > 0.5) & (h < 5.25), -1.0, np.minimum(d, side))


def finer(net):
    """Every triangle in four."""
    e = np.sort(np.concatenate([net.tris[:, [0, 1]], net.tris[:, [1, 2]], net.tris[:, [2, 0]]]), 1)
    u, back = np.unique(e, axis=0, return_inverse=True)
    back = back.reshape(3, -1).T + len(net.p)
    out = net.each(lambda a: np.concatenate([a, (a[u[:, 0]] + a[u[:, 1]]) / 2]))
    a, b, c = net.tris.T
    x, y, z = back.T
    out.tris = np.concatenate([np.stack(t, 1) for t in ((a, x, z), (x, b, y), (z, y, c), (x, y, z))])
    return out


def one_leg(body, p, w):
    """Below the crotch cloth of the left leg never listens to the right one."""
    w = w.copy()
    c = crotch(body)
    low = smooth(c + 0.10, c + 0.01, p[:, 1])
    for mine, other in (((19, 20, 21, 22), (23, 24, 25, 26)), ((23, 24, 25, 26), (19, 20, 21, 22))):
        some = p[:, 0] * (1 if mine[0] == 23 else -1) > 0
        away = w[:, other].sum(1) * low * some
        w[:, other] *= (1 - low * some)[:, None]
        w[:, mine[0]] += away
        # and below the crotch it hangs on the leg alone: no web between two legs that part
        own = smooth(c, c - 0.09, p[:, 1]) * some
        w[:, mine[0]] += w[:, :5].sum(1) * own
        w[:, :5] *= (1 - own)[:, None]
    seat = smooth(0.075, 0.015, np.abs(p[:, 0])) * smooth(c - 0.03, c + 0.03, p[:, 1]) * smooth(c + 0.22, c + 0.08, p[:, 1])
    w *= (1 - seat)[:, None]                             # the seam between the legs stays with the hips
    w[:, 0] += seat
    return w


def clear(body, net, n, least, rounds=6):
    """At least so far from the skin of the same limb; what one place is pushed, its neighbours are nearly too."""
    skin, normal = body.rest[body.skin_points], body.skin_normals
    ws = body.weight27[body.skin_points]
    limb = lambda w: np.stack([w[:, :5].sum(1) + w[:, 19] + w[:, 23], w[:, 5:12].sum(1), w[:, 12:19].sum(1), w[:, 19:23].sum(1), w[:, 23:27].sum(1)], 1)
    ls, ln = limb(ws), limb(net.w)
    push = np.zeros(len(net.p))
    order = np.argsort(net.p[:, 1])
    for i in range(0, len(order), 300):                  # slice after slice, each only against the skin at its height
        at = order[i:i + 300]
        q = net.p[at]
        some = np.flatnonzero((skin[:, 1] > q[:, 1].min() - 0.09) & (skin[:, 1] < q[:, 1].max() + 0.09))
        if len(some) < 6:
            some = np.arange(len(skin))
        same = ln[at] @ ls[some].T
        far = ((q[:, None] - skin[some][None]) ** 2).sum(-1) + np.where(same > 0.25, 0, 9.0)
        k = some[np.argpartition(far, 5, axis=1)[:, :5]]
        gap = np.einsum("nkc,nkc->nk", q[:, None] - skin[k], normal[k])
        push[at] = np.maximum(least - gap.min(1), 0)
    id_ = net.same()
    first = np.unique(id_, return_index=True)[1]
    v = push[first]
    t = id_[net.tris]
    for _ in range(rounds):
        v = np.maximum(relax(v[:, None], t, 1, 0.7)[:, 0], push[first])
    return net.p + n * relax(v[:, None], t, 1, 0.5)[id_, 0][:, None]


def hug(body, net, off, much):
    """Lays a net on the skin, so far off it, and lets it move with that skin: straps."""
    skin, normal = body.rest[body.skin_points], body.skin_normals
    n = net.smooth_normals()
    out = net.p.copy()
    for i in np.flatnonzero(much > 0):
        d = ((skin - net.p[i]) ** 2).sum(1) + np.where(normal @ n[i] > 0.2, 0, 9.0)
        k = np.argpartition(d, 4)[:4]
        w = 1 / (d[k] + 1e-6)
        m = unit((normal[k] * w[:, None]).sum(0))
        gap = ((net.p[i] - skin[k]) @ m * w).sum() / w.sum()
        out[i] -= m * (gap - off) * much[i]
        net.w[i] = net.w[i] * (1 - much[i]) + (body.weight27[body.skin_points[k]] * w[:, None]).sum(0) / w.sum() * much[i]
    return out


def soft(net, rounds, keep=None):
    """The same net, smoothed as one surface even where its pictures are cut."""
    id_ = net.same()
    first = np.unique(id_, return_index=True)[1]
    return relax(net.p[first], id_[net.tris], rounds, 0.6, None if keep is None else keep[first])[id_]


def picture_places(body, at, net):
    """Splits the net where limb and trunk meet and gives every corner its place in the cloth picture."""
    w, p = net.w, net.p
    leg = np.where(p[:, 0] < 0, w[:, 19:23].sum(1), w[:, 23:27].sum(1))
    h = at.height(p)
    on_leg = (h[net.tris].mean(1) < 2.86) & ((leg[net.tris].mean(1) > 0.5) | (p[net.tris][:, :, 1].mean(1) < crotch(body) + 0.01))
    corner = np.zeros((len(net.tris), 3, 2))
    for k in (0, 1, 2):
        some = ~on_leg if k == 0 else on_leg & ((p[net.tris].mean(1)[:, 0] < 0) == (k == 1))
        q = p[net.tris[some]]
        s = {0: 1, 1: -1, 2: 1}[k]
        mid = np.zeros(3) if k == 0 else body.bones[BONE["thigh_l" if k == 1 else "thigh_r"]]
        z = 0.0 if k == 0 else 0.01
        a = np.arctan2((q[..., 0] - mid[0]) * s, -(q[..., 2] - z))          # 0 in front, + to the outside
        a = a[:, :1] + (a - a[:, :1] + np.pi) % (2 * np.pi) - np.pi
        hh = h[net.tris[some]]
        x0, y0, x1, y1 = TRUNK if k == 0 else LEG
        u = np.clip(a / (2 * np.pi) + 0.5, -0.02, 1.02)
        v = (7.4 - hh) / 4.8 if k == 0 else (3.0 - hh) / 3.0
        corner[some] = np.stack([x0 + (x1 - x0) * (0.02 + 0.96 * u), y0 + (y1 - y0) * np.clip(v, 0.002, 0.998)], -1)
    key = np.concatenate([net.tris.reshape(-1, 1), np.round(corner.reshape(-1, 2) * 16384).astype(int)], 1)
    _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True)
    i = net.tris.reshape(-1)[first]
    out = net.each(lambda a: a[i])
    out.tris, out.uv = back.reshape(-1, 3), corner.reshape(-1, 2)[first]
    return out


class Sheet:
    """The cloth picture: lines, thresholds and a second colour, drawn in [angle in half turns -1..1, height by joints]."""

    def __init__(self):
        y, x = np.mgrid[0:CLOTH, 0:CLOTH]
        self.x, self.y = (x + 0.5) / CLOTH, (y + 0.5) / CLOTH
        self.ink = np.full(self.x.shape, -REACH, np.float32)
        self.off = np.zeros(self.x.shape, np.float32)
        self.two = np.full(self.x.shape, -REACH, np.float32)

    def _place(self, part):
        """Numbers of the picture in decimetres or so: around, and height by joints times 4 on a leg, 2 on the trunk."""
        x0, y0, x1, y1 = {"leg": LEG, "trunk": TRUNK, "turned": TURNED}[part]
        some = np.flatnonzero(((self.x >= x0) & (self.x < x1) & (self.y >= y0) & (self.y < y1)).ravel())
        u = (((self.x.ravel()[some] - x0) / (x1 - x0) - 0.02) / 0.96 - 0.5) * 2
        v = (self.y.ravel()[some] - y0) / (y1 - y0)
        if part == "leg":
            return some, u * 2.6, (3.0 - 3.0 * v) * 4.0
        if part == "trunk":
            return some, u * 5.0, (7.4 - 4.8 * v) * 1.7
        return some, u * 1.6, v * 3.2

    def scale(self, part):
        return {"leg": (2.6, 4.0), "trunk": (5.0, 1.7), "turned": (1.6, 3.2)}[part]

    def line(self, part, points, wide, taper=(0.0, 0.0), both=False):
        kx, ky = self.scale(part)
        c = curve(np.asarray(points, float) * [kx, ky])
        t = np.linspace(0, 1, len(c))
        w = wide * (taper[0] + (1 - taper[0]) * smooth(0, 0.35, t)) * (taper[1] + (1 - taper[1]) * smooth(1, 0.65, t))
        i, u, v = self._place(part)
        for s in ((1, -1) if both else (1,)):
            d = off_line(u * s, v, c, w)
            self.ink.ravel()[i] = np.maximum(self.ink.ravel()[i], d)

    def shade(self, part, points, much, both=False, soft_=0.06):
        kx, ky = self.scale(part)
        c = curve(np.asarray(list(points) + [points[0]], float) * [kx, ky])[:-1]
        i, u, v = self._place(part)
        for s in ((1, -1) if both else (1,)):
            self.off.ravel()[i] += much * smooth(-soft_, soft_, in_shape(u * s, v, c))

    def band(self, part, low, high, line=0.03, second=True):
        """A border of the second colour between two heights, with a line along it."""
        kx, ky = self.scale(part)
        i, u, v = self._place(part)
        d = np.minimum(v - low * ky, high * ky - v)
        if second:
            self.two.ravel()[i] = np.maximum(self.two.ravel()[i], d)
        for e in (low, high):
            self.ink.ravel()[i] = np.maximum(self.ink.ravel()[i], line - np.abs(v - e * ky))

    def inner(self, low, wide=0.25, mid=-0.5):
        """The inside of a short leg: seen from below when the legs part, so it is one dark shape, without trim and lines."""
        i, u, v = self._place("leg")
        d = np.minimum((wide - np.abs(u / 2.6 - mid)) * 2.6, np.minimum(v - low * 4.0, 2.62 * 4.0 - v))
        self.two.ravel()[i] = np.minimum(self.two.ravel()[i], -d)
        self.ink.ravel()[i] = np.minimum(self.ink.ravel()[i], -d)
        self.off.ravel()[i] -= 2.0 * smooth(-0.03, 0.03, d)

    def strip(self, part, points, wide, line=0.03, both=False):
        """A stripe of the second colour along a path."""
        kx, ky = self.scale(part)
        c = curve(np.asarray(points, float) * [kx, ky])
        i, u, v = self._place(part)
        for s in ((1, -1) if both else (1,)):
            d = off_line(u * s, v, c, np.full(len(c), wide))
            self.two.ravel()[i] = np.maximum(self.two.ravel()[i], d)
            self.ink.ravel()[i] = np.maximum(self.ink.ravel()[i], line - np.abs(d))

    def save(self, path):
        r = 0.5 + 0.5 * np.clip(self.ink / REACH, -1, 1)
        g = 0.5 + 0.5 * np.clip(self.off, -1, 1)
        b = 0.5 + 0.5 * np.clip(self.two / REACH, -1, 1)
        Image.fromarray(np.round(np.stack([r, g, b], -1) * 255).astype(np.uint8)).save(path)


def colour_of(colours, one, key="colour"):
    """The number of a colour of this person; there are twelve. Each is [light, shade]."""
    pair = one[key] if isinstance(one[key], list) else [one[key], one[key]]
    if pair not in colours:
        colours.append(pair)
    return colours.index(pair)


def paint(net, first, second=None, line=1.0):
    """color: red first colour / 15, green width of the line around, blue second colour / 15, alpha free"""
    net.color = np.tile([first / 15, line, (first if second is None else second) / 15, 1.0], (len(net.p), 1))
    return net


def cut_piece(body, at, one, colours):
    net = kept(lambda: cut_net(body, at, one), {k: v for k, v in one.items() if k not in ("draw", "colour", "trim", "ink")}, body.folk["name"], body.folk["targets"])
    paint(net, colour_of(colours, one), colour_of(colours, one, "trim") if "trim" in one else None)
    if one.get("cut", [0])[0] > 1.8:                     # short legs: no line around what stretches between them
        x, y = np.abs(net.p[:, 0]), net.p[:, 1]
        net.color[:, 1] *= 1 - smooth(0.075, 0.045, x) * smooth(crotch(body) + 0.05, crotch(body), y)
    return net


def cut_net(body, at, one):
    net = ppl_wear.suit(body, one["net"])
    net.w = body.weight27[np.unique(ppl_wear.common("tights", 2700, None)[0])] if False else net.w[:, :27]
    net.w = _w27(body, net)
    if one.get("fine", True):
        net = finer(net)
    # a strap lies on the shoulder: only what hangs below is smoothed
    net.p = soft(net, one.get("smooth", 5), smooth(5.2, 5.8, at.height(net.p)) if "hole" in one else None)
    n = net.smooth_normals()
    net.p = net.p + n * (one["loose"] + 0.004)
    net.w = one_leg(body, net.p, net.w)
    y = crotch(body)
    leg = net.w[:, 19:27].sum(1) > 0.3
    gap = 0.004 + 0.030 * smooth(y - 0.01, y - 0.14, net.p[:, 1])               # the legs of a pair of trousers do not touch
    net.p[:, 0] = np.where(leg & (net.p[:, 1] < y - 0.01), np.sign(net.p[:, 0]) * np.maximum(np.abs(net.p[:, 0]), gap), net.p[:, 0])
    if "hole" in one:
        net.p = hug(body, net, 0.007, smooth(5.0, 5.5, at.height(net.p)))
    net.p = clear(body, net, n, 0.005 + 0.003 * one["layer"] + one["loose"] * 0.5)
    if "belt" in one:                                    # a belt draws the cloth in
        net.p -= n * (smooth(0.075, 0.030, np.abs(under_belt(at, one, net.p))) * 0.012)[:, None]
        net.p = clear(body, net, n, 0.003, 2)
    edge = lambda p, w: inside(at, one, p, w)
    net = net.cut(edge(net.p, net.w), edge)
    left, right = net.w[:, 19:23].sum(1) > 0.6, net.w[:, 23:27].sum(1) > 0.6
    low = net.p[:, 1] < y
    net.p[:, 0] = np.where(left & low, np.minimum(net.p[:, 0], -0.004), np.where(right & low, np.maximum(net.p[:, 0], 0.004), net.p[:, 0]))
    if "sole" in one:
        n = net.smooth_normals()
        net.p[:, 1] = np.where(net.p[:, 1] < 0.022, np.where(n[:, 1] < -0.3, -0.002, np.maximum(net.p[:, 1], 0.004)), net.p[:, 1])
        net.p += unit(n * [1, 0, 1] + 1e-9) * (smooth(0.034, 0.012, net.p[:, 1]) * 0.007)[:, None]
    n = net.smooth_normals()
    net = picture_places(body, at, net)
    n = net.smooth_normals()
    rim = np.unique(net.edge())
    net = ppl_wear.hem(net, n, one.get("thick", 0.006))
    k = len(rim)
    if k:                                                # the rim has the tone of the cloth beside it: no crumbs along an edge
        net.n[-2 * k:-k], net.n[-k:] = n[rim], n[rim]
    return net


def _w27(body, net):
    """The old weights again: the suit was made after the helper bones came."""
    first = 27 + len(body.chain)
    w = net.w
    if w.shape[1] == 27:
        return w
    return w[:, :27]


def turned(body, a, b, rings, sides=22, thick=0.006, lap=0.02, weight=None, skin=None, angle0=0.0):
    """A cuff: turned around the line from bone a to bone b. rings: [(place 0..1 from a to b, how far off the skin)], from top to bottom. Always closed, always clean."""
    r = body.bones
    pa, pb = r[BONE[a]], r[BONE[b]]
    d = unit(pb - pa)
    long = np.linalg.norm(pb - pa)
    x = unit(np.cross(d, [0, 0, 1.0]))
    y = np.cross(d, x)
    w27 = body.weight27
    some = (w27[:, BONE[a]] + w27[:, BONE[b]] > 0.6) & np.isin(np.arange(len(w27)), body.skin_points)
    v = body.rest[some] - pa
    s, q = v @ d / long, np.stack([v @ x, v @ y], 1)
    ang, far = np.arctan2(q[:, 1], q[:, 0]), np.linalg.norm(q, axis=1)
    th = np.linspace(0, 2 * np.pi, sides, endpoint=False)

    def size(at):
        out = np.zeros(sides)
        for k, t in enumerate(th):
            da = np.abs((ang - t + np.pi) % (2 * np.pi) - np.pi)
            near = (np.abs(s - at) < 0.05) & (da < 0.45)
            out[k] = far[near].max() if near.any() else np.nan
        out = np.where(np.isnan(out), np.nanmean(out), out)
        for _ in range(4):
            out = np.maximum(out * 0.5 + (np.roll(out, 1) + np.roll(out, -1)) * 0.25, out * 0.9)
        return out * 0.55 + out.mean() * 0.45 + 0.002
    P, S = [], []
    for at_, off in rings:
        R = size(at_) + off
        P.append(pa + d * (at_ * long) + (np.cos(th) * R)[:, None] * x + (np.sin(th) * R)[:, None] * y)
        S.append(at_)
    # it turns in at both ends
    ends = lambda i, way: [pa + d * ((rings[i][0] + way * 0.004 / long) * long) + (np.cos(th) * (size(rings[i][0]) + rings[i][1] - thick * 0.6))[:, None] * x + (np.sin(th) * (size(rings[i][0]) + rings[i][1] - thick * 0.6))[:, None] * y,
                           pa + d * ((rings[i][0] + way * lap / long) * long) + (np.cos(th) * (size(rings[i][0]) - 0.004))[:, None] * x + (np.sin(th) * (size(rings[i][0]) - 0.004))[:, None] * y]
    top, low = ends(0, 1), ends(-1, -1)
    P = [top[1], top[0]] + P + [low[0], low[1]]
    S = [S[0] + 0.01, S[0]] + S + [S[-1], S[-1] - 0.01]
    m = len(P)
    p = np.concatenate([np.concatenate([q, q[:1]]) for q in P])
    c = sides + 1
    i = (np.arange(m - 1)[:, None] * c + np.arange(sides)[None]).reshape(-1, 1)
    t = np.concatenate([i, i + 1, i + c + 1, i, i + c + 1, i + c], 1).reshape(-1, 3)
    f = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    mid = pa + ((p[t[:, 0]] - pa) @ d)[:, None] * d
    if (f * (p[t[:, 0]] - mid)).sum() < 0:
        t = t[:, [0, 2, 1]]
    w = np.zeros((len(p), 27))
    w[:, BONE[weight or a]] = 1
    net = Net(p, t, w)
    net.uv = np.stack([0.5 + 0.5 * (0.02 + 0.96 * np.tile(np.linspace(0, 1, c), m)), 0.5 + 0.5 * np.repeat(np.linspace(0.02, 0.98, m), c)], 1)
    net.n = net.smooth_normals()
    return net


def both_sides(make):
    return join([make("_l"), make("_r")])


def glove(body, side, cell=0.0062):
    """A padded boxing glove: always a fist. Thumb to the front, palm to the body."""
    s = -1.0 if side == "_l" else 1.0
    r = body.bones
    d = arm_dir(s)
    palm = np.array([s * d[1], -s * d[0], 0.0]) * 1.0
    if palm[0] * s > 0:
        palm = -palm
    thumb = np.array([0, 0, -1.0])
    w = r[BONE["hand" + side]]
    k = body.look["hands"] * body.folk["height"] / 1.78 * 1.10
    at = lambda a, b, c: w + (d * a + thumb * b + palm * c) * k
    g = Shape(cell, 0.010)
    # the back of the hand, over the knuckles, down and in again
    g.lock([at(0.012, 0, -0.002), at(0.050, 0, -0.020), at(0.092, 0, -0.018), at(0.122, 0, 0.008), at(0.114, 0, 0.044), at(0.078, 0, 0.054)], np.array([0.040, 0.054, 0.060, 0.058, 0.052, 0.040]) * k, np.array([0.036, 0.040, 0.043, 0.041, 0.036, 0.03]) * k, out=[-palm, -palm, unit(d - palm), d, unit(d + palm), palm], own=0)
    g.lock([at(0.03, 0, 0.012), at(0.08, 0, 0.014)], 0.048 * k, 0.045 * k, out=palm, own=0)
    # the thumb lies along the front
    g.lock([at(0.018, 0.040, 0.004), at(0.050, 0.064, 0.012), at(0.086, 0.066, 0.026), at(0.108, 0.050, 0.040)], np.array([0.026, 0.030, 0.029, 0.018]) * k, own=1)
    net = g.net()
    from ink_hair import light
    net = light(net, 1500)
    ww = np.zeros((len(net.p), 27))
    ww[:, BONE["hand" + side]] = 1
    net.w = ww
    net.uv = np.tile([0.52, 0.52], (len(net.p), 1))
    return net


def skirt(body, at, one, colours):
    """A net of angle and height only; ink_skirt.gdshader hangs it over the legs at every drawing. Points lie where they do in the rest pose, so that boxes and bones are right."""
    rows, cols = one.get("rows", 14), one.get("cols", 64)
    y1, y0 = (np.interp(h, range(9), at.y) for h in (one["cut"][1], one["cut"][0]))
    t = np.concatenate([np.linspace(0, 1, rows), [1.0, 0.93]])              # and a hem that turns in
    lap = np.concatenate([np.zeros(rows), [0.5, 1.0]])
    th = np.linspace(-np.pi, np.pi, cols + 1)
    T, A = np.repeat(t, cols + 1), np.tile(th, len(t))
    p = np.stack([np.sin(A) * 0.2, y1 + (y0 - y1) * T, -np.cos(A) * 0.2], 1)
    c = cols + 1
    i = (np.arange(len(t) - 1)[:, None] * c + np.arange(cols)[None]).reshape(-1, 1)
    tris = np.concatenate([i, i + c + 1, i + 1, i, i + c, i + c + 1], 1).reshape(-1, 3)
    w = np.zeros((len(p), 27))
    w[:, 0] = 1
    net = Net(p, tris, w, np.stack([A / (2 * np.pi) + 0.5, T], 1))
    paint(net, colour_of(colours, one), colour_of(colours, one, "trim"))
    net.uv2 = np.stack([A, np.repeat(lap, c)], 1)
    net.n = np.stack([np.sin(A), 0 * A, -np.cos(A)], 1)
    return net


def wear(body, folk, f):
    """-> [(net, material)], colours, hidden(p, w), the cloth picture"""
    b = body.base
    body.skin_points = np.unique(b.faces["body"])
    body.skin_normals = ppl_body.normals(body.rest, body.base_tris)[body.skin_points]
    at = Places(body)
    colours, nets, extra, cuts = [], [], [], []
    sheet = Sheet()
    belt = [[o["at"], o.get("dip", 0.10)] for o in folk["dress"] if o["piece"] == "belt"]
    for raw in folk["dress"]:
        one = dict(PIECES.get(raw["piece"], {}), **raw)
        if belt and "cut" in one and one["cut"][0] < belt[0][0] < one["cut"][1] + 0.3:
            one["belt"] = belt[0]
        kind = one["piece"]
        if kind == "skirt":
            extra.append((skirt(body, at, one, colours), "skirt"))
            cuts.append(dict(one, net="tights", cut=[one["cut"][0] + 0.55, one["cut"][1]], slit=0))
        elif kind == "belt":
            base = ppl_wear.suit(body, "tights")
            base.w = base.w[:, :27]
            base.p = soft(base, 6)
            base.p = clear(body, base, base.smooth_normals(), 0.010 + one.get("out", 0.0))
            trunk = base.only(at.on_arm(base.w)[base.tris].max(1) < 0.2)
            h = np.interp(one["at"], range(9), at.y)
            d = trunk.p[:, 1] - h - one.get("dip", 0.10) * trunk.p[:, 2]
            ring = around(body, at, trunk, d, one["high"], one.get("thick", 0.012))
            ring.uv = np.zeros((len(ring.p), 2)) + 0.01
            nets.append(paint(ring, colour_of(colours, one)))
            front = ring.p[ring.p[:, 2].argmin()]
            w = np.zeros(27)
            w[0], w[1] = 0.6, 0.4
            if "buckle" in one:
                turn = np.array([[-1.0, 0, 0], [0, 1.0, 0], [0, 0, -1.0]])
                k = one.get("buckle_size", 1.0)
                for size, col, z in ((np.array([0.050, one["high"] * 0.66, 0.014]) * [k, 1, 1], "buckle", 0.0), (np.array([0.030 * k, one["high"] * 0.36, 0.012]), "colour", 0.010)):
                    x = box(body, np.array([0.0, front[1], front[2] + 0.004 - z]), size, turn, w, 0.3)
                    x.uv = np.zeros((len(x.p), 2)) + 0.01
                    nets.append(paint(x, colour_of(colours, one, col), line=0.8))
        elif kind == "guards":
            top, low = one["from"], one["to"]
            def guard(s):
                k = np.linspace(low, top, 7)
                o = one["off"]
                g = turned(body, "farm" + s, "hand" + s, [(x, o + 0.003 * np.sin(i / 6 * np.pi)) for i, x in enumerate(k)])
                g.w = _farm(g, s, len(g.p))
                return paint(g, colour_of(colours, one))
            nets.append(both_sides(guard))
            for x in one.get("straps", []):
                nets.append(both_sides(lambda s: _strap(body, s, x, one, colours)))
        elif kind == "cuffs":
            def cuff(s):
                a, e = one["limb"]
                g = turned(body, a + s, e + s, [(x, one["off"] + o) for x, o in one["rings"]], sides=24)
                return paint(g, colour_of(colours, one))
            nets.append(both_sides(cuff))
        elif kind == "mitts":
            for s in ("_l", "_r"):
                nets.append(paint(glove(body, s), colour_of(colours, one)))
                nets[-1].color[:, 3] = 0.5               # polished leather
                g = turned(body, "farm" + s, "hand" + s, [(0.74, 0.010), (0.80, 0.013), (0.90, 0.013), (1.0, 0.016), (1.06, 0.012)])
                g.w[:, :] = 0
                hand = smooth(0.72, 1.0, np.repeat([0.74, 0.74, 0.74, 0.8, 0.9, 1.0, 1.06, 1.06, 1.06], 23))
                g.w[:, BONE["hand" + s]], g.w[:, BONE["farm" + s]] = hand, 1 - hand
                nets.append(paint(g, colour_of(colours, one, "cuff")))
        else:
            nets.append(cut_piece(body, at, one, colours))
            cuts.append(one)
        for how in one.get("draw", []):
            getattr(sheet, how[0])(*how[1:-1], **how[-1])
    mitts = any(o["piece"] == "mitts" for o in folk["dress"])
    guards = [o for o in folk["dress"] if o["piece"] == "guards"]

    def hidden(p, w):
        d = np.full(len(p), -1.0)
        for one in cuts:
            d = np.maximum(d, inside(at, dict(one, sole=0), p, w) - 0.03)
        arm, on = at.along(p), at.on_arm(w)
        for g in guards:
            d = np.maximum(d, np.where(on > 0.5, np.minimum(arm - 1 - g["from"], 1 + g["to"] - arm) * 0.27 - 0.012, -1))
        if mitts:
            d = np.maximum(d, np.where(on > 0.5, (arm - 1.80) * 0.27, -1))
        return d
    net = join(nets)
    out = []
    if net is not None:
        net.w = with_help(body, net.p, net.w)
        out.append((net, "cloth"))
    for x, kind in extra:
        w = np.zeros((len(x.p), body.weight.shape[1]))
        w[:, :27] = x.w
        x.w = w
        out.append((x, kind))
    return out, colours, hidden, sheet


def _farm(g, s, n):
    w = np.zeros((n, 27))
    w[:, BONE["farm" + s]] = 1
    return w


def _strap(body, s, x, one, colours):
    g = turned(body, "farm" + s, "hand" + s, [(x - 0.055, one["off"] + 0.001), (x - 0.045, one["off"] + 0.0085), (x + 0.045, one["off"] + 0.0085), (x + 0.055, one["off"] + 0.001)], thick=0.003, lap=0.004)
    g.w = _farm(g, s, len(g.p))
    return paint(g, colour_of(colours, one, "strap"), line=0.6)
