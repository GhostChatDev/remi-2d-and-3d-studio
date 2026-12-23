"""What an artist puts on the skin: ink lines, places that fall into shadow early or late, black signs. Kept as distances, so lines stay sharp from near.

    p = Paper(body, folk)
    p.line([(x, y), ...], wide, side="front")        places on the plain body in decimetres, both sides of the body at once unless both=False
    p.shade([(x, y), ...], much)                      much < 0: falls into shadow early
    p.save(path)                                      red line, green threshold, blue black sign, alpha 1
"""
import numpy as np
from PIL import Image

import ppl_paint
from ink_base import SIZE, fine, neighbours, relax, smooth, unit
import ppl_body

REACH = 0.16           # decimetres that run from 0 to 1 in the red and blue picture


def curve(points, n=10):
    """A smooth line through points (Catmull-Rom)."""
    p = np.asarray(points, float)
    if len(p) < 3:
        return p
    q = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]])
    t = np.linspace(0, 1, n, endpoint=False)[:, None]
    out = [0.5 * (2 * q[i] + (q[i + 1] - q[i - 1]) * t + (2 * q[i - 1] - 5 * q[i] + 4 * q[i + 1] - q[i + 2]) * t ** 2 + (3 * q[i] - q[i - 1] - 3 * q[i + 1] + q[i + 2]) * t ** 3) for i in range(1, len(q) - 2)]
    return np.concatenate(out + [p[-1:]])


def off_line(x, y, points, wide):
    """How far inside a stroke each place is: > 0 in the ink. wide: half width at each point of the line."""
    out = np.full(x.shape, -9.0, np.float32)
    points, m = np.asarray(points, float), 0.25
    here = np.flatnonzero((x > points[:, 0].min() - m) & (x < points[:, 0].max() + m) & (y > points[:, 1].min() - m) & (y < points[:, 1].max() + m))
    if len(here) < 0.6 * len(x):
        if len(here):
            out[here] = off_line(x[here], y[here], points, wide)
        return out
    for (x0, y0), (x1, y1), w0, w1 in zip(points[:-1], points[1:], wide[:-1], wide[1:]):
        some = np.flatnonzero((x > min(x0, x1) - 0.25) & (x < max(x0, x1) + 0.25) & (y > min(y0, y1) - 0.25) & (y < max(y0, y1) + 0.25))
        if len(some) == 0:
            continue
        dx, dy = x1 - x0, y1 - y0
        px, py = x[some], y[some]
        t = np.clip(((px - x0) * dx + (py - y0) * dy) / (dx * dx + dy * dy + 1e-12), 0, 1)
        d = w0 + (w1 - w0) * t - np.hypot(px - x0 - t * dx, py - y0 - t * dy)
        out[some] = np.maximum(out[some], d)
    return out


def in_shape(x, y, points):
    """> 0 inside a closed line, the distance to it."""
    p, m = np.asarray(points, float), 0.2
    here = np.flatnonzero((x > p[:, 0].min() - m) & (x < p[:, 0].max() + m) & (y > p[:, 1].min() - m) & (y < p[:, 1].max() + m))
    if len(here) < 0.6 * len(x):
        out = np.full(x.shape, -9.0, np.float32)
        if len(here):
            out[here] = in_shape(x[here], y[here], points)
        return out
    q = np.roll(p, -1, 0)
    d = np.full(x.shape, 9.0, np.float32)
    odd = np.zeros(x.shape, bool)
    for (x0, y0), (x1, y1) in zip(p, q):
        dx, dy = x1 - x0, y1 - y0
        t = np.clip(((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy + 1e-12), 0, 1)
        d = np.minimum(d, np.hypot(x - x0 - t * dx, y - y0 - t * dy))
        cross = (y0 > y) != (y1 > y)
        odd ^= cross & (x < (x1 - x0) * (y - y0) / (y1 - y0 + 1e-12) + x0)
    return np.where(odd, d, -d)


class Paper:
    def __init__(self, body, folk):
        f = fine()
        self.f, self.body, self.folk = f, body, folk
        self.x, self.y, self.z = f.place.T
        self.head = f.where == "head"
        self.trunk = f.where == "body"
        n = len(f.inside)
        self.ink = np.full(n, -REACH, np.float32)
        self.off = np.zeros(n, np.float32)
        self.sign = np.full(n, -REACH, np.float32)

    def side(self, name):
        n = self.f.facing
        return {"front": n[:, 2] > -0.12, "back": n[:, 2] < 0.12, "left": n[:, 0] > -0.1, "all": n[:, 2] > -9}[name]

    def _view(self, name):
        """The two numbers seen from that side."""
        return (self.z, self.y) if name == "left" else (self.x, self.y)

    def line(self, points, wide, side="front", both=True, taper=(0.0, 0.0), where=None, much=1.0):
        c = curve(points)
        t = np.linspace(0, 1, len(c))
        w = wide * (taper[0] + (1 - taper[0]) * smooth(0, 0.35, t)) * (taper[1] + (1 - taper[1]) * smooth(1, 0.65, t))
        u, v = self._view(side)
        ok = self.side(side) & ((self.trunk | self.head) if where is None else where)
        for s in ((1, -1) if both else (1,)):
            some = ok & ((self.x * s > -0.02) if both and side != "left" else True)
            if side == "left":
                some = some & (self.x * s > 0)
            i = np.flatnonzero(some)
            d = off_line(u[i] * (s if side != "left" else 1), v[i], c, w)
            self.ink[i] = np.maximum(self.ink[i], d)

    def shade(self, points, much, side="front", both=True, soft=0.05, where=None):
        c = curve(list(points) + [points[0]])[:-1]
        u, v = self._view(side)
        ok = self.side(side) & ((self.trunk | self.head) if where is None else where)
        for s in ((1, -1) if both else (1,)):
            i = np.flatnonzero(ok & ((self.x * s > -0.02) if both and side != "left" else ((self.x * s > 0) if side == "left" else True)))
            d = in_shape(u[i] * (s if side != "left" else 1), v[i], c)
            self.off[i] += much * smooth(-soft, soft, d)

    def save(self, path):
        r = 0.5 + 0.5 * np.clip(self.ink / REACH, -1, 1)
        g = 0.5 + 0.5 * np.clip(self.off, -1, 1)
        b = 0.5 + 0.5 * np.clip(self.sign / REACH, -1, 1)
        im = self.f.picture(np.stack([r, g, b], 1))
        Image.fromarray(np.round(np.clip(im, 0, 1) * 255).astype(np.uint8)).save(path)
        return r, g, b


def hollow(p, faces, near, far):
    """Where a net lies under its own soft shape: > 0 in a furrow. near, far: rounds of smoothing."""
    a = relax(p, faces, near) if near else p
    b = relax(p, faces, far)
    n = ppl_body.normals(b, faces)
    return ((b - a) * n).sum(1)


def muscles(p):
    """The lines and shadows of a trunk and arms that are the same for everybody."""
    ab = p.folk.get("ink", {}).get("abs", 1.0)
    # chest: a heavy line below, that runs out towards the breast bone
    p.line([(1.46, 4.12), (1.30, 3.78), (1.02, 3.50), (0.62, 3.42), (0.22, 3.56)], 0.050, taper=(0.3, 0.1))
    p.line([(0.02, 4.95), (0.015, 4.4), (0.02, 3.75)], 0.030, taper=(0.1, 0.4))
    p.shade([(1.52, 4.20), (1.30, 3.72), (0.95, 3.47), (0.55, 3.42), (0.18, 3.56), (0.15, 3.36), (0.6, 3.26), (1.05, 3.28), (1.45, 3.55)], -0.75)
    # under the chin: one clean shadow on the neck, whatever the light does
    p.shade([(-0.62, 6.75), (-0.40, 6.10), (-0.16, 5.86), (0.16, 5.86), (0.40, 6.10), (0.62, 6.75), (0.2, 6.32), (-0.2, 6.32)], -0.8, both=False, where=p.z < 1.12)
    # collar bones
    p.line([(0.30, 5.385), (0.55, 5.375), (0.86, 5.42)], 0.022, taper=(0.2, 0.0))
    p.line([(0.95, 5.46), (1.25, 5.60)], 0.018, taper=(0.0, 0.0))
    # belly
    if ab > 0:
        p.line([(0.0, 3.35), (0.01, 2.7), (0.0, 2.1)], 0.022 * ab, both=False, taper=(0.2, 0.2))
        for y, x in ((2.98, 0.46), (2.52, 0.48), (2.06, 0.46)):
            p.line([(0.05, y), (x * 0.6, y - 0.035), (x, y + 0.05)], 0.020 * ab, taper=(0.0, 0.2))
        p.line([(0.56, 3.25), (0.62, 2.7), (0.58, 2.1), (0.50, 1.5)], 0.024 * ab, taper=(0.0, 0.0))
        for y in (3.18, 2.92, 2.66):                     # saw teeth at the ribs
            p.line([(1.18, y + 0.10), (0.98, y - 0.02), (0.90, y - 0.14)], 0.024 * ab, taper=(0.0, 0.0))
    p.line([(0.0, 1.86), (0.01, 1.72)], 0.040, both=False, taper=(0.4, 0.2))
    # back: spine, shoulder blades, the two ropes beside the spine
    p.line([(0.0, 5.3), (0.0, 4.2), (0.0, 3.0), (0.0, 1.6)], 0.040, side="back", both=False, taper=(0.0, 0.3))
    p.line([(0.42, 4.95), (0.50, 4.45), (0.75, 4.08), (1.15, 4.05)], 0.034, side="back", taper=(0.0, 0.0))
    p.line([(1.35, 4.70), (1.02, 4.62), (0.72, 4.72)], 0.022, side="back", taper=(0.0, 0.0))
    p.line([(0.95, 3.10), (0.72, 2.55), (0.42, 2.0)], 0.024, side="back", taper=(0.0, 0.0))


def rows_of_signs(u, v, wide, high, rows):
    """A pattern of our own, few and big: u counts around, v counts rows; wide, high: decimetres of one cell. -> > 0 in the black, decimetres."""
    row = np.floor(v).astype(int)
    f = v - row
    q = u - np.floor(u)
    saw = np.abs(q - 0.5) * 2                            # 1 at the ends of a cell, 0 in the middle
    grad = np.hypot(2 / wide, 1 / high)
    teeth = (saw * 0.94 - f) / grad
    teeth_down = (saw * 0.94 - (1 - f)) / grad
    solid = np.minimum(f - 0.10, 0.90 - f) * high
    thin = np.minimum(f - 0.38, 0.62 - f) * high
    diamond = (0.46 - np.abs(q - 0.5) - np.abs(f - 0.5) * 0.95) / np.hypot(1 / wide, 0.95 / high)
    out = np.full(u.shape, -9.0, np.float32)
    for k, name in enumerate(rows):
        some = row == k
        out[some] = {"teeth": teeth, "down": teeth_down, "solid": solid, "thin": thin, "diamond": diamond, "none": np.full(u.shape, -9.0)}[name][some]
    return out


def signs(p):
    """Black signs on the skin of a person: folk["ink"]["signs"]."""
    for one in p.folk.get("ink", {}).get("signs", []):
        side = one.get("side", -1)                       # +1 his left, -1 his right
        x = p.x * side
        if one["at"] == "arm":
            a, e = np.array([1.68, 5.25, 0.0]), np.array([3.13, 3.49, -0.05])
            z0 = -0.10
        elif one["at"] == "farm":
            a, e = np.array([3.13, 3.49, 0.0]), np.array([4.31, 2.45, 0.1])
            z0 = -0.02
        elif one["at"] == "calf":
            a, e = np.array([0.95, -3.5, 0.0]), np.array([1.05, -7.3, 0.0])
            z0 = -0.30
        if one["at"] in ("arm", "farm", "calf"):
            d = (e - a)[:2] / np.linalg.norm((e - a)[:2])
            t = (x - a[0]) * d[0] + (p.y - a[1]) * d[1]
            s = -(x - a[0]) * d[1] + (p.y - a[1]) * d[0]
            turn = np.arctan2(s, p.z - z0)
            lo, hi = one["from"], one["to"]
            v = (t / np.linalg.norm((e - a)[:2]) - lo) / (hi - lo) * len(one["rows"])
            high = (hi - lo) * np.linalg.norm((e - a)[:2]) / len(one["rows"])
            some = np.flatnonzero(p.trunk & (v > 0) & (v < len(one["rows"])) & (np.abs(s) < 0.9) & ((x > 1.0) if one["at"] != "calf" else (x > 0.2)))
            r = float(np.median(np.hypot(s[some], p.z[some] - z0))) if len(some) else 0.5
            g = rows_of_signs(turn[some] / (2 * np.pi) * one["many"], v[some], 2 * np.pi * r / one["many"], high, one["rows"])
        else:                                            # a half ring over the chest
            cx, cy = one.get("middle", (1.62, 4.45))
            r = np.hypot(x - cx, p.y - cy)
            turn = np.arctan2(p.y - cy, x - cx)
            r0, r1 = one["from"], one["to"]
            v = (r - r0) / (r1 - r0) * len(one["rows"])
            some = np.flatnonzero(p.trunk & (p.f.facing[:, 2] > 0.0) & (v > 0) & (v < len(one["rows"])) & (x > 0.10) & (x < 1.9) & (p.y > 3.55) & (p.y < 5.45))
            g = rows_of_signs(turn[some] / (2 * np.pi) * one["many"], v[some], 2 * np.pi * r[some] / one["many"], (r1 - r0) / len(one["rows"]), one["rows"])
        p.sign[some] = np.maximum(p.sign[some], g)
