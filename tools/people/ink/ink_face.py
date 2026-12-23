"""The face as an artist draws it: lids, folds, nose and mouth as lines and shadow shapes, once for each mood. Four drawings on one sheet: calm, grit, pain, shout.

Places are those of the plain face in decimetres, x from the middle, y up: x -1..1, y 6.0..8.1. The drawing rides on the skin, so it follows every shape of the face.
Red line, green threshold, blue lips, alpha solid black.
"""
import numpy as np
from PIL import Image

from ink_base import smooth
from ink_paint import curve, in_shape, off_line

N = 640
REACH = 0.10
MOODS = ["calm", "grit", "pain", "shout"]


class Sheet:
    def __init__(self):
        y, x = np.mgrid[0:N, 0:N]
        self.x, self.y = ((x + 0.5) / N * 2 - 1).ravel(), (8.1 - (y + 0.5) / N * 2.1).ravel()
        self.ink, self.off = np.full(N * N, -9.0, np.float32), np.zeros(N * N, np.float32)
        self.red, self.black = np.full(N * N, -9.0, np.float32), np.full(N * N, -9.0, np.float32)

    def line(self, points, wide, both=True, taper=(0.0, 0.0)):
        c = curve(points)
        t = np.linspace(0, 1, len(c))
        w = wide * (taper[0] + (1 - taper[0]) * smooth(0, 0.4, t)) * (taper[1] + (1 - taper[1]) * smooth(1, 0.6, t))
        for s in ((1, -1) if both else (1,)):
            self.ink = np.maximum(self.ink, off_line(self.x * s, self.y, c, w))

    def _shape(self, points, both, use):
        c = curve(list(points) + [points[0]])[:-1]
        for s in ((1, -1) if both else (1,)):
            use(in_shape(self.x * s, self.y, c))

    def shade(self, points, much, both=True, soft=0.012):
        def use(d):
            self.off += much * smooth(-soft, soft, d)
        self._shape(points, both, use)

    def fill(self, points, both=True):
        def use(d):
            self.black = np.maximum(self.black, d)
        self._shape(points, both, use)

    def lips(self, points, both=False):
        def use(d):
            self.red = np.maximum(self.red, d)
        self._shape(points, both, use)

    def picture(self):
        k = lambda v: 0.5 + 0.5 * np.clip(v / REACH, -1, 1)
        return np.stack([k(self.ink), 0.5 + 0.5 * np.clip(self.off, -1, 1), k(self.red), k(self.black)], 1).reshape(N, N, 4)


def calm(s, h, mood):
    """What every face has. h: how this person is drawn."""
    w = h.get("line", 1.0)
    old = h.get("old", 0.0)
    # the upper lid carries the eye: heavy, thicker to the outside, with a flick
    if mood == "pain":                                   # shut lids are drawn out long: the line stays at their edge
        s.line([(0.190, 7.255), (0.212, 7.300), (0.27, 7.328), (0.35, 7.334), (0.415, 7.318), (0.455, 7.285), (0.515, 7.255)], 0.0095 * w, taper=(0.6, 0.3))
    else:
        s.line([(0.188, 7.255), (0.212, 7.312), (0.27, 7.350), (0.35, 7.358), (0.415, 7.338), (0.462, 7.285), (0.505, 7.262)], 0.024 * w, taper=(0.35, 0.1))
    s.line([(0.195, 7.375), (0.27, 7.415), (0.36, 7.420), (0.46, 7.375), (0.505, 7.325)], 0.0075 * w, taper=(0.1, 0.0))
    s.line([(0.27, 7.226), (0.345, 7.220), (0.42, 7.240), (0.455, 7.268)], 0.0085 * w, taper=(0.0, 0.3))
    # the hollow of the eye, beside the nose
    s.shade([(0.085, 7.37), (0.16, 7.425), (0.30, 7.450), (0.45, 7.430), (0.54, 7.36), (0.47, 7.335), (0.40, 7.375), (0.30, 7.385), (0.215, 7.345), (0.17, 7.27), (0.13, 7.17), (0.09, 7.20)], -0.85)
    # nose: its side, the wing, the nostril, the shadow under it
    s.shade([(0.055, 7.32), (0.075, 7.10), (0.10, 6.98), (0.175, 6.93), (0.20, 6.98), (0.15, 7.13), (0.12, 7.25)], -0.40)
    s.line([(0.150, 6.975), (0.192, 6.930), (0.186, 6.872), (0.142, 6.850)], 0.0135 * w, taper=(0.0, 0.3))
    s.fill([(0.035, 6.842), (0.075, 6.862), (0.118, 6.850), (0.085, 6.832)])
    s.shade([(-0.17, 6.86), (-0.08, 6.872), (0, 6.860), (0.08, 6.872), (0.17, 6.86), (0.13, 6.79), (0.05, 6.745), (-0.05, 6.745), (-0.13, 6.79)], -0.9, both=False)
    s.line([(-0.045, 6.845), (0.0, 6.826), (0.045, 6.845)], 0.010 * w, both=False, taper=(0.2, 0.2))
    # folds from the nose to the mouth
    s.line([(0.215, 6.925), (0.265, 6.83), (0.300, 6.735), (0.312, 6.66)], (0.0075 + 0.006 * old) * w, taper=(0.0, 0.0))
    # mouth: one line that swells at the corners, lips a little darker, the shadow under the lip
    if mood in ("calm",):
        s.line([(-0.262, 6.600), (-0.235, 6.612), (-0.12, 6.618), (0, 6.609), (0.12, 6.618), (0.235, 6.612), (0.262, 6.600)], 0.0125 * w, both=False, taper=(0.7, 0.7))
    s.lips([(-0.235, 6.617), (-0.10, 6.672), (-0.035, 6.686), (0, 6.674), (0.035, 6.686), (0.10, 6.672), (0.235, 6.617), (0.14, 6.545), (0.0, 6.525), (-0.14, 6.545)])
    s.shade([(-0.225, 6.625), (-0.10, 6.675), (0, 6.676), (0.10, 6.675), (0.225, 6.625), (0, 6.612)], -0.7, both=False)
    s.shade([(-0.17, 6.525), (0, 6.500), (0.17, 6.525), (0.11, 6.455), (0, 6.435), (-0.11, 6.455)], -0.85, both=False)
    s.line([(-0.085, 6.500), (0, 6.488), (0.085, 6.500)], 0.0105 * w, both=False, taper=(0.0, 0.0))
    # the plane of the cheek
    s.shade([(0.66, 7.10), (0.55, 7.02), (0.45, 6.86), (0.41, 6.72), (0.47, 6.60), (0.58, 6.62), (0.66, 6.80)], -0.26)
    s.shade([(0.52, 7.58), (0.60, 7.44), (0.62, 7.25), (0.72, 7.30), (0.74, 7.6), (0.64, 7.8)], -0.30)
    if h.get("cleft"):
        s.line([(0.0, 6.36), (0.004, 6.265)], 0.012, both=False, taper=(0.0, 0.3))
        s.shade([(-0.03, 6.38), (0.03, 6.38), (0.02, 6.24), (-0.02, 6.24)], -0.5, both=False)
    if h.get("strokes", 1.0) > 0:                        # pen strokes under the cheek bone
        for k in range(4):
            a = np.array([0.615 - 0.050 * k, 7.005 - 0.062 * k])
            s.line([a, a + [-0.05, -0.075], a + [-0.075, -0.150]], 0.0080 * w, taper=(0.5, 0.0))
    if old > 0:
        for y, x, k in ((7.80, 0.33, 0.8), (7.71, 0.40, 1.0), (7.625, 0.30, 0.7)):
            s.line([(-x, y - 0.012), (-x * 0.5, y + 0.016), (0, y + 0.002), (x * 0.55, y + 0.018), (x, y - 0.015)], 0.0095 * k * old, both=False, taper=(0.0, 0.0))
        s.line([(0.205, 7.205), (0.285, 7.150), (0.385, 7.158), (0.445, 7.195)], 0.0095 * old, taper=(0.0, 0.0))
        for a, b in (((0.525, 7.285), (0.60, 7.32)), ((0.525, 7.255), (0.615, 7.245)), ((0.51, 7.225), (0.585, 7.175))):
            s.line([a, b], 0.0070 * old, taper=(0.6, 0.0))
    # what stands between the brows
    s.line([(0.045, 7.475), (0.052, 7.40), (0.040, 7.345)], (0.010 if mood == "calm" else 0.017) * w, taper=(0.0, 0.2))


def strain(s, h, mood):
    """Teeth shown, or pain: the skin folds."""
    w = h.get("line", 1.0)
    for y, x in ((7.285, 0.085), (7.235, 0.095), (7.180, 0.085)):
        s.line([(0.012, y - 0.020), (x * 0.6, y), (x, y + 0.028)], 0.0095 * w, taper=(0.1, 0.0))
    s.line([(0.205, 6.955), (0.275, 6.90), (0.335, 6.785), (0.350, 6.66), (0.325, 6.55)], 0.0180 * w, taper=(0.2, 0.0))
    s.line([(0.385, 6.93), (0.430, 6.80), (0.425, 6.66)], 0.0100 * w, taper=(0.0, 0.0))
    s.shade([(0.215, 6.95), (0.29, 6.90), (0.36, 6.77), (0.36, 6.60), (0.30, 6.62), (0.29, 6.76), (0.24, 6.86)], -0.7)
    s.line([(0.19, 7.195), (0.27, 7.150), (0.37, 7.150), (0.45, 7.185)], 0.0120 * w, taper=(0.1, 0.0))
    if mood == "pain":
        for a, b in (((0.525, 7.300), (0.625, 7.365)), ((0.535, 7.262), (0.645, 7.265)), ((0.52, 7.225), (0.610, 7.165))):
            s.line([a, b], 0.0125 * w, taper=(0.8, 0.0))
        s.line([(-0.30, 7.66), (-0.16, 7.715), (0, 7.685), (0.16, 7.715), (0.30, 7.66)], 0.0110 * w, both=False, taper=(0.0, 0.0))
        s.line([(-0.20, 7.745), (0, 7.765), (0.20, 7.745)], 0.0085 * w, both=False, taper=(0.0, 0.0))
    if mood == "shout":
        s.line([(0.36, 6.47), (0.33, 6.36), (0.24, 6.27)], 0.0130 * w, taper=(0.0, 0.0))


def sheet(folk, path):
    h = folk.get("ink", {}).get("face", {})
    out = np.zeros((2 * N, 2 * N, 4))
    for k, mood in enumerate(MOODS):
        s = Sheet()
        calm(s, h, mood)
        if mood != "calm":
            strain(s, h, mood)
        out[(k // 2) * N:(k // 2 + 1) * N, (k % 2) * N:(k % 2 + 1) * N] = s.picture()
    Image.fromarray(np.round(np.clip(out, 0, 1) * 255).astype(np.uint8)).save(path)


if __name__ == "__main__":                               # only the faces: python3 ink_face.py <folder> bohdan tavita
    import json
    import os
    import sys
    for who in sys.argv[2:]:
        sheet(json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "folk", who + ".json"))), os.path.join(sys.argv[1], who + "_face.png"))
        print("face", who)
