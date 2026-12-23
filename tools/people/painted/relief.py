"""Muscles as a sculptor lays them on: patches with a clear border and furrows, in the space of the plain body (decimetres, looks to +z),
so that they sit right on everybody. relief(q, facing) -> millimetres."""
import numpy as np

import ppl_data

smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)

## side (1 front, -1 back), height in mm, width of the border in dm, corners x, y for the left half; the other half is a mirror
PATCHES = [
    (1, 9.0, 0.34, [(0.09, 5.02), (0.5, 5.22), (1.1, 5.33), (1.62, 5.22), (1.98, 4.85), (1.72, 4.28), (1.35, 3.92), (0.80, 3.78), (0.30, 3.90), (0.09, 4.18)]),
    (1, 6.0, 0.17, [(0.05, 3.66), (0.55, 3.60), (0.66, 3.22), (0.05, 3.16)]),
    (1, 6.5, 0.17, [(0.05, 3.08), (0.66, 3.12), (0.68, 2.64), (0.05, 2.62)]),
    (1, 6.5, 0.17, [(0.05, 2.54), (0.67, 2.55), (0.64, 2.06), (0.05, 2.10)]),
    (1, 5.0, 0.25, [(0.05, 1.98), (0.62, 1.94), (0.52, 1.10), (0.22, 0.55), (0.05, 0.50)]),
    (1, 5.5, 0.25, [(0.80, 2.98), (1.28, 3.05), (1.60, 2.4), (1.55, 1.95), (1.10, 1.55), (0.76, 1.55)]),
    (1, 5.0, 0.13, [(1.12, 3.62), (1.75, 3.95), (1.75, 3.60), (1.05, 3.36)]),
    (1, 5.0, 0.13, [(1.00, 3.30), (1.72, 3.54), (1.70, 3.22), (0.92, 3.06)]),
    (-1, 4.5, 0.25, [(0.05, 6.1), (0.55, 5.85), (1.75, 5.60), (1.35, 5.22), (0.65, 4.75), (0.30, 3.95), (0.05, 3.35)]),
    (-1, 6.0, 0.22, [(0.62, 4.62), (1.25, 5.05), (1.85, 5.02), (1.90, 4.55), (1.35, 4.05), (0.62, 4.10)]),
    (-1, 6.0, 0.28, [(0.32, 3.72), (0.75, 4.00), (1.35, 3.92), (1.95, 4.35), (1.80, 3.4), (1.35, 2.55), (0.72, 1.85), (0.42, 2.0)]),
    (-1, 5.5, 0.16, [(0.06, 3.1), (0.34, 3.1), (0.42, 2.0), (0.52, 1.35), (0.08, 1.30)]),
    # thigh and calf
    (1, 6.0, 0.28, [(1.00, -0.4), (1.45, -0.4), (1.45, -2.4), (1.20, -2.85), (0.98, -2.2)]),
    (1, 7.0, 0.28, [(0.70, -1.6), (0.95, -1.4), (1.05, -2.7), (0.95, -3.15), (0.70, -2.9)]),
    (1, 6.0, 0.28, [(1.52, -0.7), (2.10, -0.6), (1.95, -2.4), (1.62, -2.75)]),
    (1, 5.0, 0.16, [(1.12, -3.02), (1.55, -3.02), (1.62, -3.35), (1.40, -3.60), (1.18, -3.50)]),
    (-1, 7.5, 0.25, [(1.12, -3.75), (1.60, -3.70), (1.66, -5.2), (1.30, -5.5), (1.05, -4.7)]),
    (-1, 7.0, 0.25, [(1.68, -3.70), (2.20, -3.80), (2.20, -4.7), (1.95, -5.1), (1.72, -5.0)]),
]
## furrows (below 0) and ridges: side, mm, width in dm, line
LINES = [
    (1, -4.0, 0.07, [(0.0, 5.0), (0.0, 3.9), (0.0, 2.1)]),
    (1, -6.0, 0.10, [(1.72, 5.42), (1.80, 5.05), (2.02, 4.72), (2.08, 4.3)]),
    (1, -6.0, 0.12, [(1.62, 1.72), (1.15, 1.22), (0.72, 0.68), (0.36, 0.20)]),
    (1, 4.5, 0.09, [(0.16, 5.42), (0.70, 5.50), (1.20, 5.62), (1.75, 5.66)]),
    (1, -4.5, 0.10, [(0.30, 5.58), (0.75, 5.68), (1.15, 5.80)]),
    (1, 5.0, 0.11, [(0.10, 5.50), (0.24, 5.95), (0.46, 6.50), (0.62, 6.80)]),
    (1, -4.0, 0.07, [(0.0, 5.45), (0.0, 5.65)]),
    (-1, -6.0, 0.10, [(0.0, 5.9), (0.0, 4.4), (0.0, 1.5)]),
    (-1, -5.0, 0.10, [(1.98, 5.35), (1.85, 4.95), (2.05, 4.5)]),
    (-1, 5.0, 0.10, [(1.12, -5.4), (1.45, -6.4), (1.50, -7.2)]),
    (1, 3.5, 0.08, [(1.45, -3.8), (1.52, -5.0), (1.55, -6.6)]),
]
## on an arm: mm, width in dm, line of (0 shoulder 1 elbow 2 wrist, degrees: 0 front, 90 outside, 180 behind, -90 at the body)
ARMS = [
    (-6.5, 0.12, [(0.02, -20), (0.20, 5), (0.38, 42), (0.56, 82), (0.40, 125), (0.22, 160), (0.04, 190)]),
    (-5.0, 0.11, [(0.52, 72), (0.75, 66), (0.98, 60)]),
    (-5.0, 0.11, [(0.30, -78), (0.65, -84), (0.96, -80)]),
    (4.0, 0.16, [(0.45, 0), (0.62, -2), (0.80, -6)]),
    (4.0, 0.16, [(0.36, 165), (0.50, 162), (0.66, 158)]),
    (-4.0, 0.10, [(0.60, 180), (0.80, 176), (0.95, 172)]),
    (4.5, 0.15, [(0.80, 58), (1.08, 44), (1.35, 36)]),
    (-5.0, 0.09, [(1.00, 78), (1.25, 70), (1.62, 60)]),
    (-4.5, 0.09, [(1.02, 128), (1.30, 125), (1.65, 118)]),
    (-4.0, 0.09, [(0.98, -12), (1.25, -4), (1.60, -4)]),
    (-3.0, 0.08, [(1.55, 0), (1.95, -6)]),
    (4.0, 0.08, [(0.97, 178), (1.20, 186), (1.60, 190)]),
]


def _inside(x, y, corners):
    """Distance to the border of a patch, > 0 inside."""
    c = np.array(corners)
    d = np.full(x.shape, 1e9)
    odd = np.zeros(x.shape, bool)
    for (x0, y0), (x1, y1) in zip(c, np.roll(c, -1, 0)):
        t = np.clip(((x - x0) * (x1 - x0) + (y - y0) * (y1 - y0)) / ((x1 - x0) ** 2 + (y1 - y0) ** 2), 0, 1)
        d = np.minimum(d, np.hypot(x - x0 - t * (x1 - x0), y - y0 - t * (y1 - y0)))
        odd ^= ((y0 > y) != (y1 > y)) & (x < (x1 - x0) * (y - y0) / (y1 - y0 + 1e-12) + x0)
    return np.where(odd, d, -d)


def _along(x, y, line):
    d = np.full(x.shape, 1e9)
    at = np.zeros(x.shape)
    k = len(line) - 1
    for i, ((x0, y0), (x1, y1)) in enumerate(zip(line[:-1], line[1:])):
        t = np.clip(((x - x0) * (x1 - x0) + (y - y0) * (y1 - y0)) / ((x1 - x0) ** 2 + (y1 - y0) ** 2 + 1e-12), 0, 1)
        e = np.hypot(x - x0 - t * (x1 - x0), y - y0 - t * (y1 - y0))
        near = e < d
        d, at = np.where(near, e, d), np.where(near, (i + t) / k, at)
    return d, at


def arm_place(q):
    """0 shoulder .. 1 elbow .. 2 wrist, degrees around, distance from the axis; the arm of the left or right, whichever is nearer."""
    b = ppl_data.base()
    j = lambda n, e=0: b.points[b.joints[n][e]].mean(0)
    A, B, C = j("upperarm01.L"), j("lowerarm01.L"), j("wrist.L")
    p = q * np.where(q[..., :1] < 0, [-1, 1, 1], [1, 1, 1])
    u, v = unit(B - A), unit(C - B)
    ta, tb = (p - A) @ u / np.linalg.norm(B - A), (p - B) @ v / np.linalg.norm(C - B)
    low = ta > 1
    t = np.where(low, 1 + np.clip(tb, 0, 9), ta)
    d = np.where(low[..., None], v, u)
    o = np.where(low[..., None], B, A)
    r = (p - o) - d * ((p - o) * d).sum(-1, keepdims=True)
    front = unit(np.array([0, 0, 1.0]) - d * d[..., 2:3])
    out = np.cross(d, front)
    out = out * np.sign(out[..., 1:2])                   # up and away from the body
    return t, np.degrees(np.arctan2((r * out).sum(-1), (r * front).sum(-1))), np.linalg.norm(r, axis=-1)


def relief(q, facing, arm, much=1.0, soft=1.0):
    """q [n, 3] plain body, facing its normals, arm [n] 0..1: how much a place belongs to an arm. -> mm"""
    x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
    h = np.zeros(len(q))
    trunk = 1 - np.clip(arm, 0, 1)
    front, back = smooth(-0.25, 0.25, facing[:, 2]), smooth(0.25, -0.25, facing[:, 2])
    for side, mm, wide, corners in PATCHES:
        s = front if side > 0 else back
        some = (s * trunk > 0.01) & (y > min(c[1] for c in corners) - 0.1) & (y < max(c[1] for c in corners) + 0.1)
        if some.any():
            d = _inside(x[some], y[some], corners)
            k = np.clip(d / (wide * soft), 0, 1)
            h[some] += mm * np.sqrt(np.clip(1 - (1 - k) ** 2, 0, 1)) * s[some] * trunk[some]
    for side, mm, wide, line in LINES:
        s = front if side > 0 else back
        d, at = _along(x, y, line)
        h += mm * np.exp(-(d / (wide * soft)) ** 2) * np.sin(np.pi * np.clip(at * 0.9 + 0.05, 0, 1)) ** 0.5 * s * trunk
    some = arm > 0.02
    if some.any():
        t, a, r = arm_place(q[some])
        add = np.zeros(some.sum())
        for mm, wide, line in ARMS:
            lt, la = np.array(line).T
            order = np.linspace(0, 1, 13)
            lt, la = np.interp(order, np.linspace(0, 1, len(lt)), lt), np.interp(order, np.linspace(0, 1, len(la)), la)
            best = np.full(len(t), 9.0)
            for i in range(13):
                da = (a - la[i] + 180) % 360 - 180
                best = np.minimum(best, np.hypot((t - lt[i]) * 2.6, np.radians(da) * np.maximum(r, 0.3)))
            add += mm * np.exp(-(best / (wide * soft)) ** 2)
        h[some] += add * arm[some]
    return h * much
