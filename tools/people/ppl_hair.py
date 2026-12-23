"""Hair: the picture of strands that everybody shares, and (below) cuts made of strips, shells and braids."""
import numpy as np
from PIL import Image, ImageDraw

import ppl_body
from ppl_body import BONE
from ppl_net import Net, join

## Strips of the picture, 1024 x 512: name -> x0, y0, x1, y1 as shares. Roots are at the top.
PLACES = {"full": (0.000, 0.0, 0.125, 0.86), "thick": (0.125, 0.0, 0.250, 0.86), "loose": (0.250, 0.0, 0.375, 0.86), "thin": (0.375, 0.0, 0.500, 0.86), "wisp": (0.500, 0.0, 0.625, 0.86),
          "curl": (0.625, 0.0, 0.750, 0.86), "braid": (0.750, 0.0, 0.875, 0.86), "coil": (0.875, 0.0, 1.0, 0.86), "lash": (0.0, 0.875, 0.25, 1.0)}


def picture(seed=5, more=3):
    """Every strand is drawn by itself: its tone, its number, its place."""
    chance = np.random.default_rng(seed)
    w, h = 1024, 512
    tone, own, cover = (Image.new("L", (w * more, h * more), v) for v in (90, 128, 0))
    layers = [ImageDraw.Draw(i) for i in (tone, own, cover)]

    def strand(x, y, wide, shade, number):
        n = len(x)
        for k in range(n - 1):
            t = 1 - 0.8 * max(0.0, (k / (n - 1) - 0.55) / 0.45)
            line = [(x[k] * more, y[k] * more), (x[k + 1] * more, y[k + 1] * more)]
            for d, v in zip(layers, (shade, number, 255)):
                d.line(line, fill=int(v), width=max(1, int(round(wide * t * more))))
    t = np.linspace(0, 1, 18)
    for name, count, wide, spread in (("full", 620, 2.0, 0.0), ("thick", 330, 1.7, 0.35), ("loose", 170, 1.45, 0.6), ("thin", 85, 1.25, 0.8), ("wisp", 34, 1.1, 1.0)):
        x0, y0, x1, y1 = PLACES[name]
        left, wide_ = x0 * w + 4, (x1 - x0) * w - 8
        for i in np.argsort(chance.random(count)):
            root = chance.random()
            if name == "full":                           # no hole in it, to the very edge
                x = left - 4 + (wide_ + 8) * root + 3 * np.sin(t * chance.uniform(3, 8) + chance.uniform(0, 6))
                y = (y0 + (y1 - y0) * (t * 1.1 - 0.05)) * h
            else:                                        # strands run together to a tip and leave it again
                mid = 0.5 + 0.10 * np.sin(root * 40)
                x = left + wide_ * np.clip(root + (mid - root) * 0.55 * t ** 1.6 + spread * 0.07 * np.sin(t * chance.uniform(2, 6) + chance.uniform(0, 6)) * t, 0.01, 0.99)
                off = chance.uniform(0, {"thick": 0.04, "loose": 0.12}.get(name, 0.22))      # roots are not in a row
                y = (y0 + (y1 - y0) * (off + t * (chance.uniform(0.66, 0.99) - off))) * h + 1
            strand(x, y, wide * chance.uniform(0.6, 1.2), np.clip(chance.normal(128, 40), 20, 250), chance.uniform(0, 255))
    x0, y0, x1, y1 = PLACES["curl"]
    for i in range(130):
        root, amp, beat, off = chance.random(), chance.uniform(0.06, 0.13), chance.uniform(3.2, 4.4) * 2 * np.pi, chance.uniform(0, 1.2)
        tt = np.linspace(0, 1, 60)
        x = (x0 + (x1 - x0) * np.clip(0.18 + 0.64 * root + amp * np.sin(tt * beat + off + root * 2), 0.02, 0.98)) * w
        strand(x, (y0 + (y1 - y0) * tt * chance.uniform(0.75, 0.99)) * h, 2.0, np.clip(chance.normal(128, 50), 20, 250), chance.uniform(0, 255))
    x0, y0, x1, y1 = PLACES["braid"]                     # three strands over each other; its two edges meet at the back of a round braid
    layers[0].rectangle([x0 * w * more + 9, 0, x1 * w * more - 9, y1 * h * more - 6], fill=26)      # no hole in a braid
    layers[2].rectangle([x0 * w * more + 9, 0, x1 * w * more - 9, y1 * h * more - 6], fill=255)
    for k in range(-1, 15):
        for side in (0, 1):
            for j in range(26):
                s = j / 25
                tt = np.linspace(0, 1, 10)
                x = (x0 + (x1 - x0) * np.clip(0.5 + (0.5 - side) * -1 * (0.52 - 0.62 * tt), 0, 1)) * w
                y = (y0 + (y1 - y0) * (k + 0.5 * side + 0.95 * tt ** 1.2 + 0.52 * s) / 13.0) * h
                if y.max() < y1 * h:
                    strand(x, y, 2.6, np.clip(150 * np.sin(np.pi * np.clip(s, 0.05, 0.95)) ** 0.6 + chance.normal(0, 26), 12, 250), chance.uniform(0, 255))
    x0, y0, x1, y1 = PLACES["coil"]                      # tight curls seen from outside
    for i in range(1500):
        cx, cy, r = chance.uniform(x0 * w, x1 * w), chance.uniform(0, y1 * h), chance.uniform(2.5, 6.0)
        a = np.linspace(0, chance.uniform(3.5, 6.2), 9) + chance.uniform(0, 6)
        x = np.clip(cx + r * np.cos(a), x0 * w + 1, x1 * w - 2)
        strand(x, np.clip(cy + r * 0.8 * np.sin(a), 0, y1 * h - 3), 1.7, np.clip(40 + 190 * i / 1500 + chance.normal(0, 25), 10, 250), chance.uniform(0, 255))
    x0, y0, x1, y1 = PLACES["lash"]                      # roots at the lower edge
    for i in range(50):
        u = (i + chance.uniform(0.2, 0.8)) / 50
        long = (0.55 + 0.42 * np.sin(np.pi * np.clip(u * 0.85 + 0.12, 0, 1))) * chance.uniform(0.75, 1.0)
        lean = (u - 0.42) * 0.055 + chance.normal(0, 0.004)
        x = (x0 + (x1 - x0) * u + lean * t ** 1.5) * w
        strand(np.clip(x, 1, x1 * w - 2), (y1 - (y1 - y0) * (long * t + 0.0)) * h - 1, 1.7, 60, 90)
    small = [np.asarray(i.resize((w, h), Image.BOX), np.float32) for i in (tone, own, cover)]
    root = np.tile((np.arange(h) / h)[:, None], (1, w)) * 255
    out = np.stack([small[0], root, small[1], small[2]], -1)
    out[int(0.875 * h) - 1, :, 3] = 0
    cover_all = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")
    return cover_all


# ---- cuts. Everything below thinks in the space of the source: decimetres, y up, looking to +z.
CENTRE = np.array([0.0, 7.55, 0.55])
LINE = np.array([[0.0, 8.00], [0.25, 8.03], [0.46, 7.95], [0.60, 7.76], [0.72, 7.60], [0.80, 7.44], [0.86, 7.08], [0.98, 7.00], [1.05, 7.32], [1.12, 7.46], [1.30, 7.46], [1.42, 7.10], [1.6, 6.85], [2.0, 6.66], [2.6, 6.55], [3.15, 6.58]])
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def scalp(p, back=0.0, sides=0.0, burns=1.0):
    """How far a place of the plain head lies inside the hair, dm; < 0 outside. back = a hairline that the years have moved; sides = shaved up to there; burns = hair before the ear, 0..1."""
    a = np.arctan2(np.abs(p[..., 0]), p[..., 2] - 0.15)
    line = np.interp(a, LINE[:, 0], LINE[:, 1]) + back * (0.10 + 0.9 * np.exp(-((a - 0.45) / 0.22) ** 2) + 0.35 * np.exp(-(a / 0.25) ** 2)) * (a < 0.9)
    line = line + (1 - burns) * 0.42 * np.exp(-((a - 0.93) / 0.12) ** 4)
    line = line + 0.022 * np.sin(a * 23) + 0.014 * np.sin(a * 51 + 1)
    line = np.maximum(line, np.where(a > 0.78, 6.4 + sides * 1.75, 0))
    return (p[..., 1] - line) * np.where(a < 1.0, 0.8, 1.0)


class Skull:
    """The head as a round thing: for a direction from its middle, how far the skin is and which place of the plain head that is."""

    def __init__(self, body):
        b = body.base.points
        skin = np.unique(body.base.faces["body"])
        q = b[skin]
        some = skin[(q[:, 1] > 6.15) & (np.abs(q[:, 0]) < 0.72) & ~((q[:, 2] > 0.9) & (q[:, 1] < 7.5)) & ~((q[:, 1] < 7.0) & (q[:, 2] > 0.5))]
        self.c = CENTRE + (body.raw[some] - b[some]).mean(0)
        v = body.raw[some] - self.c
        self.far = np.linalg.norm(v, axis=1)
        self.way, self.plain = v / self.far[:, None], b[some]
        self.body = body

    def look(self, d):
        """-> radius, place on the plain head"""
        flat = d.reshape(-1, 3)
        r, p = np.empty(len(flat)), np.empty((len(flat), 3))
        for i in range(0, len(flat), 2000):
            w = np.exp((flat[i:i + 2000] @ self.way.T - 1) / 0.0035) + 1e-12
            w /= w.sum(1, keepdims=True)
            r[i:i + 2000], p[i:i + 2000] = w @ self.far, w @ self.plain
        return r.reshape(d.shape[:-1]), p.reshape(d.shape)

    def on(self, d, high):
        return self.c + d * (self.look(d)[0] + high)[..., None]

    def put(self, p, weight=None):
        """Places of the source -> metres in the rest pose."""
        if weight is None:
            weight = np.zeros((len(p), 27))
            weight[:, BONE["head"]] = 1
        return self.body.move((p * [-0.1, 0.1, -0.1] - [0, self.body.floor, 0]) * self.body.scale, weight)


def strips(p, side, wide, normal, places, light, tip, strong=1.0, round_=0.22, columns=3):
    """n locks of k points each -> points, triangles, uv, colours, normals."""
    n, k = p.shape[:2]
    at = np.linspace(-1, 1, columns)
    side = unit(side - normal * (side * normal).sum(-1, keepdims=True))
    q = p[:, :, None] + side[:, :, None] * (at[None, None, :, None] * wide[:, :, None, None] * 0.5) - normal[:, :, None] * ((at ** 2)[None, None, :, None] * wide[:, :, None, None] * round_)
    m = unit(normal[:, :, None] + side[:, :, None] * at[None, None, :, None] * 0.45)
    box = np.array([PLACES[x] for x in places])
    u = box[:, 0, None, None] + (box[:, 2] - box[:, 0])[:, None, None] * (0.03 + 0.94 * (at * 0.5 + 0.5))[None, None, :]
    v = box[:, 1, None, None] + (box[:, 3] - box[:, 1])[:, None, None] * np.linspace(0.01, 0.99, k)[None, :, None]
    uv = np.stack(np.broadcast_arrays(u, v), -1)
    c = np.ones((n, k, columns, 4))
    c[..., 0], c[..., 2], c[..., 3] = light[:, :, None], tip[:, :, None], strong
    i = (np.arange(n)[:, None, None] * k + np.arange(k - 1)[None, :, None]) * columns + np.arange(columns - 1)[None, None, :]
    i = i.reshape(-1, 1)
    tris = np.concatenate([i, i + columns, i + columns + 1, i, i + columns + 1, i + 1], 1).reshape(-1, 3)
    j = (np.arange(0, n, 2)[:, None] * k + np.append(np.arange(0, k - 2, 2), k - 1)[None, :-1]).reshape(-1, 1) * columns      # every second lock, flat, half the steps
    gap = np.tile(np.diff(np.append(np.arange(0, k - 2, 2), k - 1)), (n + 1) // 2).reshape(-1, 1) * columns
    few = np.concatenate([j, j + gap, j + gap + columns - 1, j, j + gap + columns - 1, j + columns - 1], 1).reshape(-1, 3)
    return q.reshape(-1, 3), tris, uv.reshape(-1, 2), c.reshape(-1, 4), m.reshape(-1, 3), few


FLIPN = np.array([-1.0, 1.0, -1.0])


def net_of(skull, parts, weight=None):
    p, tris, uv, c, n = parts[:5]
    w = np.zeros((len(p), 27 if weight is None else weight.shape[1]))
    if weight is None:
        w[:, BONE["head"]] = 1
    else:
        w = weight
    net = Net(skull.put(p), tris, w, uv, c, None, n * FLIPN)
    net.light = parts[5] if len(parts) > 5 else None
    return net


def away(d, pole):
    return unit(d * (d @ pole)[..., None] - pole)


def flow(kind, d, plain, opt):
    """Which way the hair lies at a place."""
    if kind == "back":
        v = away(d, unit(np.array([0, 0.35, 1.0]))) + np.array([0, -0.55, 0]) * smooth(0.5, -0.2, plain[..., 2])[..., None]
    elif kind == "part":
        s = np.where(plain[..., 0] > opt.get("part", 0.25), 1.0, -1.0)
        v = np.stack([s * 1.0, np.full(s.shape, -0.55), np.full(s.shape, -0.35)], -1)
    elif kind == "whorl":
        v = away(d, unit(np.array([0.08, 0.92, -0.42]))) + np.array(opt.get("lean", [0, 0, 0]))
    else:                                                # to a knot
        v = -away(d, unit(np.array(opt["knot"]) - CENTRE))
    return unit(v - d * (v * d).sum(-1, keepdims=True))


def locks(skull, chance, opt, count, long, high, wide, places, line, kind="back", steps=4, lift=0.0, mess=0.25, least=0.0, light=(0.55, 1.0), drop=0.0, columns=3):
    """Locks that lie on the head. long, high, wide: dm (from, to); lift: how far the tips stand off; drop: how much they fall straight down past the head."""
    d = unit(chance.normal(size=(count * 14, 3)))
    plain = skull.look(d)[1]
    inside = line(plain)
    d, plain = d[inside > least][:count], plain[inside > least][:count]
    n = len(d)
    if n == 0:
        return None
    size, h, w = chance.uniform(*long, n), chance.uniform(*high, n), chance.uniform(*wide, n)
    turn = chance.normal(0, mess, n)
    q, free = d, np.ones(n)                              # hair does not fall over the eyes: who would, is cut there
    for k in range(steps):
        r, plain = skull.look(q)
        q = unit(q * r[:, None] + flow(kind, q, plain, opt) * (size / steps)[:, None])
        plain = skull.look(q)[1]
        hidden = (kind != "back") & (plain[:, 2] > 0.75) & (plain[:, 1] < opt.get("fringe", 7.72) + 0.25 * np.abs(plain[:, 0]))
        free = np.where(hidden & (free == 1), (k + 0.6) / steps, free)
    size = size * free
    if opt.get("short", True) and not drop:              # shorter towards the neck
        size = size * (0.35 + 0.65 * smooth(6.6, 7.7, skull.look(d)[1][:, 1]))
    P, N, D = [], [], []
    for k in range(steps + 1):
        t = k / steps
        r, plain = skull.look(d)
        P.append(skull.c + d * (r + h * (0.35 + 0.65 * smooth(0, 0.35, t)) + lift * size * t ** 2)[:, None])
        N.append(d)
        D.append(d)
        f = flow(kind, d, plain, opt)
        f = unit(f * np.cos(turn)[:, None] + np.cross(d, f) * np.sin(turn)[:, None])
        turn = turn + chance.normal(0, mess * 0.5, n)
        d = unit(d * r[:, None] + f * (size / steps)[:, None])
    p, normal = np.stack(P, 1), np.stack(N, 1)
    if drop:
        for k in range(1, steps + 1):                    # past the widest place of the head hair hangs
            low = smooth(7.6, 7.0, p[:, k, 1]) * drop
            straight = p[:, k - 1] + np.array([0, -1.0, 0]) * (size / steps)[:, None] + unit(normal[:, k] * [1, 0, 1]) * 0.02
            p[:, k] += (straight - p[:, k]) * low[:, None]
    along = unit(np.gradient(p, axis=1))
    side = np.cross(normal, along)
    t = np.linspace(0, 1, steps + 1)[None]
    width = w[:, None] * (0.75 + 0.45 * np.sin(np.pi * np.clip(t * 0.8 + 0.1, 0, 1))) * (1 - 0.35 * t)
    lit = light[0] + (light[1] - light[0]) * np.clip(0.35 + t * 0.4 + ((h - high[0]) / max(high[1] - high[0], 1e-6))[:, None] * 0.35, 0, 1)
    order = np.argsort(h)                                # from below to above, for the fine pass
    pick = np.array(places, dtype=object)[chance.integers(0, len(places), n)]
    out = []
    for some, c in ((order[:n // 2], 2), (order[n // 2:], columns)):      # those below are flat, nobody sees their bend
        if len(some):
            out.append(net_of(skull, strips(p[some], side[some], width[some], normal[some], pick[some], lit[some], np.broadcast_to(t, (len(some), steps + 1)), columns=c)))
    return join(out)


def cap(skull, line, high, place, kind, opt, strong=1.0, fade=0.10, light=0.6, rings=14, sides=26):
    """A closed layer under the locks, combed the same way, thin towards the hairline."""
    pole = {"back": unit(np.array([0, 0.35, 1.0])), "part": unit(np.array([0.0, 1.0, 0.1])), "whorl": unit(np.array([0.08, 0.92, -0.42]))}.get(kind)
    pole = unit(np.array(opt["knot"]) - CENTRE) if pole is None else pole
    a = unit(np.cross(pole, [0.9, 0.1, 0.3]))
    b = np.cross(pole, a)
    t, w = np.meshgrid(np.linspace(0.02, np.pi - 0.02, rings), np.linspace(0, 2 * np.pi, sides + 1), indexing="ij")
    d = (np.cos(t)[..., None] * pole + np.sin(t)[..., None] * (np.cos(w)[..., None] * a + np.sin(w)[..., None] * b)).reshape(-1, 3)
    r, plain = skull.look(d)
    inside = line(plain)
    q = skull.c + d * (r + high * smooth(-0.02, 0.18, inside) - 0.02 * (inside < 0))[:, None]
    x0, y0, x1, y1 = PLACES[place]
    v = t.ravel() / np.pi
    u = np.abs((w.ravel() / np.pi * 3) % 2 - 1)
    uv = np.stack([x0 + (x1 - x0) * (0.02 + 0.96 * u), y0 + (y1 - y0) * np.clip(v, 0.02, 0.98)], 1)
    c = np.ones((len(d), 4))
    c[:, 0], c[:, 2], c[:, 3] = light, 0.2, strong * smooth(0.0, fade, inside)
    m = sides + 1
    i = (np.arange(rings - 1)[:, None] * m + np.arange(sides)[None]).reshape(-1, 1)
    tris = np.concatenate([i, i + m, i + m + 1, i, i + m + 1, i + 1], 1).reshape(-1, 3)
    return net_of(skull, (q, tris, uv, c, d)).cut(inside)


def tube(line_, radius, sides=7, place="braid", turns=2.0, light=1.0, rows=1.0, up=None):
    """A round braid along a line [k, 3]. turns: how often the picture goes around it; rows: how often it is repeated along it."""
    k = len(line_)
    along = unit(np.gradient(line_, axis=0))
    side = np.zeros_like(line_)
    s = unit(np.cross(along[0], [0.03, 0.1, 1.0] if up is None else up))
    for i in range(k):
        s = unit(s - along[i] * (s @ along[i]))
        side[i] = s
    over = np.cross(side, along)
    a = np.linspace(0, 2 * np.pi, sides + 1)
    ring = np.cos(a)[None, :, None] * side[:, None] + np.sin(a)[None, :, None] * over[:, None]
    p = line_[:, None] + ring * np.broadcast_to(radius, k)[:, None, None]
    x0, y0, x1, y1 = PLACES[place]
    u = np.abs((np.linspace(0, turns, sides + 1)) % 2 - 1)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line_, axis=0), axis=1))])
    v = np.abs((far / far[-1] * rows) % 2 - 1) if rows > 1 else 1 - far / far[-1]
    uv = np.stack(np.broadcast_arrays(x0 + (x1 - x0) * (0.04 + 0.92 * u)[None], y0 + (y1 - y0) * (0.06 + 0.88 * (1 - v))[:, None]), -1)
    c = np.ones(p.shape[:2] + (4,))
    c[..., 0], c[..., 2] = light, (far / far[-1])[:, None]
    m = sides + 1
    i = (np.arange(k - 1)[:, None] * m + np.arange(sides)[None]).reshape(-1, 1)
    tris = np.concatenate([i, i + 1, i + m + 1, i, i + m + 1, i + m], 1).reshape(-1, 3)
    return p.reshape(-1, 3), tris, uv.reshape(-1, 2), c.reshape(-1, 4), ring.reshape(-1, 3)


## What each cut is made of: how it is painted on the skin, the closed layer, the locks. Lengths in decimetres.
CUTS = {
    "slick": {"paint": 0.95, "kind": "back", "cap": (0.07, "full"), "cards": 150, "long": (1.3, 2.1), "high": (0.07, 0.20), "wide": (0.30, 0.52), "mess": 0.10, "lift": 0.0},
    "swept": {"paint": 0.9, "kind": "back", "cap": (0.09, "full"), "cards": 170, "long": (1.0, 1.7), "high": (0.10, 0.30), "wide": (0.26, 0.46), "mess": 0.28, "lift": 0.10},
    "part": {"paint": 0.9, "kind": "part", "cap": (0.08, "full"), "cards": 170, "long": (0.9, 1.6), "high": (0.08, 0.24), "wide": (0.26, 0.46), "mess": 0.20, "lift": 0.03},
    "bob": {"paint": 0.95, "kind": "part", "cap": (0.10, "full"), "cards": 210, "long": (2.2, 3.1), "high": (0.10, 0.26), "wide": (0.32, 0.55), "mess": 0.12, "lift": 0.0, "drop": 0.85, "steps": 7},
    "messy": {"paint": 0.9, "kind": "whorl", "cap": (0.10, "full"), "cards": 190, "long": (0.8, 1.5), "high": (0.10, 0.32), "wide": (0.24, 0.44), "mess": 0.45, "lift": 0.16},
    "crop": {"paint": 0.85, "kind": "whorl", "cap": (0.05, "full"), "cards": 190, "long": (0.45, 0.75), "high": (0.06, 0.16), "wide": (0.22, 0.36), "mess": 0.40, "lift": 0.20},
    "knot": {"paint": 0.95, "kind": "knot", "cap": (0.06, "full"), "cards": 120, "long": (1.2, 2.0), "high": (0.06, 0.14), "wide": (0.30, 0.5), "mess": 0.07, "lift": 0.0},
    "rows": {"paint": 0.75, "kind": "knot"},
    "buzz": {"paint": 0.92, "kind": "whorl", "shells": (0.035, 0.06)},
    "coils": {"paint": 0.92, "kind": "whorl", "cap": (0.10, "coil"), "shells": (0.20, 0.32), "cards": 230, "long": (0.28, 0.46), "high": (0.14, 0.36), "wide": (0.30, 0.46), "mess": 1.2, "lift": 0.45, "places": ["curl", "coil"], "steps": 3},
    "curls": {"paint": 0.95, "kind": "whorl"},           # solid locks: ppl_locks
    "combed": {"paint": 0.9, "kind": "back"},
    "bald": {"paint": 0.10, "kind": "whorl"},
}


def opened(folk):
    """The cut of a person with everything that is not said filled in."""
    h = folk["hair"]
    out = dict(CUTS[h["cut"]], knot=[0, 8.15, -0.42], back=0.0, sides=0.0, tail="", burns=0.15 if any("-female-" in t for t in folk["targets"]) else 1.0)
    out.update(h)
    return out


def hair(body, folk, chance):
    """All hair of the head as one net."""
    if folk["hair"]["cut"] in ("curls", "combed"):
        import ppl_locks
        return ppl_locks.hair(body, folk, chance)
    opt, skull = opened(folk), Skull(body)
    line = lambda p: scalp(p, opt["back"], opt["sides"], opt["burns"])
    kind = opt["kind"]
    out = []
    if "cap" in opt:
        out.append(cap(skull, line, opt["cap"][0], opt["cap"][1], kind, opt))
    for high in opt.get("shells", ()):
        out.append(cap(skull, line, high, "coil", kind, opt, 0.92, 0.2, 0.8))
    if opt.get("cards"):
        some = {k: opt[k] for k in ("lift", "mess", "drop", "steps") if k in opt}
        out.append(locks(skull, chance, opt, opt["cards"], opt["long"], opt["high"], opt["wide"], opt.get("places", ["thick", "thick", "loose", "loose", "thin"]), line, kind, least=0.03, **some))
        if kind != "whorl" or opt["cut"] != "coils":     # fine down over the hairline: no edge like a cap
            edge = lambda p: np.where(np.abs(line(p)) < 0.10, 0.1, -1.0)
            out.append(locks(skull, chance, opt, 130, (0.30, 0.65), (0.012, 0.05), (0.16, 0.30), ["wisp", "thin", "wisp"], edge, kind, 2, 0.02, 0.35, light=(0.8, 1.0), columns=2))
    if opt["cut"] == "rows":
        out += rows(skull, opt, line)
    if kind == "knot":
        out.append(bun(skull, chance, opt) if not opt["tail"] else tail(skull, chance, opt, body))
    return join(out) if out else None


def rows(skull, opt, line):
    """Narrow braids that lie on the head, from the hairline to the knot, with the skin between them."""
    out = []
    pole = unit(np.array(opt["knot"]) - CENTRE)
    a = unit(np.cross(pole, [1.0, 0, 0]))
    b = np.cross(pole, a)
    for w in np.linspace(0, 2 * np.pi, int(opt.get("rows", 15)), endpoint=False):
        t = np.linspace(0.10, 2.6, 60)
        d = np.cos(t)[:, None] * pole + np.sin(t)[:, None] * (np.cos(w) * a + np.sin(w) * b)
        r, plain = skull.look(d)
        inside = line(plain)
        end = np.argmax(inside < 0.03) if (inside < 0.03).any() else len(t)
        if end < 6:
            continue
        at = np.linspace(0, end - 1, 11).round().astype(int)
        thick = 0.125 * (0.55 + 0.45 * smooth(1.0, 0.9, np.linspace(0, 1, 11))) * (0.6 + 0.4 * np.sin(np.minimum(t[at], np.pi / 2)))
        p = skull.c + d[at] * (r[at] + thick * 0.35)[:, None]
        out.append(net_of(skull, tube(p[::-1], thick[::-1], 6, "braid", 2.0, 0.95, 2.0)))
    return out


def bun(skull, chance, opt):
    k = np.array(opt["knot"]) - CENTRE
    pole = unit(k)
    c = skull.on(pole, 0.16)
    a = unit(np.cross(pole, [1.0, 0.1, 0]))
    b = np.cross(pole, a)
    size = opt.get("bun", 0.34)
    t = np.linspace(0, 2 * np.pi, 15)
    ring = c + size * 0.62 * (np.cos(t)[:, None] * a + np.sin(t)[:, None] * b) + pole * 0.05
    out = [net_of(skull, tube(ring, size * 0.62, 8, "full", 2.0, 0.9, 3.0, up=pole))]
    t = np.linspace(0, 1, 6)
    for i in range(14):                                  # strands wound over it, and some that got away
        w, turn = chance.uniform(0, 6.28), chance.uniform(1.6, 3.0)
        q = c + (np.cos(w + t * turn)[:, None] * a + np.sin(w + t * turn)[:, None] * b) * (size * (0.5 + 0.75 * np.sin(np.pi * (0.15 + 0.7 * t))))[:, None] + pole * (size * (-0.35 + 1.15 * t))[:, None]
        n = unit(q - c - pole * 0.05)
        out.append(net_of(skull, strips(q[None], np.cross(n, unit(np.gradient(q, axis=0)))[None], np.full((1, 6), size * 0.7), n[None], ["loose" if i % 3 else "thin"], np.full((1, 6), 1.0), t[None])))
    return join(out)


def tail(skull, chance, opt, body):
    """Hair that hangs from the knot on the chain `hair` of the bones: a loose tail, one braid or two."""
    pole = unit(np.array(opt["knot"]) - CENTRE)
    root = skull.on(pole, 0.04)
    hang = np.array([c for n, _, c in body.chain if n.startswith("hair")] + [body.chain_end["hair"]])
    hang = (hang - body.T[BONE["head"]]) / body.scale / [-0.1, 0.1, -0.1] + [0, body.floor / 0.1, 0]        # metres of the rest pose -> dm of the source
    long = np.linalg.norm(np.diff(hang, axis=0), axis=1).sum()
    way = unit(hang[-1] - hang[0])
    t = np.linspace(0, 1, 13)
    middle = root + (pole * 0.30 * smooth(0, 0.12, t)[:, None]) + way * (long * t)[:, None]
    out = []

    def weigh(net, along):
        w = np.zeros((len(net.p), 27 + len(body.chain)))
        first = 27 + [n for n, _, _ in body.chain].index("hair_0")
        x = np.clip(along * 3 - 0.5, 0, 2)
        i = np.minimum(x.astype(int), 1)
        w[np.arange(len(x)), first + i] = 1 - (x - i)
        w[np.arange(len(x)), first + i + 1] = x - i
        hold = smooth(0.10, 0.0, along)
        w *= (1 - hold)[:, None]
        w[:, BONE["head"]] = hold
        net.w = w
        return net
    if opt["tail"] == "braid":
        thick = opt.get("thick", 0.24) * (0.75 + 0.3 * np.sin(np.pi * np.clip(t * 1.1, 0, 1))) * (1 - 0.45 * t)
        thick[0], thick[-2] = thick[1] * 0.8, thick[-3] * 0.55
        for x in ([0.0] if opt.get("two") is None else [-1.0, 1.0]):
            q = middle + np.array([x * opt.get("two", 0.0), 0, 0])
            n = net_of(skull, tube(q, thick, 8, "braid", 2.0, 1.0, max(2.0, round(long / 1.6))))
            out.append(weigh(n, np.repeat(t, 9)))
    else:
        for i in range(int(opt.get("strands", 30))):
            a, r = chance.uniform(0, 6.28), 0.24 * np.sqrt(chance.random())
            s = unit(np.cross(way, [1.0, 0, 0]))
            o = np.cos(a) * np.array([1.0, 0, 0]) + np.sin(a) * s
            end = chance.uniform(0.72, 1.0)
            tt = np.linspace(0, end, 8)
            q = root + pole * (0.30 * smooth(0, 0.12, tt))[:, None] + way * (long * tt)[:, None] + o * (r * (0.35 + 1.5 * np.sin(np.pi * np.clip(tt * 0.75 + 0.05, 0, 1))))[:, None]
            n = np.broadcast_to(unit(o * 0.8 - way * 0.1 + s * 0.4), q.shape)
            parts = strips(q[None], np.cross(n, way)[None], np.full((1, 8), chance.uniform(0.30, 0.48)), n[None], [chance.choice(["thick", "loose", "loose", "thin"])], np.full((1, 8), 0.45 + 0.55 * r / 0.24), tt[None])
            out.append(weigh(net_of(skull, parts), np.repeat(tt, 3)))
    ring = root + pole * 0.16                            # what holds it
    a = unit(np.cross(pole, [1.0, 0.1, 0]))
    b = np.cross(pole, a)
    w = np.linspace(0, 2 * np.pi, 11)
    out.append(net_of(skull, tube(ring + 0.13 * (np.cos(w)[:, None] * a + np.sin(w)[:, None] * b), 0.055, 6, "full", 1.0, 0.35, up=pole)))
    return join(out)


def beard(body, folk, tris, moves, chance, zone):
    """Hair of the face. It sits on the skin and goes along with every face. folk["beard"]: {"long", "cards", "only": "lip" | "chin"}"""
    opt = folk["beard"]
    if "form" in opt:
        import ppl_locks
        return ppl_locks.beard(body, folk, tris, moves, chance)
    p, plain = body.raw, body.base.points
    skull, normal_ = Skull(body), ppl_body.normals(body.raw, body.base_tris)
    where = lambda q: zone(q[:, 0], q[:, 1], q[:, 2], None) * {"lip": (q[:, 1] > 6.60) & (np.abs(q[:, 0]) < 0.30), "chin": (np.abs(q[:, 0]) < 0.36) | ((q[:, 1] > 6.60) & (np.abs(q[:, 0]) < 0.30))}.get(opt.get("only"), 1.0)
    much = where(plain)
    near = tris[(much[tris].max(1) > 0.05) & (plain[tris][:, :, 2].min(1) > 0.15)]
    i, back = np.unique(near, return_inverse=True)       # a closed layer first, thin at its edge
    x0, y0, x1, y1 = PLACES["full"]
    uv = np.stack([x0 + (x1 - x0) * (0.02 + 0.96 * np.abs((np.arctan2(plain[i, 0], plain[i, 2] - 0.4) * 2.2) % 2 - 1)), y0 + (y1 - y0) * np.clip((7.3 - plain[i, 1]) / 1.5, 0.02, 0.98)], 1)
    c = np.ones((len(i), 4))
    c[:, 0], c[:, 2], c[:, 3] = 0.6, 0.3, smooth(0.15, 0.9, much[i]) * 0.9
    layer = net_of(skull, (p[i] + normal_[i] * 0.035, back.reshape(-1, 3), uv, c, normal_[i]))
    layer.moves = {name: m[i] for name, m in moves.items()}
    count = int(opt.get("cards", 260))
    t = tris[(plain[tris][:, :, 1].min(1) > 5.9) & (np.abs(plain[tris][:, :, 0]).max(1) < 0.80) & (plain[tris][:, :, 2].min(1) > 0.2)]
    q = p[t]
    size = np.linalg.norm(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]), axis=1)
    i = chance.choice(len(t), count * 9, p=size / size.sum())
    b = chance.dirichlet([1, 1, 1], len(i))
    at = np.einsum("nk,nkc->nc", b, plain[t[i]])
    much = where(at)
    lip = (at[:, 1] > 6.60) & (np.abs(at[:, 0]) < 0.30)
    keep = chance.random(len(i)) < 0.35 + 0.65 * np.exp(-(at[:, 0] / 0.35) ** 2)      # most on the chin
    much = much * keep
    some = np.flatnonzero(much > 0.45)[:count]
    i, b, at, lip = i[some], b[some], at[some], lip[some]
    k = len(some)
    corner = t[i]
    root = np.einsum("nk,nkc->nc", b, p[corner])
    normal = unit(np.einsum("nk,nkc->nc", b, normal_[corner]))
    long = opt.get("long", 0.5) * chance.uniform(0.7, 1.15, k) * np.where(lip, np.minimum(1.0, opt.get("lip", 0.20) / opt.get("long", 0.5)), 0.45 + 0.75 * smooth(6.9, 6.35, at[:, 1]) * smooth(0.55, 0.1, np.abs(at[:, 0])))
    side = np.sign(at[:, 0] + 1e-6)
    down = np.stack([np.where(lip, side * (0.35 + 2.4 * np.abs(at[:, 0])), -0.25 * at[:, 0]), np.full(k, -1.0), np.where(lip, 0.1, 0.12)], -1) + chance.normal(0, 0.13, (k, 3))
    f = unit(down - normal * (down * normal).sum(-1, keepdims=True) * 0.8)
    rim = smooth(0.95, 0.5, much[some]) + 0.8 * smooth(0.45, 0.62, np.abs(at[:, 0]))      # fine and short where the beard ends
    long = long * (1 - 0.45 * np.minimum(rim, 1))
    steps = 3
    P, N = [root - normal * 0.01], [normal]
    for s in range(steps):
        f = unit(f + np.array([0, -0.16, 0]) - normal * 0.06 * (s > 1))
        P.append(P[-1] + f * (long / steps)[:, None] + normal * (0.065 if s == 0 else 0.0))
        N.append(unit(normal * 0.8 + f * 0.1))
    q, nn = np.stack(P, 1), np.stack(N, 1)
    along = unit(np.gradient(q, axis=1))
    t01 = np.broadcast_to(np.linspace(0, 1, steps + 1)[None], (k, steps + 1))
    width = chance.uniform(0.13, 0.24, k)[:, None] * np.where(lip, 0.6, 1.0)[:, None] * (1 - 0.3 * t01)
    order = np.argsort(q[:, 0, 1])                       # what is higher lies over what is lower
    kinds = np.array(["loose", "loose", "thick", "thin"], dtype=object)[chance.integers(0, 4, k)]
    kinds[rim + chance.uniform(-0.2, 0.2, k) > 0.6] = "wisp"
    net = net_of(skull, strips(q[order], np.cross(nn, along)[order], width[order], nn[order], kinds[order], (0.45 + 0.55 * t01)[order], t01[order], columns=2, round_=0.0))
    each = (steps + 1) * 2
    net.moves = {name: np.repeat(np.einsum("nk,nkc->nc", b[order], m[corner[order]]), each, 0) for name, m in moves.items()}
    return join([layer, net])
