#!/usr/bin/env python3
"""The quay on fight day, for ink and light. Flat tones only, no black: black belongs to the fighters. python3 stage_paint.py <folder>

sky.png    80 x 40 m   sky, sun, a ship and cranes far away
yard.png   32 x 15 m   warehouse, masts, strings of flags (alpha)
crowd.png  16 x 3 m    three drawings one below the other: waiting, waiting, cheering (alpha)
"""
import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

rnd = np.random.default_rng(3)
hexa = lambda c: tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
LINE = "35626b"


def smooth_line(points, n=12):
    p = np.asarray(points, float)
    q = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]])
    t = np.linspace(0, 1, n, endpoint=False)[:, None]
    out = [0.5 * (2 * q[i] + (q[i + 1] - q[i - 1]) * t + (2 * q[i - 1] - 5 * q[i] + 4 * q[i + 1] - q[i + 2]) * t ** 2 + (3 * q[i] - q[i - 1] - 3 * q[i + 1] + q[i + 2]) * t ** 3) for i in range(1, len(q) - 2)]
    return np.concatenate(out + [p[-1:]])


class Sheet:
    """Drawn twice as big as it is kept. Places in metres, y up from the bottom."""

    def __init__(self, wide, high, dots, back=None):
        self.k, self.high = dots * 2, high
        self.size = (int(wide * dots) * 2, int(high * dots) * 2)
        self.im = Image.new("RGBA", self.size, (*hexa(back), 255) if back else (*hexa("5f9496"), 0))
        self.d = ImageDraw.Draw(self.im)
        self.wide = wide

    def at(self, points):
        return [(float((x + self.wide / 2) * self.k), float((self.high - y) * self.k)) for x, y in points]

    def fill(self, points, colour, line=0.0, line_colour=LINE):
        q = self.at(points)
        self.d.polygon(q, fill=(*hexa(colour), 255))
        if line:
            self.stroke(list(points) + [points[0]], line, line_colour)

    def stroke(self, points, wide, colour=LINE, taper=False):
        q = np.array(self.at(points))
        w = wide * self.k
        if not taper:
            self.d.line([tuple(a) for a in q], fill=(*hexa(colour), 255), width=max(int(round(w)), 1), joint="curve")
            return
        t = np.linspace(0, 1, len(q))
        ww = w * np.sin(np.pi * np.clip(t * 0.94 + 0.03, 0, 1)) ** 0.7
        d = np.gradient(q, axis=0)
        n = np.stack([-d[:, 1], d[:, 0]], 1) / np.maximum(np.hypot(*d.T), 1e-6)[:, None]
        a, b = q + n * ww[:, None] / 2, q - n * ww[:, None] / 2
        self.d.polygon([tuple(x) for x in np.concatenate([a, b[::-1]])], fill=(*hexa(colour), 255))

    def tube(self, points, wide, colour):
        """A thick line without cracks."""
        q = np.array(self.at(points))
        d = np.gradient(q, axis=0)
        n = np.stack([-d[:, 1], d[:, 0]], 1) / np.maximum(np.hypot(*d.T), 1e-6)[:, None] * wide * self.k / 2
        self.d.polygon([tuple(x) for x in np.concatenate([q + n, (q - n)[::-1]])], fill=(*hexa(colour), 255))

    def oval(self, x, y, rx, ry, colour):
        (a, b), = self.at([(x, y)])
        self.d.ellipse([a - rx * self.k, b - ry * self.k, a + rx * self.k, b + ry * self.k], fill=(*hexa(colour), 255))

    def done(self):
        return self.im.resize((self.size[0] // 2, self.size[1] // 2), Image.LANCZOS)


def sky():
    s = Sheet(80, 40, 40, "e8e6c8")
    for y, c in ((19.5, "dfe6c9"), (23.5, "cfe0c8"), (28, "bcd8c8"), (33, "a9cfc6")):
        pts = [(-40, 40)] + [(x, y + 0.5 * np.sin(x * 0.21 + y) + 0.35 * np.sin(x * 0.53 + 2 * y)) for x in np.linspace(-40, 40, 160)] + [(40, 40)]
        s.fill(pts, c)
    s.oval(4.5, 19.0, 7.4, 7.4, "f7f0d2")
    # clouds: lens shapes with a flat foot
    for x, y, w, h, c in ((-17, 26.5, 11, 2.6, "e4ead0"), (15, 30.0, 12, 2.2, "d9e7d2"), (24, 22.5, 8, 1.8, "eef0d8"), (-30, 21.5, 8, 1.6, "eef0d8"), (-3, 33.5, 9, 1.4, "cfe3d2")):
        top = [(x - w / 2 + w * t, y + h * np.sin(np.pi * t) ** 0.8 * (0.62 + 0.38 * abs(np.sin(t * 9.0 + x)))) for t in np.linspace(0, 1, 60)]
        s.fill(top, c)
    # water
    s.fill([(-40, 15.2), (40, 15.2), (40, 0), (-40, 0)], "b9d6c6")
    for _ in range(70):
        x, y = rnd.uniform(-40, 40), 15.0 - rnd.random() ** 2 * 4
        w = rnd.uniform(0.8, 3.5)
        s.stroke([(x, y), (x + w / 2, y + 0.02), (x + w, y)], 0.10, "dcead0" if abs(x - 4) < 9 else "a5cabf", True)
    # a steamer
    far, far2 = "93bfb8", "83b2ae"
    s.fill([(-27, 15.0), (-28.5, 18.6), (-23, 17.7), (-8, 17.6), (-3.8, 18.5), (-5.2, 15.0)], far2)
    s.fill([(-27, 15.0), (-27.4, 16.0), (-4.9, 16.0), (-5.2, 15.0)], "78a7a5")
    s.fill([(-21, 17.7), (-21, 19.6), (-10.5, 19.6), (-10.5, 17.6)], far)
    s.fill([(-19.5, 19.6), (-19.5, 20.8), (-14, 20.8), (-14, 19.6)], far)
    for x in (-18.2, -15.4):
        s.fill([(x, 20.8), (x - 0.25, 24.0), (x + 1.15, 24.0), (x + 1.3, 20.8)], far2)
        s.fill([(x - 0.18, 23.0), (x - 0.22, 23.6), (x + 1.16, 23.6), (x + 1.18, 23.0)], "e3ddbd")
        smoke = [(x + 0.5 - t * 9 + 0.5 * np.sin(t * 9), 24.4 + 3.4 * t ** 0.7 + 0.6 * np.sin(t * 7 + x)) for t in np.linspace(0, 1, 30)]
        for i, (a, b) in enumerate(smoke):
            s.oval(a, b, 0.5 + i * 0.045, 0.42 + i * 0.035, "c3dac8")
    for x in (-25, -7.5):
        s.stroke([(x, 17.6), (x + 0.2, 25.5)], 0.16, far2)
        s.stroke([(x + 0.2, 25.0), (-16.5, 21)], 0.05, far2)
    # cranes
    for x, k, m in ((18, 1.0, 1), (27, 0.85, 1), (-34, 1.05, -1)):
        q = lambda pts: [(x + m * a * k, 15 + b * k) for a, b in pts]
        for a, b in (((-1.6, 0), (-0.7, 9)), ((1.6, 0), (0.7, 9)), ((-1.4, 2), (0.9, 7)), ((1.4, 2), (-0.9, 7)), ((-1.2, 4), (1.2, 4))):
            s.stroke(q([a, b]), 0.22 * k, far)
        s.fill(q([(-1.6, 9), (-1.6, 10.6), (1.4, 10.6), (1.4, 9)]), far2)
        s.fill(q([(-1.0, 10.6), (-9.8, 15.5), (-9.9, 15.1), (0.4, 9.6)]), far)
        s.stroke(q([(0.3, 10.6), (0.8, 13.6), (-9.8, 15.4)]), 0.08 * k, far)
        s.stroke(q([(0.8, 13.6), (3.5, 10.2)]), 0.10 * k, far)
        s.fill(q([(2.2, 9.0), (2.2, 10.4), (4.0, 10.4), (4.0, 9.0)]), far2)
        s.stroke(q([(-9.6, 15.3), (-9.6, 8)]), 0.05, far2)
        s.fill(q([(-10.3, 6.8), (-10.3, 8), (-8.9, 8), (-8.9, 6.8)]), far2)
    return s.done().convert("RGB")


def yard():
    s = Sheet(32, 15, 100)
    lit, side, dark, hole = "a9cdb9", "86b2ab", "6d9fa1", "5b8c94"
    # the warehouse on the left, its long wall runs away from us
    s.fill([(-16, 0), (-16, 9.3), (-9.6, 7.2), (-9.6, 0)], lit)
    s.fill([(-9.6, 0), (-9.6, 7.2), (-6.0, 5.8), (-6.0, 0)], side)
    s.fill([(-16.0, 9.3), (-16, 9.9), (-9.3, 7.7), (-9.3, 7.1)], "c6dfc4")
    s.fill([(-9.3, 7.1), (-9.3, 7.7), (-5.8, 6.2), (-5.8, 5.7)], dark)
    s.stroke([(-16, 9.3), (-9.6, 7.2), (-6.0, 5.8)], 0.035)
    s.stroke([(-9.6, 7.2), (-9.6, 0)], 0.045)
    for i, x in enumerate((-15.0, -13.4, -11.9, -10.5)):
        w, h = 0.62 - 0.05 * i, 4.9 - 0.36 * i
        arch = [(x - w, 1.8)] + [(x - w * np.cos(t), h + w * 1.0 * np.sin(t)) for t in np.linspace(0, np.pi, 24)] + [(x + w, 1.8)]
        s.fill(arch, hole)
        s.fill([(a + 0.10, b - 0.05) for a, b in arch if True], "4f808a")
        s.stroke(arch, 0.035)
        s.stroke([(x, 1.8), (x, h + w * 0.95)], 0.045, "a9cdb9")
        for y in (2.8, 3.8):
            s.stroke([(x - w, y), (x + w, y)], 0.04, "a9cdb9")
    for i, x in enumerate((-9.0, -7.9, -6.9)):
        w, h = 0.30 - 0.03 * i, 3.9 - 0.3 * i
        s.fill([(x - w, 1.8)] + [(x - w * np.cos(t), h + w * 1.5 * np.sin(t)) for t in np.linspace(0, np.pi, 24)] + [(x + w, 1.8)], hole)
    for _ in range(90):                                  # a few bricks, never all of them
        x, y = rnd.uniform(-15.9, -9.8), rnd.uniform(5.7, 8.9)
        if y < 9.0 - (x + 16) * 0.33:
            s.stroke([(x, y), (x + 0.32, y - 0.09)], 0.022, "7fb0a8", True)
    # on the right: a shed, and nets that hang to dry
    s.fill([(9.2, 0), (9.2, 4.3), (12.0, 5.7), (16, 5.7), (16, 0)], side)
    s.fill([(8.8, 4.1), (12.0, 5.9), (16, 5.9), (16, 6.3), (11.9, 6.3), (8.6, 4.5)], "c6dfc4")
    s.stroke([(8.8, 4.1), (12.0, 5.9), (16, 5.9)], 0.035)
    for x in np.arange(9.6, 16, 0.55):
        s.stroke([(x, 0), (x, min(4.4 + (x - 9.2) * 0.5, 5.7) - 0.15)], 0.022, dark)
    s.fill([(11.2, 0), (11.2, 3.6), (13.6, 3.6), (13.6, 0)], hole)
    s.stroke([(11.2, 0), (11.2, 3.6), (13.6, 3.6), (13.6, 0)], 0.045)
    # masts of fishing boats
    for x, h, lean in ((-3.9, 9.6, 0.15), (-1.8, 7.4, -0.1), (7.2, 8.8, -0.2)):
        s.stroke([(x, 0), (x + lean, h)], 0.13, dark)
        s.stroke([(x - 1.3, h * 0.72), (x + 1.4 + lean, h * 0.76)], 0.08, dark)
        for dx in (-2.0, 2.1):
            s.stroke([(x + lean, h * 0.97), (x + dx, 1.2)], 0.022, dark)
        s.fill(smooth_line([(x - 1.1, h * 0.70), (x - 0.5, h * 0.62), (x + 0.2, h * 0.68), (x + 0.8, h * 0.63), (x + 1.2, h * 0.73), (x + 0.1, h * 0.755), (x - 1.1, h * 0.72)]), "c6dfc4")
        s.stroke(smooth_line([(x - 1.1, h * 0.70), (x - 0.5, h * 0.62), (x + 0.2, h * 0.68), (x + 0.8, h * 0.63), (x + 1.2, h * 0.73)]), 0.028)
    # strings of flags: the only warm thing back here
    def flags(a, b, sag, many):
        a, b = np.array(a, float), np.array(b, float)
        line = [tuple(a + (b - a) * t + np.array([0, -sag * 4 * t * (1 - t)])) for t in np.linspace(0, 1, 60)]
        s.stroke(line, 0.022, "4f808a")
        for k in range(many):
            t = (k + 0.5) / many
            p = a + (b - a) * t + np.array([0, -sag * 4 * t * (1 - t)])
            d = unit2((b - a) + np.array([0, -sag * 4 * (1 - 2 * t)]))
            w, h = 0.21, 0.52
            tip = p + np.array([0.07 * np.sin(k * 1.7), -h])
            c = ["e39a77", "f1e6c4", "7fb3ae"][k % 3]
            s.fill([tuple(p - d * w), tuple(p + d * w), tuple(tip)], c)
            s.fill([tuple(p + d * w * 0.15), tuple(p + d * w), tuple(tip)], ["cf8069", "d9d3b3", "6da2a1"][k % 3])
            s.stroke([tuple(p - d * w), tuple(tip), tuple(p + d * w)], 0.022, "4f808a")
    flags((-9.4, 7.0), (-1.9, 7.2), 1.3, 17)
    flags((-1.9, 7.2), (7.0, 8.4), 1.7, 20)
    flags((7.0, 8.4), (13.5, 6.0), 1.0, 14)
    return s.done()


def unit2(v):
    return v / np.hypot(*v)


CLOTHES = [("5b8f95", "46777f"), ("6fa29f", "568a8d"), ("4b7c88", "3b6876"), ("85b1a6", "68989a"), ("b98d78", "8c7274"), ("5f8a98", "4a7281")]
SKINS = [("cdb79a", "93a093"), ("b39c86", "7f8f89"), ("a5876f", "72807d"), ("d6c4a4", "a0aa98")]
RIM = "e9ecc9"


def gestures(kind, wide, cheer):
    """What the two arms do: a list of [shoulder, elbow, wrist, which hand, how much sleeve]. Eight ways to be glad, three to wait, so that no two neighbours are alike."""
    out = []

    def arm(m, elbow, wrist, hand="fist", sleeve=0.80, behind=False, hold=""):
        out.append({"m": m, "p": [(m * (wide - 0.055), 1.17), elbow, wrist], "hand": hand, "sleeve": sleeve, "behind": behind, "hold": hold})
    m = 1 if (kind // 3) % 2 else -1
    j = 0.05 * ((kind * 7) % 5 - 2)                      # everyone a little different
    if not cheer:
        way = kind % 5
        if way == 2:                                     # hands before the belly
            for m in (-1, 1):
                arm(m, (m * (wide + 0.07), 0.84), (m * 0.07, 0.86), "back", 0.9)
        elif way == 4:                                   # arms folded
            arm(-m, (-m * (wide + 0.05), 0.88), (m * 0.12, 0.96), "none", 1.0)
            arm(m, (m * (wide + 0.05), 0.90), (-m * 0.15, 1.02), "back", 0.92)
        elif way == 1:                                   # thinks: a hand at the chin
            arm(m, (m * (wide + 0.03), 0.90), (m * 0.055, 1.40), "fist", 0.9)
        return out
    way = kind % 9
    if way == 0:                                         # one fist, bent, beside the head
        arm(m, (m * (wide + 0.20), 1.13), (m * (wide + 0.10 + j), 1.50 + j), "fist", 0.55)
        arm(-m, (-m * (wide + 0.12), 0.92), (-m * (wide - 0.06), 1.22), "fist", 0.85)
    elif way == 1:                                       # a hat in the air
        arm(m, (m * (wide + 0.12), 1.47), (m * (wide + 0.02 + j), 1.84 + j), "grip", 0.70, True, "hat")
    elif way == 2:                                       # shouts through both hands
        for m in (-1, 1):
            arm(m, (m * (wide + 0.13), 1.10), (m * 0.125, 1.43), "cup", 0.85)
    elif way == 3:                                       # both arms wide open, high
        for m in (-1, 1):
            arm(m, (m * (wide + 0.17), 1.40 + j), (m * (wide + 0.25 - j), 1.80 - m * j), "open", 0.62, True)
    elif way == 4:                                       # claps
        arm(-m, (-m * (wide + 0.12), 0.92), (-m * 0.035, 1.12 + j), "open", 0.8)
        arm(m, (m * (wide + 0.13), 0.94), (m * 0.045, 1.13 + j), "back", 0.8)
    elif way == 5:                                       # one straight fist, all the way up
        arm(m, (m * (wide + 0.05), 1.50), (m * (wide - 0.05 + j), 1.88), "fist", 0.62, True)
        arm(-m, (-m * (wide + 0.15), 0.90), (-m * (wide + 0.02), 0.72), "none", 1.0)
    elif way == 6:                                       # waves a cloth
        arm(m, (m * (wide + 0.19), 1.36), (m * (wide + 0.13 + j), 1.70), "grip", 0.75, True, "cloth")
    elif way == 7:                                       # hands on the head: it cannot be true
        for m in (-1, 1):
            arm(m, (m * (wide + 0.12), 1.56), (m * 0.125, 1.70), "back", 0.72)
    else:                                                # points at the blow
        arm(m, (m * (wide + 0.10), 1.10), (m * (wide + 0.36), 1.36 + j), "point", 0.8)
    return out


HAND = {"fist": [(-0.040, -0.01), (-0.062, 0.035), (-0.058, 0.085), (-0.030, 0.112), (0.022, 0.112), (0.056, 0.085), (0.060, 0.035), (0.040, -0.01)],
        "open": [(-0.034, -0.01), (-0.050, 0.045), (-0.086, 0.070), (-0.092, 0.092), (-0.052, 0.090), (-0.050, 0.150), (-0.036, 0.158), (-0.027, 0.112), (-0.016, 0.172), (0.000, 0.176), (0.004, 0.114), (0.020, 0.166), (0.034, 0.160), (0.030, 0.106), (0.050, 0.138), (0.060, 0.126), (0.048, 0.050), (0.034, -0.01)],
        "back": [(-0.036, -0.01), (-0.052, 0.050), (-0.046, 0.125), (-0.010, 0.142), (0.030, 0.135), (0.050, 0.100), (0.050, 0.040), (0.036, -0.01)],
        "cup": [(-0.036, -0.01), (-0.058, 0.040), (-0.050, 0.100), (-0.010, 0.128), (0.036, 0.112), (0.050, 0.050), (0.036, -0.01)],
        "point": [(-0.036, -0.01), (-0.050, 0.055), (-0.044, 0.098), (-0.024, 0.100), (-0.020, 0.182), (-0.004, 0.188), (0.006, 0.100), (0.044, 0.090), (0.050, 0.035), (0.036, -0.01)]}
HAND["grip"] = HAND["fist"]


def limb(s, q, one, k, o, cloth, shade, skin, skin2):
    """An arm with an elbow: thick at the shoulder, thin at the wrist, a sleeve that ends in a cuff, and a hand that does something."""
    a, b, c = (np.array(p, float) for p in one["p"])
    bend = lambda t: (1 - t) ** 2 * a + 2 * t * (1 - t) * b + t * t * c
    t = np.linspace(0, 1, 60)[:, None]
    straight = np.where(t < 0.5, a + (b - a) * t * 2, b + (c - b) * (t * 2 - 1))
    line = straight * 0.72 + bend(t) * 0.28
    for _ in range(3):
        line[1:-1] = (line[:-2] + 2 * line[1:-1] + line[2:]) / 4
    d = np.gradient(line, axis=0)
    n = np.stack([-d[:, 1], d[:, 0]], 1) / np.maximum(np.hypot(*d.T), 1e-6)[:, None]
    u = t[:, 0]
    wide = np.interp(u, [0, 0.2, 0.5, 0.65, 1], [0.082, 0.078, 0.064, 0.060, 0.036])
    cut_ = one["sleeve"]
    dress = u <= cut_ + 1e-6
    loose = wide + 0.012 + 0.010 * smooth01((u - cut_ + 0.35) / 0.35)

    def stamp(some, w, colour, m0=-1.0, m1=1.0, off=(0.0, 0.0)):
        """Round stamps close together: a bend has no holes and a shoulder no corner."""
        i = np.flatnonzero(some)
        p = line[i] + n[i] * (w[i] * (m0 + m1) / 2)[:, None] + off
        r = w[i] * (m1 - m0) / 2
        if i[-1] == len(line) - 1 or m0 > -1 or m1 < 1 or i[0] > 0:      # flat ends
            s.fill(q(np.concatenate([p + n[i] * r[:, None], (p - n[i] * r[:, None])[::-1]])), colour)
            i2 = (np.arange(len(i)) > 3) & (np.arange(len(i)) < len(i) - 3)
            p, r = p[i2], r[i2]
        else:
            end = slice(max(len(i) - 6, 0), None)
            s.fill(q(np.concatenate([p[end] + n[i][end] * r[end, None], (p[end] - n[i][end] * r[end, None])[::-1]])), colour)
            p, r = p[:-6], r[:-6]
        for (x, y), z in zip(q(p), r):
            s.oval(x, y, z * k, z * k, colour)
    rim = lambda p: [(x + o[0], y + o[1]) for x, y in p]
    # hand, laid along the forearm
    way = unit2(c - b)
    side = np.array([way[1], -way[0]]) * -one["m"]
    put = lambda p: [tuple(c + side * x * 1.0 + way * y) for x, y in p]
    if one["hold"] == "hat":
        h = [(-0.20, 0.06), (-0.10, 0.095), (-0.09, 0.20), (0.09, 0.205), (0.10, 0.10), (0.20, 0.07), (0.0, 0.045)]
        s.fill(q(rim(put(h))), RIM); s.fill(q(put(h)), "d9d9b4"); s.stroke(q(put([(-0.098, 0.115), (0.10, 0.12)])), 0.026 * k, "b98d78")
    if one["hold"] == "cloth":
        m = one["m"]
        h = smooth_line([tuple(c + np.array(v)) for v in ((0, 0.05), (m * 0.13, 0.16), (m * 0.28, 0.10), (m * 0.42, 0.18), (m * 0.40, 0.02), (m * 0.26, -0.05), (m * 0.12, 0.02), (0, 0.0))])
        s.fill(q(rim(h)), RIM); s.fill(q(h), "d98f70")
        s.stroke(q(smooth_line([tuple(c + np.array(v)) for v in ((0.0, 0.025), (m * 0.13, 0.09), (m * 0.27, 0.03), (m * 0.40, 0.10))])), 0.022 * k, "b9756a", True)
    if one["hand"] != "none":
        shape = HAND[one["hand"]] if one["hand"] in ("open", "point") else smooth_line(HAND[one["hand"]], 5)
        s.fill(q(rim(put(shape))), RIM)
    stamp(u > -1, np.where(dress, loose, wide), RIM, off=o)
    stamp(u >= cut_ - 0.06, wide, skin)
    stamp(u >= cut_ - 0.06, wide, skin2, -1.0, -0.2)
    if one["hand"] != "none":
        s.fill(q(put(shape)), skin)
        if one["hand"] in ("fist", "grip"):
            s.fill(q(put(smooth_line([(-0.040, -0.01), (-0.062, 0.035), (-0.058, 0.085), (-0.030, 0.112), (-0.018, 0.05), (-0.016, -0.01)], 5))), skin2)
            for x in (-0.022, 0.006, 0.032):
                s.stroke(q(put([(x, 0.066), (x, 0.104)])), 0.010 * k)
            s.stroke(q(put([(-0.044, 0.050), (0.0, 0.040), (0.040, 0.050)])), 0.010 * k)
        elif one["hand"] in ("back", "cup"):
            for x in (-0.020, 0.004, 0.026):
                s.stroke(q(put([(x, 0.085), (x + 0.002, 0.128)])), 0.009 * k)
    stamp(dress, loose, cloth)
    stamp(dress & (u > 0.12), loose, shade, -1.0, -0.15)
    i = int(np.flatnonzero(dress)[-1])
    s.stroke(q([line[i] - n[i] * loose[i], line[i] + n[i] * loose[i]]), 0.020 * k)
    e = 29                                               # two folds in the bend
    s.stroke(q([line[e] - n[e] * loose[e] * 0.9, line[e + 2] - n[e] * loose[e] * 0.2, line[e - 2] + n[e] * loose[e] * 0.3]), 0.012 * k, LINE, True)
    if not one["behind"]:                                # an arm before the body needs its edge
        s.stroke(q(line[8:i] - n[8:i] * loose[8:i, None]), 0.011 * k, LINE, True)


def smooth01(v):
    v = np.clip(v, 0, 1)
    return v * v * (3 - 2 * v)


def person(s, x, foot, k, kind, cheer, lean):
    """One of the crowd, seen from the front down to the belt. k: how big."""
    cloth, shade = CLOTHES[kind % len(CLOTHES)]
    skin, skin2 = SKINS[(kind * 7 + 1) % len(SKINS)]
    q = lambda pts: [(x + (a + lean * b * 0.10) * k, foot + b * k) for a, b in pts]
    wide = 0.25 + 0.035 * ((kind * 5) % 4)
    body = smooth_line([(-wide - 0.03, 0.0), (-wide - 0.05, 0.75), (-wide, 1.22), (-0.13, 1.36), (0, 1.40), (0.13, 1.36), (wide, 1.22), (wide + 0.05, 0.75), (wide + 0.03, 0)])
    arms = gestures(kind, wide, cheer)
    # the light from behind: the whole shape a little up and to the right, in a pale tone
    o = (0.014, 0.016)
    for one in arms:
        if one["behind"]:
            limb(s, q, one, k, o, cloth, shade, skin, skin2)
    s.fill(q([(a + o[0], b + o[1]) for a, b in body]), RIM)
    s.fill(q(body), cloth)
    s.fill(q(smooth_line([(-wide - 0.03, 0), (-wide - 0.05, 0.75), (-wide, 1.22), (-0.13, 1.34), (-0.03, 1.10), (-0.10, 0.7), (-0.04, 0.0)])), shade)
    # neck, collar, head
    s.fill(q([(-0.065, 1.30), (-0.06, 1.50), (0.06, 1.50), (0.065, 1.30)]), skin2)
    s.fill(q([(-0.12, 1.37), (0, 1.22), (0.12, 1.37), (0.05, 1.40), (0, 1.33), (-0.05, 1.40)]), "dfe6c9" if kind % 2 else shade)
    hx, hy = 0.02 * lean, 1.60 + (0.03 if cheer else 0)
    head = [(hx + 0.108 * np.cos(t) * (1 - 0.10 * np.sin(-t)), hy + 0.145 * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 40)]
    s.fill(q([(a + o[0], b + o[1]) for a, b in head]), RIM)
    s.fill(q(head), skin)
    s.fill(q([(a, b) for a, b in head if a < hx + 0.02] + [(hx - 0.01, hy + 0.1), (hx + 0.015, hy), (hx - 0.02, hy - 0.10)]), skin2)
    # a face in four strokes
    s.stroke(q([(hx - 0.065, hy + 0.030), (hx - 0.02, hy + 0.022)]), 0.016 * k)
    s.stroke(q([(hx + 0.025, hy + 0.022), (hx + 0.070, hy + 0.030)]), 0.016 * k)
    if cheer:
        s.oval(*q([(hx + 0.005, hy - 0.075)])[0], 0.030 * k, 0.034 * k, "3f6f7b")
    else:
        s.stroke(q([(hx - 0.03, hy - 0.078), (hx + 0.035, hy - 0.076)]), 0.013 * k)
    if kind % 7 == 3:
        s.fill(q(smooth_line([(hx - 0.07, hy - 0.045), (hx, hy - 0.03), (hx + 0.07, hy - 0.045), (hx + 0.05, hy - 0.065), (hx, hy - 0.055), (hx - 0.05, hy - 0.065)])), "46777f")
    # hats and hair
    hat, hat2 = CLOTHES[(kind * 3 + 2) % 4][0], CLOTHES[(kind * 3 + 2) % 4][1]
    h = kind % 6
    if h == 0:                                           # flat cap
        pts = smooth_line([(hx - 0.13, hy + 0.055), (hx - 0.13, hy + 0.14), (hx, hy + 0.185), (hx + 0.13, hy + 0.13), (hx + 0.175, hy + 0.05), (hx + 0.05, hy + 0.062), (hx - 0.13, hy + 0.055)])
    elif h == 1:                                         # bowler
        pts = [(hx - 0.175, hy + 0.055)] + [(hx - 0.112 * np.cos(t), hy + 0.075 + 0.145 * np.sin(t)) for t in np.linspace(0, np.pi, 20)] + [(hx + 0.175, hy + 0.055), (hx, hy + 0.045)]
    elif h == 2:                                         # curls
        pts = [(hx + (0.135 + 0.018 * np.cos(9 * t)) * np.cos(t), hy + 0.055 + (0.130 + 0.018 * np.cos(9 * t)) * np.sin(t)) for t in np.linspace(-0.25, np.pi + 0.25, 60)] + [(hx - 0.07, hy + 0.075), (hx + 0.07, hy + 0.075)]
    elif h == 3:                                         # bun
        s.oval(*q([(hx, hy + 0.20)])[0], 0.06 * k, 0.055 * k, hat2)
        pts = [(hx + 0.122 * np.cos(t), hy + 0.03 + 0.135 * np.sin(t)) for t in np.linspace(-0.3, np.pi + 0.3, 40)] + [(hx - 0.07, hy + 0.085), (hx + 0.07, hy + 0.085)]
    elif h == 4:                                         # straw hat
        pts = [(hx - 0.23, hy + 0.05), (hx - 0.115, hy + 0.085), (hx - 0.10, hy + 0.185), (hx + 0.10, hy + 0.185), (hx + 0.115, hy + 0.085), (hx + 0.23, hy + 0.05), (hx, hy + 0.035)]
        hat, hat2 = "d9d9b4", "a9bfa8"
    else:                                                # head scarf
        pts = [(hx + 0.128 * np.cos(t), hy + 0.02 + 0.150 * np.sin(t)) for t in np.linspace(-0.75, np.pi + 0.75, 40)] + [(hx - 0.075, hy + 0.06), (hx, hy + 0.105), (hx + 0.075, hy + 0.06)]
    s.fill(q([(a + o[0], b + o[1]) for a, b in pts]), RIM)
    s.fill(q(pts), hat)
    s.fill(q([(a, b) for a, b in pts if a < hx + 0.01]), hat2)
    if h == 4:
        s.stroke(q([(hx - 0.112, hy + 0.098), (hx + 0.112, hy + 0.098)]), 0.026 * k, "b98d78")
    for one in arms:
        if not one["behind"]:
            limb(s, q, one, k, o, cloth, shade, skin, skin2)


def crowd():
    out = []
    folk = []
    kind = 0
    for row, (foot, k, step, off) in enumerate(((0.62, 0.95, 0.60, 0.0), (0.30, 1.0, 0.66, 0.3))):
        for x in np.arange(-7.9 + off, 8.0, step):
            kind += 1 + int(rnd.random() < 0.3)
            folk.append((x + rnd.uniform(-0.09, 0.09), foot + rnd.uniform(-0.09, 0.09), k * rnd.uniform(0.93, 1.06), kind, rnd.uniform(-1, 1)))
    for drawing in range(3):
        s = Sheet(16, 3, 256)
        for i, (x, foot, k, kind, lean) in enumerate(folk):
            bob = 0.030 * ((i * 7 + drawing * 3) % 3 - 1) + (0.05 * (i % 3 != 1) if drawing == 2 else 0)
            person(s, x, foot + bob, k, kind, drawing == 2, lean + (0.6 if (i + drawing) % 2 else -0.2))
            if i == sum(1 for f in folk if f[1] > 0.46) - 1:
                pass
        # the fence before them: planks, a rail with a pale edge, cloth that hangs over it
        s.fill([(-8, 0), (-8, 0.86), (8, 0.86), (8, 0)], "5a8d93")
        for x in np.arange(-8, 8, 0.32):
            s.stroke([(x, 0), (x + 0.004, 0.84)], 0.014, "41727d")
            if rnd.random() < 0.6:
                s.stroke([(x + 0.12, rnd.uniform(0.1, 0.4)), (x + 0.13, rnd.uniform(0.5, 0.8))], 0.010, "6fa3a3", True)
        s.fill([(-8, 0.84), (-8, 0.97), (8, 0.97), (8, 0.84)], "79aba5")
        s.fill([(-8, 0.94), (-8, 0.985), (8, 0.985), (8, 0.94)], RIM)
        s.stroke([(-8, 0.84), (8, 0.84)], 0.020, "35626b")
        for x in (-6.3, -2.7, 1.5, 5.4):
            w = 0.62
            cloth = [(x - w, 0.985), (x - w * 0.98, 0.42)] + [(x - w + 2 * w * t, 0.40 - 0.05 * np.sin(t * 9 + x)) for t in np.linspace(0, 1, 20)] + [(x + w, 0.985)]
            s.fill(cloth, "d98f70")
            s.fill([(x - w, 0.985), (x - w * 0.98, 0.42), (x - w * 0.6, 0.38), (x - w * 0.68, 0.985)], "b9756a")
            s.fill([(x - w, 0.60), (x - w, 0.68), (x + w, 0.68), (x + w, 0.60)], "f1e6c4")
            for a in (-0.2, 0.25, 0.7):
                s.stroke([(x + w * a, 0.93), (x + w * a + 0.02, 0.45)], 0.014, "8d5a5c", True)
            s.stroke(cloth, 0.020)
        out.append(s.done())
    sheet = Image.new("RGBA", (out[0].width, out[0].height * 3))
    for i, im in enumerate(out):
        sheet.paste(im, (0, i * im.height))
    return sheet


if __name__ == "__main__":
    to = sys.argv[1]
    os.makedirs(to, exist_ok=True)
    for name, make in (("sky", sky), ("yard", yard), ("crowd", crowd)):
        if len(sys.argv) < 3 or name in sys.argv[2:]:
            rnd = np.random.default_rng(3)
            im = make()
            im.save(os.path.join(to, name + ".png"))
            print(name, im.size)
