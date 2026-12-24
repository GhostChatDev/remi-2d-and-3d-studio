"""Things for people who duel: a boat pole with a hook, a walking stick, a hat like the roof of a small house with two lamps on it, a mask with a slot for a coin.

    weapon: pole, #a8804c, metal #8f9aa0, wrap #5a3426, tie #b5482f, long 0.92          behind the hand it is half as long
    weapon: stick, #9a6a3c, metal #c8a040, long 0.52                                    held at its bent end, the other one strikes
    hat: roof, #9c5238, second #5f3428, band #c79a4a        mask: slot, #d8c8a0       belt: coins, #5a3a28, buckle #d8a840       plates: boards, #7f6a4c
In kit paint both are held like the spear; the poses of the figure stand in its own poses.txt.
"""
import numpy as np

import pnt_hang
import pnt_hold as H
import pnt_mesh as M
from pnt_mesh import Piece

WEAPONS = ("pole", "stick")
LAMPS = ("lamp_a", "lamp_b")           # before him and behind him: chains of kit paint, the game lights them


def weapon(f, kind, wood, metal, wrap, tie, long):
    (pole if kind == "pole" else stick)(f, wood, metal, wrap, tie, long)
    f.holds = "spear"


def pole(f, wood, metal, wrap, tie, reach):
    """A ferryman's pole: ash, worn dark where the hands go, an iron point, and a hook that looks back."""
    H.weapon(f, reach)
    behind = 0.5 * reach
    top = reach - 0.15
    y = np.linspace(-behind, top, 13)
    path = np.stack([0.0035 * np.sin(y * 9), y, 0.002 * np.cos(y * 7)], 1)
    H.turned(f, wood, "weapon", path, 0.0135 + 0.0014 * np.sin(y * 31), around=10, group="weapon")
    H.turned(f, metal, "weapon", [(0, -behind - 0.030, 0), (0, -behind - 0.022, 0), (0, -behind + 0.03, 0), (0, -behind + 0.034, 0)], [0.007, 0.017, 0.0175, 0.012], around=10, group="weapon")
    for a, b in ((-0.10, 0.10), (0.30, 0.44)):
        n = 9
        H.turned(f, wrap, "weapon", M.bend([(0, a, 0), (0, b, 0)], n), [0.0160 + 0.0012 * (i % 2) for i in range(n)], around=10, flow=(1, 0.4, 0), group="weapon")
    k = np.linspace(0, 1, 8)
    H.turned(f, metal, "weapon", [(0, top - 0.055, 0), (0, top - 0.05, 0), (0, top + 0.01, 0), (0, top + 0.016, 0)], [0.012, 0.020, 0.019, 0.011], around=10, group="weapon")
    H.turned(f, metal, "weapon", [(0, top + x * 0.15, 0) for x in k], np.interp(k, [0, 0.2, 0.55, 1], [0.014, 0.019, 0.015, 0.001]), np.interp(k, [0, 1], [0.012, 0.002]), 8, group="weapon", flow=(0, 1, 0))
    q = M.bend([(0.006, top - 0.01, 0), (0.044, top + 0.030, 0), (0.084, top + 0.012, 0), (0.088, top - 0.038, 0), (0.066, top - 0.064, 0)], 15)
    H.turned(f, metal, "weapon", q, np.interp(np.linspace(0, 1, 15), [0, 0.7, 1], [0.013, 0.011, 0.002]), 0.008, 8, group="weapon")
    pnt_hang.ribbon(f, "tie", tie, "weapon", (0, top - 0.055, 0.014), (0.2, -1, 0.1), 0.15, 0.015, 3)


def stick(f, wood, metal, wrap, tie, reach):
    """A walking stick: held where it is bent, a brass foot at the end that touches the ground."""
    H.weapon(f, reach)
    y = np.linspace(-0.02, reach - 0.03, 9)
    H.turned(f, wood, "weapon", np.stack([0.004 * np.sin(y * 13), y, 0 * y], 1), 0.0125 - 0.002 * np.linspace(0, 1, 9) + 0.0012 * np.sin(y * 40), around=10, group="weapon")
    H.turned(f, wood, "weapon", M.bend([(0, -0.015, 0), (0.004, -0.050, 0), (0.030, -0.074, 0), (0.060, -0.060, 0), (0.066, -0.030, 0)], 13), np.linspace(0.0125, 0.0115, 13), around=10, group="weapon")
    H.turned(f, metal, "weapon", [(0, reach - 0.045, 0), (0, reach - 0.04, 0), (0, reach - 0.004, 0), (0, reach, 0)], [0.011, 0.0145, 0.0135, 0.007], around=10, group="weapon")
    H.turned(f, wrap, "weapon", [(0, 0.045, 0), (0, 0.05, 0), (0, 0.07, 0), (0, 0.075, 0)], [0.012, 0.0148, 0.0148, 0.012], around=10, group="weapon", flow=(1, 0.2, 0))


def roof(f, w, stuff):
    """A hat like the roof of a small house: a sagging ridge from front to back, shingles, eaves over both ears, a lamp under each end of the ridge."""
    eye = f.body.mark["eye_l.mid"][1]
    base = eye + 0.052
    high, half, wide = w.get("high", 0.135), w.get("long", 0.40) / 2, w.get("wide", 0.150)
    tiles = stuff("hat", "reed", w.get("colour", "#9c5238"), second=w.get("second", "#5f3428"))
    beam = stuff("band", "wood", w.get("band", "#6a4a30"))
    rows, cols = 11, 9
    v, u = np.meshgrid(np.linspace(-1, 1, rows), np.linspace(-1, 1, cols), indexing="ij")
    long = half * (1 - 0.16 * np.abs(u))                       # the ridge is longer than the eaves
    sag = 0.020 * (1 - v ** 2) * (1 - np.abs(u))
    curl = 0.026 * np.abs(u) ** 3 * (0.4 + 0.6 * v ** 2)          # and the eaves turn up at their ends
    step = 0.0035 * ((np.abs(u) * 4) % 1.0)
    pos = np.stack([u * wide, base + high * (1 - np.abs(u) ** 0.92) - sag + curl + step, 0.012 + v * long], -1).reshape(-1, 3)
    tri = M.grid(rows, cols, False)
    n = M.normals(pos, tri)
    if n[:, 1].sum() < 0:
        tri, n = tri[:, ::-1], -n
    q, t, ww, _ = M.hem(pos, tri, f.one(len(pos), "head"), n, 0.012)
    f.add(Piece(tiles, q, t, ww, (0, -1, 0)), "hat")
    f.add(Piece("shade", pos - n * 0.012, tri[:, ::-1], f.one(len(pos), "head"), line=0), "hat")
    H.turned(f, beam, "head", M.bend([(0, base + high + 0.006, 0.012 - half - 0.022), (0, base + high - 0.014, 0.012), (0, base + high + 0.006, 0.012 + half + 0.022)], 11), 0.013, 0.010, 8, hint=(0, 1, 0), group="hat")
    for s in (-1, 1):                                            # a gable of boards, so that nobody looks into it
        g = [(-wide * 0.80, base + 0.012), (0, base + high - 0.022), (wide * 0.80, base + 0.012)]
        p = np.array([[x, y, 0.012 + s * half * 0.74 + z] for z in (0.0, s * 0.008) for x, y in g])
        tt = np.array([(3, 4, 5), (0, 2, 1), (0, 1, 4), (0, 4, 3), (1, 2, 5), (1, 5, 4), (2, 0, 3), (2, 3, 5)])
        if M.normals(p, tt)[4, 2] * s < 0:
            tt = tt[:, ::-1]
        f.add(Piece(beam, p, tt, f.one(6, "head"), (0, -1, 0)), "hat")
    H.turned(f, beam, "head", [(0, base - 0.02, 0.012), (0, base + 0.03, 0.012)], [0.086, 0.080], [0.095, 0.088], 18, group="hat", caps=False)
    glass, iron = stuff("lamp", "glow", w.get("lamp", "#e9a24a")), stuff("lamp_iron", "metal", "#4a4650")
    for name, s in zip(LAMPS, (1, -1)):
        top = np.array([0, base + high + 0.000, 0.012 + s * (half + 0.012)])
        low = top + np.array([0, -0.050, 0])
        ids = pnt_hang.chain(f, name, "sash", "head", [top, low, low + np.array([0, -0.085, 0])])
        f.wide()
        last = name + "_1"
        H.turned(f, iron, name + "_0", [top, low], 0.0035, around=6, group="lamp")
        H.turned(f, glass, last, [low + (0, -y, 0) for y in (0.014, 0.022, 0.044, 0.064, 0.070)], [0.016, 0.026, 0.031, 0.025, 0.015], around=12, group="lamp")
        H.turned(f, iron, last, [low + (0, -y, 0) for y in (-0.002, 0.004, 0.014, 0.020)], [0.004, 0.017, 0.029, 0.027], around=12, group="lamp")
        H.turned(f, iron, last, [low + (0, -y, 0) for y in (0.066, 0.072, 0.080, 0.086)], [0.024, 0.026, 0.014, 0.004], around=12, group="lamp")
        for a in np.arange(4) * np.pi / 2 + 0.4:
            d = np.array([np.sin(a) * 0.031, 0, np.cos(a) * 0.031])
            H.turned(f, iron, last, M.bend([low + (0, -0.016, 0) + d * 0.8, low + (0, -0.044, 0) + d * 1.05, low + (0, -0.070, 0) + d * 0.75], 7), 0.0030, around=5, group="lamp")
        assert len(ids) == 2


def slot(f, stuff):
    """In the mask, where a mouth would be, a slot for a coin with a rim of brass."""
    eye = f.body.mark["eye_l.mid"]
    y, z = eye[1] - 0.056, eye[2] + 0.034
    a = np.linspace(-1, 1, 9)
    line = np.stack([a * 0.024, np.full(9, y), z + 0.004 - 0.012 * a ** 2], 1)
    q, t, _ = M.tube(line, 0.0105 * np.sqrt(np.maximum(1 - 0.7 * a ** 2, 0.1)), 0.007, 8, (0, 0, 1), True)
    f.add(Piece(stuff("slot", "metal", "#c79a4a"), q, t, f.one(len(q), "head")), "mask")
    q, t, _ = M.tube(line + [0, 0, 0.0065], 0.0042, 0.0035, 6, (0, 0, 1), True)
    f.add(Piece("shade", q, t, f.one(len(q), "head"), line=0), "mask")


def coins(f, stuff, colour):
    """A string of coins across his breast, all he was ever paid."""
    brass = stuff("coins", "metal", colour)
    mid, a, r = f.girth(0.70, 40, 0.03, 0.016)
    for k in np.linspace(-1, 1, 9):
        x, y = 0.088 * k, 0.735 - 0.055 * k - 0.030 * (1 - k * k)
        m, ang, rr = f.girth(y, 40, 0.03, 0.022)
        th = np.arcsin(np.clip(x / max(rr[0], 0.02), -0.95, 0.95))
        far = np.interp(np.mod(th, 2 * np.pi), np.append(ang, 2 * np.pi), np.append(rr, rr[0]))
        at = np.array([np.sin(th) * far, y, m[2] + np.cos(th) * far])
        out = np.array([np.sin(th), 0.12, np.cos(th)])
        H.turned(f, brass, "chest", [at, at + out * 0.003, at + out * 0.007, at + out * 0.008], [0.012, 0.0175, 0.0175, 0.012], around=12, hint=(0, 1, 0), group="coins")


def boards(f, stuff, w):
    """A board with a rim on each shoulder: the price of the crossing stood on them. They fly off with the first lamp."""
    wood, rim = stuff("plates", "wood", w.get("colour", "#7f6a4c"), second=w.get("second", "#4f6a78")), stuff("rim", "metal", w.get("rim", "#8f9aa0"))
    for s, k in (("l", 1), ("r", -1)):
        up = f.at("upper_" + s)
        d = f.tip("upper_" + s) - up
        d /= np.linalg.norm(d)
        H.plate(f, "plate_shoulder_" + s, wood, "upper_" + s, up + d * 0.045 + np.array([k * 0.046, 0.036, 0]), (k, 0.80, 0.05), (-k * 0.4, 0.4, 0.0), (0.088, 0.082), 0.40, 6, 8, rim=rim, thick=0.012)
