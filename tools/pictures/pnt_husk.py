"""The husk that flies: a dry lantern fruit with a light in it, on the winged seeds of a maple. Its ribs are what the winter has left, the light shines through between them. Five dry
leaves close to a point before it: that is its sting, and when it opens them the bare light is seen.

    body: husk, ribs 1, wings 1, long 0
    shell: #9a4238, second #4a2036 (its skin, its ribs)     wings: #d9b984, second #a0583a     glow: #ffc860     hair: #5a3a34 (stalk and threads)

Bones: body, petal_0 to petal_4, wing_l, wing_r with their tips, low_l, low_r, stalk; threads swing by themselves. It looks along z, its point is its nose.
"""
import numpy as np

import pnt_mesh as M
from pnt_beast import _ball, _cord, _cutpos, _stuff, _tube, _wing
from pnt_brush import bright, mix, noise, rgb, shadow, soft
from pnt_mesh import Piece

MID = np.array([0, 0.56, 0.0])
RIBS = 5


def _around(z):
    """How wide the fruit is, from its stalk (z -0.33) to where the leaves begin (z 0.20)."""
    return np.interp(z, [-0.33, -0.30, -0.22, -0.10, 0.02, 0.12, 0.20], [0.05, 0.115, 0.190, 0.222, 0.208, 0.170, 0.128])


def make(f, d):
    c = lambda w, n=None, u=None: (d.get(w, {}).get(n) if n else d.get(w, {}).get("colour")) or u
    k = lambda n, u: float(d.get("body", {}).get(n, u))
    slim = 1.0 - 0.14 * k("long", 0)
    pod = _stuff(f, "pod", "shell", c("shell", u="#9a4238"), second=c("shell", "second", "#4a2036"), stroke=1.4)
    rib = _stuff(f, "rib", "shell", c("shell", "second", "#4a2036"), stroke=1.0)
    glow = _stuff(f, "glow", "glow", c("glow", u="#ffc860"), stroke=2.0)
    leaf = _stuff(f, "leaf", "wing", c("wings", u="#d9b984"), stroke=1.6)
    wood = _stuff(f, "wood", "wood", c("hair", u="#5a3a34"), stroke=1.2)
    f.bone("body", "", MID, MID + [0, 0, 0.3])
    f.wide()
    _skin(f, pod, slim)
    _ball(f, glow, "body", MID + [0, 0, -0.03], (0.172 * slim, 0.172 * slim, 0.235), 14, 20, line=0.0)
    _ribs(f, rib, slim, k("ribs", 1))
    _petals(f, pod, rib, slim)
    # the stalk it hung on, and a leaf that is left of it
    f.bone("stalk", "body", MID + [0, 0, -0.30], MID + [0, 0.10, -0.46])
    f.wide()
    _ball(f, wood, "body", MID + [0, 0, -0.315], (0.062, 0.062, 0.030), 7, 12)
    _tube(f, wood, "stalk", [MID + [0, 0, -0.30], MID + [0.01, 0.03, -0.41], MID + [0, 0.12, -0.48], MID + [0.02, 0.19, -0.43], MID + [0.02, 0.16, -0.38]], [0.026, 0.019, 0.016, 0.012, 0.004], n=14, around=7)
    for i, (x, y, l) in enumerate(((0.035, -0.02, 0.42), (-0.035, 0.0, 0.34), (0.0, -0.04, 0.52))):
        _cord(f, "thread%d" % i, "tail" if i == 2 else "ribbon", wood, "body", MID + [x, y, -0.30], (x * 3, -0.55, -0.8), l, 0.011, 4, 0.25)
    vein, dark = rgb(c("wings", "second", "#a0583a")), shadow(rgb(c("wings", "second", "#a0583a")), 0.9)

    def veins(Q, P, col):
        u, v = Q[:, 0], Q[:, 1]
        col = mix(col, vein, 0.85 * soft(0.16 - v, 0, 0.10))                                            # the thick edge that cuts the air
        fan = np.abs(np.sin((v * 7.5 + 2.2 * u * (1 - v)) * 2.1))
        col = mix(col, vein, 0.55 * soft(0.22 - fan, 0, 0.16) * soft(v, 0.10, 0.25))
        col = mix(col, dark, 0.65 * soft(u + 0.35 * v + 0.05 * np.sin(v * 25), 1.12, 1.34))              # burnt at the tip
        return bright(col, 0.25 * soft(np.sin(u * 9 + v * 4), 0.3, 1.0))
    w = k("wings", 1)
    for s, n in ((1, "l"), (-1, "r")):
        _wing(f, "wing_" + n, leaf, "body", MID + [s * 0.12, 0.13, -0.10], s, 0.80 * w, lambda u: (0.03 + 0.05 * np.sin(u * 2.9), 0.04 + 0.27 * np.sin(np.minimum(u * 1.06, 1) * 2.75) * (0.35 + 0.65 * u)), back=0.10, rise=0.10, ragged=0.022, rows=14, cols=8, paint=veins)
        _wing(f, "low_" + n, leaf, "body", MID + [s * 0.13, 0.04, -0.17], s, 0.46 * w, lambda u: (0.02 + 0.04 * np.sin(u * 2.9), 0.03 + 0.19 * np.sin(np.minimum(u * 1.06, 1) * 2.75) * (0.35 + 0.65 * u)), back=0.16, rise=-0.03, ragged=0.018, rows=11, cols=7, paint=veins)
    f.extra["paint"].append(_paint(c))
    f.marks = {"eye": [0, 0.62, 0.16], "mouth": [0, 0.56, 0.30], "crown": 0.80, "middle": 0.56}
    return f


def _skin(f, pod, slim):
    """The papery skin with holes between its ribs. The two upper ones before it are larger and slanted: they are its eyes."""
    rows, cols = 34, 70
    z = np.linspace(-0.33, 0.20, rows)
    a = np.arange(cols) / cols * 2 * np.pi
    zz, aa = np.meshgrid(z, a, indexing="ij")
    r = _around(zz) * (1 + 0.075 * np.cos(aa * RIBS)) * slim
    pos = np.stack([np.sin(aa) * r, np.cos(aa) * r, zz], -1).reshape(-1, 3) + MID
    tri = M.grid(rows, cols, True)
    n = M.normals(pos, tri)
    if ((pos - MID) * n * [1, 1, 0]).sum() < 0:
        tri, n = tri[:, ::-1], -n
    # 0 at the edge of a hole, below 0 inside it
    field = np.full(len(pos), 1.0)
    za, an = zz.reshape(-1), aa.reshape(-1)
    for i in range(RIBS):
        mid = (i + 0.5) * 2 * np.pi / RIBS
        off = (an - mid + np.pi) % (2 * np.pi) - np.pi
        if i in (0, RIBS - 1):                              # an eye: a slanted almond
            s = 1 if i == 0 else -1
            u, v = (za - 0.080) / 0.088, (off + s * 0.02 - s * 2.6 * (za - 0.080)) / 0.44
            field = np.minimum(field, np.hypot(u, v) - 1)
            u, v = (za + 0.14) / 0.060, off / 0.24
        else:
            u, v = (za + 0.03) / 0.150, off / 0.33
        field = np.minimum(field, np.abs(u) ** 1.5 + np.abs(v) ** 1.5 - 1)
    p, t = _cutpos(pos, M.clip(tri, field))
    nn = M.normals(p, t)
    w = f.one(len(p), "body")
    q, tt, w, _ = M.hem(p, t, w, nn, 0.016)
    f.add(Piece(pod, q, tt, w, (0, 0, 1)), "pod")
    f.add(Piece(pod, p - nn * 0.012, t[:, ::-1], f.one(len(p), "body"), (0, 0, 1), line=0.0), "inside")


def _ribs(f, rib, slim, much):
    for i in range(RIBS):
        a = i * 2 * np.pi / RIBS
        z = np.linspace(-0.32, 0.19, 9)
        r = _around(z) * 1.078 * slim
        path = np.stack([np.sin(a) * r, np.cos(a) * r, z], 1) + MID
        _tube(f, rib, "body", path, [0.013 * much, 0.017 * much, 0.015 * much, 0.012 * much], n=16, around=6, group="rib", line=0.8)
    for z, w in ((-0.17, 0.0075), (-0.02, 0.0075)):               # thin ones across
        a = np.linspace(0, 2 * np.pi, 41)
        r = _around(np.full(41, z)) * (1 + 0.075 * np.cos(a * RIBS)) * 1.01 * slim
        _tube(f, rib, "body", np.stack([np.sin(a) * r, np.cos(a) * r, np.full(41, z)], 1) + MID, [w, w], n=48, around=5, group="rib", line=0.5)


def _petals(f, pod, rib, slim):
    for i in range(RIBS):
        a = i * 2 * np.pi / RIBS + np.pi / RIBS * 0.0
        o = np.array([np.sin(a), np.cos(a), 0])
        root = MID + o * 0.128 * slim + [0, 0, 0.185]
        end = MID + o * 0.004 + [0, 0, 0.545]
        f.bone("petal_%d" % i, "body", root, end)
        f.wide()
        path = [root - [0, 0, 0.03], MID + o * 0.115 * slim + [0, 0, 0.27], MID + o * 0.052 * slim + [0, 0, 0.39], end]
        _tube(f, pod, "petal_%d" % i, path, [0.080 * slim, 0.076 * slim, 0.036 * slim, 0.002], [0.012, 0.012, 0.010, 0.002], n=12, around=10, hint=o, group="petal")
        _tube(f, rib, "petal_%d" % i, [np.asarray(p) + o * 0.012 for p in path], [0.012, 0.012, 0.009, 0.002], n=10, around=6, group="rib", line=0.6)


def _paint(c):
    warm, dark = rgb(c("glow", u="#ffc860")), rgb(c("shell", "second", "#4a2036"))
    pale = bright(rgb(c("shell", u="#9a4238")), 0.8)

    def paint(piece, P, N, Q, col):
        if piece.group == "inside":
            return mix(shadow(col, 0.3), warm, 0.55)                 # the light falls on it from inside
        if piece.stuff == "pod":
            q = P - MID
            a = np.arctan2(q[:, 0], q[:, 1])
            fine = np.abs(np.sin(a * 11 + 3 * np.sin(q[:, 2] * 30)))
            col = mix(col, dark, 0.55 * soft(0.20 - fine, 0, 0.15))
            col = mix(col, pale, 0.45 * soft(noise(P, 0.08, 7), 0.2, 0.8))
            if piece.group == "petal":
                col = mix(col, dark, 0.8 * soft(q[:, 2], 0.36, 0.50))      # the point is burnt hard
        elif piece.stuff == "glow":
            col = mix(col, np.ones(3), 0.5 * soft(0.09 - np.hypot(P[:, 0], P[:, 1] - MID[1]), 0, 0.07))
        return col
    return paint
