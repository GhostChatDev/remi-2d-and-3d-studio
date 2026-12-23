"""Grooves between the muscles, for the colour and the height of the skin: drawn by hand on the plain body, so they lie right on everybody."""
import numpy as np

from ppl_net import smooth as step

## Where muscles meet, on the plain body: seen from +1 the front, -1 the back; places [x, y] of the right half, width, depth.
MUSCLES = [(1, [(0.0, 5.5), (0.0, 3.9)], 0.08, 0.5), (1, [(0.0, 3.9), (0.0, 0.9)], 0.07, 1.0),
           (1, [(0.60, 3.55), (0.62, 3.0), (0.60, 2.4), (0.55, 1.8), (0.42, 1.2), (0.25, 0.7)], 0.10, 0.9),
           (1, [(0.05, 3.18), (0.58, 3.30)], 0.06, 0.75), (1, [(0.05, 2.66), (0.58, 2.76)], 0.06, 0.8), (1, [(0.05, 2.14), (0.56, 2.20)], 0.06, 0.7),
           (1, [(0.08, 3.78), (0.45, 3.56), (0.90, 3.66), (1.28, 4.08), (1.52, 4.6)], 0.11, 1.0), (1, [(0.95, 5.55), (1.32, 5.1), (1.56, 4.65)], 0.10, 0.7),
           (1, [(0.15, 5.52), (0.8, 5.50), (1.45, 5.60)], 0.07, 0.5), (1, [(0.12, 3.62), (0.5, 3.36), (0.92, 2.72)], 0.10, 0.35),
           (1, [(0.98, 3.60), (1.34, 3.86)], 0.06, 0.6), (1, [(0.96, 3.24), (1.32, 3.50)], 0.06, 0.6), (1, [(0.94, 2.88), (1.28, 3.14)], 0.06, 0.55), (1, [(0.92, 2.52), (1.24, 2.78)], 0.06, 0.4),
           (1, [(1.28, 2.02), (0.92, 1.25), (0.40, 0.35)], 0.10, 0.9),
           (-1, [(0.0, 5.7), (0.0, 1.7)], 0.09, 1.0), (-1, [(0.42, 1.8), (0.46, 2.6), (0.42, 3.5)], 0.12, 0.6),
           (-1, [(0.50, 5.1), (0.60, 4.45), (0.88, 4.0), (1.38, 4.25)], 0.10, 0.75), (-1, [(0.05, 3.3), (0.48, 4.4), (1.15, 5.2)], 0.09, 0.4), (-1, [(0.35, 2.4), (0.85, 2.75), (1.28, 3.5)], 0.11, 0.5), (-1, [(0.38, 1.95), (0.38, 1.9)], 0.09, 0.8),
           (1, [(1.22, -0.7), (1.38, -2.0), (1.42, -2.95)], 0.11, 0.55), (1, [(1.86, -0.8), (1.80, -2.0), (1.72, -2.95)], 0.11, 0.55), (1, [(1.36, -3.35), (1.40, -3.75), (1.58, -3.95), (1.76, -3.75), (1.80, -3.35)], 0.07, 0.6),
           (-1, [(1.75, -4.2), (1.82, -5.2)], 0.09, 0.5), (-1, [(1.52, -5.35), (1.80, -5.15), (2.05, -5.5)], 0.10, 0.6)]


def way_to(x, y, line):
    """How far each place is from a line of points."""
    d = np.full(x.shape, 9.0, np.float32)
    for (x0, y0), (x1, y1) in zip(line[:-1], line[1:]):
        t = np.clip(((x - x0) * (x1 - x0) + (y - y0) * (y1 - y0)) / max((x1 - x0) ** 2 + (y1 - y0) ** 2, 1e-9), 0, 1)
        d = np.minimum(d, np.hypot(x - x0 - t * (x1 - x0), y - y0 - t * (y1 - y0)))
    return d


def muscles(p, facing, trunk, b):
    """Grooves between the muscles, 0..1, the same for everybody; how deep they are is said by a person's "lean"."""
    x, y, z = p.T
    ax, out = np.abs(x), np.zeros(len(p), np.float32)
    for side, line, wide, deep in MUSCLES:
        out = np.maximum(out, deep * np.exp(-(way_to(ax, y, line) / wide) ** 2) * step(-0.15, 0.35, facing[:, 2] * side))
    a, e = (b.points[b.joints[n][0]].mean(0) * [1, 1, 1] for n in ("upperarm01.L", "lowerarm01.L"))
    d = (e - a) / np.linalg.norm(e - a)
    q = np.stack([ax, y, z], -1) - a
    t, up = q @ d / np.linalg.norm(e - a), np.array([-d[1], d[0], 0])
    turn = np.abs(np.arctan2(q[:, 2], q @ up))           # 0 on the outside of the arm, front and back alike
    arm = step(1.75, 1.95, ax)
    shoulder = np.exp(-((turn - 2.7 * (0.52 - t)) / 0.22) ** 2) * step(0.12, 0.25, t) * step(0.56, 0.50, t)
    side = np.exp(-(turn / 0.24) ** 2) * step(0.50, 0.58, t) * step(0.98, 0.85, t) + np.exp(-((np.pi - turn) / 0.28) ** 2) * step(0.25, 0.4, t) * step(0.95, 0.8, t)
    fore = np.exp(-((turn - 0.9 - 0.7 * (t - 1.1)) / 0.20) ** 2) * step(1.05, 1.2, t) * step(1.75, 1.45, t) * (z > e[2])
    return np.maximum(out * (1 - arm), arm * np.clip(0.8 * shoulder + 0.7 * side + 0.6 * fore, 0, 1)) * trunk
