"""Mote: a moth with the face of somebody who is always right. Large eyes with lids, brows of fur, a small mouth, a hood of brass like the lid of a lamp, and her own light in a cage below.

    body: lampmoth
    skin: #f3e6cc, second #d9b48c (fur), cheeks #eaa078     wings: #f0e2bf, second #2f8c8a, edge #e08a3a     glow: #ffd170, edge #b9853a (light, brass)
    eyes: #2f8f92     shell: #57405a (feelers, legs)     sash: #2f8c8a (the ribbon at her lamp)

Bones: body, head, lamp, wings as the moth of kit paint; lid_l, lid_r, brow_l, brow_r, mouth, arm_l, arm_r are her own, they make her moods.
"""
import numpy as np

import pnt_mesh as M
from pnt_beast import _ball, _cord, _stuff, _tube, _wing
from pnt_brush import mix, noise, rgb, shadow, soft

HEAD, WIDE = np.array([0, 0.700, 0.10]), np.array([0.180, 0.158, 0.155])
EYE = 0.070


def make(f, d):
    c = lambda w, n=None, u=None: (d.get(w, {}).get(n) if n else d.get(w, {}).get("colour")) or u
    fur = _stuff(f, "fur", "hair", c("skin", u="#f3e6cc"), second=c("skin", "second", "#d9b48c"), stroke=1.3)
    dark = _stuff(f, "dark", "shell", c("shell", u="#57405a"))
    wing = _stuff(f, "wing", "wing", c("wings", u="#f0e2bf"), stroke=1.6)
    glow = _stuff(f, "glow", "glow", c("glow", u="#ffd170"), stroke=2.0)
    brass = _stuff(f, "brass", "metal", c("glow", "edge", "#b9853a"), second="#6f4a34")
    f.bone("body", "", (0, 0.50, 0), (0, 0.50, 0.2))
    f.bone("head", "body", (0, 0.60, 0.05), (0, 0.72, 0.25))
    f.bone("lamp", "body", (0, 0.42, -0.05), (0, 0.10, -0.10))
    f.wide()
    _ball(f, fur, "body", (0, 0.49, -0.01), (0.115, 0.120, 0.120), 11, 16)
    _collar(f, fur)
    _head(f, d, c, fur, dark, brass)
    _limbs(f, dark)
    _lamp(f, c, glow, brass)
    _wings(f, c, wing)
    f.marks = {"eye": [0, HEAD[1], 0.24], "mouth": [0, 0.63, 0.26], "crown": 1.0, "middle": 0.55}
    return f


def _tuft(f, stuff, bone, at, way, long_, wide, flat=0.55, n=6):
    way = np.asarray(way, float) / np.linalg.norm(way)
    at = np.asarray(at, float)
    return _tube(f, stuff, bone, [at - way * 0.02, at + way * long_ * 0.5, at + way * long_], [wide * 0.8, wide, 0.003], [wide * flat, wide * flat, 0.003], n=n, around=7, line=0.7, group="tuft")


def _collar(f, fur):
    for row, (r, y, many, long_, down) in enumerate(((0.105, 0.585, 11, 0.115, -0.45), (0.115, 0.535, 9, 0.105, -0.95))):
        for i in range(many):
            a = (i + 0.5 * row) / many * 2 * np.pi
            o = np.array([np.sin(a), 0, np.cos(a)])
            _tuft(f, fur, "body", np.array([0, y, 0.0]) + o * r * 0.8, o + [0, down, 0], long_, 0.044)


def _head(f, d, c, fur, dark, brass):
    _ball(f, fur, "head", HEAD, WIDE, 14, 20)
    for s in (1, -1):                                        # cheeks of fur
        for y, l in ((-0.035, 0.085), (-0.085, 0.075)):
            _tuft(f, fur, "head", HEAD + [s * 0.145, y, 0.02], (s, -0.35, -0.25), l, 0.036)
    for x in (-0.030, 0.0, 0.034):                          # a lock under the hood
        _tuft(f, fur, "head", HEAD + [x, 0.135, 0.085], (x * 9, -0.10, 1.0), 0.070, 0.026)
    white = _stuff(f, "eye", "eye", "#fbf4e2")
    iris, black = rgb(c("eyes", u="#2f8f92")), rgb("#1d1220")
    for s, n in ((1, "l"), (-1, "r")):
        at = HEAD + [s * 0.083, 0.004, 0.112]
        look = np.array([s * 0.16, 0.02, 1.0])
        look /= np.linalg.norm(look)
        ball = _ball(f, white, "head", at, (EYE * 0.93, EYE * 1.12, EYE * 0.80), 12, 18, line=0.8)
        ball.fine = 2.6

        def paint(piece, P, N, Q, col, ball=ball, at=at, look=look, s=s):
            if piece is not ball:
                return col
            v = (P - at) / EYE
            x, y = v @ np.cross([0, 1, 0], look), v[:, 1]
            r = np.hypot(x / 0.92, y / 1.06)
            col = shadow(col, 0.45 * soft(y, 0.35, 1.0))
            col = mix(col, mix(iris * 0.55, np.minimum(iris * 1.6, 1), soft(-y, -0.6, 0.6)), soft(0.74 - r, 0, 0.07))
            col = mix(col, black, soft(0.76 - r, 0, 0.05) * soft(r, 0.62, 0.72))
            col = mix(col, black, soft(0.45 - r, 0, 0.06))
            col = mix(col, np.ones(3), soft(0.20 - np.hypot(x - 0.22, y - 0.30), 0, 0.05))
            return mix(col, np.ones(3), 0.85 * soft(0.09 - np.hypot(x + 0.24, y + 0.30), 0, 0.04))
        f.extra["paint"].append(paint)
        f.bone("lid_" + n, "head", at, at + [0, 0, 0.1])
        f.bone("brow_" + n, "head", HEAD + [s * 0.085, 0.100, 0.135], HEAD + [s * 0.15, 0.115, 0.10])
        f.wide()
        _ball(f, fur, "lid_" + n, at, (EYE * 1.06, EYE * 1.24, EYE * 0.98), 11, 16, lambda q: np.stack([q[:, 0], np.maximum(q[:, 1], 0.42), q[:, 2]], 1), line=0.8)
        _tube(f, dark, "brow_" + n, [HEAD + [s * 0.030, 0.096, 0.150], HEAD + [s * 0.085, 0.118, 0.136], HEAD + [s * 0.140, 0.100, 0.098]], [0.010, 0.016, 0.003], [0.010, 0.012, 0.003], n=8, around=7, line=0.5)
    f.bone("mouth", "head", HEAD + [0, -0.082, 0.150], HEAD + [0, -0.082, 0.20])
    f.wide()
    lips = _stuff(f, "lips", "flat", "#7a2f38")
    _ball(f, lips, "mouth", HEAD + [0, -0.082, 0.134], (0.026, 0.015, 0.014), 8, 12, line=0.6)
    # feelers like ferns, from under the hood
    for s, n in ((1, "l"), (-1, "r")):
        pts = [HEAD + [s * 0.070, 0.120, 0.04], HEAD + [s * 0.125, 0.230, 0.06], HEAD + [s * 0.225, 0.290, 0.03], HEAD + [s * 0.290, 0.255, 0.0]]
        f.bone("feeler_" + n, "head", pts[0], pts[2])
        f.wide()
        _tube(f, dark, "feeler_" + n, pts, [0.013, 0.012, 0.010, 0.004], n=12, around=6)
        path = M.bend(pts, 14)
        for i in range(4, 13):
            for q in (1, -1):
                e = path[i] + np.array([s * 0.016, 0.020 * q, q * 0.052]) * (1.0 - 0.055 * abs(i - 7))
                _tube(f, dark, "feeler_" + n, [path[i], e], [0.0085, 0.003], n=3, around=5, line=0.4)
    # the hood: the lid of a lamp with its ring
    top = HEAD + [0, 0.128, -0.022]
    _tube(f, brass, "head", [top + [0, -0.018, 0], top + [0, 0.000, 0], top + [0, 0.036, -0.004], top + [0, 0.058, -0.006], top + [0, 0.078, -0.008]], [0.118, 0.122, 0.082, 0.036, 0.022], n=13, around=18, line=1.0)
    a = np.linspace(0, 2 * np.pi, 15)
    _tube(f, brass, "head", np.stack([np.sin(a) * 0.034, np.cos(a) * -0.034 + top[1] + 0.108, np.full(15, top[2] - 0.008)], 1), [0.0085, 0.0085], n=18, around=6, line=0.8)
    cheek, two = rgb(d.get("skin", {}).get("cheeks", "#eaa078")), rgb(c("skin", "second", "#d9b48c"))

    def furs(piece, P, N, Q, col):
        if piece.stuff != "fur":
            return col
        q = P - HEAD
        if piece.group == "head":
            for s in (1, -1):
                col = mix(col, cheek, 0.60 * soft(0.050 - np.hypot(q[:, 0] - s * 0.125, q[:, 1] + 0.066), 0, 0.045) * (q[:, 2] > 0))
        if piece.group == "tuft":
            col = mix(col, two, 0.55 * soft(Q[:, 0], 0.45, 1.0))
        return mix(col, two, 0.25 * soft(noise(P, 0.06, 5), 0.2, 0.8))
    f.extra["paint"].append(furs)


def _limbs(f, dark):
    for s, n in ((1, "l"), (-1, "r")):
        sh, el, ha = np.array([s * 0.085, 0.520, 0.085]), np.array([s * 0.135, 0.445, 0.120]), np.array([s * 0.100, 0.385, 0.165])
        f.bone("arm_" + n, "body", sh, el)
        f.bone("hand_" + n, "arm_" + n, el, ha)
        f.wide()
        _tube(f, dark, "arm_" + n, [sh, el], [0.018, 0.013], n=5, around=7)
        _tube(f, dark, "hand_" + n, [el, ha], [0.013, 0.012], n=5, around=7)
        _ball(f, dark, "hand_" + n, ha, (0.021, 0.021, 0.021), 7, 10)
        _tube(f, dark, "body", [(s * 0.045, 0.40, 0.055), (s * 0.075, 0.33, 0.085), (s * 0.060, 0.275, 0.060)], [0.015, 0.012, 0.009], n=7, around=6)


def _lamp(f, c, glow, brass):
    at = np.array([0, 0.255, -0.07])
    _ball(f, glow, "lamp", at, (0.108, 0.128, 0.108), 12, 16, line=0.4)
    for i in range(6):
        a = i / 6 * 2 * np.pi + 0.3
        o = np.array([np.sin(a), 0, np.cos(a)])
        _tube(f, brass, "lamp", [at + [0, 0.132, 0] + o * 0.045, at + [0, 0.065, 0] + o * 0.108, at + [0, -0.055, 0] + o * 0.110, at + [0, -0.132, 0] + o * 0.030], [0.009, 0.010, 0.009], n=9, around=6, line=0.7)
    _ball(f, brass, "lamp", at + [0, 0.140, 0], (0.066, 0.028, 0.066), 7, 14)
    _ball(f, brass, "lamp", at + [0, -0.142, 0], (0.044, 0.026, 0.044), 7, 12)
    cloth = _stuff(f, "tassel", "cloth", c("sash", u="#2f8c8a"), mud=0)
    for i, (x, l) in enumerate(((0.012, 0.23), (-0.014, 0.17))):
        _cord(f, "tassel%d" % i, "ribbon", cloth, "lamp", at + [x, -0.15, 0], (x * 6, -1, -0.2), l, 0.017, 3, 1.0)


def _wings(f, c, wing):
    teal, warm, deep = rgb(c("wings", "second", "#2f8c8a")), rgb(c("wings", "edge", "#e08a3a")), rgb("#4a3148")

    def spots(Q, P, col):
        u, v = Q[:, 0], Q[:, 1]
        wave = u + 0.08 * np.sin(v * 9)
        col = mix(col, teal, 0.85 * soft(wave, 0.72, 0.79))
        col = mix(col, deep, 0.8 * soft(0.020 - np.abs(wave - 0.74), 0, 0.012))
        col = mix(col, warm, 0.8 * soft(0.030 - np.abs(wave - 0.68), 0, 0.014))
        r = np.hypot((u - 0.46) * 1.45, v - 0.52)
        for far, paint, k in ((0.205, deep, 0.9), (0.172, warm, 1.0), (0.105, deep, 1.0), (0.080, rgb("#fff3cf"), 1.0)):
            col = mix(col, paint, k * soft(far - r, 0, 0.018))
        rib = np.abs(np.sin((v - 0.3) * 12 / (0.35 + u)))
        return shadow(col, 0.26 * soft(0.10 - rib, 0, 0.08) * soft(u, 0.05, 0.2))
    for s, n in ((1, "l"), (-1, "r")):
        _wing(f, "wing_" + n, wing, "body", (s * 0.08, 0.55, -0.05), s, 0.62, lambda u: (0.05 + 0.15 * np.sin(u * 2.7), 0.06 + 0.35 * np.sin(np.minimum(u * 1.2, 1) * 2.55) * (1 - 0.25 * u)), back=0.05, rise=0.12, ragged=0.012, rows=13, cols=9, paint=spots)
        _wing(f, "low_" + n, wing, "body", (s * 0.07, 0.46, -0.09), s, 0.42, lambda u: (0.03 + 0.09 * np.sin(u * 3.0), 0.05 + 0.27 * np.sin(np.minimum(u * 1.2, 1) * 2.5)), back=0.18, rise=-0.06, ragged=0.012, paint=spots)
