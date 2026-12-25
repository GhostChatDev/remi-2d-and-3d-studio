"""Things for whoever takes light away: a hood of sailcloth, a face like the shutter of a lamp, a lantern on a hook, and lamps that were taken, on his belt.

    hat: sail, #6d7480, second #4c5260, band #a89468        mask: shutter, #4a4650, light #ffb354
    weapon: pole, ..., lantern #7fc4ff                        a cage that hangs from the hook: chain lamp_a
    hat: boat, #2c2b38, band #4d4a5e       mask: dark, #15141d, light #a8f0ff       weapon: pole, ..., baits #a8f0ff      the Light Fisher: three cold lights on his rod
    belt: ..., lamps #ffb354                                  two small ones: chains lamp_b and lamp_c
The game lights them and puts them out (duel_lamps.gd).
"""
import numpy as np

import pnt_hang
import pnt_hold as H
import pnt_mesh as M
from pnt_mesh import Piece


HATS = ("sail", "boat")
MASKS = ("shutter", "dark")


def hat(f, w, stuff):
    (sail if "sail" in w["words"] else boat)(f, w, stuff)


def mask(f, w, stuff):
    (shutter if "shutter" in w["words"] else eyes_in_the_dark)(f, w, stuff)


def sail(f, w, stuff):
    """Tall, folded, its tip hangs over behind; a rope holds it at the neck."""
    eye = f.body.mark["eye_l.mid"][1]
    cloth = stuff("hat", "cloth", w.get("colour", "#6d7480"), second=w.get("second", "#4c5260"))
    rope = stuff("band", "reed", w.get("band", "#a89468"))
    path = M.bend([(0, eye - 0.115, 0.006), (0, eye - 0.060, 0.008), (0, eye + 0.020, 0.010), (0, eye + 0.085, 0.002), (0, eye + 0.150, -0.030), (0, eye + 0.205, -0.085), (0, eye + 0.190, -0.150), (0, eye + 0.140, -0.180)], 17)
    k = np.linspace(0, 1, 17)
    wide = np.interp(k, [0, 0.12, 0.34, 0.50, 0.68, 0.86, 1], [0.128, 0.118, 0.108, 0.092, 0.058, 0.030, 0.006]) * (1 + 0.035 * np.sin(k * 40))
    H.turned(f, cloth, "head", path, wide, wide * 1.06, 18, group="hat")
    for y, r in ((eye - 0.098, 0.131), (eye - 0.086, 0.129)):
        a = np.linspace(0, 2 * np.pi, 21)
        q, t, _ = M.tube(np.stack([np.sin(a) * r, y + 0.004 * np.sin(a * 3), 0.006 + np.cos(a) * r * 1.05], 1), 0.0085, 0.0085, 6, (0, 1, 0), False)
        f.add(Piece(rope, q, t, f.one(len(q), "head")), "hat")


def shutter(f, w, stuff):
    """No face: an iron frame, slats across it, and behind them light that is not his."""
    e = f.body.mark["eye_l.mid"]
    y0, z0 = e[1] - 0.012, 0.138
    iron = stuff("shutter", "metal", w.get("colour", "#4a4650"))
    glow = stuff("shutter_light", "glow", w.get("light", "#ffb354"))
    high, wide = 0.088, 0.066
    back = np.array([[x * wide, y0 + y * high, z0 - 0.016 * x * x] for y in (-1, 0, 1) for x in (-1, -0.5, 0, 0.5, 1)])
    tri = M.grid(3, 5, False)
    if M.normals(back, tri)[:, 2].sum() < 0:
        tri = tri[:, ::-1]
    f.add(Piece(glow, back, tri, f.one(len(back), "head"), line=0.0), "mask")
    for i, y in enumerate(np.linspace(-0.80, 0.80, 6)):
        tilt = 0.006 * np.sin(i * 2.1)
        q = [(x * wide * 1.02, y0 + y * high + tilt * x, z0 + 0.010 - 0.016 * x * x) for x in np.linspace(-1, 1, 7)]
        H.turned(f, iron, "head", q, 0.0105, 0.0045, 6, hint=(0, 1, 0.55), group="mask")
    edge = [(-1, -1), (-1.04, 0), (-0.86, 1.02), (0, 1.16), (0.86, 1.02), (1.04, 0), (1, -1), (0, -1.10), (-1, -1)]
    H.turned(f, iron, "head", M.bend([(x * wide * 1.06, y0 + y * high * 1.04, z0 + 0.006 - 0.016 * x * x) for x, y in edge], 33), 0.0095, 0.0110, 7, group="mask", caps=False)
    for s in (-1, 1):
        H.turned(f, iron, "head", [(s * wide * 1.06, y0 + 0.02, z0 - 0.012), (s * wide * 1.7, y0 + 0.02, z0 - 0.070)], 0.0100, 0.0050, 7, group="mask")


def _lamp(f, name, parent, top, drop, size, iron, glass):
    """A cage with a flame: the bone <name>_1 carries it."""
    top = np.asarray(top, float)
    low = top + [0, -drop, 0]
    ids = pnt_hang.chain(f, name, "sash", parent, [top, low, low + np.array([0, -0.085 * size, 0])])
    f.wide()
    last = name + "_1"
    H.turned(f, iron, name + "_0", [top, low], 0.0035, around=6, group="lamp")
    H.turned(f, glass, last, [low + (0, -y * size, 0) for y in (0.014, 0.022, 0.044, 0.064, 0.070)], [r * size for r in (0.016, 0.026, 0.031, 0.025, 0.015)], around=12, group="lamp")
    H.turned(f, iron, last, [low + (0, -y * size, 0) for y in (-0.004, 0.004, 0.014, 0.020)], [r * size for r in (0.004, 0.019, 0.034, 0.030)], around=12, group="lamp")
    H.turned(f, iron, last, [low + (0, -y * size, 0) for y in (0.066, 0.072, 0.080, 0.090)], [r * size for r in (0.026, 0.029, 0.015, 0.003)], around=12, group="lamp")
    for a in np.arange(5) * 2 * np.pi / 5 + 0.4:
        d = np.array([np.sin(a), 0, np.cos(a)]) * 0.033 * size
        H.turned(f, iron, last, M.bend([low + (0, -0.016 * size, 0) + d * 0.85, low + (0, -0.044 * size, 0) + d * 1.08, low + (0, -0.070 * size, 0) + d * 0.80], 7), 0.0034 * size, around=5, group="lamp")
    return ids


def lamps(f, d, stuff):
    if "lantern" in d.get("weapon", {}):
        lantern(f, d["weapon"], stuff, d["weapon"].get("long", 0.90))
    if "baits" in d.get("weapon", {}):
        baits(f, d["weapon"], stuff, d["weapon"].get("long", 0.90))
    if "lamps" in d.get("belt", {}):
        taken(f, d["belt"], stuff)


def lantern(f, w, stuff, reach):
    top = reach - 0.15
    _lamp(f, "lamp_a", "weapon", (0.086, top - 0.030, 0), 0.030, 1.55, stuff("lamp_iron", "metal", "#3a3844"), stuff("lantern", "glow", w["lantern"]))


def taken(f, w, stuff):
    mid, a, r = f.girth(0.60, 40, 0.03, 0.014)
    for name, j in (("lamp_b", 5), ("lamp_c", 35)):
        out = np.array([np.sin(a[j]), 0, np.cos(a[j])])
        _lamp(f, name, "hips", mid + out * (r[j] + 0.030), 0.055, 1.15, stuff("lamp_iron", "metal", "#3a3844"), stuff("lamp", "glow", w["lamps"]))


def boat(f, w, stuff):
    """A hat that was the front half of a boat: ribs, a broken edge behind, a torn pennant at its bow."""
    eye = f.body.mark["eye_l.mid"][1]
    hull = stuff("hat", "wood", w.get("colour", "#2c2b38"), second=w.get("second", "#191823"))
    rim = stuff("band", "wood", w.get("band", "#4d4a5e"))
    base = eye + 0.034
    rows, cols = 7, 15
    pos = []
    for i, v in enumerate(np.linspace(0, 1, rows)):                    # from the keel, which lies on top, down to the edge
        for u in np.linspace(-1, 1, cols):
            z = 0.030 + u * (0.150 + 0.115 * v)
            half = (0.150 * v ** 0.75) * np.sqrt(max(1 - abs(u) ** 2.4, 0)) if u > -0.92 else 0.128 * v ** 0.75
            pos.append((half, base + 0.125 * (1 - v ** 1.5) + 0.050 * max(u, 0) ** 2.2 - 0.012 * v + (0.020 * np.sin(u * 23 + i) if u < -0.85 else 0), z + (0.022 * np.sin(i * 2.7) if u < -0.92 else 0)))
    one = np.array(pos)
    for s in (1, -1):
        q = one * [s, 1, 1]
        t = M.grid(rows, cols, False)
        if (M.normals(q, t) * (q - [0, base - 0.05, 0.03])).sum() < 0:
            t = t[:, ::-1]
        n = M.normals(q, t)
        a, b, ww, _ = M.hem(q, t, f.one(len(q), "head"), n, 0.010)
        f.add(Piece(hull, a, b, ww, (0, 0, 1)), "hat")
        f.add(Piece("shade", q - n * 0.010, t[:, ::-1], f.one(len(q), "head"), line=0), "hat")
        H.turned(f, rim, "head", q[-cols:] + [0, -0.002, 0], 0.010, 0.008, 7, hint=(0, 1, 0), group="hat")
        for c in (3, 7, 11):
            H.turned(f, rim, "head", q[c::cols] + n[c::cols] * 0.004, 0.0055, 0.0045, 6, hint=(0, 1, 0), group="hat")
    H.turned(f, stuff("hat_under", "cloth", "#15141d"), "head", [(0, base - 0.110, 0.004), (0, base - 0.04, 0.006), (0, base + 0.03, 0.006)], [0.112, 0.104, 0.086], [0.120, 0.112, 0.092], 18, group="hat", caps=False)


def eyes_in_the_dark(f, w, stuff):
    """No face either: cloth, and two cold lights that look out of it."""
    e = f.body.mark["eye_l.mid"]
    dark = stuff("dark", "cloth", w.get("colour", "#15141d"))
    q, t = M.ball((0, e[1] - 0.022, 0.050), (0.080, 0.104, 0.070), 11, 15)
    f.add(Piece(dark, q, t, f.one(len(q), "head")), "mask")
    cold = stuff("cold", "glow", w.get("light", "#a8f0ff"))
    for s in (-1, 1):
        q, t = M.ball((s * 0.030, e[1] - 0.004, 0.1120), (0.0150, 0.0085, 0.010), 7, 11)
        f.add(Piece(cold, q, t, f.one(len(q), "head"), line=0.4), "mask")


def baits(f, w, stuff, reach):
    """Three cold lights on lines at the end of his rod."""
    top = reach - 0.15
    iron, cold = stuff("lamp_iron", "metal", "#23222e"), stuff("bait", "glow", w["baits"])
    for name, x, y, drop, size in (("lamp_a", 0.086, top - 0.026, 0.075, 1.15), ("lamp_b", 0.004, top - 0.075, 0.045, 0.95), ("lamp_c", 0.004, top - 0.200, 0.060, 0.95)):
        _lamp(f, name, "weapon", (x, y, 0), drop, size, iron, cold)
