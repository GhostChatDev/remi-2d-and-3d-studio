"""Hair, beards, moustaches and brows as a few big locks of clay, each a closed shape, rooted under a closed mass. Nothing is cut out of paper."""
import numpy as np

import ppl_atlas
import ppl_hair
import ppl_paint
from ppl_body import BONE
from shapes import Piece, lock, smooth, unit, weights

HEAD = {"head": 1.0}


class Head:
    """Places on the plain head -> places, normals and moves of this very head, in metres of the rest pose."""

    def __init__(self, body, moves):
        b = body.base
        self.body, self.moves = body, moves
        skin = np.unique(b.faces["body"])
        q = b.points[skin]
        nose_mouth = (np.abs(q[:, 0]) < 0.36) & (q[:, 1] > 6.35) & (q[:, 1] < 6.95) & (q[:, 2] < 1.02)       # what lies inside the mouth and the nose
        some = skin[(q[:, 1] > 5.9) & (np.abs(q[:, 0]) < 0.9) & ~nose_mouth]
        self.i, self.q = some, b.points[some]
        self.skull = ppl_hair.Skull(body)
        self.k = body.scale * 0.1                        # metres for a decimetre of the source

    def near(self, q, flat=False):
        d = ((self.q - q) ** 2 * ([1, 1, 0.02] if flat else [1, 1, 1])).sum(1)
        if flat:
            d = d + 9 * (self.body.plain_n[self.i][:, 2] < 0.1)
        k = np.argsort(d)[:5]
        w = 1 / (d[k] + 1e-4)
        return self.i[k], w / w.sum()

    def on(self, q, high=0.0, flat=False):
        i, w = self.near(np.asarray(q, float), flat)
        n = unit(w @ self.body.n[i])
        p = w @ self.body.rest[i]
        p = p + n * max(0.0, float(((self.body.rest[i] - p) @ n).max()))      # over the round of brow and jaw, not through it
        return p + n * high, n, {k: w @ m[i] for k, m in self.moves.items()}

    def face(self, x, y, high=0.0):
        return self.on([x, y, 1.2], high, True)

    def dome(self, d, high):
        """On the round of the skull, in the direction d (source: looks to +z), so many metres off."""
        d = unit(np.asarray(d, float))
        p = self.skull.on(d, np.asarray(high, float) / self.k)
        return self.skull.put(np.atleast_2d(p)).reshape(p.shape), unit(d * [-1, 1, -1])


def mass(head, much, lift, style, colour, want, moves=True, down=None, dense=1.4):
    """A closed layer: the skin itself, raised where `much` is 1 and drawn under the skin where it is 0, so that its border is one clean line."""
    b = head.body
    a = ppl_atlas.atlas()
    m = much
    t = a.tri[(m[a.tri].max(1) > 0.02)]
    tu = a.tri_uv[(m[a.tri].max(1) > 0.02)]
    i, back = np.unique(t, return_inverse=True)
    t = back.reshape(-1, 3)
    p = b.rest[i] + b.n[i] * (-0.0035 + (lift[i] if np.ndim(lift) else lift) * smooth(0.12, 0.9, m[i]) + 0.0035 * smooth(0.05, 0.3, m[i]))[:, None]
    if down is not None:
        p = p + down(b.base.points[i], m[i])
    from hero import planar
    p = planar(p, t, np.full(len(p), 0.8), size=0.02, sharp=0.5, rounds=5, steps=6, snap=0)
    uv = a.uv[tu]
    q = p[t]
    k = np.sqrt(np.linalg.norm(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]), axis=1).sum() / np.abs(np.linalg.det(np.stack([uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]], 1))).sum())
    way = np.tile([0, -1.0, 0.0], (len(p), 1))
    return Piece(p, t, uv * k, b.weight[i], style, colour, way, want=want, dense=dense, moves={n: v[i] for n, v in head.moves.items()} if moves else None, face=1.0)


def brows(head, colour, thick=1.0, high=0.0, stern=0.0):
    """Two bold strokes over the eyes: one long lock over the whole arch, a short one lies on its root, one more on its back."""
    out = []
    arch = lambda u: (0.070 + 0.400 * u, 7.420 + high + 0.075 * np.sin(np.pi * min(u * 0.80 + 0.06, 1)) - 0.045 * u ** 2 - stern * (1 - u) * 0.03)
    for s in (-1, 1):
        for u0, u1, wide, fat, lift in ((0.0, 1.0, 0.0125, 0.0050, 0.0000), (-0.03, 0.46, 0.0135, 0.0050, 0.0022), (0.34, 0.82, 0.0095, 0.0042, 0.0016)):
            pts, ns, mv = [], [], []
            for f in np.linspace(0, 1, 7):
                x, y = arch(u0 + (u1 - u0) * f)
                p, n, m = head.face(x * s, y + (0.012 if lift else 0.0) * (1 - f), -0.0010 + lift + 0.0022 * np.sin(np.pi * min(f + 0.15, 1)) * thick)
                pts.append(p)
                ns.append(n)
                mv.append(m)
            out.append(lock(pts, np.array(ns), wide * thick, fat * thick, weights(1, HEAD)[0], "hair", colour, steps=10, taper=0.66, root=0.72, flip=s < 0, moves={n: (mv[0][n], mv[-1][n]) for n in mv[0]}, dense=2.0, face=1.0))
    return out


def handlebar(head, colour):
    """A moustache that is one bold sign: two thick wings that rise into curled tips."""
    out = []
    lines = [([(0.012, 6.775), (0.13, 6.745), (0.27, 6.685), (0.41, 6.69), (0.505, 6.80), (0.500, 6.90)], 0.0225, 0.0105, 0.0055),
             ([(0.016, 6.735), (0.11, 6.690), (0.24, 6.638), (0.37, 6.650), (0.445, 6.725)], 0.0165, 0.0085, 0.0050),
             ([(0.010, 6.800), (0.10, 6.790), (0.20, 6.750), (0.31, 6.715)], 0.0150, 0.0080, 0.0085)]
    for s in (-1, 1):
        for line, wide, thick, high in lines:
            pts, ns, mv = [], [], []
            for k, (x, y) in enumerate(line):
                f = k / (len(line) - 1)
                p, n, m = head.face(x * s, y, high + 0.006 * np.sin(np.pi * min(f * 1.2, 1)) + 0.008 * f ** 2)
                pts.append(p)
                ns.append(n)
                mv.append(m)
            out.append(lock(pts, np.array(ns), wide, thick, weights(1, HEAD)[0], "hair", colour, steps=10, taper=0.62, root=0.72, flip=s < 0, moves={n: (mv[0][n], (mv[2][n] + mv[-1][n]) / 2) for n in mv[0]}, dense=2.0, face=1.0))
    return out


def full_beard(head, colour, tips, bone, chance):
    """A beard like a carved thing: a mass on cheek and chin, over it three rows of locks that run together in a wedge."""
    b = head.body
    q = b.base.points
    x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
    skin = np.zeros(len(q))
    skin[np.unique(b.faces_body)] = 1
    line = np.interp(x, [0.0, 0.20, 0.30, 0.42, 0.55, 0.66, 0.76], [6.50, 6.50, 6.72, 6.74, 6.90, 7.16, 7.26])
    low = np.interp(x, [0.0, 0.3, 0.5, 0.65, 0.76], [6.12, 6.16, 6.36, 6.66, 6.95])
    zone = smooth(-0.045, 0.075, line - y) * smooth(-0.10, 0.12, y - low) * smooth(0.36, 0.52, z + 0.20 * (x < 0.4)) * skin
    zone *= 1 - (x < 0.34) * (y > 6.44) * smooth(0.98, 0.90, z)      # not inside the mouth
    zone *= smooth(0.0, 0.03, np.hypot(x / 0.285, (y - 6.60) / 0.135) - 0.95)
    lift = 0.0035 + 0.016 * smooth(6.95, 6.55, y) + 0.006 * smooth(0.45, 0.0, x)
    down = lambda q_, m: np.stack([np.zeros(len(q_)), -0.020 * smooth(6.55, 6.30, q_[:, 1]) * m, np.zeros(len(q_))], 1)
    out = [mass(head, zone, lift, "hair", colour, 900, down=down)]
    chin, _, chin_m = head.face(0.0, 6.36)
    f = lambda v: np.asarray(v, float) * [-1, 1, -1]     # source directions -> the rest pose
    end = chin + np.array([0, -0.150, -0.020])

    def W(root_y):
        def w(t):
            W_ = np.zeros((len(t), bone + 1))
            much = np.clip(smooth(0.05, 0.75, t) * smooth(6.95, 6.45, root_y), 0, 1) * 0.9
            W_[:, BONE["head"]], W_[:, bone] = 1 - much, much
            return W_
        return w
    #  x, y of the root, length, width, thickness, off the skin, how far the tip goes to the middle, forward
    rows = []
    for x0, y0, long in ((0.735, 7.22, 0.060), (0.725, 7.06, 0.070), (0.68, 6.90, 0.080), (0.60, 6.74, 0.095)):          # before the ear and along the jaw
        rows.append((x0, y0, long, 0.031, 0.011, 0.001, 0.10, -0.1))
    for x0, y0, long, *z0 in ((0.665, 7.17, 0.062), (0.625, 7.03, 0.068), (0.575, 6.92, 0.072), (0.52, 6.82, 0.080), (0.655, 6.98, 0.075), (0.60, 6.86, 0.082), (0.545, 6.72, 0.090), (0.455, 6.74, 0.082), (0.65, 7.17, 0.066, 0.72), (0.62, 7.09, 0.068, 0.86), (0.64, 7.03, 0.072, 0.76), (0.60, 6.95, 0.076, 0.90), (0.62, 6.88, 0.080, 0.78), (0.58, 6.80, 0.084, 0.90), (0.60, 6.74, 0.090, 0.76)):      # tiles on the cheek
        rows.append((x0, y0, long, 0.031, 0.0095, 0.004, 0.16, 0.05, *z0))
    for x0, y0, long, wide in ((0.50, 6.56, 0.105, 0.034), (0.36, 6.48, 0.125, 0.036), (0.21, 6.42, 0.142, 0.036), (0.07, 6.36, 0.155, 0.036)):
        rows.append((x0, y0, long, wide, 0.016, 0.012, 0.42, 0.10))
    for x0, y0, long, wide in ((0.44, 6.66, 0.090, 0.031), (0.30, 6.545, 0.100, 0.033), (0.15, 6.475, 0.112, 0.034), (0.035, 6.455, 0.120, 0.030)):
        rows.append((x0, y0, long, wide, 0.015, 0.020, 0.35, 0.30))
    for x0, y0, long, wide in ((0.40, 6.30, 0.110, 0.036), (0.24, 6.24, 0.130, 0.038), (0.08, 6.20, 0.140, 0.038)):       # under the chin
        rows.append((x0, y0, long, wide, 0.016, 0.004, 0.45, 0.0))
    for s in (-1, 1):
        for j, (x0, y0, long, wide, thick, high, mid, fore, *z0) in enumerate(rows):
            p, n, m = head.face(x0 * s, y0, high) if y0 > 6.3 and x0 < 0.6 and not z0 else head.on([x0 * s, y0, z0[0] if z0 else np.interp(x0, [0, 0.4, 0.6, 0.76], [1.05, 0.95, 0.72, 0.45]) if y0 > 6.3 else 0.75], high)
            long = long * chance.uniform(0.9, 1.12)
            way = unit(np.array([0, -1.0, 0]) + n * (0.35 + 0.35 * fore) * [1, 0.2, 1])
            in_ = np.array([-(p[0] - end[0]), 0, 0])
            pts = [p - way * 0.006]
            for t in (0.25, 0.5, 0.75, 1.0):
                at = p + way * long * t * (1 - 0.25 * t) + np.array([0, -1.0, 0]) * long * 0.28 * t ** 2 + in_ * mid * t ** 1.5 + n * [1, 0, 1] * 0.012 * np.sin(np.pi * t) + np.array([s * -0.004 * np.sin(5 * t + j), 0, -0.010 * fore * t])
                pts.append(at)
            jaw = {k: (m[k], m[k] * 0.35 + chin_m[k] * 0.65) for k in m}
            out.append(lock(pts, unit(n * [1, 0.25, 1] + [0, 0.05, -0.25]), wide, thick, W(y0), "hair", colour if j % 3 else tips, steps=8, taper=0.72, root=0.55, flip=s < 0, moves=jaw, dense=1.7, face=1.0))
    #  the moustache lies over it
    for line, wide, thick, high in ([(0.015, 6.80), (0.14, 6.765), (0.27, 6.655), (0.36, 6.50), (0.40, 6.36)], 0.030, 0.0125, 0.008), ([(0.02, 6.745), (0.12, 6.715), (0.225, 6.625), (0.30, 6.50)], 0.021, 0.0100, 0.010), ([(0.012, 6.83), (0.12, 6.815), (0.25, 6.735), (0.38, 6.60)], 0.021, 0.0095, 0.010):
        for s in (-1, 1):
            pts, ns, mv = [], [], []
            for k, (x_, y_) in enumerate(line):
                t = k / (len(line) - 1)
                p, n, m = head.face(x_ * s, y_, high + 0.010 * np.sin(np.pi * min(1, t * 0.8)))
                pts.append(p)
                ns.append(n)
                mv.append(m)
            out.append(lock(pts, np.array(ns), wide, thick, weights(1, HEAD)[0], "hair", tips, steps=9, taper=0.6, root=0.7, flip=s < 0, moves={k: (mv[0][k], mv[-1][k]) for k in mv[0]}, dense=1.8, face=1.0))
    return out, (chin + [0, 0.01, 0.0], end)


def scalp_zone(body, back=0.0, burns=1.0, soft=0.10):
    q = body.base.points
    s = ppl_hair.scalp(q, back, 0.0, burns)
    out = smooth(-soft * 0.4, soft, s)
    out[(q[:, 1] < 6.4) | (np.abs(q[:, 0]) > 0.83)] = 0
    ear = (np.abs(q[:, 0]) > 0.69) & (q[:, 1] > 6.75) & (q[:, 1] < 7.47) & (q[:, 2] < 0.62) & (q[:, 2] > -0.1)
    out[ear] = 0
    keep = np.zeros(len(q))
    keep[np.unique(body.base.faces["body"])] = 1
    return out * keep


def swept(head, colour, tips, chance):
    """Oiled hair combed back in broad bands, with a wave over the forehead."""
    b = head.body
    zone = scalp_zone(b, 0.03, 0.8)
    out = [mass(head, zone, 0.007, "hair", colour, 700, moves=False)]
    front = unit(np.array([0, 0.62, 1.0]))
    up = unit(np.array([0, 1.0, 0]) - front * front[1])
    side = np.cross(up, front)
    for layer, (step_, v0, v1, high, wide, thick) in enumerate(((15.5, None, 2.75, 0.008, 0.043, 0.0125), (21.0, None, 1.85, 0.0145, 0.044, 0.0130))):
        us = np.arange(-108 + layer * 9, 109 - layer * 9, step_)
        for j, u in enumerate(us):
            r = np.radians(u + chance.normal(0, 1.2))
            d = lambda v: np.cos(v)[:, None] * front + np.sin(v)[:, None] * (np.cos(r) * up + np.sin(r) * side)
            v = np.linspace(0.02, 2.75, 60)
            _, plain = head.skull.look(d(v))
            line = ppl_hair.scalp(plain, 0.03, 0.0, 0.8)
            start = v[np.argmax(line > 0.01)] - 0.02
            stop = min(v1 + 0.12 * chance.normal(), v[len(v) - 1 - np.argmax(line[::-1] > 0.0)])
            if stop - start < 0.5:
                continue
            vv = np.linspace(start, stop, 8)
            t = np.linspace(0, 1, 8)
            wave = 0.022 * np.exp(-((t - 0.20) / 0.17) ** 2) * np.exp(-(u / 62) ** 2) * (1.0 if layer else 0.75)
            h = high + wave + 0.004 * (j % 2) - 0.012 * smooth(0.12, 0, t) - 0.006 * smooth(0.8, 1, t)
            p, n = head.dome(d(vv), h)
            swing = 0.004 * np.sin(np.pi * 2 * t + j)
            p = p + np.cross(n, unit(np.gradient(p, axis=0))) * swing[:, None]
            out.append(lock(p, n, wide * (1.0 - 0.15 * abs(u) / 108), thick, weights(1, HEAD)[0], "hair", tips if (j + layer) % 3 == 0 else colour, steps=11, taper=0.42, root=0.62, flip=j % 2 == 0, dense=1.5, face=1.0))
    for s in (-1, 1):                                    # before the ear
        for k, (x, y, long) in enumerate(((0.735, 7.42, 0.040), (0.72, 7.30, 0.034))):
            p, n, _ = head.on([x * s, y, 0.72], 0.002)
            pts = [p + np.array([0, -long * t, -0.004 * t]) + n * 0.003 * np.sin(np.pi * t) for t in np.linspace(0, 1, 4)]
            out.append(lock(pts, n, 0.022, 0.007, weights(1, HEAD)[0], "hair", colour, steps=6, taper=0.8, root=0.7, flip=s < 0, dense=1.7, face=1.0))
    return out, zone


def curls(head, colour, tips, chance, count=58):
    """A crown of big curls: every one a fat comma of clay that turns over itself."""
    b = head.body
    zone = scalp_zone(b, 0.0, 0.5)
    out = [mass(head, zone, 0.020 + 0.0 * zone, "hair", colour, 700, moves=False)]
    g = (1 + 5 ** 0.5) / 2
    k = np.arange(count * 4)
    d = np.stack([np.cos(2 * np.pi * k / g) * np.sqrt(1 - (1 - 2 * (k + .5) / len(k)) ** 2), 1 - 2 * (k + .5) / len(k), np.sin(2 * np.pi * k / g) * np.sqrt(1 - (1 - 2 * (k + .5) / len(k)) ** 2)], 1)
    _, plain = head.skull.look(d)
    line = ppl_hair.scalp(plain, 0.0, 0.0, 0.5)
    some = np.flatnonzero((line > 0.035) & (plain[:, 1] > 6.65) & ~((np.abs(plain[:, 0]) > 0.69) & (plain[:, 1] < 7.42) & (plain[:, 2] < 0.65) & (plain[:, 2] > -0.12)))
    crown = unit(np.array([0.10, 0.95, -0.25]))
    for j in some:
        o = d[j]
        low = smooth(7.9, 6.9, plain[j, 1])
        r = (0.0235 - 0.006 * low) * chance.uniform(0.85, 1.25)
        base, n = head.dome(o, 0.008 - 0.004 * low)
        away = unit(o - crown * (o @ crown) + chance.normal(0, 0.45, 3))
        t = unit(away * [-1, 1, -1] - n * ((away * [-1, 1, -1]) @ n))
        t = unit(t + np.array([0, -0.45, 0]) * low)
        s = np.cross(n, t) * chance.choice([-1, 1])
        th = np.linspace(-0.35, 5.0 - 0.9 * low, 11)     # up, over, and in under itself
        shrink = np.linspace(1.0, 0.42, 11)
        p = base + (n * (np.sin(th) + 0.25)[:, None] + t * (1 - np.cos(th))[:, None]) * (r * shrink)[:, None] + s * (np.linspace(0, 1, 11) * r * 1.1)[:, None]
        mid = base + t * r + n * r * 0.3 + s * r * 0.5
        out.append(lock(p, unit(p - mid), 0.036 * (1 - 0.18 * low) * chance.uniform(0.9, 1.2), 0.0120, weights(1, HEAD)[0], "hair", tips if chance.random() < 0.30 else colour, steps=9, taper=0.66, root=0.85, flip=bool(chance.integers(0, 2)), dense=1.3, simple=True, face=1.0))
    return out, zone


# Every style: (head, its line of data, chance, number of the next bone) -> pieces, darkness of the skin under it or None, [(place, tip)] of what sways
def _beard(head, d, chance, bone):
    out, sway = full_beard(head, d["colour"], d["tips"], bone, chance)
    q = head.body.base.points
    return out, ppl_paint.beard_zone(q[:, 0], q[:, 1], q[:, 2], None) * (np.abs(q[:, 0]) < 0.9) * smooth(0.36, 0.52, q[:, 2] + 0.20 * (np.abs(q[:, 0]) < 0.4)) * 0.45, sway


STYLES = {
    "full_beard": _beard,
    "curls": lambda head, d, chance, bone: curls(head, d["colour"], d["tips"], chance, d.get("count", 58)) + (None,),
    "swept": lambda head, d, chance, bone: swept(head, d["colour"], d["tips"], chance) + (None,),
    "handlebar": lambda head, d, chance, bone: (handlebar(head, d["colour"]), None, None),
    "brows": lambda head, d, chance, bone: (brows(head, d["colour"], d.get("thick", 1.0), d.get("high", 0.0), d.get("stern", 0.0)), None, None),
}


def groom(body, folk, moves, bones):
    """All hair of a person, folk["hair"] = [{"style": one of STYLES, ...}] -> pieces, darkness of the skin under it per point, extra bones, what sways."""
    head = Head(body, moves)
    body.faces_body = body.base.faces["body"]
    chance = np.random.default_rng(len(folk["name"]) * 7 + 2)
    under = np.zeros(len(body.rest))
    out, extra, sway = [], [], []
    for d in folk.get("hair", []):
        some, dark, loose = STYLES[d["style"]](head, d, chance, bones + len(extra))
        out += some
        if dark is not None:
            under = np.maximum(under, dark)
        if loose is not None:
            a, b = loose
            extra.append((d["style"], 0, a))
            sway.append({"name": d["style"], "parent": "head", "place": a.tolist(), "tip": b.tolist(), "stiff": d.get("stiff", 0.30)})
    return out, under, extra, sway
