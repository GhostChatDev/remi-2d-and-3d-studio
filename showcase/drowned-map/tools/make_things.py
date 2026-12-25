#!/usr/bin/env python3
"""Paints the small things of the game with the brush of the studio (tools/pictures): chest, letter box, nets with a bottle, Odo's boat, apples, a straw man, the shavings of the map (after make_map.py), and the window of the inn as a portrait.
python3 make_things.py  ->  ../things/sheet.webp, sheet_light.webp, sheet.json (where each lies and where it stands), ../things/face_*.webp"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "..", "tools", "pictures"))
import wld_brush as b                                              # noqa: E402
import wld_built                                                   # noqa: E402
import wld_stroke                                                  # noqa: E402
import wld_things                                                  # noqa: E402
import wld_yard                                                    # noqa: E402

OUT = os.path.join(HERE, "..", "things")
WOOD, TAR = wld_built.WOOD["brown"], wld_built.WOOD["tar"]
GLASS = ["1d3a3a", "3f7a70", "9fd0b4"]
GOLD = ["6d4420", "c98a34", "ffe09a"]
PAPER = ["8c7650", "d9c08c", "f8ebc4"]


def done(p, rng, sizes=(4, 2), keeps=0.62):
    """The strokes of the brush over the drawing, thin lines stay."""
    drawn = p.get()
    pic = wld_stroke.finish(drawn, rng, sizes, 0.026, math.pi / 2, r=1.5, turn_by=0.06)
    pic[..., :4] = pic[..., :4] * (1 - keeps) + drawn[..., :4] * keeps
    return pic


def chest(rng, is_open):
    p = b.Pad(250, 220)
    x, y, w, h = 116, 200, 150, 74
    left, right = x - w / 2, x + w / 2
    back = (32, -20)                                               # how far its depth goes
    c = wld_built.col
    p.shape([(left - 8, y + 5), (right + 6, y + 6), (right + back[0] + 8, y + back[1] + 6), (left + 20, y - 8)], "1d1512", 0.05, 110)
    wld_built.boards(p, rng, [(right, y - h), (right + back[0], y - h + back[1]), (right + back[0], y + back[1]), (right, y)], WOOD, 0.16, 3, upright=False, worn=0)
    wld_built.boards(p, rng, [(left, y - h), (right, y - h), (right, y), (left, y)], WOOD, 0.56, 3, upright=False)
    if is_open:
        p.shape([(left, y - h), (right, y - h), (right + back[0], y - h + back[1]), (left + back[0], y - h + back[1])], c(WOOD, 0.0), 0.02)
        for i in range(9):                                         # reeds and paper look out of it
            u = left + 20 + i * 15
            p.stroke([(u, y - h + 2), (u + 4, y - h - 20), (u + rng.normal(8, 6), y - h - 34 - rng.uniform(0, 14))], 5, b.ramp(["6d6a34", "a8a052", "dccf86"], np.float32(rng.uniform(0.4, 0.9))), 0.6, rng)
        p.shape([(x - 26, y - h + 4), (x - 18, y - h - 30), (x + 30, y - h - 36), (x + 34, y - h + 2)], b.hexa(PAPER[1]), 0.8)
        p.limb([(x - 12, y - h - 18), (x + 24, y - h - 24)], 2.0, "5a4a38", 0.4)
        lid = [(left + back[0] - 2, y - h + back[1]), (right + back[0] - 2, y - h + back[1]), (right + back[0] + 18, y - h + back[1] - 62), (left + back[0] + 14, y - h + back[1] - 62)]
        p.shape([(u + 4, v + 2) for u, v in lid], c(WOOD, 0.0), 0.02)
        wld_built.boards(p, rng, [lid[3], lid[2], lid[1], lid[0]], WOOD, 0.24, 3, upright=False, worn=0)
        for k in (0.14, 0.86):
            q = [wld_built.at([lid[3], lid[2], lid[1], lid[0]], k, v) for v in (0, 0.5, 1)]
            p.stroke(q, 11, b.ramp(GOLD, np.float32(0.35)), 0.35, rng)
    else:
        n = 9
        arch = [(left - 4 + (w + 8) * i / (n - 1), y - h - 34 * math.sin(math.pi * i / (n - 1)) ** 0.62 * (0.94 if i in (0, n - 1) else 1)) for i in range(n)]
        far = [(u + back[0], v + back[1]) for u, v in arch]
        for i in range(n - 1):                                     # the lid is a barrel: board after board, darker to the back
            t = 0.86 - 0.62 * i / (n - 2)
            p.shape([arch[i], far[i], far[i + 1], arch[i + 1]], c(WOOD, 0.12 + 0.7 * t), t)
            p.limb([arch[i], far[i]], 2.0, c(WOOD, 0.0), 0.05)
        p.shape(arch + [(right + 4, y - h), (left - 4, y - h)], c(WOOD, 0.48), 0.50)
        for i in range(5):
            u = left + 14 + i * 30
            p.stroke([(u, y - h - 4), (u + 12, y - h - 14 - 10 * math.sin(math.pi * (i + 0.5) / 5))], 6, c(WOOD, rng.uniform(0.35, 0.7)), 0.55, rng)
        p.limb(arch, 6, c(WOOD, 0.05), 0.06)
        p.limb([(u, v - 1.5) for u, v in arch], 3, c(WOOD, 0.95), 0.9)
        for k in (2, 6):                                           # two bands of brass over it
            p.limb([(arch[k][0], y), (arch[k][0], y - h), arch[k], far[k]], 12, b.ramp(GOLD, np.float32(0.12)), 0.12)
            p.stroke([(arch[k][0] - 1, y - 1), (arch[k][0] - 1, y - h), arch[k], far[k]], 8, b.ramp(GOLD, np.float32(0.55)), 0.62, rng)
        p.limb([(left - 5, y - h), (right + 5, y - h)], 7, c(TAR, 0.1), 0.05)
        p.oval(x, y - h + 6, 0, 17, 20, b.ramp(GOLD, np.float32(0.1)), 0.1)
        p.oval(x - 1, y - h + 4, 0, 14, 17, b.ramp(GOLD, np.float32(0.62)), 0.7)
        p.oval(x - 4, y - h - 2, 0.5, 6, 4, b.ramp(GOLD, np.float32(1.0)), 1.0)
        p.shape([(x - 3, y - h + 2), (x + 3, y - h + 2), (x + 4, y - h + 14), (x - 4, y - h + 14)], "1a120e", 0.02)
    return done(p, rng), (x + 10, y)


def letter_box(rng):
    p = b.Pad(230, 330)
    x, y = 110, 312
    c = wld_built.col
    wld_built.post(p, rng, x, y - 210, y + 4, 24, WOOD, 0.5, 0, 6)
    box = [(x - 50, y - 262), (x + 40, y - 262), (x + 40, y - 166), (x - 50, y - 166)]
    wld_built.boards(p, rng, [box[1], (x + 62, y - 272), (x + 62, y - 178), box[2]], ["3b1c14", "8c3a24", "c9684a"], 0.16, 1, worn=0)
    wld_built.boards(p, rng, box, ["4a1f16", "b04a2c", "e79a68"], 0.58, 4)
    p.shape([(x - 34, y - 236), (x + 24, y - 236), (x + 24, y - 222), (x - 34, y - 222)], "140d0c", 0.02)
    p.limb([(x - 36, y - 238), (x + 26, y - 238)], 5, b.ramp(GOLD, np.float32(0.7)), 0.8)
    p.shape([(x - 20, y - 226), (x + 16, y - 230), (x + 18, y - 212), (x - 18, y - 209)], b.hexa(PAPER[1]), 0.8)        # a letter looks out
    p.limb([(x - 20, y - 226), (x, y - 217), (x + 16, y - 230)], 1.6, "7a6244", 0.4)
    horn = [(x - 24 + 5 * k, y - 192 + 9 * math.sin(k * 0.9)) for k in range(9)]                          # the sign of the post: a small horn
    p.limb(b.curve(horn, 4), 4, b.ramp(GOLD, np.float32(0.8)), 0.85)
    roof = [(x - 74, y - 256), (x - 6, y - 306), (x + 62, y - 256)]
    p.shape([roof[1], (x + 18, y - 314), (x + 86, y - 266), roof[2]], c(wld_built.THATCH["straw"], 0.28), 0.22)
    p.shape([roof[0], roof[1], roof[2], (x + 54, y - 247), (x - 6, y - 291), (x - 68, y - 247)], c(TAR, 0.1), 0.05)
    for s, l in ((0, 0.72), (1, 0.40)):
        for k in range(15):
            u = k / 14
            a = np.array(roof[1]) + (np.array(roof[2 * s]) - roof[1]) * u
            t = float(np.clip(l + rng.normal(0, 0.12), 0, 1))
            p.stroke([a + (2, -5), a + ((-1 if s == 0 else 1) * 9, 13)], 8, c(wld_built.THATCH["straw"], t), t, rng)
    wld_built.lantern(p, rng, x + 70, y - 214, 20.0)
    return done(p, rng), (x + 2, y)


def nets(rng):
    p = b.Pad(400, 290)
    x, y = 200, 272
    wld_yard.nets(p, rng, x, y, 270, 236)
    for k in range(7):                                             # where it is cut
        u, v = x - 90 + k * 26 + rng.normal(0, 6), y - 110 + rng.normal(0, 22)
        p.limb([(u, v), (u + 5, v + 22), (u + rng.normal(0, 6), v + 40)], 2.2, "c4c4a8", 0.75)
    a = -0.62                                                      # the bottle hangs in it
    at = lambda u, v: (x + 34 + u * math.cos(a) - v * math.sin(a), y - 76 + u * math.sin(a) + v * math.cos(a))
    body = [at(u, v) for u, v in ((-34, -13), (12, -14), (24, -6), (42, -6), (42, 6), (24, 6), (12, 14), (-34, 13), (-39, 0))]
    p.shape([(u + 2, v + 3) for u, v in body], "10201f", 0.05)
    p.shape(body, b.hexa(GLASS[1]), 0.52)
    p.shape([at(-28, -7), at(14, -8), at(16, 6), at(-28, 8)], b.hexa(PAPER[1]), 0.86)
    p.limb([at(-20, -2), at(8, -3)], 1.6, "6d5a44", 0.4)
    p.limb([at(-20, 3), at(2, 2)], 1.6, "6d5a44", 0.4)
    p.limb([at(-34, -10), at(12, -11)], 4, b.hexa(GLASS[2]), 1.0)
    p.shape([at(40, -7), at(52, -6), at(52, 6), at(40, 7)], "a87a4e", 0.7)
    for u, v in ((-36, 14), (-22, 20), (-44, 4)):                  # and its broken foot
        p.shape([at(u, v), at(u + 9, v + 3), at(u + 3, v + 11)], b.hexa(GLASS[2]), 0.9)
    return done(p, rng, keeps=0.75), (x, y)


def boat(rng):
    got = wld_things.paint("boat", {"wide": 430, "mast": "yes", "stripe": "c98a34"}, rng)
    return got.pic, tuple(got.foot), got.lamps


def apple(rng, tone, leaf):
    p = b.Pad(70, 74)
    x, y = 34, 42
    ramp = [["5c1814", "b8321f", "f08a4a"], ["6a2a12", "c9572a", "f7b860"]][tone]
    p.oval(x + 1, y + 2, 0, 24, 22, b.hexa(ramp[0]), 0.08)
    p.oval(x, y, 0, 22, 20, b.ramp(ramp, np.float32(0.40)), 0.40)
    p.oval(x - 4, y - 4, 0.3, 16, 14, b.ramp(ramp, np.float32(0.62)), 0.64)
    p.oval(x - 8, y - 8, 0.4, 8, 6, b.ramp(ramp, np.float32(0.95)), 0.95)
    for i in range(12):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(4, 18)
        p.dab(x + math.cos(a) * r, y + math.sin(a) * r * 0.9, a, 9, 3, b.ramp(ramp, np.float32(np.clip(0.5 - 0.35 * math.cos(a - 0.8) + rng.normal(0, 0.1), 0, 1))), 0.5 - 0.3 * math.cos(a - 0.8), rng)
    p.limb([(x + 1, y - 16), (x + 3, y - 26), (x + 8, y - 33)], 3.4, "4a3222", 0.3)
    if leaf:
        p.leaf(x + 15, y - 27, -0.35, 22, 10, "6f8a3c", 0.7)
        p.limb([(x + 6, y - 24), (x + 24, y - 30)], 1.2, "aebf68", 0.9)
    return done(p, rng, sizes=(3, 2), keeps=0.8), (x, y)


def oar(rng):
    p = b.Pad(270, 40)
    c = wld_built.WOOD["gray"]
    p.limb([(12, 20), (258, 20)], 9, wld_built.col(c, 0.05), 0.1)
    p.stroke([(10, 19), (130, 18), (256, 19)], 6, wld_built.col(c, 0.7), 0.75, rng)
    p.leaf(222, 20, 0.0, 76, 22, wld_built.col(c, 0.62), 0.66)
    p.limb([(190, 17), (250, 17)], 3, wld_built.col(c, 1.0), 1.0)
    return done(p, rng, keeps=0.8), (30, 20)


def straw(rng, hat=True):
    """Dorrit's old coat on a stake, a sack for a head, and a face that somebody drew in a hurry. It is hit where it stands and swings back."""
    p = b.Pad(330, 380)
    x, y = 165, 362
    c = wld_built.col
    straw_ = wld_built.THATCH["straw"]
    wld_built.post(p, rng, x, y - 250, y + 6, 20, WOOD, 0.5, 0, 5)
    p.limb([(x - 118, y - 214), (x + 120, y - 226)], 15, c(WOOD, 0.08), 0.08)
    p.stroke([(x - 118, y - 217), (x + 120, y - 229)], 9, c(WOOD, 0.62), 0.62, rng)

    def bunch(u, v, a, n, long):                                    # straw that looks out of sleeves, collar and hem
        for i in range(n):
            k = a + rng.normal(0, 0.34)
            l = long * rng.uniform(0.6, 1.1)
            t = float(np.clip(rng.uniform(0.35, 1.0), 0, 1))
            p.stroke([(u, v), (u + math.cos(k) * l * 0.5, v + math.sin(k) * l * 0.5), (u + math.cos(k) * l, v + math.sin(k) * l + 5)], 5, c(straw_, t), t, rng)

    bunch(x - 112, y - 208, math.pi * 0.86, 15, 40)
    bunch(x + 114, y - 220, math.pi * 0.14, 15, 40)
    bunch(x - 26, y - 74, math.pi * 0.56, 14, 42)
    bunch(x + 24, y - 74, math.pi * 0.44, 14, 42)
    coat = ["271f33", "5a4a6b", "a08ba8"]
    body = [(x - 104, y - 238), (x - 40, y - 252), (x + 36, y - 256), (x + 108, y - 250), (x + 104, y - 200), (x + 46, y - 192), (x + 58, y - 70), (x + 8, y - 84), (x - 14, y - 66), (x - 58, y - 74), (x - 44, y - 184), (x - 100, y - 190)]
    p.shape([(u + 3, v + 5) for u, v in body], "150f18", 0.05)
    p.shape(body, b.ramp(coat, np.float32(0.34)), 0.36)
    for i in range(34):                                             # folds, the light comes from the left above
        u, v = x + rng.uniform(-44, 46), y - rng.uniform(92, 236)
        l = float(np.clip(0.60 - (u - x) / 120 + rng.normal(0, 0.10), 0.05, 0.95))
        p.stroke([(u, v), (u + rng.normal(0, 4), v + 22), (u + rng.normal(0, 7), v + 44)], 10, b.ramp(coat, np.float32(l)), l, rng)
    for s, l in ((-1, 0.72), (1, 0.42)):
        for i in range(7):
            u = x + s * (44 + i * 9)
            p.stroke([(u, y - 244 + i * 1.5), (u + s * 4, y - 198)], 10, b.ramp(coat, np.float32(np.clip(l + rng.normal(0, 0.1), 0, 1))), l, rng)
    p.limb([(x + 2, y - 246), (x - 2, y - 160), (x - 4, y - 88)], 3.0, "1c1524", 0.1)
    for v in (222, 186, 150):
        p.oval(x + 9, y - v, 0, 5, 5, b.ramp(GOLD, np.float32(0.7)), 0.8)
    patch = [(x + 14, y - 132), (x + 46, y - 136), (x + 48, y - 102), (x + 17, y - 99)]
    p.shape(patch, "9a4a35", 0.5)
    for i in range(4):
        for a_, b_ in (((x + 12, y - 130 + i * 9), (x + 20, y - 129 + i * 9)), ((x + 43, y - 132 + i * 9), (x + 52, y - 131 + i * 9))):
            p.limb([a_, b_], 1.8, "e8d3a0", 0.9)
    bunch(x - 4, y - 252, -math.pi * 0.86, 11, 34)
    bunch(x + 8, y - 252, -math.pi * 0.16, 11, 34)
    sack = ["6e5432", "c9a86c", "f6e4b0"]
    p.oval(x + 3, y - 286, 0, 45, 43, "20160f", 0.05)
    p.oval(x, y - 288, 0, 42, 41, b.ramp(sack, np.float32(0.42)), 0.42)
    p.oval(x - 8, y - 294, 0.2, 31, 29, b.ramp(sack, np.float32(0.70)), 0.72)
    for i in range(30):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0, 34)
        l = float(np.clip(0.56 - 0.30 * math.cos(a) * r / 34 - 0.2 * math.sin(a) * r / 34 + rng.normal(0, 0.06), 0, 1))
        p.dab(x + math.cos(a) * r, y - 288 + math.sin(a) * r, rng.uniform(0, 3), 14, 5, b.ramp(sack, np.float32(l)), l, rng)
    lead = "2b2026"                                                 # the drawn face: one eye larger, a mouth with teeth, for the crows
    p.oval(x - 15, y - 294, 0, 8, 9, lead, 0.1)
    p.oval(x - 13, y - 297, 0, 2.6, 2.6, "fff4d0", 1.0)
    for a_, b_ in (((x + 8, y - 302), (x + 22, y - 288)), ((x + 22, y - 303), (x + 9, y - 288))):
        p.limb([a_, b_], 4.4, lead, 0.1)
    p.limb([(x - 24, y - 272), (x - 14, y - 266), (x - 4, y - 272), (x + 6, y - 265), (x + 16, y - 271), (x + 25, y - 267)], 4.0, lead, 0.1)
    p.limb([(x - 26, y - 312), (x - 8, y - 306)], 3.6, lead, 0.1)
    p.limb([(x - 30, y - 251), (x, y - 246), (x + 30, y - 252)], 7, "8a3c24", 0.45)
    if not hat:                                                    # a tuft where the hat was
        bunch(x - 4, y - 322, -math.pi * 0.62, 9, 26)
        bunch(x + 6, y - 322, -math.pi * 0.36, 9, 26)
        return done(p, rng, keeps=0.55), (x, y)
    straw_hat(p, rng, x, y)
    return done(p, rng, keeps=0.55), (x, y)


def straw_hat(p, rng, x, y):
    c, straw_ = wld_built.col, wld_built.THATCH["straw"]
    brim = [(x - 66, y - 312), (x - 30, y - 326), (x + 24, y - 332), (x + 64, y - 322), (x + 30, y - 314), (x - 20, y - 306)]
    p.shape([(u + 2, v + 6) for u, v in brim], "1a1210", 0.05)
    p.shape([(x - 34, y - 322), (x - 22, y - 366), (x + 14, y - 372), (x + 30, y - 328)], c(straw_, 0.34), 0.34)
    p.shape(brim, c(straw_, 0.46), 0.46)
    for i in range(44):
        k = rng.uniform(0, 1)
        up = rng.random() < 0.5
        u, v = (x - 30 + 56 * k, y - 330 - rng.uniform(0, 34)) if up else (x - 58 + 112 * k, y - 313 - 10 * math.sin(math.pi * k) + rng.normal(0, 3))
        l = float(np.clip(0.84 - 0.55 * k + rng.normal(0, 0.12), 0.05, 1))
        p.stroke([(u, v), (u + 12, v - 2), (u + 24, v - 3)], 5, c(straw_, l), l, rng)
    p.limb([(x - 32, y - 328), (x + 28, y - 336)], 6, "8a3c24", 0.5)


def hat_alone(rng):
    p = b.Pad(150, 90)
    straw_hat(p, rng, 74, 392)
    return done(p, rng, keeps=0.55), (74, 74)


def compass(rng):
    """Odo's compass for drawing circles, hung up on a string, a hand wide open: brass, and a stump of pencil in one leg."""
    p = b.Pad(130, 210)
    x, y = 64, 60
    p.limb([(x - 3, 2), (x + 2, 24), (x, y - 20)], 3, "6d5638", 0.5)
    for s, tone in ((-1, 0.62), (1, 0.45)):
        foot = (x + s * 40, y + 128)
        p.limb([(x, y), (x + s * 17, y + 52), foot], 13, "2a1a12", 0.2)
        p.limb([(x, y), (x + s * 17, y + 52), foot], 8.5, b.ramp(GOLD, np.float32(tone)), 0.75)
        p.limb([(x + s * 3 - 3, y + 6), (x + s * 17 - 3, y + 52)], 2.4, b.ramp(GOLD, np.float32(0.95)), 0.95)
    p.limb([(x - 40, y + 126), (x - 45, y + 144)], 3.4, "cfd3dc", 0.9)                                      # the steel point stands still
    p.limb([(x + 38, y + 118), (x + 45, y + 142)], 11, "c4541a", 0.6)                                       # and the pencil flies round
    p.limb([(x + 45, y + 141), (x + 48, y + 149)], 5, "2b2a30", 0.4)
    p.limb([(x - 17, y + 50), (x, y + 44), (x + 17, y + 50)], 5, b.ramp(GOLD, np.float32(0.5)), 0.6)
    for r, tone in ((15, 0.25), (12, 0.7), (6, 0.35)):
        ring = [(x + r * math.cos(k * math.tau / 20), y + r * math.sin(k * math.tau / 20)) for k in range(20)]
        p.shape(ring, b.ramp(GOLD, np.float32(tone)), 0.5)
    p.limb([(x, y - 22), (x, y - 12)], 7, b.ramp(GOLD, np.float32(0.8)), 0.8)
    return done(p, rng, sizes=(3, 2), keeps=0.8), (x, 4)


def slip(rng):
    """The last toll slip: thick paper, a torn edge, a red stamp of a coin. It hangs on a nail."""
    p = b.Pad(110, 130)
    p.shape([(18, 16), (88, 10), (96, 104), (80, 98), (68, 110), (52, 101), (38, 112), (24, 104)], "e8dab2", 0.75)
    p.limb([(26, 22), (84, 17)], 2.5, "fbf2d8", 0.95)
    for y in (78, 88):
        p.limb([(34, y), (80, y - 4)], 2.4, "8a7a62", 0.5)
    ring = [(56 + 17 * math.cos(k * math.tau / 16), 48 + 17 * math.sin(k * math.tau / 16)) for k in range(17)]
    p.limb(ring, 4.5, "b5432c", 0.6)
    p.limb([(56, 39), (56, 57)], 5, "b5432c", 0.6)
    p.limb([(52, 13), (54, 18)], 7, "4a4650", 0.8)
    return done(p, rng, sizes=(3, 2), keeps=0.85), (53, 124)


def note(rng):
    """Odo's note: a page from his book, pinned to a post, with a small drawing of a lantern and four crooked lines."""
    p = b.Pad(130, 150)
    p.shape([(14, 20), (108, 12), (118, 122), (92, 128), (70, 120), (44, 131), (20, 124)], "e9dcb8", 0.78)
    for k, (x, w) in enumerate(((28, 62), (28, 70), (30, 48), (30, 58))):
        y = 34 + k * 14
        p.limb([(x, y), (x + w * 0.5, y - 3 + (k % 2) * 3), (x + w, y - 4)], 3.0, "3b3742", 0.4)
    p.limb([(86, 88), (102, 86), (104, 108), (88, 110), (86, 88)], 3.2, "3b3742", 0.4)
    p.limb([(95, 94), (96, 103)], 7, "d98a3a", 0.9)
    p.limb([(62, 14), (64, 22)], 8, "8a4030", 0.8)
    return done(p, rng, sizes=(3, 2), keeps=0.85), (64, 140)


def bottle(rng):
    """A blue bottle with a river in it: thick glass, a cork, light inside."""
    p = b.Pad(96, 150)
    p.shape([(38, 34), (58, 34), (60, 56), (78, 74), (82, 122), (70, 138), (28, 138), (16, 122), (20, 74), (36, 56)], "17505f", 0.35)
    p.shape([(41, 38), (55, 38), (57, 58), (73, 76), (76, 120), (67, 132), (31, 132), (22, 120), (26, 76), (39, 58)], "2f93a6", 0.6)
    p.shape([(27, 90), (44, 84), (60, 92), (74, 86), (75, 119), (66, 130), (32, 130), (23, 119)], "6fd3dd", 0.85)
    p.limb([(28, 92), (44, 86), (60, 94), (73, 88)], 4, "e4fbfa", 0.98)
    p.limb([(31, 80), (28, 112)], 5, "c9f4f7", 0.95)
    p.limb([(48, 20), (48, 36)], 17, "9a6a40", 0.6)
    p.limb([(40, 54), (57, 54)], 6, "d9a84e", 0.8)
    return done(p, rng, sizes=(3, 2), keeps=0.8), (48, 138)


def frost(rng):
    """Frost on a net: stars of ice of many sizes, thickest in the middle."""
    p = b.Pad(230, 190)
    for k in range(34):
        x, y = 115 + rng.normal(0, 46), 92 + rng.normal(0, 38)
        x, y = min(max(x, 18), 212), min(max(y, 18), 172)
        r = rng.uniform(4, 15)
        t = rng.uniform(0, 1)
        for i in range(3):
            a = t + i * math.pi / 3
            p.limb([(x - r * math.cos(a), y - r * math.sin(a)), (x + r * math.cos(a), y + r * math.sin(a))], 1.9, "a9cfe0", 0.9)
        p.limb([(x - 1, y), (x + 1, y)], r * 0.42, "e8f8fc", 0.95)
    return done(p, rng, sizes=(2, 2), keeps=0.95), (115, 186)


def scrap(rng, i):
    """A shaving of Odo's map as it hangs somewhere: small, a little curled, light."""
    img = Image.open(os.path.join(HERE, "..", "ui", "map_piece_%d.webp" % i)).convert("RGBA")
    k = 104.0 / max(img.size)
    img = img.resize((round(img.width * k), round(img.height * k)), Image.LANCZOS).rotate([8, -6, 5, -4][i], Image.BICUBIC, expand=True)
    a = np.asarray(img, np.float32) / 255
    h, w = a.shape[:2]
    pad = 8
    out = np.zeros((h + 2 * pad, w + 2 * pad, 5), np.float32)
    shade = ImageFilter.GaussianBlur(1.2)
    big = Image.new("L", (w + 2 * pad, h + 2 * pad), 0)
    big.paste(img.getchannel("A"), (pad + 2, pad + 3))
    out[..., 4] = np.asarray(big.filter(shade), np.float32) / 255 * 0.8
    out[..., :3] = (0.12, 0.08, 0.10)
    m = a[..., 3:4]
    inner = out[pad:pad + h, pad:pad + w]
    inner[..., :3] = inner[..., :3] * (1 - m) + a[..., :3] * m
    lit = 0.44 + 0.36 * np.linspace(1, 0, w)[None, :]
    inner[..., 3] = lit * m[..., 0]
    inner[..., 4] = np.maximum(inner[..., 4], m[..., 0])
    return out, (w / 2 + pad, 6.0)


# --- faces for the talk -----------------------------------------------------------------------------------------------------------------
def window(rng, which, mood):
    """Two people behind a window: who speaks is in front, dark before the warm light, and moves both arms."""
    p = b.Pad(256, 256)
    light = {"calm": 0.82, "angry": 0.95, "worried": 0.34}[mood]
    p.shape([(0, 0), (256, 0), (256, 256), (0, 256)], "3a2a26", 0.2)
    wld_built.boards(p, rng, [(0, 0), (256, 0), (256, 256), (0, 256)], WOOD, 0.34, 5, worn=0)
    for k in range(16):
        r = 1 - k / 16
        p.oval(128, 118, 0, 104 * (0.55 + 0.45 * r), 98 * (0.55 + 0.45 * r), b.ramp(["7a3a16", "e8923a", "ffe3a0"], np.float32(light * (1 - 0.75 * r))), 0.9)
    dark, mid = ("2c1b22", "4a2b2a") if mood != "worried" else ("1d1620", "33242c")

    def dorrit(x, s, tone, arms):
        p.oval(x, 122, 0, 27 * s, 31 * s, tone, 0.1)
        p.oval(x + 4 * s, 122 - 38 * s, 0, 13 * s, 12 * s, tone, 0.1)                  # her bun
        p.shape([(x - 44 * s, 222), (x - 33 * s, 158), (x, 146), (x + 33 * s, 158), (x + 44 * s, 222)], tone, 0.1)
        p.limb([(x - 27 * s, 124), (x - 37 * s, 129), (x - 28 * s, 135)], 6, tone, 0.1)      # a nose with an opinion
        if arms:
            p.limb([(x - 30 * s, 168), (x - 62 * s, 134), (x - 54 * s, 92)], [18, 14, 11], tone, 0.1)
            p.limb([(x + 30 * s, 168), (x + 62 * s, 146), (x + 66 * s, 98)], [18, 14, 11], tone, 0.1)
            p.limb([(x - 60 * s, 96), (x - 46 * s, 62)], 6, tone, 0.1)                        # a spoon

    def cobb(x, s, tone, arms):
        p.oval(x, 116, 0, 30 * s, 34 * s, tone, 0.1)
        p.shape([(x - 27 * s, 122), (x + 27 * s, 122), (x + 18 * s, 164), (x, 174), (x - 18 * s, 164)], tone, 0.1)           # his beard
        for k in (-1, 1):
            p.dab(x + k * 30 * s, 122, 1.3 * k, 22, 11, tone, 0.1, rng)                      # and the hair that is left
        p.shape([(x - 54 * s, 224), (x - 42 * s, 166), (x, 150), (x + 42 * s, 166), (x + 54 * s, 224)], tone, 0.1)
        p.limb([(x + 29 * s, 118), (x + 40 * s, 125), (x + 30 * s, 131)], 8, tone, 0.1)
        if arms:
            p.limb([(x - 40 * s, 176), (x - 66 * s, 148), (x - 74 * s, 104)], [20, 16, 13], tone, 0.1)
            p.limb([(x + 40 * s, 176), (x + 68 * s, 142), (x + 64 * s, 96)], [20, 16, 13], tone, 0.1)

    (cobb if which == "dorrit" else dorrit)(182 if which == "dorrit" else 74, 0.72, mid, False)
    (dorrit if which == "dorrit" else cobb)(106 if which == "dorrit" else 150, 1.0, dark, mood == "angry")
    for q in ([(24, 118), (232, 118)], [(128, 18), (128, 222)]):
        p.limb(q, 9, wld_built.col(WOOD, 0.10), 0.1)
        p.stroke(q, 5, wld_built.col(WOOD, 0.6), 0.5, rng)
    ring = [(128 + 108 * math.cos(a), 118 + 104 * math.sin(a)) for a in np.linspace(0, math.tau, 40)]
    p.limb(ring, 17, wld_built.col(WOOD, 0.06), 0.1)
    p.stroke(ring, 11, wld_built.col(WOOD, 0.62), 0.6, rng)
    wld_built.boards(p, rng, [(6, 214), (250, 214), (256, 244), (0, 244)], WOOD, 0.62, 1, upright=False)
    for k in range(7):
        x = 28 + k * 33
        wld_things.wld_herb.flower(p, rng, x, 222, rng.uniform(26, 46), "marigold", rng.normal(0, 8))
    pic = done(p, rng, sizes=(5, 3), keeps=0.6)
    return Image.fromarray((np.clip(pic[..., :3], 0, 1) * 255 + 0.5).astype(np.uint8))


def main():
    os.makedirs(OUT, exist_ok=True)
    rng = np.random.default_rng(27)
    things = {"chest": chest(rng, False), "chest_open": chest(rng, True), "letter_box": letter_box(rng), "nets": nets(rng), "boat": boat(rng), "apple_0": apple(rng, 0, True), "apple_1": apple(rng, 1, False), "oar": oar(rng), "straw": straw(rng), "straw_bare": straw(np.random.default_rng(9), False), "straw_hat": hat_alone(rng)}
    things["compass"] = compass(np.random.default_rng(31))
    things["slip"] = slip(np.random.default_rng(12))
    things["note"], things["bottle"], things["frost"] = note(np.random.default_rng(13)), bottle(np.random.default_rng(14)), frost(np.random.default_rng(15))
    things.update({"scrap_%d" % i: scrap(rng, i) for i in range(4)})
    book, x, y, row = {}, 0, 0, 0
    sheet = np.zeros((1400, 1024, 5), np.float32)
    for word, got in sorted(things.items(), key=lambda kv: -kv[1][0].shape[0]):
        pic = got[0]
        h, w = pic.shape[:2]
        if x + w > 1024:
            x, y, row = 0, y + row + 4, 0
        sheet[y:y + h, x:x + w] = pic
        book[word] = {"box": [x, y, w, h], "foot": [round(float(v), 1) for v in got[1]]}
        if len(got) > 2 and got[2]:
            book[word]["lamp"] = [round(float(v), 1) for v in got[2][0][:2]]
        x, row = x + w + 4, max(row, h)
    sheet = sheet[:(y + row + 3) // 4 * 4]
    a = (np.clip(sheet, 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(a[..., [0, 1, 2, 4]], "RGBA").save(os.path.join(OUT, "sheet.webp"), quality=86, method=6, exact=False)
    Image.fromarray(a[..., 3]).save(os.path.join(OUT, "sheet_light.webp"), quality=88, method=6)
    with open(os.path.join(OUT, "sheet.json"), "w", encoding="utf-8") as f:
        json.dump(book, f, indent=1)
    for who in ("dorrit", "cobb"):
        for mood in ("calm", "angry", "worried"):
            window(np.random.default_rng(5), who, mood).save(os.path.join(OUT, "face_%s_%s.webp" % (who, mood)), quality=90, method=6)
    pic, _ = things["letter_box"][:2]
    face = Image.new("RGBA", (256, 256), (86, 74, 92, 255))
    b_ = Image.fromarray((np.clip(pic[..., [0, 1, 2, 4]], 0, 1) * 255).astype(np.uint8), "RGBA").crop((0, 0, 190, 170)).resize((256, 229), Image.LANCZOS)
    face.alpha_composite(b_, (8, 26))
    face.convert("RGB").filter(ImageFilter.GaussianBlur(0.3)).save(os.path.join(OUT, "face_post.webp"), quality=90, method=6)
    for word, box in (("note", (0, 0, 130, 150)), ("frost", (20, 0, 210, 190))):
        face = Image.new("RGBA", (256, 256), (92, 84, 96, 255) if word == "note" else (66, 78, 104, 255))
        one = Image.fromarray((np.clip(things[word][0][..., [0, 1, 2, 4]], 0, 1) * 255).astype(np.uint8), "RGBA").crop(box)
        one = one.resize((round(one.width * 236 / one.height), 236), Image.LANCZOS)
        face.alpha_composite(one, ((256 - one.width) // 2, 10))
        face.convert("RGB").save(os.path.join(OUT, "face_%s.webp" % word), quality=90, method=6)
    print("things: %d on a sheet of %d x %d" % (len(book), sheet.shape[1], sheet.shape[0]))


if __name__ == "__main__":
    main()
