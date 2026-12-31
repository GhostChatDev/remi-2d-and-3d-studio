"""Grounds and walls that go on for ever: a square picture whose left edge fits its right one, with colour, relief and shine, for the look "finished".
  python3 tools/sculpt/ground.py out=art size=1024 plaster paving crate          writes <out>/<name>_colour.jpg, _relief.jpg, _stuff.jpg (red shade, green rough, blue metal)
A new one is a function here: it gets x and y (0 to 1) and gives the height in millimetres, the colour, rough and metal; METRES says how wide the square is in the world."""
import os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from clay import soft, tone

METRES = {"plaster": 4.4, "paving": 3.0, "crate": 1.0, "sand": 3.0, "wood": 2.0}
mix = lambda a, b, t: a + (b - a) * np.asarray(t)[..., None]


def cloudy(x, y, many, seed=0, often=4):
    """Clouds that fit at the edges: so many from one side to the other."""
    out, sum_ = 0, 0
    for k in range(often):
        n = many * 2 ** k
        dice = np.random.default_rng(seed * 100 + k).uniform(-1, 1, (n, n))
        u, v = x * n, y * n
        i, j = np.floor(u).astype(int), np.floor(v).astype(int)
        f, g = u - i, v - j
        f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
        at = lambda a, b: dice[(j + b) % n, (i + a) % n]
        out = out + ((at(0, 0) * (1 - f) + at(1, 0) * f) * (1 - g) + (at(0, 1) * (1 - f) + at(1, 1) * f) * g) / 2 ** k
        sum_ += 1 / 2 ** k
    return out / sum_


def stones(x, y, across, down, gap, seed):
    """Rows of stones, every other row shifted. Gives: how far inside its own stone, in parts of a row, and a number for each stone."""
    r = np.floor(y * down)
    dice = np.random.default_rng(seed)
    shift = dice.uniform(0, 1, down)[r.astype(int) % down]
    u = (x + shift) * across
    c = np.floor(u)
    who = dice.uniform(0, 1, (down, across))[r.astype(int) % down, c.astype(int) % across]
    fx, fy = u - c, y * down - r
    k = across / down
    d = np.minimum(np.minimum(fx, 1 - fx) / k, np.minimum(fy, 1 - fy))
    return d - gap, who


def plaster(x, y):
    big, fine = cloudy(x, y, 4, 1), cloudy(x, y, 48, 2, 3)
    gone = soft(0.36, 0.41, cloudy(x, y, 5, 3) + 0.12 * cloudy(x, y, 30, 4, 2))          # where it has fallen off, bricks look out
    d, who = stones(x, y, 18, 44, 0.05, 5)
    brick = soft(0.0, 0.10, d + 0.03 * cloudy(x, y, 60, 6, 2))
    crack = np.exp(-(cloudy(x, y, 6, 7) / 0.010) ** 2) * soft(0.0, 0.25, cloudy(x, y, 3, 8))
    trowel = cloudy(x * 1.0, y, 16, 9, 2)
    high = (1 - gone) * (7 + 1.4 * big + 0.5 * fine + 0.9 * trowel - 2.2 * crack) + gone * (brick * 3.2 + 0.7 * fine * brick)
    c = mix(np.broadcast_to(tone("#d6b27e"), x.shape + (3,)), tone("#c0935c"), soft(-0.1, 0.6, big) * 0.6)
    c = mix(c, tone("#ead3a6"), soft(0.1, 0.6, trowel) * 0.35)
    c = mix(c, tone("#8a6a45"), np.clip(crack * 0.8 + soft(0.15, 0.6, cloudy(x, y, 7, 11)) * 0.25, 0, 1))
    b = mix(mix(np.broadcast_to(tone("#9c5b3a"), c.shape), tone("#b97a50"), who), tone("#8b7a62"), 1 - brick)
    return high, mix(c, b, gone), 0.88 - 0.06 * trowel, 0 * x


def paving(x, y):
    d, who = stones(x, y, 5, 7, 0.035, 21)
    fine = cloudy(x, y, 60, 22, 3)
    d = d + 0.018 * cloudy(x, y, 26, 23, 2)
    top = soft(0.0, 0.07, d)
    sand = soft(0.10, 0.45, cloudy(x, y, 5, 24) + 0.25 * cloudy(x, y, 40, 25, 2))
    chip = soft(0.55, 0.7, cloudy(x, y, 18, 26, 2)) * top
    high = top * (6 + 2.2 * (who - 0.5) + 0.5 * fine - 1.6 * chip) + (1 - top) * (1.2 + 0.8 * fine)
    high = np.maximum(high, sand * 6.6)
    c = mix(np.broadcast_to(tone("#b3a184"), x.shape + (3,)), tone("#8f8272"), who)
    c = mix(c, tone("#cbb893"), soft(0.0, 0.7, cloudy(x, y, 14, 27)) * 0.4)
    c = mix(c, tone("#7a6448"), 1 - top)
    return high, mix(c, tone("#d9bd8a"), sand * 0.85), 0.82 + 0.10 * sand - 0.10 * top * who, 0 * x


def sand(x, y):
    wave = np.sin((y * 9 + 0.35 * cloudy(x, y, 4, 31)) * 2 * np.pi) * 0.5 + 0.5
    fine = cloudy(x, y, 90, 32, 3)
    lump = cloudy(x, y, 7, 33)
    stone = soft(0.62, 0.72, cloudy(x, y, 34, 34, 2))
    c = mix(np.broadcast_to(tone("#d8ba86"), x.shape + (3,)), tone("#b9945f"), soft(-0.2, 0.7, lump) * 0.5 + 0.2 * (1 - wave))
    return 1.6 * wave + 3 * lump + 0.6 * fine + 5 * stone, mix(c, tone("#94826a"), stone), 0.94 - 0.1 * stone, 0 * x


def boards(x, y, many, seed):
    n = np.floor(y * many)
    dice = np.random.default_rng(seed).uniform(0, 1, many)[n.astype(int) % many]
    f = y * many - n
    grain = cloudy((x * 1.0 + dice) % 1.0, (y * 9) % 1.0, 6, seed + 1, 4)
    ring = np.sin((f * 5 + 1.4 * cloudy((x + dice) % 1.0, y, 5, seed + 2, 2) + dice * 9) * 6.28)
    gap = np.minimum(f, 1 - f) / many
    return gap, dice, grain * 0.6 + ring * 0.4


def wood(x, y):
    gap, who, g = boards(x, y, 8, 41)
    top = soft(0.0, 0.004, gap)
    c = mix(mix(np.broadcast_to(tone("#8d5f38"), x.shape + (3,)), tone("#6e4526"), who), tone("#b5834f"), soft(-0.2, 0.8, g) * 0.5)
    return top * (4 + 0.7 * g + 1.0 * who), mix(tone("#22150c") * np.ones_like(c), c, top), 0.72 - 0.08 * g, 0 * x


def crate(x, y):
    """One side of a box: boards, a frame round them, one beam across, nails."""
    gap, who, g = boards(x, y, 6, 51)
    top = soft(0.0, 0.004, gap)
    edge = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y))
    beam = np.abs((x - y) / 1.414)
    frame = np.maximum(soft(0.105, 0.100, edge), soft(0.052, 0.047, beam) * soft(0.095, 0.100, edge))
    side = (np.minimum(y, 1 - y) < np.minimum(x, 1 - x)) | (edge > 0.105)
    g2 = np.where(side, cloudy(x, (y * 7) % 1.0, 5, 53), cloudy((x * 7) % 1.0, y, 5, 54))
    high = np.maximum(top * (4 + 0.7 * g + who), frame * (15 + 0.8 * g2)) - 1.5 * np.exp(-((edge - 0.103) / 0.003) ** 2)
    nail = np.zeros_like(x)
    for a in (0.05, 0.95):
        for b in (0.05, 0.27, 0.5, 0.73, 0.95):
            for u, v in ((a, b), (b, a)):
                nail = np.maximum(nail, soft(0.011, 0.008, np.hypot(x - u, y - v)))
    c = mix(mix(np.broadcast_to(tone("#a87a48"), x.shape + (3,)), tone("#8a5e34"), who), tone("#c99c64"), soft(-0.1, 0.8, g) * 0.45)
    c = mix(tone("#2a1a0e") * np.ones_like(c), c, np.maximum(top, frame))
    c = mix(c, mix(np.broadcast_to(tone("#9a6c3c"), c.shape), tone("#c39660"), soft(-0.3, 0.7, g2)), frame)
    return high + 1.6 * nail, mix(c, tone("#6d6a66"), nail), 0.70 - 0.3 * nail, nail * 0.9


def make(name, size, out):
    x, y = np.meshgrid((np.arange(size) + 0.5) / size, (np.arange(size) + 0.5) / size)
    high, colour, rough, metal = globals()[name](x, y)
    dot = METRES[name] * 1000 / size                                      # millimetres
    blur = lambda a, mm: gaussian_filter(a, max(mm / dot, 0.5), mode="wrap")
    high = blur(high, 0.8)
    sx, sy = (np.roll(high, -1, 1) - np.roll(high, 1, 1)) / (2 * dot), (np.roll(high, -1, 0) - np.roll(high, 1, 0)) / (2 * dot)
    n = np.stack([-sx, sy, np.ones_like(sx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    deep = np.clip((blur(high, 14) - high) / 5, 0, 1)
    out_ = np.clip((high - blur(high, 5)) / 2.2, 0, 1)
    shade = np.clip(1 - 0.75 * deep, 0.2, 1)
    colour = colour * (0.55 + 0.45 * shade)[..., None] * (1 + 0.30 * out_)[..., None]
    c = np.where(colour <= 0.0031308, colour * 12.92, 1.055 * np.maximum(colour, 1e-6) ** (1 / 2.4) - 0.055)
    for what, a in (("colour", c), ("relief", n * 0.5 + 0.5), ("stuff", np.stack([shade, np.clip(rough, 0.05, 1), metal], -1))):
        Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(out, "%s_%s.jpg" % (name, what)), quality=88)


if __name__ == "__main__":
    said = dict(a.split("=", 1) for a in sys.argv[1:] if "=" in a)
    os.makedirs(said.get("out", "."), exist_ok=True)
    for name in [a for a in sys.argv[1:] if "=" not in a] or list(METRES):
        make(name, int(said.get("size", 1024)), said.get("out", "."))
        print(name)
