"""The earth under a painted world: its inside, how it darkens with depth, the blocks of old walls and what lies sunk in it. wld_ground lays the turf on top.
    fill(kind, rng) -> [SIDE, SIDE, 5]       depth(kind, rng) -> [DEEP, W, 5]       finds(earth, rng) -> four pictures
"""
import math

import numpy as np

import wld_brush as b
import wld_built as w
import wld_grow as g
import wld_stone
import wld_stroke


W, HIGH, LINE, SIDE = 2048, 288, 100, 1024
DEEP = 448           # px of the earth strip; under it the last colour goes on
EARTH = {"brown": ["40383f", "5a4b4b", "786250", "967b62", "b89c7a"], "dark": ["33343f", "464650", "5c5a5c", "777168", "97907e"], "clay": ["55423f", "76594c", "9a775c", "bd9672", "dcbb92"], "blue": ["2f3a4a", "42505e", "5a6a70", "78867f", "9ea692"]}


def _earth(rng, shape, colours, pebbles, size, loop_y=False):
    """Earth: soft lumps, a few layers, stones that sit in it, each with its lit head."""
    n = lambda c, o=4, s=(1, 1), k=0.5: b.noise(shape, c, rng, o, s, k, True)
    lump = n(120, 5, (1.8, 1), 0.52)
    gy, gx = np.gradient(b.blur(lump, 3, True))
    l = 0.34 + (gx * 0.8 + gy) * 15 + (n(320, 3) - 0.5) * 0.20
    p = b.Puffs(shape, rng, (-0.55, -0.72), 0.40, loop=True)
    for _ in range(pebbles):
        r = size * rng.uniform(0.35, 1.0) ** 1.5 * 2
        p.put(rng.uniform(0, shape[1]), shape[0] * rng.uniform(0.03, 0.97), r, -0.02, 0.95, rng.uniform(0.50, 0.78), 1.2)
    a = b.smooth(p.a, 0.35, 0.75)
    shade = b.smooth(np.roll(a, (5, 4), (0, 1)) - a, 0, 0.8)
    l = l * (1 - a) + (0.12 + 0.62 * p.t) * a - 0.16 * shade
    tone = 0.16 + 0.56 * l + (n(210, 4, (2, 1)) - 0.5) * 0.24
    rgb = b.ramp(colours, tone)
    rgb = b.mix(rgb, b.ramp(w.STONE["warm"], 0.05 + 0.65 * l), a * 0.62)
    return b.flat(shape, rgb, np.clip(l, 0, 1))


def fill(kind, rng, side=SIDE):
    """The inside of the ground. It has no upper and no lower end, and nothing in it that the eye would find again."""
    if kind == "stone":
        pic = _blocks(rng, (side, side), w.STONE["blue"], 150, 92)
    else:
        pic = _earth(rng, (side, side), EARTH[kind], 46, 15)
    half = side // 2                                                     # the seam between below and above is painted over once
    out = wld_stroke.brushed(pic, wld_stroke.flow_of(wld_stroke.gray(pic), 5, 0.15, True), rng, (20, 11, 6), 0.86, 0.010, 0.035, None, 0.030, loop=True)
    again = np.roll(out, half, 0)
    t = b.smooth(np.abs(np.arange(side) - half).astype(np.float32), 30, 150)[:, None, None]
    other = np.roll(out, (half // 2, 300), (0, 1))
    out = np.roll(again * t + other * (1 - t), -half, 0)
    out[..., 4] = 1.0
    return out


CALM = {"brown": "3a3238", "dark": "2c2f3a", "clay": "4a383a", "blue": "2a3340", "stone": "2e3646"}      # what the depth ends in


def depth(kind, rng):
    """The earth by its depth: a lit lip, a middle with a few large layers that lie slantwise and roots that hang into it, then a calm dark that ends in one colour. Few things in it, so that the eye rests."""
    shape = (DEEP, W)
    x, y = b.grid(shape)
    if kind == "stone":
        pic = _blocks(rng, shape, w.STONE["blue"], 158, 90)
        l, rgb = pic[..., 3] * 0.85, pic[..., :3]
    else:
        c = EARTH[kind]
        wave = (b.line_noise(W, 520, rng, 3, loop=True)[None] - 0.5) * 90
        way = 26 * np.sin(x / W * 2 * math.pi * 2 + 1.0)                                      # the layers lie slantwise, up and down twice in the strip
        level = y + wave + way + (b.noise(shape, 90, rng, 3, (3, 1), loop=True) - 0.5) * 16
        rgb, l = b.ramp(c, np.full(shape, 0.30, np.float32)), np.full(shape, 0.34, np.float32)
        for top, tone, much in ((74, 0.37, 0.9), (132, 0.21, 0.9), (206, 0.31, 0.8), (276, 0.17, 1.0)):      # four of them, each with a soft light upper edge
            here = b.smooth(level, top, top + 7)
            t = tone + (b.noise(shape, 130, rng, 3, (2.6, 1), loop=True) - 0.5) * 0.18
            rgb = b.mix(rgb, b.ramp(c, t), here * much)
            l = l * (1 - here * 0.8) + here * 0.8 * (0.10 + 0.8 * t)
            l = l + 0.10 * np.exp(-((level - top - 8) / 9.0) ** 2) - 0.14 * np.exp(-((level - top + 7) / 12.0) ** 2)
        lump = b.noise(shape, 70, rng, 4, (1.8, 1), loop=True)
        gy, gx = np.gradient(b.blur(lump, 3, True))
        l = l + (gx * 0.8 + gy) * 5
        p = b.Puffs(shape, rng, (-0.55, -0.72), 0.40, loop=True)                                 # stones in small families, not strewn
        for cx in rng.uniform(0, W, 7):
            cy = rng.uniform(70, 230)
            for _ in range(int(rng.integers(2, 6))):
                p.put(cx + rng.normal(0, 44), cy + rng.normal(0, 13), rng.uniform(8, 26), -0.02, 0.95, rng.uniform(0.50, 0.72), 1.2)
        a = b.smooth(p.a, 0.35, 0.75)
        l = l * (1 - a) + (0.10 + 0.50 * p.t) * a - 0.12 * b.smooth(np.roll(a, (5, 4), (0, 1)) - a, 0, 0.8)
        rgb = b.mix(rgb, b.ramp(w.STONE["warm" if kind != "blue" else "blue"], 0.05 + 0.60 * l), a * 0.62)
    pic = b.flat(shape, rgb, np.clip(l, 0, 1))
    if kind != "stone":                                                                      # roots that hang along the slope, thin, from the turf into the middle
        p = b.Pad(W, DEEP, loop=True)
        for cx in np.linspace(0, W, 9, endpoint=False) + rng.uniform(-70, 70, 9):
            for _ in range(int(rng.integers(1, 4))):
                px, long_ = cx + rng.normal(0, 40), rng.uniform(80, 210)
                side = rng.normal(0, 46)
                g.trunk(p, rng, [(px, -8), (px + side * 0.2, long_ * 0.35), (px + side * 0.8, long_ * 0.7), (px + side, long_)], [rng.uniform(5, 11), 6, 3.5, 1.2], "brown" if kind != "blue" else "blue")
        pic = b.over(pic, p.get())
    lip = 1 - b.smooth(y, 8, 52)
    pic[..., 3] = np.clip(pic[..., 3] * (1 - 0.86 * b.smooth(y, 70, 330)) + 0.18 * lip, 0, 1)
    down = b.smooth(y + (b.noise(shape, 240, rng, 3, loop=True) - 0.5) * 90, 110, DEEP - 40)
    pic[..., :3] = b.mix(pic[..., :3], b.hexa(CALM[kind]), down)
    pic = wld_stroke.brushed(pic, wld_stroke.flow_of(wld_stroke.gray(pic), 5, 0.12, True), rng, (22, 12, 6), 0.86, 0.008, 0.025, None, 0.028, loop=True)
    end = b.smooth(y, DEEP - 70, DEEP - 8)
    pic[..., :3], pic[..., 3], pic[..., 4] = b.mix(pic[..., :3], b.hexa(CALM[kind]), end), pic[..., 3] * (1 - end), 1.0
    return pic


def finds(earth, rng):
    """What the earth holds: four larger things, half sunk and of low contrast. The game sets one down every now and then, never the same twice in a row."""
    out = []
    for k in range(4):
        W_, H_ = 260, 210
        p = b.Pad(W_, H_)
        x, y = b.grid((H_, W_))
        pic = np.zeros((H_, W_, 5), np.float32)
        if k == 0:                                                                            # posts of an old jetty
            for px, top, lean in ((96, 34, 10), (150, 62, -5)):
                w.post(p, rng, px, top, 190, 27, w.WOOD["brown"], 0.42, 0.5, lean)
            w.boards(p, rng, [(60, 92), (206, 74), (208, 92), (62, 111)], w.WOOD["brown"], 0.4, 2, upright=False)
        elif k == 1:                                                                          # a knot of roots round a stone
            pic = wld_stone.lay(pic, wld_stone.rock(rng, 130, 92, "gray", 0.0), 132, 158)
            for a, thick, far in ((-1.0, 9, 1.0), (-0.45, 15, 0.8), (0.35, 7, 0.55), (1.05, 11, 1.1)):       # they come from one side, thick and thin, and part round it
                g.trunk(p, rng, [(96 + a * 14, 4), (112 + a * 66, 62 + 20 * abs(a)), (126 + a * 86, 126 + rng.normal(0, 9)), (130 + a * 100 * far, 150 + 44 * far)], [thick, thick * 0.8, thick * 0.5, 1.5], "brown")
        elif k == 2:                                                                          # the corner of a sunken wall
            w.courses(p, rng, [(40, 66), (200, 44), (212, 168), (52, 184)], w.STONE["warm" if earth != "blue" else "blue"], 0.42, 3, 4)
        else:                                                                                 # a row of flat stones, a path of long ago
            for u in range(6):
                small = wld_stone.rock(rng, rng.uniform(42, 66), rng.uniform(26, 38), "gray", 0.0)
                pic = wld_stone.lay(pic, small, 30 + u * 40, 118 + 14 * math.sin(u * 1.1) + rng.normal(0, 4))
        pic = b.over(pic, p.get())
        gone = b.smooth(1 - np.hypot((x - W_ / 2) / (W_ / 2), (y - H_ * 0.48) / (H_ * 0.52)) + (b.noise((H_, W_), 50, rng, 4) - 0.5) * 0.5, 0.02, 0.24)      # it goes over into the earth on all sides
        pic[..., 4] *= gone * 0.86
        pic[..., :3] = b.mix(pic[..., :3], b.ramp(EARTH[earth], 0.10 + 0.55 * pic[..., 3]), 0.62)
        pic[..., 3] *= 0.55
        out.append(wld_stroke.finish(pic, rng, (8, 5, 3), 0.03, 0.1))
    return out


def _blocks(rng, shape, colours, wide, high, leaf="blue"):
    """Old masonry: large blocks in rows, worn round, some sunk."""
    x, y = b.grid(shape)
    rows = max(1, round(shape[0] / high))
    cols = max(1, round(shape[1] / wide))
    n = lambda c, o=4: b.noise(shape, c, rng, o, loop=True) - 0.5
    v = (y + n(90) * 16) / (shape[0] / rows)
    row = np.floor(v)
    u = (x + n(90) * 18) / (shape[1] / cols) + np.mod(row * 0.38, 1.0)
    c = np.floor(u)
    own = np.mod(np.sin(np.mod(c, cols) * 127.1 + np.mod(row, rows) * 311.7) * 43758.5453, 1.0)
    fu, fv = np.mod(u, 1) * wide, np.mod(v, 1) * high
    left, top = np.minimum(fu, wide - fu), np.minimum(fv, high - fv)
    gap = np.minimum(left, top) + n(24, 3) * 7
    l = 0.40 + (own - 0.5) * 0.22 + 0.24 * b.smooth(11 - fv, 0, 9) + 0.16 * b.smooth(10 - fu, 0, 8) - 0.22 * b.smooth(fv - high + 15, 0, 13) - 0.12 * b.smooth(fu - wide + 13, 0, 11)
    l = l + n(70, 5) * 0.42 - 0.40 * b.smooth(5.0 - gap, 0, 4)
    rgb = b.ramp(colours, 0.10 + 0.62 * l + (own - 0.5) * 0.12)
    wet = b.smooth(n(170, 5) + 0.5, 0.60, 0.74)
    rgb = b.mix(rgb, b.mix(b.ramp(g.LEAF[leaf], l * 0.8), b.ramp(colours, l * 0.8), 0.4), wet * 0.50)
    return b.flat(shape, rgb, np.clip(l, 0, 1))
