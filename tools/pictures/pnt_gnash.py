"""The gnasher: a ball that is nearly all teeth, on two thin legs of a bird, with a mane of rusty quills. No frog: its eyes sit deep under a brow, its legs bend backwards, it has ears.

    body: gnasher, jaw 1, teeth 1, quills 1, ears 1, legs 1, long 0, old 0       what makes one differ from the next; old: broken quills, tusks, a torn ear, a ferry lamp on a chain
    skin: #6b3558, second #43203c     hair: #a94a2a, second #e0a868 (quills and their tips)     belly: #7c2434, second #a8707a (its mouth, its chin)     eyes: #ffb640
    shell: #7d4128, second #3c2230 (plates over the eyes, legs)     glow: #8a5a34 (the brass of the lamp)

Bones have the names of the nibbler of kit paint, so whatever moves that one moves this one too; mane_0 to mane_2, ear_l, ear_r, lid_l, lid_r and lamp_* are its own.
"""
import numpy as np

import pnt_hang
import pnt_mesh as M
from pnt_beast import _ball, _cutpos, _stuff, _tube
from pnt_brush import bright, mix, noise, rgb, shadow, soft
from pnt_mesh import Piece

MID, SIZE = np.array([0, 0.53, -0.02]), np.array([0.275, 0.285, 0.335])
ROWS = (("mane_0", 0.62, 0.45, 3, 0.20), ("mane_1", 0.95, 0.05, 5, 0.27), ("mane_1", 0.98, -0.28, 4, 0.31), ("mane_2", 0.80, -0.62, 5, 0.30), ("mane_2", 0.42, -0.90, 4, 0.25), ("mane_2", 0.02, -1.0, 3, 0.18))


def grin(z):
    """Where the mouth is, in its own round: low before it, up to the corners, then down behind the jaw."""
    return -0.10 + 0.26 * soft(0.95 - z, 0, 0.75) - 1.6 * soft(0.02 - z, 0, 0.42)


def make(f, d):
    c = lambda w, n=None, u=None: (d.get(w, {}).get(n) if n else d.get(w, {}).get("colour")) or u
    k = lambda n, u: float(d.get("body", {}).get(n, u))
    old, long_ = k("old", 0), k("long", 0)
    look = np.array([1 - 0.16 * long_, 1 + 0.16 * long_, 1 - 0.10 * long_])
    rng = np.random.default_rng(int(d.get("seed", {}).get("number", 1)) + 40)
    hide = _stuff(f, "hide", "shell", c("skin", u="#6b3558"), second=c("skin", "second", "#43203c"), stroke=1.7)
    quill = _stuff(f, "quill", "shell", c("hair", u="#a94a2a"), second=c("hair", "second", "#e0a868"), stroke=1.0)
    plate = _stuff(f, "plate", "shell", c("shell", u="#7d4128"), second=c("shell", "second", "#3c2230"), stroke=1.4)
    leg = _stuff(f, "leg", "shell", c("shell", "second", "#3c2230"), second=c("shell", u="#7d4128"), stroke=1.0)
    maw = _stuff(f, "maw", "flat", c("belly", u="#7c2434"))
    tooth = _stuff(f, "tooth", "flat", "#f0e2ba")
    nail = _stuff(f, "nail", "flat", "#d8bf92")
    f.bone("body", "", MID, MID + [0, 0.35, 0])
    f.bone("jaw", "body", (0, 0.44, -0.10), (0, 0.36, 0.38))
    f.wide()
    ring = _head(f, hide, maw, look, k("jaw", 1))
    _teeth(f, tooth, ring, rng, k("teeth", 1), old)
    _eyes(f, d, plate, hide, look, old)
    _mane(f, quill, look, rng, k("quills", 1), old)
    _ears(f, hide, maw, look, k("ears", 1), old)
    _legs(f, leg, nail, k("legs", 1), old)
    _tail(f, hide, quill, k("quills", 1))
    if old:
        _lamp(f, c("glow", u="#8a5a34"))
    f.extra["paint"].append(_skin(c))
    f.marks = {"eye": [0, 0.66, 0.26], "mouth": [0, 0.47, 0.33], "crown": 0.92, "middle": 0.50}
    return f


def _head(f, hide, maw, look, jaw):
    """Two halves of one ball, cut along the grin, each hollow inside. The lower one juts out. -> its two rims"""
    q, t = M.ball((0, 0, 0), (1, 1, 1), 26, 34)
    q = np.asarray(q, float)
    fld = q[:, 1] - grin(q[:, 2])
    p0 = q.copy()
    p0[:, 1] += 0.08 * soft(q[:, 2], 0.1, 0.9) * (q[:, 1] > 0)                         # a forehead
    p0[:, 1] += 0.10 * np.exp(-((q[:, 2] + 0.35) / 0.35) ** 2) * (q[:, 1] > 0) * q[:, 1]                      # a hunch
    p0[:, 0] *= 1 - 0.13 * soft(q[:, 1], 0.0, 0.9)
    low = soft(-(q[:, 1] - grin(q[:, 2])), -0.05, 0.25) * soft(q[:, 2], -0.1, 0.6)
    p0[:, 2] += 0.17 * low * jaw                                                            # an underbite
    p0[:, 0] *= 1 + 0.10 * low * jaw
    p0[:, 1] -= 0.10 * low * jaw
    p0 = p0 * SIZE * look + MID
    ring = {}
    for bone, sign in (("body", 1.0), ("jaw", -1.0)):
        pos, tri = _cutpos(p0, M.clip(t, fld * sign))
        ids = np.unique(tri)
        new = np.full(len(pos), -1)
        new[ids] = np.arange(len(ids))
        p = f.add(Piece(hide, pos[ids], new[tri], f.one(len(ids), bone), (0, -0.4, -1)), bone)
        rim = np.unique(M.rim_of(p.tri))
        r = p.pos[rim]
        r = r[np.argsort(np.arctan2(r[:, 0], r[:, 2] - r[:, 2].mean()))]
        cen, n = r.mean(0), len(r)
        rows = [r, cen + (r - cen) * 0.90 + [0, 0.010 * sign, 0], cen + (r - cen) * 0.62 + [0, 0.09 * sign, 0], cen + (r - cen) * 0.12 + [0, 0.13 * sign, -0.02]]
        gp, gt = np.vstack(rows), M.grid(4, n, True)
        if (M.normals(gp, gt)[:n * 2, 1] * sign).sum() > 0:
            gt = gt[:, ::-1]
        f.add(Piece(maw, gp, gt, f.one(len(gp), bone), line=0.0), "maw")
        ring[bone] = r
    return ring


def _teeth(f, tooth, ring, rng, big, old):
    """A zip of crooked teeth, those of the lower row outside; a second row of small ones behind."""
    for bone, sign, many, out in (("body", 1.0, 13, 0.985), ("jaw", -1.0, 12, 1.03)):
        r = ring[bone]
        mid = np.array([0, r[:, 1].mean(), 0.06])
        a_of = np.arctan2(r[:, 0], r[:, 2] - mid[2])
        for i, a in enumerate(np.linspace(-1.72, 1.72, many)):
            if old and (i + (sign > 0)) % 5 == 3:
                continue                                             # time has taken some
            j = np.abs(a_of - a).argmin()
            at = mid + (r[j] - mid) * [out, 1, out]
            h = (0.115 if i % 2 == 0 else 0.066) * rng.uniform(0.80, 1.22) * big * (1.0 - 0.25 * abs(a) / 1.72)
            wide = 0.0285 if i % 2 == 0 else 0.021
            if sign < 0 and abs(abs(a) - 0.62) < 0.18:                       # tusks
                h, wide = (0.165 + 0.10 * old) * big, 0.032 + 0.012 * old
            o = np.array([np.sin(a), 0, np.cos(a)])
            lean = rng.uniform(-0.018, 0.018) * np.array([np.cos(a), 0, -np.sin(a)])
            _tube(f, tooth, bone, [at * [0.97, 1, 0.97] + [0, 0.034 * sign, 0], at + [0, -h * 0.45 * sign, 0] + o * 0.016 + lean * 0.5, at + [0, -h * sign, 0] + o * (0.004 if sign > 0 else -0.004) + lean], [wide * 0.55, wide, wide * 0.72, 0.002], n=8, around=7, line=0.6)
        for i, a in enumerate(np.linspace(-1.2, 1.2, 7)):
            j = np.abs(a_of - a).argmin()
            at = mid + (r[j] - mid) * [0.74, 1, 0.74] + [0, 0.035 * sign, 0]
            _tube(f, tooth, bone, [at, at + [0, -0.075 * sign * big, 0]], [0.018, 0.002], n=3, around=5, line=0.4)


def _on(look, y, z, x=0.0):
    """A place on the ball (y, z of its own round, x: side) and the way out there."""
    n = np.array([x, y, z], float)
    n /= np.linalg.norm(n)
    out = n / (SIZE * look)
    return MID + n * SIZE * look, out / np.linalg.norm(out)


def _eyes(f, d, plate, hide, look, old):
    """Two small coals under heavy plates, one larger than the other. They shine a little by themselves, so a crowd is seen by its eyes at night."""
    glow = _stuff(f, "coal", "glow", d.get("eyes", {}).get("colour", "#ffb640"))
    blind = _stuff(f, "blind", "eye", "#c9c0b4")
    pit = _stuff(f, "pit", "flat", "#241020")
    for s, n, r in ((1, "l", 0.050), (-1, "r", 0.042)):
        at, out = _on(look, 0.60, 0.78, s * 0.42)
        at = at + [0, 0.02, 0]
        _ball(f, pit, "body", at - out * 0.012, (r * 1.45, r * 1.15, r * 0.9), 8, 12, line=0.0)
        dead = old and s < 0
        ball = _ball(f, blind if dead else glow, "body", at + out * 0.012, (r, r * 0.92, r * 0.9), 9, 14, line=0.7)
        see = np.array([s * 0.35, -0.10, 0.93])
        see /= np.linalg.norm(see)

        def paint(piece, P, N, Q, col, ball=ball, at=at + out * 0.012, r=r, see=see, dead=dead):
            if piece is not ball:
                return col
            v = (P - at) / r
            side = v @ np.cross(see, [0, 1, 0])
            slit = np.hypot(side / 0.34, v[:, 1] / 0.80)
            col = mix(col, rgb("#d8542a"), 0.8 * soft(np.hypot(side, v[:, 1]), 0.55, 0.95) * (0 if dead else 1))
            return col if dead else mix(col, rgb("#1c0a14"), soft(1.0 - slit, 0, 0.25) * (v @ see > 0))
        f.extra["paint"].append(paint)
        # the lid is a cap that lies over the eye and turns down: angry, hurt, dizzy, shut
        lid = f.bone("lid_" + n, "body", at + out * 0.012, at + out * 0.06)
        f.wide()
        _ball(f, hide, "lid_" + n, at + out * 0.010, (r * 1.24, r * 1.20, r * 1.16), 9, 14, lambda q: np.stack([q[:, 0], np.maximum(q[:, 1], 0.30 - 0.10 * s * q[:, 0]), q[:, 2]], 1), line=0.7)
        del lid
        # the plate of rust over it
        up, o2 = _on(look, 0.80, 0.62, s * 0.36)
        _tube(f, plate, "body", [up + [-s * 0.085, -0.045, 0.055], up + o2 * 0.030 + [0, 0.004, 0.030], up + [s * 0.100, 0.022, -0.055]], [0.030, 0.052, 0.012], [0.024, 0.030, 0.010], n=9, around=9, hint=o2)


def _mane(f, quill, look, rng, big, old):
    """Rows of quills from the brow to the tail; each row has a bone and stands up when it is angry."""
    base = {"mane_0": (0.90, 0.40), "mane_1": (1.0, -0.10), "mane_2": (0.55, -0.85)}
    for b, (y, z) in base.items():
        at, out = _on(look, y, z)
        f.bone(b, "body", at - out * 0.03, at + out * 0.2)
    f.wide()
    for b, y, z, many, long_ in ROWS:
        for i in range(many):
            x = 0.0 if many == 1 else (i / (many - 1) - 0.5) * 1.25 * (1.15 - abs(y) * 0.15)
            at, out = _on(look, y, z, x + rng.uniform(-0.05, 0.05))
            way = out * 0.62 + np.array([0, 0.20, -0.75]) + rng.normal(0, 0.09, 3)
            way /= np.linalg.norm(way)
            h = long_ * big * rng.uniform(0.78, 1.20) * (1.0 - 0.18 * abs(x)) * (1.0 + 0.30 * old)
            snapped = old and rng.random() < 0.30
            h *= 0.55 if snapped else 1.0
            end = at + way * h + np.array([0, 0.10, 0.0]) * h * (0 if snapped else 1)
            w = 0.027 + 0.008 * old
            _tube(f, quill, b, [at - out * 0.03, at + way * h * 0.5 - [0, 0.010, 0], end], [w * 0.9, w, w * (0.55 if snapped else 0.05)], n=7, around=6, group="quill", line=0.9).fine = 0.62


def _ears(f, hide, maw, look, big, old):
    """Long torn ears that say what it feels."""
    for s, n in ((1, "l"), (-1, "r")):
        at, out = _on(look, 0.72, 0.10, s * 0.62)
        h = 0.34 * big * (1.0 if s > 0 or not old else 0.55)
        way = np.array([s * 0.62, 0.74, -0.26])
        way /= np.linalg.norm(way)
        f.bone("ear_" + n, "body", at - out * 0.02, at + way * h)
        f.wide()
        pts = [at - out * 0.03, at + way * h * 0.35 + [s * 0.012, 0, 0], at + way * h * 0.72, at + way * h + [s * 0.035, -0.015, -0.03]]
        hint = np.array([0.25 * s, 0.05, 1.0])
        shell_ = _tube(f, hide, "ear_" + n, pts, [0.034, 0.064, 0.066, 0.047, 0.024, 0.002], [0.022, 0.016, 0.012, 0.010, 0.006, 0.002], n=14, around=10, hint=hint, group="ear")
        # a bite out of its outer edge
        far = shell_.param[:, 0]
        nick = np.exp(-((far - 0.55) / 0.06) ** 2) * (np.sin(shell_.param[:, 1] * 2 * np.pi) * s < -0.35)
        shell_.pos[:, 0] -= s * 0.040 * nick * big
        _tube(f, maw, "ear_" + n, [p + np.array([0, 0, 0.012]) for p in (pts[0] * 0.5 + pts[1] * 0.5, pts[1], pts[2] * 0.8 + pts[1] * 0.2, pts[2] * 0.65 + pts[3] * 0.35)], [0.012, 0.038, 0.030, 0.002], [0.010, 0.010, 0.008, 0.002], n=8, around=8, hint=hint, group="ear", line=0.0)


def _legs(f, leg, nail, long_, old):
    """Legs of a bird: the joint that is seen bends backwards, three claws before, one behind."""
    fat = 1.0 + 0.65 * old
    for s, n in ((1, "l"), (-1, "r")):
        hip, knee, ank = np.array([s * 0.13, 0.36, -0.05]), np.array([s * 0.165, 0.20, -0.17]), np.array([s * 0.175, 0.045, -0.03])
        f.bone("thigh_" + n, "body", hip, knee)
        f.bone("shin_" + n, "thigh_" + n, knee, ank)
        f.bone("foot_" + n, "shin_" + n, ank, ank + [0, -0.03, 0.14])
        f.wide()
        _tube(f, leg, "thigh_" + n, [hip + [0, 0.03, 0], (hip + knee) / 2 + [s * 0.012, 0.0, 0.012], knee], [0.062 * fat, 0.052 * fat, 0.030 * fat], n=8)
        _ball(f, leg, "shin_" + n, knee, (0.033 * fat, 0.033 * fat, 0.036 * fat), 7, 10)
        _tube(f, leg, "shin_" + n, [knee, (knee + ank) / 2, ank], [0.028 * fat, 0.021 * fat, 0.026 * fat], n=7)
        for a, far in ((-0.55, 0.135), (0.02, 0.165), (0.60, 0.135), (3.1, 0.085)):
            to = ank + np.array([np.sin(a) * far + s * 0.01, -0.032, np.cos(a) * far]) * [1, 1, long_]
            _tube(f, leg, "foot_" + n, [ank, (ank + to) / 2 + [0, 0.020, 0], to], [0.026 * fat, 0.020 * fat, 0.017 * fat], n=6, around=7)
            tip = to + np.array([np.sin(a), -0.10, np.cos(a)]) * 0.055
            _tube(f, nail, "foot_" + n, [to - [0, -0.004, 0], (to + tip) / 2 + [0, 0.008, 0], tip], [0.016 * fat, 0.012 * fat, 0.002], n=5, around=6, line=0.7)


def _tail(f, hide, quill, big):
    """A whip with a brush of quills at its end."""
    pts = [np.array(p) for p in ((0, 0.40, -0.31), (0.01, 0.37, -0.42), (0.0, 0.40, -0.52), (0.02, 0.47, -0.60))]
    ids = pnt_hang.chain(f, "tail", "tail", "body", pts)
    f.wide()
    _tube(f, hide, "body", pts, [0.048, 0.030, 0.020, 0.014], n=12, around=8, weight=lambda t: pnt_hang.hang_weight(f, ids, t, "body", 0.05), group="tail")
    for a in (-0.7, -0.2, 0.35, 0.9):
        end = pts[-1] + np.array([0.05 * np.sin(a * 3), np.cos(a) * 0.13, -np.sin(a) * 0.05 - 0.09]) * big
        _tube(f, quill, "tail_2", [pts[-1] - [0, 0.01, 0], (pts[-1] + end) / 2, end], [0.016, 0.018, 0.002], n=5, around=6, group="quill")


def _lamp(f, brass):
    """What is left of a ferry lamp hangs on a chain from one tusk: its glass is broken and it is dark."""
    metal = _stuff(f, "brass", "metal", brass, second="#5a3a34")
    glass = _stuff(f, "glass", "flat", "#8d8a86")
    top = np.array([0.215, 0.44, 0.22])
    pts = [top + [0, -0.055 * i, 0.004 * i] for i in range(3)]
    ids = pnt_hang.chain(f, "lamp", "ribbon", "jaw", pts)
    f.wide()
    for i in range(2):
        bone, a, b = "lamp_%d" % i, pts[i], pts[i + 1]
        _tube(f, metal, bone, [a, (a + b) / 2 + [0.012, 0, 0], b], [0.012, 0.014, 0.012], n=5, around=7)
    at = pts[2] + np.array([0, -0.085, 0])
    del ids
    _ball(f, metal, "lamp_1", at + [0, 0.075, 0], (0.056, 0.026, 0.056), 7, 12)
    _ball(f, metal, "lamp_1", at + [0, -0.070, 0], (0.052, 0.020, 0.052), 7, 12)
    for i in range(5):
        a = i / 5 * 2 * np.pi
        o = np.array([np.sin(a), 0, np.cos(a)]) * 0.050
        _tube(f, metal, "lamp_1", [at + o + [0, 0.072, 0], at + o * 1.12, at + o + [0, -0.070, 0]], [0.008, 0.008, 0.008], n=5, around=5, line=0.7)
        if i % 2 == 0:
            _tube(f, glass, "lamp_1", [at + o * 0.8 + [0, -0.060, 0], at + o * 0.85 + [0.008, 0.02 - 0.02 * i, 0]], [0.022, 0.002], [0.004, 0.002], n=4, around=6, line=0.5)


def _skin(c):
    two, chin, tip = rgb(c("skin", "second", "#43203c")), rgb(c("belly", "second", "#a8707a")), rgb(c("hair", "second", "#e0a868"))
    rust, root = rgb(c("hair", u="#a94a2a")), shadow(rgb(c("hair", u="#a94a2a")), 0.9)

    def paint(piece, P, N, Q, col):
        if piece.stuff == "hide" and piece.group in ("body", "jaw"):
            q = (P - MID) / SIZE
            up = q[:, 1] - grin(q[:, 2])
            col = mix(col, two, 0.75 * soft(noise(P, 0.15, 21) + 1.1 * q[:, 1] - 0.5 * q[:, 2], 0.25, 0.95))
            col = mix(col, chin, 0.72 * soft(-q[:, 1] + 0.18 * noise(P, 0.10, 4) - 0.10, 0.15, 0.75))
            col = mix(col, rust, 0.55 * soft(noise(P, 0.055, 9), 0.52, 0.70) * soft(q[:, 1], -0.1, 0.4))            # flecks of rust
            col = mix(col, shadow(two, 0.8), 0.75 * soft(0.11 - np.abs(up), 0, 0.06) * soft(q[:, 2], -0.25, 0.05))      # the lip
        elif piece.stuff == "quill":
            u = Q[:, 0]
            col = mix(root, col, soft(u, 0.05, 0.45))
            col = mix(col, tip, 0.85 * soft(u + 0.06 * noise(P, 0.03, 5), 0.66, 0.86))
            col = shadow(col, 0.55 * soft(0.05 - np.abs(u - 0.60), 0, 0.03))
        elif piece.stuff == "tooth":
            col = mix(rgb("#c39a6c"), bright(col, 0.25), soft(Q[:, 0], 0.12, 0.50))
        elif piece.stuff == "maw":
            col = shadow(col, 0.75 * soft(np.abs(P[:, 1] - 0.47), 0.03, 0.13))
        return col
    return paint
