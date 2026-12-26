"""Things for people who live by the water: hair in a high tail with coloured tips, soft fur, a coat with golden signs, a brooch of ice, a bottle with light in it.

    hair: tide, #c9dbe6, light #f4fbff, tips #2fb3bd, tie #e0a552, long 0.46, bow 1        swept up into a high tail that falls in waves; soft points over the forehead
    fur: #f6f1e4, second #cbd6d8, collar #c0a8ec, thick 1, gap 24                     collar, cuffs, tops of the boots, hem of the coat (gap: how far it is open)
    coat: ..., signs #f0c65a                                                         golden signs on coat, cape and sleeves, pale ones on trousers and boots
    charm: #bff1fb, metal #d9e2e6                                                    ice, at the collar and as a drop at the ear
    flask: #2f93a6, light #9ff0f2, cork #9a6a40                                      a bottle at the belt, on the side near us
"""
import numpy as np

import pnt_mesh as M
import pnt_wear as W
from pnt_brush import mix, rgb, soft
from pnt_hair import cap, line_of_hair, over
from pnt_hang import chain, hang_weight
from pnt_hold import turned
from pnt_mesh import Piece


def _split(f, stuffs, q, t, par, weight, flow, tip, line):
    """One lock in two paints: from `tip` on (0 root, 1 end) the second one."""
    far = par[t][:, :, 0].mean(1)
    for stuff, m in ((stuffs[0], far <= tip), (stuffs[1], far > tip)):
        if not m.any():
            continue
        ids, back = np.unique(t[m], return_inverse=True)
        p = Piece(stuff, q[ids], back.reshape(-1, 3), weight[ids], (0, -1, 0), line=line)
        p.flow, p.param = flow[ids], par[ids]
        if stuff == "hair" and len(f.pieces) % 3 == 0:
            p.stuff = "hair_deep"
        f.add(p, "hair")


def strand(f, stuffs, points, wide, flat=0.42, n=14, tip=2.0, hint=None, bones=None, root=0.7, end=0.04, line=0.75, around=6):
    """A lock as a brush would set it. bones: a chain it hangs on, else it is fast to the head."""
    path = M.bend(points, n)
    k = np.linspace(0, 1, n)
    w = wide * np.interp(k, [0, 0.12, 0.40, 0.75, 1], [root, 0.95, 1.0, 0.66, end])
    q, t, par = M.tube(path, w, w * flat, around, path[0] - f.scalp.mid if hint is None else hint, True, None)
    d = np.gradient(path, axis=0)
    flow = d[np.clip(np.round(par[:, 0] * (n - 1)).astype(int), 0, n - 1)]
    weight = f.one(len(q), "head") if bones is None else hang_weight(f, bones, np.clip((par[:, 0] - 0.30) / 0.70, 0, 1), "head", 0.10)
    _split(f, stuffs, q, t, par, weight, flow, tip, line)


def hair(f, scalp, length=0.46, seed=3, bow=0.0):
    s = f.scalp = scalp
    rng = np.random.default_rng(seed)
    h = s.high
    one, two = ("hair", "hair"), ("hair", "hair_tips")
    cap(f, s, "hair", 0.012)
    goal = (180, 58)                                               # there all of it is gathered, high at the back
    for side in (-1, 1):                                           # smooth and flat from the hairline up to the tail
        for i, (az, el) in enumerate(((10, 40), (26, 37), (42, 32), (57, 24), (71, 13), (86, 7), (103, -4), (122, -22), (142, -31), (162, -34))):
            q = [(side * az, el - 2, 0.006), (side * (az + (16 if i < 5 else 6)), el + (17 if i < 6 else 22), 0.017), (side * (128 + 3 * i), 40 + 2 * i, 0.018), (180, goal[1], 0.018)]
            strand(f, one, over(s, q, 0.01), h * rng.uniform(0.27, 0.33), 0.30, 16, root=0.55, end=0.4, line=0.55)
    # a soft fringe: pointed locks that fall from one parting down to the brows, each a little over the next
    part = 8
    for k, (az, el, w) in enumerate(((-47, -9, 0.36), (48, -8, 0.36), (-31, 5, 0.42), (35, 6, 0.40), (-15, 10, 0.34), (21, 11, 0.34), (3, 0, 0.40))):
        strand(f, one, over(s, [(part, 72 - k, 0.012), (part + (az - part) * 0.50, 44, 0.027), (part + (az - part) * 0.86, el + 17, 0.029), (az + (7 if az > part else -7), el, 0.014)], 0.01), h * w, 0.32, 16, end=0.01, line=0.6)
    for side in (-1, 1):                                           # over her cheek, before the ear: slim pointed locks, each a little longer than the one before it
        for az, end, w in ((78, -50, 0.17), (64, -38, 0.17), (52, -20, 0.15)):
            strand(f, one, over(s, [(side * (az - 26), 48, 0.020), (side * (az - 7), 22, 0.026), (side * az, -4, 0.024), (side * (az - 2), end * 0.62, 0.019), (side * (az - 9), end, 0.013)], 0.006), h * w, 0.36, 18, end=0.01, line=0.6)
        a = over(s, [(part, 60, 0.020), (part + side * 26, 47, 0.033), (side * 47, 18, 0.036), (side * 52, -12, 0.036)], 0.01)
        for n, (long, out, wide) in enumerate(((0.150, 0.006, 0.27), (0.108, 0.020, 0.19))):
            e = a[-1] + [side * out, 0, -0.010 * n]
            q = a[:-1] + [e, e + np.array([side * 0.004, -0.36 * long, 0.012]), e + np.array([side * -0.002, -0.70 * long, 0.026]), e + np.array([side * 0.012, -long, 0.030])]
            ids = chain(f, "lock%d_%s" % (n, "l" if side > 0 else "r"), "hair", "head", [q[2], q[3], q[5], q[6]], short=True)
            f.wide()
            strand(f, two, q, h * wide, 0.42, 20, 0.72, bones=ids, end=0.03, line=0.6)
    # the tail: up out of the bow, over, and down in waves that get broader and curl at their ends
    root = s.at(*goal, 0.016)
    L = length
    spine = [root, root + [0, 0.062, -0.030], root + [0, 0.078, -0.098], root + [0, 0.004, -0.165], root + [0, -0.34 * L, -0.180], root + [0, -0.66 * L, -0.130], root + [0, -0.92 * L, -0.165], root + [0, -1.06 * L, -0.235]]
    ids = chain(f, "braid", "mane", "head", [spine[0], spine[2], spine[3], spine[4], spine[5], spine[6], spine[7]])
    f.wide()
    grow = (0.35, 1.0, 1.6, 2.0, 2.2, 2.0, 1.9, 2.8)
    for i in range(10):
        a = i / 10 * 2 * np.pi + 0.3
        r = 0.0215 if i else 0.0
        off = np.array([np.cos(a) * r * 1.25, np.sin(a) * r * 0.30, np.sin(a) * r])
        cut, wave = rng.uniform(0.0, 0.16), rng.uniform(-0.012, 0.012)
        q = [p + off * g + np.array([wave * np.sin(k * 1.9), cut * L * max(k - 3, 0) / 4, wave * np.cos(k * 1.7) * (k > 2)]) for k, (p, g) in enumerate(zip(spine, grow))]
        strand(f, two, q, h * rng.uniform(0.34, 0.42), 0.60, 26, rng.uniform(0.54, 0.66), bones=ids, root=0.35, end=0.02, line=0.6, around=7)
    if bow:                                                        # two loops, two ends, a knot, at the foot of the tail
        k = s.at(180, 64, 0.030) + np.array([0, 0.010, 0.012])
        for side in (-1, 1):
            q, t = M.ball((0, 0, 0), (1, 1, 1), 9, 14)
            u = (q[:, 0] + 1) / 2                                  # a loop: narrow at the knot, broad outside
            flat = np.stack([(u * 0.078 - 0.004) * bow, (q[:, 1] * (0.008 + 0.030 * u ** 0.8) + 0.020 * u ** 1.5) * bow, q[:, 2] * 0.013 * (1 - 0.35 * np.abs(q[:, 1])) + 0.012 * u], 1)
            c = Piece("tie", k + flat * [side, 1, 1], t if side > 0 else t[:, ::-1], f.one(len(q), "head"), (1, 0.4, 0))
            c.param = np.stack([u, q[:, 1]], 1)
            f.add(c, "bow")
            q, t, par = M.tube(M.bend([k, k + [side * 0.030, -0.018, 0.010], k + [side * 0.058, -0.052, 0.006]], 8), np.linspace(0.007, 0.017, 8) * bow, 0.004, 8, (0, 0, 1), True)
            f.add(Piece("tie", q, t, f.one(len(q), "head"), (0, -1, 0)), "bow")
        q, t = M.ball(k + [0, 0.002, 0.008], (0.013, 0.016, 0.013), 7, 9)
        f.add(Piece("tie", q, t, f.one(len(q), "head")), "bow")


def _fluff(f, stuffs, ring, up, weight, size, rng, points=1.0):
    """Fur as one draws it: one soft roll all along, its surface in locks that lie over each other, and pointed tufts that break its outline."""
    ring = np.asarray(ring, float)
    gap = np.linalg.norm(np.diff(ring, axis=0), axis=1).mean()
    closed = np.linalg.norm(ring[0] - ring[-1]) < gap * 1.8
    path = np.vstack([ring, ring[:1]]) if closed else ring
    k = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    m = int(np.clip(k[-1] / (size * 0.66), 16, 64))
    at = np.linspace(0, k[-1], m + 1)
    line = np.stack([np.interp(at, k, path[:, c]) for c in range(3)], 1)
    if closed:
        line = line[:-1]
    n, around = len(line), 8
    mid = ring.mean(0)
    pos = []
    outs = []
    for a in range(n):
        ahead = line[(a + 1) % n] - line[a - 1] if closed else line[min(a + 1, n - 1)] - line[max(a - 1, 0)]
        ahead /= max(np.linalg.norm(ahead), 1e-9)
        out = np.cross(up, ahead)
        out = out if out @ (line[a] - mid) > 0 else -out
        out /= max(np.linalg.norm(out), 1e-9)
        over = np.cross(ahead, out)
        over = over if over @ up > 0 else -over
        outs.append((out, over))
        end = 1.0 if closed else min(1.0, 0.45 + 0.55 * min(a, n - 1 - a) / 2.5)
        for b in range(around):
            t = 2 * np.pi * b / around
            lock = ((a * 0.5 + b * 0.38) % 1.0) ** 1.6                                    # each lock swells and falls back under the next
            r = size * end * (0.86 + 0.26 * lock)
            pos.append(line[a] + (out * np.cos(t) + over * np.sin(t)) * r - over * size * 0.12 * lock)
    pos = np.array(pos)
    tri = []
    for a in range(n if closed else n - 1):
        for b in range(around):
            p, q = a * around + b, a * around + (b + 1) % around
            r, t = ((a + 1) % n) * around + b, ((a + 1) % n) * around + (b + 1) % around
            tri += [(p, q, r), (q, t, r)]
    if not closed:
        for a, turn in ((0, 1), (n - 1, -1)):
            for b in range(1, around - 1):
                v = (a * around, a * around + b, a * around + b + 1)
                tri.append(v[::turn])
    tri = np.array(tri)
    if (M.normals(pos, tri) * (pos - np.repeat(line, around, 0))).sum() < 0:
        tri = tri[:, ::-1]
    f.add(Piece(stuffs[0], pos, tri, weight(pos), -up, line=0.55, fine=0.55), "fur")
    q, t = [], []
    for a in range(n):
        out, over = outs[a]
        for c in range(int(round(2 * points))):                                            # tufts: slender, bent downwards, never two alike
            turn = [(-0.95, 0.35), (0.0, 0.95)][a % 2][c % 2] + rng.uniform(-0.25, 0.25)
            d = out * np.cos(turn) + over * np.sin(turn)
            side = np.cross(d, over if abs(d @ over) < 0.9 else out)
            side /= np.linalg.norm(side)
            foot = line[a] + d * size * 0.72
            long = size * rng.uniform(0.62, 1.02)
            tip = foot + d * long * 0.72 - over * long * 0.62 + side * rng.uniform(-0.4, 0.4) * long
            wide = size * 0.36
            v = len(q)
            q += [foot + side * wide, foot - side * wide, foot + np.cross(side, d) * wide * 0.8 + d * wide * 0.5, tip]
            own = np.array([(v, v + 1, v + 3), (v + 1, v + 2, v + 3), (v + 2, v, v + 3)])
            inner = np.mean(q[v:v + 4], 0)
            for one in own:                                                                # each side looks away from the middle of its tuft
                a_, b_, c_ = (q[x] for x in one)
                t.append(one if np.cross(b_ - a_, c_ - a_) @ ((a_ + b_ + c_) / 3 - inner) > 0 else one[::-1])
    q, t = np.array(q), np.array(t)
    f.add(Piece(stuffs[0], q, t, weight(q), -up, line=0.22, fine=0.35), "fur")


def fur(f, d):
    b = f.body
    rng = np.random.default_rng(5)
    w = d["fur"]
    thick, white, collar = w.get("thick", 1.0), ("fur", "fur_shade"), ("fur_collar", "fur_collar_shade")
    only = b.share("chest", "clav_l", "clav_r", "neck") > 0.5
    c = f.at("neck") * 0.55 + f.tip("neck") * 0.45
    for rx, rz, y, front, n, size in ((0.071, 0.062, -0.030, 0.050, 13, 0.027), (0.088, 0.076, -0.052, 0.056, 15, 0.027)):        # open before her throat
        a = np.radians(24) + np.arange(n) / (n - 1) * (2 * np.pi - np.radians(48))
        ring = np.stack([np.sin(a) * rx, c[1] + y - front * np.clip(np.cos(a), 0, 1) ** 1.4 + 0.008 * np.clip(-np.cos(a), 0, 1), c[2] + 0.004 + np.cos(a) * rz], 1)
        _fluff(f, collar, ring, np.array([0, 1.0, 0]), lambda q: M.near_weight(b, q, 5, only), size * thick, rng)
    for side in "lr":
        for bone, at, size, n in (("lower_" + side, 0.86, 0.0235, 8),) + ((("shin_" + side, 1.0 - d["boots"].get("high", 0.5) + 0.02, 0.0225, 9),) if "boots" in d else ()):
            ring, way = W.limb_ring(f, bone, at, n, 0.006, ("shirt", "coat", "boots", "trousers"))
            near = lambda q, bone=bone: M.near_weight(b, q, 4, b.share(bone) > 0.3)
            for off in (-0.45, 0.45):                               # two rows, one over the other
                _fluff(f, white, ring + way * size * thick * off, -way, near, size * thick * 0.86, rng)
    _hem(f, "coat", white, np.radians(w.get("gap", 24)), 40, 0.0245 * thick, rng)
    if "cape" in d:
        _hem(f, "cape", white, np.radians(36), 38, 0.0215 * thick, rng)


def _hem(f, stuff, fluff, gap, n, size, rng):
    """Along the lower edge of a cloth that hangs: the fur swings with what it is sewn to."""
    from scipy.spatial import cKDTree
    on = [p for p in f.pieces if p.stuff == stuff and p.loose.max() > 0]
    q, ww = np.vstack([p.pos for p in on]), np.vstack([p.weight for p in on])
    a = np.arctan2(q[:, 0], q[:, 2])
    ring = []
    for x in gap + np.arange(n) / (n - 1) * (2 * np.pi - 2 * gap):
        near = np.abs(np.angle(np.exp(1j * (a - x)))) < 0.16
        if near.any():
            low = near & (q[:, 1] < q[near, 1].min() + 0.012)
            ring.append(q[low].mean(0))
    tree = cKDTree(q)
    _fluff(f, fluff, np.array(ring), np.array([0, 1.0, 0]), lambda p: ww[tree.query(p)[1]], size, rng)


def _crystal(f, stuff, bone, mid, out, up, high, wide):
    """A cut stone of ice: six edges, longer below than above."""
    out, up = np.asarray(out, float) / np.linalg.norm(out), np.asarray(up, float)
    side = np.cross(up, out)
    ring = [mid + side * np.cos(x) * wide + up * np.sin(x) * wide * 0.9 for x in np.arange(6) / 6 * 2 * np.pi]
    q = np.array(ring + [mid + out * wide * 0.9, mid - out * wide * 0.4, mid + up * high * 0.75, mid - up * high])
    t = []
    for i in range(6):
        j = (i + 1) % 6
        t += [(i, j, 6), (j, i, 7)]
    for i, j, k in ((1, 2, 8), (0, 1, 8), (2, 3, 8), (3, 4, 9), (4, 5, 9), (5, 0, 9)):
        t.append((i, j, k))
        t.append((j, i, k))
    f.add(Piece(stuff, q, t, f.one(len(q), bone), up, line=0.8), "charm")


def charm(f):
    b = f.body
    mid, a, r = f.girth(0.735, 40, 0.02, 0.020)
    at = mid + np.array([0, 0, r[0]])
    turned(f, "charm_metal", "chest", [at + [0, 0, -0.004], at + [0, 0, 0.004], at + [0, 0, 0.006]], [0.027, 0.027, 0.020], around=8, hint=(0, 1, 0), group="charm")
    _crystal(f, "charm", "chest", at + [0, 0, 0.008], (0, 0.1, 1), (0, 1, 0), 0.034, 0.0180)
    hip, a, r = f.girth(0.60, 40, 0.03, 0.012)                     # and one that hangs from the belt
    out = np.array([np.sin(a[36]), 0, np.cos(a[36])])
    top = hip + out * (r[36] + 0.012)
    ids = chain(f, "drop", "sash", "hips", [top, top + [0, -0.045, 0], top + [0, -0.110, 0]])
    f.wide()
    turned(f, "charm_metal", ids[0] if isinstance(ids[0], str) else "drop_0", [top, top + [0, -0.050, 0]], 0.0032, around=5, group="charm")
    _crystal(f, "charm", "drop_1", top + [0, -0.074, 0], out, np.array([0, 1.0, 0]), 0.036, 0.0155)
    for side in (-1, 1):
        ear = f.scalp.at(side * 88, -20, 0.006)
        turned(f, "charm_metal", "head", [ear, ear + [side * 0.002, -0.018, 0]], 0.0022, around=5, group="charm")
        _crystal(f, "charm", "head", ear + np.array([side * 0.003, -0.034, 0]), (side, 0, 0.3), np.array([0, 1.0, 0]), 0.017, 0.0085)


def flask(f):
    """On the hip near us, hung from the belt by a cord: thick glass, a cork, and what is in it shines."""
    mid, a, r = f.girth(0.60, 40, 0.03, 0.010)
    j = 32                                                         # her right side, a little ahead
    out = np.array([np.sin(a[j]), 0, np.cos(a[j])])
    top = mid + out * (r[j] + 0.034) + [0, -0.012, 0]
    ids = chain(f, "flask", "sash", "hips", [top, top + [0, -0.05, 0], top + [0, -0.150, 0]])
    f.wide()
    last = "flask_1"
    turned(f, "flask_cork", last, [top + [0, -0.012, 0], top + [0, -0.036, 0]], [0.0140, 0.0150], around=9, group="flask")
    turned(f, "flask", last, [top + [0, -y, 0] for y in (0.030, 0.034, 0.050, 0.060, 0.080, 0.118, 0.140, 0.146)], [0.0170, 0.0190, 0.0175, 0.0290, 0.0415, 0.0430, 0.0350, 0.016], around=14, group="flask")
    turned(f, "flask_light", last, [top + [0, -y, 0] for y in (0.086, 0.090, 0.118, 0.139, 0.144)], [0.030, 0.0440, 0.0455, 0.0375, 0.020], around=14, group="flask")
    turned(f, "tie", last, [top + [0, -0.046, 0], top + [0, -0.053, 0]], [0.0215, 0.0215], around=10, group="flask")
    turned(f, "tie", "flask_0", [top + [0, 0.014, 0], top + [0, -0.030, 0]], 0.0050, around=5, group="flask")
    assert len(ids) == 2


def knot(x, y, r, line):
    """How far a place is inside the lines of a sign: a square on its point, a smaller one in it, and one on each side that crosses them."""
    lines = np.abs(np.abs(x) + np.abs(y) * 0.72 - r)
    lines = np.minimum(lines, np.abs(np.abs(x) + np.abs(y) * 0.72 - r * 0.45))
    lines = np.minimum(lines, np.abs(np.abs(np.abs(x) - r * 0.72) + np.abs(y + r * 0.5) * 0.8 - r * 0.52))
    return soft(line - lines, 0, line * 0.5)


def signs(f, d):
    """Golden signs and seams on coat and cape, pale ones on trousers and boots, a leather band with a buckle round one thigh, the crossed collar of the shirt."""
    b = f.body
    gold = rgb(d["coat"]["signs"])
    pale, white, brown = rgb("#7fc4e6"), rgb("#fff6d2"), rgb(d.get("belt", {}).get("colour", "#7a4a2a"))
    low = d["coat"].get("low", 0.27)
    cape_low = d.get("cape", {}).get("low", 0.4)

    def along(P, bone):
        i = f.bones.id(bone)
        a, e = f.bones.at[i], f.bones.tip[i]
        return ((P - a) @ (e - a)) / ((e - a) @ (e - a))

    def round_leg(P, s):
        i = f.bones.id("thigh_" + s)
        m = f.bones.at[i] + (f.bones.tip[i] - f.bones.at[i]) * np.clip(along(P, "thigh_" + s), 0, 1)[:, None]
        o = P - m
        return np.angle(np.exp(1j * (np.arctan2(o[:, 0], o[:, 2]) - (1 if s == "l" else -1) * 1.05))) * 0.055

    for p in f.pieces:                                             # fine lines need room in the picture
        p.fine *= {"coat": 1.45, "cape": 1.7, "boots": 1.3}.get(p.stuff, 1.0)
    mid, high = f.scalp.mid, f.scalp.high

    def crisp(piece, P, c):
        y = P[:, 1]
        a = np.arctan2(P[:, 0], P[:, 2])
        if piece.group == "hair" and piece.stuff in ("hair", "hair_deep"):       # a ring of light round the head, ragged at its lower edge, and one over the bend of the tail
            q = P - mid
            up = np.degrees(np.arctan2(q[:, 1], np.hypot(q[:, 0], q[:, 2])))
            rag = 4 * np.sin(np.arctan2(q[:, 0], q[:, 2]) * 23) + 3 * np.sin(np.arctan2(q[:, 0], q[:, 2]) * 41)
            ring = soft(up, 33 + rag, 36 + rag) * soft(52 - rag * 0.5 - up, 0, 3) * (np.linalg.norm(q, axis=1) < high * 1.75)
            return mix(c, np.ones(3), 0.80 * ring)
        if piece.stuff == "boots":                                 # wet rubber: a long clear light down the shin and one on the toes
            for s in "lr":
                i = f.bones.id("shin_" + s)
                mine = P[:, 0] * (1 if s == "l" else -1) > 0
                at = f.bones.at[i] + (f.bones.tip[i] - f.bones.at[i]) * 0.8
                w = np.arctan2(P[:, 0] - at[0], P[:, 2] - at[2])
                c = mix(c, rgb("#fffbe0"), 0.85 * mine * soft(0.13 - np.abs(w + 0.75), 0, 0.05) * soft(y, 0.075, 0.085) * soft(0.235 - y, 0, 0.01))
                toe = ((P[:, 0] - at[0] + 0.012) / 0.020) ** 2 + ((P[:, 2] - at[2] - 0.095) / 0.028) ** 2
                c = mix(c, rgb("#fffbe0"), 0.85 * mine * soft(1 - toe, 0, 0.25) * (y > 0.035) * (y < 0.10))
        if piece.stuff == "coat" and piece.loose.max() > 0:
            for at, r in ((0.98, 0.030), (-0.98, 0.030), (2.15, 0.030), (-2.15, 0.030), (3.05, 0.024), (-3.05, 0.024)):
                x = np.angle(np.exp(1j * (a - at))) * 0.17
                c = mix(c, gold, 0.95 * knot(x, y - low - 0.105, r, 0.0032))
            return mix(c, gold, 0.9 * soft(0.0026 - np.abs(y - low - 0.050), 0, 0.0014))
        if piece.stuff == "coat":
            for s in "lr":
                t = along(P, "lower_" + s)
                arm = P[:, 0] * (1 if s == "l" else -1) > 0.13
                c = mix(c, gold, 0.95 * arm * soft(0.013 - np.minimum(np.abs(t - 0.56), np.abs(t - 0.70)), 0, 0.006))
                zig = np.abs(t - 0.63 - 0.030 * (2 * np.abs((np.arctan2(P[:, 1], P[:, 2] * 3) * 2.0) % 1 - 0.5) - 0.5))
                c = mix(c, gold, 0.8 * arm * soft(0.010 - zig, 0, 0.005))
            return c
        if piece.stuff == "cape":
            for at, r in ((np.pi, 0.034), (1.25, 0.020), (-1.25, 0.020), (0.80, 0.015), (-0.80, 0.015)):
                x = np.angle(np.exp(1j * (a - at))) * 0.15
                c = mix(c, gold, 0.95 * knot(x, y - cape_low - 0.062, r, 0.0032))
            return mix(c, gold, 0.9 * soft(0.0024 - np.abs(y - cape_low - 0.026), 0, 0.0014))
        if piece.stuff == "trousers":
            for s in "lr":
                mine = P[:, 0] * (1 if s == "l" else -1) > 0
                t, x = along(P, "thigh_" + s), round_leg(P, s)
                c = mix(c, pale, 0.85 * mine * knot(x, (0.66 - t) * 0.23, 0.026, 0.0030))
                if s == "r":
                    band = mine * soft(0.045 - np.abs(t - 0.40), 0, 0.012)
                    c = mix(c, brown, band)
                    c = mix(c, brown * 0.5, mine * soft(0.008 - np.abs(np.abs(t - 0.40) - 0.045), 0, 0.006))
                    r = np.abs(x + 0.030) + np.abs(t - 0.40) * 0.23
                    c = mix(c, gold, mine * soft(0.017 - r, 0, 0.002) * soft(r, 0.006, 0.008))
            return c
        if piece.stuff == "boots":
            for s in "lr":
                mine = P[:, 0] * (1 if s == "l" else -1) > 0
                i = f.bones.id("shin_" + s)
                x = P[:, 0] - (f.bones.at[i] + (f.bones.tip[i] - f.bones.at[i]) * 0.6)[0]
                c = mix(c, white, 0.85 * mine * (y > 0.07) * knot(x, y - 0.150, 0.022, 0.0030))
                c = mix(c, white, 0.85 * mine * soft(0.0032 - np.abs(y - 0.088 - 0.011 * (2 * np.abs((a * 1.6) % 1 - 0.5))), 0, 0.0015))
            return c
        if piece.stuff == "shirt":
            x = P[:, 0]
            front = P[:, 2] > 0
            for way, dark in ((1, "#8fb7bd"), (-1, "#17807f")):       # two edges that cross before her chest
                c = mix(c, rgb(dark), 0.9 * front * soft(0.0036 - np.abs(x * way - (y - 0.715) * 0.55), 0, 0.0016) * (y > (0.62 if way < 0 else 0.715)))
        return c
    return (lambda piece, P, N, Q, c: crisp(piece, P, c)), crisp               # under the strokes, and once more over them: the lines stay sharp


def dress(f, d, stuff):
    """Everything of this file but the hair. pnt_person calls it when the clothes are on."""
    if "fur" in d:
        w = d["fur"]
        stuff("fur", "wool", w.get("colour", "#f6f1e4"), mud=0, second=w.get("second"))
        stuff("fur_shade", "wool", w.get("second", "#cbd6d8"), mud=0)
        for name, k in (("fur_collar", 1.0), ("fur_collar_shade", 0.86)):
            stuff(name, "wool", "#" + "".join("%02x" % int(255 * min(v * k, 1)) for v in rgb(w.get("collar", w.get("colour", "#f6f1e4")))), mud=0)
        fur(f, d)
    if "charm" in d:
        stuff("charm", "metal", d["charm"].get("colour", "#bff1fb"))
        stuff("charm_metal", "metal", d["charm"].get("metal", "#d9e2e6"))
        charm(f)
    if "flask" in d:
        w = d["flask"]
        stuff("flask", "metal", w.get("colour", "#2f93a6"))
        stuff("flask_light", "glow", w.get("light", "#9ff0f2"))
        stuff("flask_cork", "wood", w.get("cork", "#9a6a40"))
        flask(f)
