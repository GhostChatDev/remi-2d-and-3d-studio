"""Paints the skin: colour and depth, 1024 x 1024 each, all by code. Places are those of the plain body of the source (decimetres, looking to +z),
so one line of the lips or the brow is true for everybody, whatever her face became.

    colour, depth = paint(body, folk)        depth: red = height (128 is level), green = hollow (255 open), blue = shine
"""
import os

import numpy as np
from PIL import Image, ImageDraw

import ppl_atlas
import ppl_data
import ppl_hair
from ppl_body import normals


def rgb(text):
    text = text.lstrip("#")
    return np.array([int(text[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255.0


def step(a, b, x):
    t = np.clip((x - a) / (b - a + 1e-12), 0, 1)         # b < a: falls instead of rising
    return t * t * (3 - 2 * t)


def bump(x, y, x0, y0, wx, wy):
    return np.exp(-((x - x0) / wx) ** 2 - ((y - y0) / wy) ** 2)


def noise(p, size, seed=0):
    """Soft noise in space, -1..1; `size` of a grain in the units of p."""
    q = np.asarray(p, np.float64) / size + seed * 17.13
    i = np.floor(q).astype(np.int64)
    f = (q - i).astype(np.float32)
    f = f * f * (3 - 2 * f)

    def h(dx, dy, dz):
        n = (i[..., 0] + dx) * 374761393 + (i[..., 1] + dy) * 668265263 + (i[..., 2] + dz) * 2147483647 + seed * 1274126177
        n = (n ^ (n >> 13)) * 1274126177
        return ((n ^ (n >> 16)) & 0xFFFF).astype(np.float32) / 32767.5 - 1
    x, y, z = f[..., 0], f[..., 1], f[..., 2]
    a = h(0, 0, 0) * (1 - x) + h(1, 0, 0) * x
    b = h(0, 1, 0) * (1 - x) + h(1, 1, 0) * x
    c = h(0, 0, 1) * (1 - x) + h(1, 0, 1) * x
    d = h(0, 1, 1) * (1 - x) + h(1, 1, 1) * x
    return (a * (1 - y) + b * y) * (1 - z) + (c * (1 - y) + d * y) * z


def dots(p, size, seed=0):
    """Distance to the next of many scattered points, 0..1 of `size`: pores, stubble, freckles. The second answer is a number of that point."""
    q = np.asarray(p, np.float64) / size + seed * 7.7
    i = np.floor(q).astype(np.int64)
    best, own = np.full(q.shape[:-1], 9.0, np.float32), np.zeros(q.shape[:-1], np.float32)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                j = i + [dx, dy, dz]
                n = j[..., 0] * 73856093 ^ j[..., 1] * 19349663 ^ j[..., 2] * 83492791 ^ (seed * 9176 + 77)
                n = (n ^ (n >> 11)) * 1103515245 + 12345
                o = np.stack([(n >> s & 1023) / 1023.0 for s in (3, 13, 23)], -1)
                e = np.sqrt((((j + o) - q) ** 2).sum(-1)).astype(np.float32)
                near = e < best
                best[near], own[near] = e[near], ((n >> 7 & 1023) / 1023.0).astype(np.float32)[near]
    return best, own


def hollows(p, faces, rounds=3):
    """How far each point lies under its neighbours, in points of the net's own length: > 0 in a hollow."""
    n = normals(p, faces)
    a, b = np.concatenate([faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]]).T
    count = np.maximum(np.bincount(a, minlength=len(p)) + np.bincount(b, minlength=len(p)), 1)

    def mean(v):
        out = np.zeros_like(v)
        np.add.at(out, a, v[b])
        np.add.at(out, b, v[a])
        return out / (count[:, None] if v.ndim > 1 else count)
    long = np.zeros(len(p))
    e = np.linalg.norm(p[a] - p[b], axis=1)
    np.add.at(long, a, e)
    np.add.at(long, b, e)
    h = ((mean(p) - p) * n).sum(1) / np.maximum(long / count, 1e-6)
    out = h.copy()
    for _ in range(rounds):
        h = 0.4 * h + 0.6 * mean(h)
        out += h
    return out / (rounds + 1)


class Face:
    """Places on the front of the plain face -> pixels of the atlas."""

    def __init__(self, head, place):
        k = 100
        self.k, self.x0, self.y0 = k, -0.9, 6.0
        some = (place[..., 2] > 0.55) & (place[..., 1] > 6.05) & (np.abs(place[..., 0]) < 0.88) & head
        y, x = np.nonzero(some)
        ix = np.clip(((place[some][:, 0] - self.x0) * k).astype(int), 0, 179)
        iy = np.clip(((place[some][:, 1] - self.y0) * k).astype(int), 0, 249)
        s, w = np.zeros((256, 256, 2), np.float32), np.zeros((256, 256), np.float32)
        np.add.at(s, (iy, ix), np.stack([x, y], 1) + 0.5)
        np.add.at(w, (iy, ix), 1)
        self.map = ppl_atlas.fill(s / np.maximum(w, 1)[..., None], w > 0, 9)

    def __call__(self, x, y):
        u, v = (np.asarray(x) - self.x0) * self.k - 0.5, (np.asarray(y) - self.y0) * self.k - 0.5
        i, j = np.clip(np.floor(u).astype(int), 0, 254), np.clip(np.floor(v).astype(int), 0, 254)
        f, g = (u - i)[..., None], (v - j)[..., None]
        m = self.map
        return (m[j, i] * (1 - f) + m[j, i + 1] * f) * (1 - g) + (m[j + 1, i] * (1 - f) + m[j + 1, i + 1] * f) * g


def strokes(lines, wide, size=ppl_atlas.SIZE, more=2):
    """Fine hairs -> how much of each pixel they cover. lines: [n, k, 2] pixels; wide: pixels of each."""
    high = ppl_atlas.HEAD_HIGH
    im = Image.new("L", (size * more, high * more), 0)
    d = ImageDraw.Draw(im)
    for line, w in zip(lines, wide):
        n = len(line)
        for i in range(n - 1):                           # thin at the tip
            d.line([tuple(line[i] * more), tuple(line[i + 1] * more)], fill=255, width=max(1, int(round(w * ppl_atlas.K * more * (1 - 0.75 * i / (n - 1))))))
    out = np.zeros((size, size), np.float32)
    out[:high] = np.asarray(im.resize((size, high), Image.BOX), np.float32) / 255
    return out


def brow_lines(chance, shape, side):
    """Hairs of one brow on the plain face. shape: {"thick", "arch", "tilt", "long", "count"}."""
    count = int(170 * shape.get("count", 1.0))
    u = chance.random(count) ** 0.9
    v = chance.random(count) * 2 - 1
    thick = 0.030 * shape.get("thick", 1.0) * (0.75 + 0.6 * np.sin(np.pi * np.clip(u * 0.9 + 0.12, 0, 1))) * (1 - step(0.62, 1.0, u) * 0.85)
    x = 0.115 + 0.40 * u * shape.get("long", 1.0)
    y = 7.425 + 0.065 * shape.get("arch", 1.0) * np.sin(np.pi * np.clip(u * 0.80 + 0.02, 0, 1)) - 0.045 * step(0.6, 1.0, u) + shape.get("tilt", 0.0) * (u - 0.4) * 0.12 + v * thick
    way = np.radians(np.interp(u, [0, 0.15, 0.4, 0.8, 1], [82, 58, 24, -6, -24]) - v * 14 + chance.normal(0, 7, count))
    long = 0.058 * (1 - 0.3 * u) * chance.uniform(0.7, 1.15, count)
    t = np.linspace(0, 1, 4)[None, :]
    bend = -0.35 * t
    px = x[:, None] + long[:, None] * t * np.cos(way[:, None] + bend)
    py = y[:, None] + long[:, None] * t * np.sin(way[:, None] + bend) - 0.010
    return np.stack([px * side, py], -1)


def lips(x, y):
    """1 on the red of the lips of the plain face; and -1 lower .. 1 upper lip."""
    w = np.abs(x) / 0.262
    top = 6.612 + 0.078 * np.sqrt(np.clip(1 - w ** 2.2, 0, 1)) * (1 - 0.28 * np.exp(-(x / 0.045) ** 2)) * (1 - 0.25 * w)
    low = 6.608 - 0.112 * np.clip(1 - w ** 2.4, 0, 1) ** 0.72
    soft = 0.012
    return step(-soft, soft, top - y) * step(-soft, soft, y - low) * step(1.03, 0.93, w), top, low


def ground(body):
    """What is the same for everybody: for each pixel of the skin its place on the plain body, its island, some noise."""
    a = ppl_atlas.atlas()
    if not hasattr(a, "place"):
        flat = lambda v: a.spread(v).reshape(-1, 3)[a.inside]
        a.flat = flat(body.base.points)
        names = np.array(["head", "body", "hand", "foot", "mouth", "small"])
        a.where = np.zeros(ppl_atlas.SIZE ** 2, np.int8)
        a.where[a.inside] = np.searchsorted(np.sort(names), a.part[a.face[a.inside]].astype(str)) + 1
        a.name = {n: i + 1 for i, n in enumerate(np.sort(names))}
        place = np.zeros((ppl_atlas.SIZE ** 2, 3), np.float32)
        place[a.inside] = a.flat
        a.front = Face((a.where == a.name["head"]).reshape(ppl_atlas.SIZE, -1), place.reshape(ppl_atlas.SIZE, -1, 3))
        a.facing = flat(normals(body.base.points, a.tri))
        keep = ppl_data.home() + "/ground_%d.npz" % ppl_atlas.SIZE
        if os.path.exists(keep):
            z = np.load(keep)
            a.noise, a.pore, a.dot = list(z["noise"]), z["pore"], (z["dot"], z["who"])
        else:
            a.noise = [noise(a.flat, size, i) for i, size in ((1, 0.55), (2, 0.16), (3, 0.05))]
            a.pore, a.dot = dots(a.flat, 0.022, 4)[0], dots(a.flat, 0.0105, 8)
            np.savez(keep, noise=np.array(a.noise), pore=a.pore, dot=a.dot[0], who=a.dot[1])
        a.place = place
    return a


def paint(body, folk):
    a = ground(body)
    p, facing, where = a.flat, a.facing, a.where[a.inside]
    x, y, z = p.T
    ax = np.abs(x)
    head, trunk, hand, foot, mouth = (where == a.name[n] for n in ("head", "body", "hand", "foot", "mouth"))
    front = head & (z > 0.75) & (facing[:, 2] > -0.2)
    seed = sum(ord(c) * (i + 1) for i, c in enumerate(folk.get("name", "a")))
    chance = np.random.default_rng(seed)
    age = folk.get("age", 0.2)
    man = is_man(folk)
    main, deep = rgb(folk["skin"][0]), rgb(folk["skin"][1])
    light = main.mean()
    blood = np.clip(main * [1.02, 0.70, 0.66], 0, 1) * (0.55 + 0.45 * light) + np.array([0.10, 0.0, 0.005]) * light
    pale = np.clip(main * [1.05, 1.04, 0.98] + 0.03, 0, 1)
    c = np.empty(p.shape, np.float32)
    c[:] = main

    def mix(colour, much):
        c[:] = c + (colour - c) * np.clip(much, 0, 1)[..., None]
    n1, n2, n3 = a.noise
    # what the blood and the sun do
    mix(blood, 0.10 + 0.12 * n1 + 0.10 * n2)
    cheek = bump(ax, y, 0.40, 6.99, 0.17, 0.15) * front
    nose = (bump(x, y, 0, 6.96, 0.13, 0.10) + 0.7 * bump(ax, y, 0.13, 6.91, 0.05, 0.06)) * front * (z > 1.15)
    ear = head * step(0.70, 0.76, ax) * step(6.75, 6.85, y) * step(7.42, 7.32, y) * (z < 0.75)
    mix(blood, 0.36 * cheek + 0.38 * nose + 0.45 * ear + 0.22 * bump(x, y, 0, 6.33, 0.14, 0.09) * front)
    mix(pale, 0.35 * bump(x, y, 0, 7.75, 0.45, 0.25) * front + 0.25 * bump(ax, y, 0.38, 7.13, 0.12, 0.05) * front)
    under = bump(ax, y, 0.29, 7.17, 0.13, 0.045) * front
    lid = (bump(ax, y, 0.32, 7.36, 0.15, 0.045) + 0.6 * bump(ax, y, 0.17, 7.27, 0.04, 0.05)) * front
    mix(deep * 0.6 + blood * 0.4, (0.20 + 0.30 * age) * under + 0.34 * lid)
    rim = np.exp(-((np.hypot((ax - 0.31) / 0.135, (y - 7.285) / 0.055) - 1.0) / 0.16) ** 2) * front
    mix(deep * [0.75, 0.55, 0.55], 0.42 * rim)
    joints = trunk * (0.5 * bump(ax, y, 3.62, 3.9, 0.35, 0.5) * (z < 0.2) + 0.4 * bump(ax, y, 1.45, -3.0, 0.5, 0.5) * (z > 0.3))
    palm = hand * step(0.15, -0.45, facing[:, 1]) + foot * step(-0.3, -0.7, facing[:, 1])
    mix(blood, joints + 0.25 * hand * step(0.2, 0.7, facing[:, 1]) * step(0.2, -0.3, n2))
    mix(pale * 0.55 + blood * 0.45 + 0.06, 0.62 * palm)
    # lips
    lip, top, low = lips(x, y)
    lip = lip * front
    red = rgb(folk["lips"]) if "lips" in folk else np.clip(main * [0.84, 0.60, 0.58] + [0.05, 0.0, 0.01], 0, 1)
    crease = np.abs(noise(np.stack([x, y * 0.12, z * 0], -1), 0.013, 6))
    mix(red, lip * (0.72 + 0.15 * n2))
    mix(red * 0.55, lip * (0.35 * (1 - crease) * step(0.35, 0.0, crease) + 0.55 * np.exp(-((y - 6.607) / 0.013) ** 2)))
    mix(deep * [0.8, 0.6, 0.6], 0.55 * front * np.exp(-((y - 6.607) / 0.010) ** 2) * step(0.31, 0.22, ax))
    # freckles, spots of age, moles
    for size, much, key in ((0.032, folk.get("freckles", 0.0), 11), (0.085, 0.22 * step(0.45, 1.0, age), 12)):
        if much > 0:
            d, who = dots(p, size, seed % 50 + key)
            zone = (bump(ax, y, 0.25, 7.03, 0.42, 0.26) * front if key == 11 else 1.0) + 0.45 * trunk * step(1.0, 4.0, y) + 0.4 * hand
            mix(deep * 0.55 + main * 0.45, much * zone * step(0.42, 0.16, d) * step(1 - 0.75 * np.clip(zone, 0, 1), 1.0, who + 0.25) * 0.75)
    d, who = dots(p, 0.42, seed % 40 + 21)
    mix(deep * 0.42, step(0.035, 0.018, d) * (who > 0.86) * (head * (y > 6.3) * front + trunk) * 0.8)
    height = np.zeros_like(x)
    # a beard under the skin
    hair = rgb(folk["hair"]["colour"])
    beard = beard_zone(x, y, z, facing) * head
    stubble = max(folk.get("stubble", 0.35 * man), 1.3 if "beard" in folk else 0.0)
    own = np.ones_like(x)
    if "beard" in folk and folk["beard"].get("only"):
        own = np.where((y > 6.60) & (ax < 0.30), 1.0, step(0.42, 0.34, ax) if folk["beard"]["only"] == "chin" else 0.0)
        own = np.maximum(own, folk.get("stubble", 0.35) / stubble)
    d, who = a.dot
    if stubble > 0:
        dark = hair * 0.5 + deep * 0.3 + np.array([0.02, 0.03, 0.045])
        mix(main * 0.62 + dark * 0.38, own * stubble * beard * 0.55 * (0.8 + 0.3 * n2))
        mix(dark, own * stubble * beard * step(0.46, 0.14, d) * (who > 0.25) * 0.62)
        height += 0.10 * stubble * beard * step(0.42, 0.18, d)
    # the skin under the hair of the head, its edge as single hairs
    lines, wide = [], []
    cut = ppl_hair.opened(folk)
    inside = ppl_hair.scalp(p, cut["back"], cut["sides"], cut["burns"]) * head - 1e3 * ~head
    shaved = ppl_hair.scalp(p, cut["back"], 0.0, cut["burns"]) * head - 1e3 * ~head
    short = 0.55 * step(-0.02, 0.25, shaved) * step(-0.35 * cut["sides"] - 0.05, 0.02, inside) * (cut["sides"] > 0)
    full = cut["paint"] * step(0.0, 0.12, inside)
    if cut["cut"] == "rows":
        full = full * 0.8
    root = hair * 0.62 + deep * 0.05
    mix(root, np.maximum(full, short) * (0.78 + 0.22 * step(0.60, 0.20, d) + 0.10 * n3))
    height += 0.12 * np.maximum(full, short) * step(0.42, 0.18, d)
    if cut["paint"] > 0.3 and cut["cut"] != "rows":
        tx = chance.uniform(-0.74, 0.74, 2600)
        ty = chance.uniform(7.1, 8.25, 2600)
        tz = np.interp(np.abs(tx), [0, 0.4, 0.6, 0.7, 0.76], [1.45, 1.32, 1.05, 0.78, 0.62])
        near = np.abs(ppl_hair.scalp(np.stack([tx, ty, tz], -1), cut["back"], cut["sides"], cut["burns"]) - 0.035) < 0.055
        tx, ty = tx[near], ty[near]
        way = np.pi / 2 - tx * 1.1 + chance.normal(0, 0.3, len(tx))
        t = np.linspace(0, 1, 4)[None]
        long = chance.uniform(0.04, 0.10, len(tx))[:, None]
        lines += list(a.front(tx[:, None] + long * t * np.cos(way)[:, None], ty[:, None] + long * t * np.sin(way)[:, None]))
        wide += list(chance.uniform(0.45, 0.8, len(tx)))
        mix(root * 0.9, strokes(lines, wide).ravel()[a.inside] * 0.75)
    # brows
    shape = folk.get("brows", {})
    dark = rgb(shape["colour"]) if "colour" in shape else hair * 0.72
    lines, wide = [], []
    for side in (-1.0, 1.0):
        some = a.front(*np.moveaxis(brow_lines(chance, shape, side), -1, 0))
        lines += list(some)
        wide += list(chance.uniform(0.75, 1.15, len(some)))
    brows = strokes(lines, wide)
    soft = np.asarray(Image.fromarray((brows * 255).astype(np.uint8)).resize((256, 256), Image.BOX).resize((ppl_atlas.SIZE, ppl_atlas.SIZE), Image.BICUBIC), np.float32) / 255
    brows, soft = brows.ravel()[a.inside], soft.ravel()[a.inside]
    mix(main * 0.45 + dark * 0.55, soft * 0.85)
    mix(dark, brows * 0.92)
    height += 0.16 * brows
    # hollows of this very body
    h = np.clip(hollows(body.raw, a.tri), -0.35, 0.35)
    dent = a.spread(h).ravel()[a.inside]
    hollow = np.clip(1 - 2.6 * np.clip(dent - 0.015, 0, 1), 0.35, 1)
    nostril = bump(ax, y, 0.085, 6.862, 0.040, 0.022) * front * step(0.2, -0.3, facing[:, 1])
    hollow *= 1 - 0.75 * nostril
    hollow *= 1 - 0.45 * ear * step(0.02, 0.10, dent)
    hollow[mouth] *= 0.55
    mix(deep * [0.62, 0.42, 0.42], (1 - hollow) * 0.8)
    mix(np.array([0.42, 0.13, 0.13], np.float32) * (0.6 + 0.4 * light), 0.85 * mouth)
    mix(pale, np.clip(-dent, 0, 0.3) * 0.9 * trunk)
    # depth: pores, folds of age, creases of the lips
    height += (a.pore - 0.45) * (0.10 + 0.10 * bump(x, y, 0, 6.98, 0.32, 0.25)) * front * (1 - lip)
    height -= 0.30 * lip * step(0.30, 0.0, crease)
    height -= folds(x, y, z, front, n2, age, chance)
    shine = 0.42 + 0.22 * bump(x, y, 0, 7.75, 0.35, 0.22) * front + 0.30 * nose + 0.35 * lip + 0.18 * cheek + 0.12 * lid + 0.10 * n1 - 0.16 * beard * stubble - 0.25 * palm + 0.12 * trunk - 0.3 * full
    marks(folk, body, mix, height, p, front, trunk, deep, main, blood)
    flesh(folk, body, mix, height, p, trunk, hand, main, deep, blood, hair, a, man)
    colour = c * (1 + 0.05 * n3 + 0.04 * n2)[..., None]
    out = np.zeros((ppl_atlas.SIZE ** 2, 6), np.float32)
    out[a.inside] = np.concatenate([colour, (0.5 + 0.5 * height)[..., None], hollow[..., None], shine[..., None]], -1)
    out[a.inside, 3] += (np.random.default_rng(3).random(len(a.inside)) - 0.5) / 255 * 1.5      # no steps in the height
    out = np.clip(ppl_atlas.fill(out.reshape(ppl_atlas.SIZE, -1, 6), a.face.reshape(ppl_atlas.SIZE, -1) >= 0), 0, 1)
    teeth(out, age)
    return out[..., :3], out[..., 3:]


def is_man(folk):
    """0 a woman, 1 a man, as far as the shapes say."""
    return float(np.clip(sum(w for t, w in folk["targets"].items() if "-male-" in t and t.split("-")[0] in ("african", "asian", "caucasian")), 0, 1))


def teeth(out, age):
    """The rows that ppl_face.teeth() shows, and the red of the tongue."""
    K = ppl_atlas.K
    u, v = np.meshgrid(((np.arange(256 * K) + 0.5) / K - 8) / 240, ((np.arange(38 * K) + 0.5) / K - 3) / 32)
    half = np.abs(u - 0.5) * 2
    for k, (y0, edges) in enumerate(((807, [0, .125, .235, .35, .48, .62, .78, 1.1]), (843, [0, .085, .175, .28, .40, .54, .72, 1.1]))):
        gap = np.min([np.abs(half - e) for e in edges[1:]] + [half], 0) * 120
        gum = step(0.30, 0.20, v + 0.10 * np.exp(-(gap / 5.0) ** 2) * -1)
        tooth = np.array([0.93, 0.88, 0.78]) * (1 - 0.10 * age) - np.array([0.02, 0.10, 0.20]) * age
        c = tooth * (0.80 + 0.20 * np.clip(gap / 4, 0, 1) ** 0.7)[..., None] * (1 - 0.45 * np.exp(-(gap / 0.9) ** 2))[..., None]
        c = c * (1 - 0.65 * step(0.35, 1.0, half))[..., None]                # deep in the mouth it is dark
        c += (np.array([0.62, 0.27, 0.27]) - c) * gum[..., None]
        out[y0 * K:(y0 + 38) * K, 652 * K:908 * K, :3] = c
        out[y0 * K:(y0 + 38) * K, 652 * K:908 * K, 3:] = np.stack([0.5 + 0.12 * np.clip(gap / 5, 0, 1) - 0.1 * gum, np.full_like(u, 0.95), np.full_like(u, 0.85)], -1)
    out[826 * K:866 * K, 930 * K:970 * K] = [0.60, 0.28, 0.28, 0.5, 0.9, 0.6]


def beard_zone(x, y, z, facing):
    ax = np.abs(x)
    edge = np.interp(ax, [0.0, 0.25, 0.40, 0.55, 0.66, 0.80], [6.78, 6.78, 6.72, 6.86, 7.20, 7.25])     # upper line of a beard over the cheek
    under = np.interp(ax, [0.0, 0.35, 0.6, 0.8], [5.95, 6.0, 6.2, 6.5])
    lip, top, low = lips(x, y)
    out = step(-0.05, 0.06, edge - y) * step(-0.12, 0.10, y - under) * step(0.28, 0.42, z + 0.25 * (ax < 0.6))
    mouth = step(0.0, 0.03, np.maximum(y - top, low - y)) + step(0.262, 0.285, ax)
    below = 1 - 0.75 * bump(ax, y, 0.17, 6.45, 0.07, 0.05)
    middle = 1 - 0.5 * bump(x, y, 0, 6.75, 0.035, 0.05)
    return np.clip(out, 0, 1) * np.clip(mouth, 0, 1) * below * middle


def folds(x, y, z, front, n2, age, chance):
    """Lines that laughing, frowning and years leave. More than nothing at 20, deep at 60."""
    ax = np.abs(x)
    line = lambda d, w: np.exp(-(d / w) ** 2)
    out = 0.0
    nose = 6.93 - (ax - 0.185) * 1.75 - 1.3 * (ax - 0.185) ** 2          # from the wing of the nose beside the mouth
    out = out + (0.10 + 0.75 * age) * line(y - nose, 0.014 + 0.02 * age) * step(0.175, 0.20, ax) * step(0.36, 0.30, ax)
    for k, at in enumerate((7.60, 7.70, 7.80, 7.89)):
        wave = at + 0.018 * np.cos(ax * 7 + k) + 0.02 * n2
        out = out + 0.62 * step(0.25, 0.9, age) * line(y - wave, 0.011) * step(0.46, 0.25, ax + 0.05 * n2)
    out = out + 0.65 * step(0.2, 0.9, age) * line(ax - 0.052 - 0.10 * (y - 7.45), 0.011) * step(7.38, 7.43, y) * step(7.58, 7.50, y)
    for k in range(4):                                                    # beside the eyes
        way = 7.285 + (k - 1.4) * 0.030 + (ax - 0.47) * (k - 1.3) * 0.42
        out = out + 0.55 * step(0.25, 0.9, age) * line(y - way, 0.007) * step(0.46, 0.49, ax) * step(0.62, 0.54, ax)
    under = 7.195 - 0.42 * (ax - 0.30) ** 2 - 0.10 * (0.30 - ax)
    out = out + (0.12 + 0.55 * age) * line(y - under, 0.012 + 0.008 * age) * step(0.17, 0.21, ax) * step(0.45, 0.38, ax)
    out = out + (0.10 + 0.35 * age) * line(y - 6.455 + 0.6 * ax * ax, 0.018) * step(0.16, 0.10, ax)
    return out * front


def ink(u, v):
    """A pattern of our own for a painted skin: rows of teeth, waves and dots between lines. u goes around, v along; 1 = one row."""
    row, f = np.floor(v), v % 1
    kind = (row.astype(int) % 4 + 4) % 4
    teeth_ = f < np.abs((u * 1.0) % 1 - 0.5) * 2 * 0.80 + 0.05
    wave = np.abs(f - 0.5 - 0.22 * np.sin(u * 2 * np.pi)) < 0.14
    dots_ = np.hypot((u * 1.0) % 1 - 0.5, (f - 0.5) * 1.0) < 0.24
    steps_ = (np.floor(u * 2) + np.floor(f * 3)) % 2 < 1
    line = (f < 0.09) | (f > 0.93)
    return np.where(line, 1.0, np.select([kind == 0, kind == 1, kind == 2], [teeth_, wave, dots_], steps_))


def flesh(folk, body, mix, height, p, trunk, hand, main, deep, blood, hair, a, man):
    """What makes a body alive from near: patches of sun and blood, veins on the arms, pores everywhere, hair on chest, arms and shins."""
    x, y, z = p.T
    ax = np.abs(x)
    b = body.base
    sho, elb, wri = (b.points[b.joints[j][0]].mean(0) for j in ("upperarm01.L", "lowerarm01.L", "wrist.L"))
    q = p * [1, 1, 1]
    q = np.stack([ax, y, z], 1)
    along = lambda m, n: np.clip(((q - m) @ (n - m)) / ((n - m) @ (n - m)), -0.5, 1.5)
    fore, upper = along(elb, wri), along(sho, elb)
    arm = trunk * step(sho[0] - 0.25, sho[0] + 0.25, ax) * (y > 0.5)
    low = arm * step(-0.10, 0.15, fore) + hand * 0.7
    tan = noise(p, 1.6, 41)
    mix(deep * 0.45 + main * 0.55, trunk * 0.42 * step(-0.1, 0.8, tan))
    mix(blood, trunk * (0.30 * step(0.1, 0.8, noise(p, 0.8, 43)) + 0.22 * step(0.2, 0.7, noise(p, 0.30, 44))))
    mix(blood * [0.95, 0.85, 0.85], 0.30 * trunk * step(0.55, 0.0, np.hypot(ax - elb[0], y - elb[1])))
    mix(deep * 0.6 + main * 0.4, 0.35 * low)
    q0 = b.points                                        # the two points of the chest that stand out most
    some = (np.abs(q0[:, 0]) > 0.7) & (np.abs(q0[:, 0]) < 1.6) & (q0[:, 1] > 3.7) & (q0[:, 1] < 5.0) & (q0[:, 2] > 0.6)
    some &= np.isin(np.arange(len(q0)), np.unique(b.faces["body"]))
    if some.any():
        out = q0[some][:, 2] - 0.05 * np.abs(np.abs(q0[some][:, 0]) - 1.1)
        c0 = np.abs(q0[some][np.argmax(out)])
        r = np.hypot(np.hypot(ax - c0[0], y - c0[1]), 0.6 * (z - c0[2]))
        mix(deep * [0.80, 0.52, 0.50] + main * 0.12, 0.78 * trunk * (z > 0.2) * step(0.155, 0.115, r + 0.02 * noise(p, 0.05, 81)))
        height += 0.35 * trunk * (z > 0.2) * step(0.055, 0.025, r)
    much = folk.get("veins", 0.8 if man else 0.45)
    way = p + 0.18 * np.stack([noise(p, 0.5, 51), noise(p, 0.5, 52), noise(p, 0.5, 53)], 1)
    d = (elb - sho) / np.linalg.norm(elb - sho)
    along_ = (np.stack([np.abs(way[:, 0]), way[:, 1], way[:, 2]], 1) @ d)[:, None] * d
    thin_ = np.stack([np.abs(way[:, 0]), way[:, 1], way[:, 2]], 1) - along_ * 0.72
    v = np.exp(-(noise(thin_, 0.42, 55) / 0.10) ** 2) * step(-0.25, 0.25, noise(p, 1.1, 56))
    v = v * (low * 1.0 + arm * 0.45 * (1 - low))
    height += much * 0.34 * v
    mix(np.array([0.30, 0.34, 0.36], np.float32) * (0.35 + main.mean()), 0.20 * much * v)
    height += (a.pore - 0.45) * 0.085 * trunk + noise(p, 0.035, 61) * 0.05 * trunk
    fur = folk.get("fur", 0.0)
    if fur > 0:
        lean = p + 0.10 * np.stack([noise(p, 0.3, 74), noise(p, 0.3, 75), 0 * x], 1) + np.stack([0.35 * np.sign(x) * y * 0.4, 0 * x, 0 * x], 1)
        k = np.maximum(noise(lean * [1, 0.12, 1], 0.014, 71), noise(lean * [1, 0.16, 1], 0.019, 73) - 0.1)
        chest = trunk * (z > 0.2) * np.exp(-((ax / 1.15) ** 4 + ((y - 4.55) / 0.95) ** 4)) + trunk * (z > 0.2) * 0.8 * np.exp(-((x / 0.22) ** 2 + ((y - 3.2) / 1.2) ** 4))
        shin = trunk * step(-3.0, -4.0, y)
        zone = np.clip(chest * step(-0.6, 0.4, noise(p, 0.4, 72)) + 0.75 * low * (1 - hand) + 0.6 * shin, 0, 1)
        mix(hair * 0.40 + deep * 0.30, fur * zone * (0.16 + 0.62 * step(0.22, 0.50, k)))
        height += 0.10 * fur * zone * step(0.2, 0.5, k)


def marks(folk, body, mix, height, p, front, trunk, deep, main, blood):
    """Scars and painted signs, by name."""
    x, y, z = p.T
    b = body.base
    for name in [m for m in folk.get("marks", []) if m.startswith("ink")]:
        colour = main * 0.22 + np.array([0.02, 0.05, 0.07])
        if name == "ink_arm":                            # from the shoulder to above the elbow, his left
            a, e = (b.points[b.joints["upperarm01.L"][0]].mean(0), b.points[b.joints["lowerarm01.L"][0]].mean(0))
            d = (e - a) / np.linalg.norm(e - a)
            q = p - a
            v = q @ d / np.linalg.norm(e - a)
            s = np.cross(d, [0, 0, 1.0])
            s /= np.linalg.norm(s)
            turn = np.arctan2(q @ s, q @ np.cross(d, s))
            some = trunk * step(-0.12, -0.08, v) * step(0.80, 0.78, v) * (x > 0.9)
            mix(colour, 0.82 * some * ink(turn / (2 * np.pi) * 11, v * 9))
        if name == "ink_chest":                          # a half ring over the same side of the chest
            r = np.hypot(x - 1.55, (y - 4.4) * 1.0)
            turn = np.arctan2(y - 4.4, x - 1.55)
            some = trunk * (z > 0.2) * (r > 0.55) * (r < 1.45) * (x > 0.12) * (x < 2.0) * (y > 3.7)
            mix(colour, 0.82 * some * ink(turn * 3.0, (r - 0.55) / 0.225))
    for name in folk.get("marks", []):
        if name.startswith("scar"):
            table = {"scar_brow": [(0.34, 7.56), (0.37, 7.44), (0.40, 7.36)], "scar_cheek": [(-0.52, 7.10), (-0.44, 6.98), (-0.40, 6.84)], "scar_lip": [(0.10, 6.76), (0.13, 6.68), (0.14, 6.60)], "scar_nose": [(-0.11, 7.14), (0.02, 7.10), (0.12, 7.12)]}
            pts = np.array(table[name])
            d = np.full(x.shape, 9.0, np.float32)
            for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
                t = np.clip(((x - x0) * (x1 - x0) + (y - y0) * (y1 - y0)) / ((x1 - x0) ** 2 + (y1 - y0) ** 2), 0, 1)
                d = np.minimum(d, np.hypot(x - x0 - t * (x1 - x0), y - y0 - t * (y1 - y0)))
            line = np.exp(-(d / 0.013) ** 2) * front
            mix(np.clip(main * 0.55 + blood * 0.45 + 0.10, 0, 1), line * 0.75)
            height += 0.35 * np.exp(-(d / 0.009) ** 2) * front - 0.25 * np.exp(-((d - 0.02) / 0.008) ** 2) * front
