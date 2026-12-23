"""The picture of strands that everybody's hair, beard and lashes share: 1024 x 512, every hair drawn by itself.

    picture().save("strands.webp")      red = tone of a strand, green = how far from the root, blue = a number of its own, alpha = where hair is
"""
import numpy as np
from PIL import Image, ImageDraw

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
    x0, y0, x1, y1 = PLACES["coil"]                      # tight curls seen from outside
    for i in range(1500):
        cx, cy, r = chance.uniform(x0 * w, x1 * w), chance.uniform(0, y1 * h), chance.uniform(2.5, 6.0)
        a = np.linspace(0, chance.uniform(3.5, 6.2), 9) + chance.uniform(0, 6)
        x = np.clip(cx + r * np.cos(a), x0 * w + 1, x1 * w - 2)
        strand(x, np.clip(cy + r * 0.8 * np.sin(a), 0, y1 * h - 3), 1.7, np.clip(30 + 120 * i / 1500 + chance.normal(0, 25), 10, 250), chance.uniform(0, 255))
    x0, y0, x1, y1 = PLACES["lash"]                      # roots at the lower edge
    for i in range(50):
        u = (i + chance.uniform(0.2, 0.8)) / 50
        long = (0.55 + 0.42 * np.sin(np.pi * np.clip(u * 0.85 + 0.12, 0, 1))) * chance.uniform(0.75, 1.0)
        lean = (u - 0.42) * 0.055 + chance.normal(0, 0.004)
        x = (x0 + (x1 - x0) * u + lean * t ** 1.5) * w
        strand(np.clip(x, 1, x1 * w - 2), (y1 - (y1 - y0) * (long * t + 0.0)) * h - 1, 1.7, 60, 90)
    small = [np.asarray(i.resize((w, h), Image.BOX), np.float32).copy() for i in (tone, own, cover)]
    x0, y0, x1, y1 = PLACES["braid"]
    box = slice(int(y0 * h), int(y1 * h)), slice(int(x0 * w), int(x1 * w))
    small[0][box], small[1][box], small[2][box] = plait(int(y1 * h) - int(y0 * h), int(x1 * w) - int(x0 * w), chance), 128, 255
    root = np.tile((np.arange(h) / h)[:, None], (1, w)) * 255
    out = np.stack([small[0], root, small[1], small[2]], -1)
    out[int(0.875 * h) - 1, :, 3] = 0
    cover_all = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")
    return cover_all


def plait(h, w, chance, knots=11):
    """The tone of a braid: fat strands that go under each other in the middle, each made of hairs."""
    v, u = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = (u + 0.5) / w * 2 - 1, v / h * knots
    top, out = np.full((h, w), -1.0, np.float32), np.full((h, w), 34.0, np.float32)
    for k in range(-1, knots + 1):
        for side in (-1, 1):
            x, y = (u * side - 0.44) / 0.62, v - k - 0.5 - 0.25 * side
            along, across = x * 0.86 - y * 0.50, x * 0.42 + y * 0.92      # it comes from outside above and goes in below
            z = 1 - (along / 1.12) ** 2 - (across / 0.60) ** 2
            on = z - along * 0.35 > top
            top = np.where(on, z - along * 0.35, top)
            hairs = np.sin(across * 46 + 5 * np.sin(along * 2 + k)) * 13 + np.sin(across * 91 + k * 7 + along * 5) * 10
            out = np.where(on & (z > 0), 18 + 190 * np.clip(z, 0, 1) ** 0.7 + hairs * 1.3, np.where(on, 8, out))
    return np.clip(out + chance.normal(0, 5, out.shape), 8, 240)
