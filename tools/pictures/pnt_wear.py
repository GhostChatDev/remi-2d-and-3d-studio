"""What a painted person wears and carries: shirt, trousers, boots, coat, belt, bands, plates, hats, weapons. Every function adds pieces to a Figure.

Cloth that hangs gets bones of its own ("loose" chains); kit/paint lets them swing. All lengths in body heights.
"""
import numpy as np

import pnt_mesh as M
from pnt_mesh import Piece


class Figure:
    """The body, all pieces, all bones, and the chains that hang."""

    def __init__(self, body, seed=1):
        self.body = body
        self.bones = body.bones
        self.pieces = []
        self.loose = []                     # {"kind", "bones", ...}: chains
        self.plates = []                    # bones of plates that can fly off
        self.hidden = np.zeros(len(body.pos), bool)       # skin under clothes
        self.rng = np.random.default_rng(seed)
        self.over = []                      # torso pieces laid on so far: a belt goes round all of them

    def add(self, piece, group=""):
        piece.group = group
        self.pieces.append(piece)
        return piece

    def one(self, n, bone):
        """n points that follow one bone."""
        w = np.zeros((n, len(self.bones.names)))
        w[:, self.bones.id(bone)] = 1
        return w

    def bone(self, name, parent, at, tip):
        return self.bones.add(name, parent, at, tip)

    def wide(self):
        """All weights get a column for each bone that came later."""
        k = len(self.bones.names)
        for p in self.pieces + [self.body]:
            if p.weight.shape[1] < k:
                p.weight = np.column_stack([p.weight, np.zeros((len(p.pos), k - p.weight.shape[1]))])

    def at(self, bone):
        return self.bones.at[self.bones.id(bone)]

    def tip(self, bone):
        return self.bones.tip[self.bones.id(bone)]

    def girth(self, y, around, high=0.012, grow=0.0, soft=2):
        """How far the torso with all its clothes reaches in each direction at this height: radii, from (0, y, middle)."""
        b = self.body
        arms = b.share("upper_l", "lower_l", "hand_l", "fingers_l", "tips_l", "thumb_l", "upper_r", "lower_r", "hand_r", "fingers_r", "tips_r", "thumb_r")
        pts = [b.pos[arms < 0.3]]
        for p, keep in self.over:
            pts.append(p.pos[keep])
        q = np.vstack(pts)
        q = q[np.abs(q[:, 1] - y) < high]
        mid = np.array([0, y, (q[:, 2].min() + q[:, 2].max()) / 2])
        a = np.arange(around) / around * 2 * np.pi
        d = np.stack([np.sin(a), np.cos(a)], 1)
        r = (q[:, [0, 2]] - mid[[0, 2]]) @ d.T
        r = r.max(0)                                            # the hull seen from each side
        for _ in range(soft):
            r = 0.5 * r + 0.25 * (np.roll(r, 1) + np.roll(r, -1))
        return mid, a, r + grow


def fold_noise(seed, along, across, size):
    """Soft folds: waves that run one way. -> a function for pnt_mesh.shell"""
    rng = np.random.default_rng(seed)
    k = [(rng.uniform(0.6, 1.4), rng.uniform(0, 6.28), rng.normal(0, 0.35, 3)) for _ in range(5)]

    def f(pos, n):
        out = np.zeros(len(pos))
        for a, ph, skew in k:
            d = np.asarray(across, float) + skew
            out += np.sin(pos @ d * a * 2 * np.pi / size + ph + 1.5 * np.sin(pos @ np.asarray(along, float) * 9 + ph))
        return out / len(k)
    return f


def _soft(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# --- on the body ---------------------------------------------------------------------------------------------------------------

def both(*fields):
    return np.minimum.reduce(fields)


def either(*fields):
    return np.maximum.reduce(fields)


def _arm_field(b, s, end):
    """Above 0 on the arm down to `end`: 1 = elbow, 2 = wrist."""
    hand = b.share("hand_" + s, "fingers_" + s, "tips_" + s, "thumb_" + s)
    low, up = b.share("lower_" + s), b.share("upper_" + s)
    arm = (up + low + hand - 0.4) * 0.05
    if end <= 1:
        return both(arm, (end - b.along("upper_" + s)) * 0.14)
    return both(arm, (end - 1 - b.along("lower_" + s)) * 0.14, (0.5 - hand) * 0.05)


def shirt(f, stuff, sleeve=1.3, neck=0.80, low=0.50, loose=0.010, roll=False, group="shirt", split=0.0):
    b = f.body
    torso = b.share("chest", "belly", "spine", "hips", "clav_l", "clav_r", "neck")
    legs = b.share("thigh_l", "thigh_r")
    y, x, z = b.pos[:, 1], np.abs(b.pos[:, 0]), b.pos[:, 2]
    line = neck + 0.022 * _soft(z, 0.02, -0.03) - 0.016 * _soft(z, 0.02, 0.06)
    m = both((torso - 0.45) * 0.05, (0.6 - legs) * 0.05, line - y, y - low)
    if split:                                    # open at the throat, down to a point
        m = both(m, either(x - split * _soft(y, 0.715, 0.80), 0.03 - z))
    for s in "lr":
        if sleeve > 0:
            m = either(m, both(_arm_field(b, s, sleeve), line + 0.03 - y))
        else:
            m = both(m, (0.12 - b.along("upper_" + s)) * 0.14 + (b.share("upper_" + s) < 0.2))
    off = np.full(len(y), loose)
    for s in "lr":
        t = b.along("upper_" + s)
        arm = b.share("upper_" + s, "lower_" + s)
        off += arm * loose * (0.4 + 0.9 * np.exp(-((t - 0.95) / 0.35) ** 2))
    off += loose * 0.8 * np.exp(-((y - 0.62) / 0.035) ** 2)
    off += 0.010 * _soft(0.60 - y, 0.0, 0.04)      # over the trousers
    fold = fold_noise(3, (0, 1, 0), (0.7, 1.0, 0.3), 0.075)
    p = M.shell(b, m, off, stuff, 7, folds=lambda q, n, of: fold(q, n) * 0.0042, thick=0.007)
    p.param[:, 0] = p.pos[:, 1]
    f.add(p, group)
    f.over.append((p, p.weight[:, [f.bones.id(n) for n in ("chest", "belly", "spine", "hips")]].sum(1) > 0.6))
    f.hidden |= inner(b, m > 0)
    if roll:
        for s in "lr":
            cuff(f, "lower_" + s, max(sleeve - 1.0 - 0.10, 0.02), 0.15, stuff, 0.0095, group)
    return p


def inner(b, m, rings=2):
    """The skin that can't be seen: what is covered, less a border."""
    m = m.astype(float)
    e = M.neighbours(len(m), b.tri)
    for _ in range(rings):
        low = m.copy()
        np.minimum.at(low, e[:, 0], m[e[:, 1]])
        m = low
    return m > 0.5


def limb_ring(f, bone, t, around, grow, pieces=()):
    """A closed line round a limb with what it wears."""
    b = f.body
    i = f.bones.id(bone)
    a, e = f.bones.at[i], f.bones.tip[i]
    d = (e - a) / np.linalg.norm(e - a)
    mid = a + (e - a) * t
    hint = np.array([0, 0, 1.0]) if abs(d[2]) < 0.8 else np.array([0, 1.0, 0])
    front = hint - d * (hint @ d)
    front /= np.linalg.norm(front)
    side = np.cross(d, front)
    pts = [b.pos[b.share(bone) > 0.3]]
    for p in f.pieces:
        if p.group in pieces or not pieces and p.group in ("shirt", "trousers", "boots", "coat"):
            pts.append(p.pos[p.weight[:, i] > 0.4])
    q = np.vstack(pts)
    q = q[np.abs((q - mid) @ d) < 0.016]
    if len(q) < 4:
        q = b.pos[b.share(bone) > 0.3]
        q = q[np.argsort(np.abs((q - mid) @ d))[:14]]
    u = np.stack([(q - mid) @ side, (q - mid) @ front], 1)
    c = (u.min(0) + u.max(0)) / 2
    ang = np.arange(around) / around * 2 * np.pi
    r = ((u - c) @ np.stack([np.sin(ang), np.cos(ang)])).max(0)
    r = 0.5 * r + 0.25 * (np.roll(r, 1) + np.roll(r, -1)) + grow
    ring = mid + side * c[0] + front * c[1] + side * (np.sin(ang) * r)[:, None] + front * (np.cos(ang) * r)[:, None]
    return ring, d


def bandof(rings, stuff, weight, flow=(0, -1, 0)):
    """A band out of rings that lie one behind the other; the last joins the first, so it has an inside."""
    pos = np.vstack(rings)
    k = len(rings[0])
    t = [M.grid(len(rings), k, True)]
    z = (len(rings) - 1) * k
    t.append(np.array([(z + c, z + (c + 1) % k, c) for c in range(k)] + [(z + (c + 1) % k, (c + 1) % k, c) for c in range(k)]))
    tri = np.vstack(t)
    n = M.normals(pos, tri)
    if ((pos - pos.mean(0)) * n)[len(rings[0]):2 * len(rings[0])].sum() < 0:
        tri = tri[:, ::-1]
    p = Piece(stuff, pos, tri, weight(pos), flow)
    return p


def cuff(f, bone, t, high, stuff, thick, group="", around=16, bulge=1.0, pieces=()):
    """A thick band round a limb: a rolled sleeve, the top of a boot, a bracer. t, high: along the bone."""
    rings = []
    for k, g in ((0.0, 0.0), (0.06, thick * 0.9), (0.5, thick * (1 + 0.35 * bulge)), (0.94, thick * 0.9), (1.0, 0.0)):
        r, d = limb_ring(f, bone, t + high * k, around, g + 0.002, pieces)
        rings.append(r)
    p = bandof(rings, stuff, lambda q: M.near_weight(f.body, q, 4, f.body.share(bone) > 0.3), d)
    f.add(p, group or "band")
    return p


def trousers(f, stuff, end=1.0, loose=0.012, high=0.60, tuck=True):
    b = f.body
    y = b.pos[:, 1]
    legs = b.share("hips", "spine", "thigh_l", "thigh_r", "shin_l", "shin_r")
    m = both((legs - 0.5) * 0.05, high - y)
    off = np.full(len(y), loose * 0.7)
    knee = np.zeros(len(y))
    for s in "lr":
        t = b.along("shin_" + s)
        shin = b.share("shin_" + s, "foot_" + s, "toes_" + s)
        m = both(m, np.where(shin > 0.3, (end - t) * 0.25, 1), (0.6 - b.share("foot_" + s, "toes_" + s)) * 0.05)
        leg = b.share("shin_" + s, "thigh_" + s)
        off += leg * loose * ((0.9 * np.exp(-((t - 0.32) / 0.22) ** 2) + 0.5 * np.exp(-((t + 0.25) / 0.4) ** 2)) if tuck else _soft(t, -0.6, 0.9) * 1.2)
        knee += np.exp(-((t - 0.1) / 0.45) ** 2) * leg
    fold = fold_noise(5, (0, 1, 0), (0.5, 1.0, 0.5), 0.085)
    p = M.shell(b, m, off, stuff, 5, folds=lambda q, n, of: fold(q, n) * (0.0025 + 0.004 * of(knee)), thick=0.006)
    f.add(p, "trousers")
    f.over.append((p, p.weight[:, [f.bones.id("hips"), f.bones.id("spine")]].sum(1) > 0.5))
    f.hidden |= inner(b, m > 0)
    return p


def boots(f, stuff, high=0.55, loose=0.006, top=None, sole="sole"):
    """high: how much of the shin they cover."""
    b = f.body
    for s in "lr":
        foot = b.share("foot_" + s, "toes_" + s)
        shin = b.share("shin_" + s)
        t = b.along("shin_" + s)
        m = both((foot + shin - 0.4) * 0.05, either((foot - 0.35) * 0.05, (t - 1 + high) * 0.25))
        off = np.full(len(t), loose) + 0.006 * foot + 0.007 * shin * _soft(t, 0.9, 0.3)
        fold = fold_noise(7, (1, 0, 0), (0.1, 1, 0.3), 0.05)
        p = M.shell(b, m, off, stuff, 26, least=0.002, folds=lambda q, n, of: fold(q, n) * 0.0036 * _soft(of(foot), 0.7, 0.2), thick=0.006)
        low = p.pos[:, 1] < 0.016                # a flat sole on the ground
        p.pos[low, 1] = np.minimum(p.pos[low, 1], 0.0)
        p.pos[:, 1] = np.maximum(p.pos[:, 1], 0.0)
        f.add(p, "boots")
        q = p.pos[p.pos[:, 1] < 0.02]            # its edge: a line of darker leather round the foot
        mid = (q.min(0) + q.max(0)) / 2
        a = np.arange(22) / 22 * 2 * np.pi
        d = np.stack([np.sin(a), np.cos(a)], 1)
        r = ((q - mid)[:, [0, 2]] @ d.T).max(0)
        rings = [np.stack([mid[0] + d[:, 0] * (r + g), np.full(22, h), mid[2] + d[:, 1] * (r + g)], 1) for g, h in ((-0.006, 0.0), (0.003, 0.0), (0.0035, 0.009), (-0.004, 0.011))]
        f.add(bandof(rings, sole, lambda z: M.near_weight(b, z, 4, foot > 0.5)), "boots")
        f.hidden |= inner(b, m > 0, 1)
        if top:
            cuff(f, "shin_" + s, 1 - high - 0.03, 0.17, top, 0.008, "boots_top", pieces=("boots", "trousers"))


def belt(f, stuff, y=0.585, high=0.03, thick=0.006, buckle=None, tilt=0.0, group="belt"):
    rings = []
    for k, g in ((-0.5, 0.0), (-0.42, thick), (0.42, thick), (0.5, 0.0)):
        mid, a, r = f.girth(y + k * high, 28, 0.02, 0.003 + g)
        rings.append(np.stack([np.sin(a) * r, np.full(28, y + k * high) + tilt * np.sin(a) * r, mid[2] + np.cos(a) * r], 1))
    torso = f.body.share("hips", "spine", "belly", "chest") > 0.5
    p = f.add(bandof(rings, stuff, lambda q: M.near_weight(f.body, q, 6, torso), (1, 0, 0)), group)
    f.over.append((p, np.ones(len(p.pos), bool)))
    if buckle:
        mid, a, r = f.girth(y, 28, 0.02, 0.004)
        c = np.array([0.0, y, mid[2] + r[0] + 0.004])
        pos, tri = M.ball(c, (high * 0.62, high * 0.62, 0.006), 5, 10)
        f.add(Piece(buckle, pos, tri, M.near_weight(f.body, pos, 6, torso)), group)
    return p


def strap(f, stuff, width=0.017, side=1, thick=0.005):
    """A band over one shoulder, across the chest and round the back."""
    b = f.body
    a = np.linspace(0, 2 * np.pi, 34, endpoint=False)
    path = []
    for x in a:                                   # a slanted ring round the chest: from the shoulder down to the other hip
        y = 0.70 + 0.105 * np.cos(x)
        px = 0.0 + side * 0.068 * np.cos(x)
        front = np.sin(x) >= 0
        path.append((px, y, 1.0 if front else -1.0))
    out = []
    pts = np.vstack([p.pos[k] for p, k in f.over] + [b.pos[b.share("chest", "belly", "spine", "hips", "clav_l", "clav_r", "neck") > 0.5]])
    for px, y, d in path:
        q = pts[(np.abs(pts[:, 0] - px) < 0.022) & (np.abs(pts[:, 1] - y) < 0.022)]
        z = (q[:, 2] * d).max() * d if len(q) else 0
        out.append((px, y, z + d * 0.004))
    out = np.array(out)
    for _ in range(3):
        out = 0.5 * out + 0.25 * (np.roll(out, 1, 0) + np.roll(out, -1, 0))
    d = np.roll(out, -1, 0) - np.roll(out, 1, 0)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    mid = np.array([0, 0.70, 0.01])
    o = out - mid
    o -= d * (o * d).sum(1, keepdims=True)
    o /= np.linalg.norm(o, axis=1, keepdims=True)
    s = np.cross(d, o)
    rings = [out + s * w + o * h for w, h in ((-width, -0.002), (-width * 0.9, thick), (width * 0.9, thick), (width, -0.002))]
    torso = b.share("chest", "belly", "spine", "hips", "clav_l", "clav_r") > 0.5
    return f.add(bandof(rings, stuff, lambda q: M.near_weight(b, q, 6, torso), (0.5, -1, 0)), "strap")


# --- what hangs -----------------------------------------------------------------------------------------------------------------

def chain(f, name, kind, parent, points, **how):
    """Bones along a line, that swing. -> their numbers"""
    ids = []
    pts = [np.asarray(p, float) for p in points]
    names = []
    for i in range(len(pts) - 1):
        n = "%s_%d" % (name, i)
        ids.append(f.bone(n, parent, pts[i], pts[i + 1]))
        parent = n
        names.append(n)
    f.loose.append(dict({"kind": kind, "bones": names}, **how))
    return ids


def hang_weight(f, ids, t, root, take=0.12):
    """Points at t (0 top, 1 end) along a chain; at the top they still follow the bone `root`."""
    w = np.zeros((len(t), len(f.bones.names)))
    x = np.clip(t, 0, 1) * len(ids) - 0.5
    lo = np.clip(np.floor(x).astype(int), 0, len(ids) - 1)
    hi = np.clip(lo + 1, 0, len(ids) - 1)
    k = np.clip(x - lo, 0, 1)
    ids = np.array(ids)
    np.add.at(w, (np.arange(len(t)), ids[lo]), 1 - k)
    np.add.at(w, (np.arange(len(t)), ids[hi]), k)
    r = np.clip(1 - t / take, 0, 1) if take > 0 else np.zeros(len(t))
    w *= (1 - r)[:, None]
    w[:, f.bones.id(root)] += r
    return w


def skirt(f, stuff, lining, top=0.585, low=0.27, gap=20, vent=True, flare=0.07, waves=7, name="coat", edge=None, thick=0.005, front=1.0, rows=9, cols=34, bones=3):
    """The hanging part of a coat, a skirt or an apron. gap: half the open angle before her, in degrees; vent: open at the back; front: length of the front part."""
    around = 72
    mid, a, r = f.girth(top, around, 0.02, 0.004)
    hip_mid, _, rh = f.girth(top - 0.10, around, 0.03, 0.012)
    ang = np.linspace(np.radians(gap), 2 * np.pi - np.radians(gap), cols)
    half = cols // 2
    if vent:                                     # two neighbours at the back stand on both sides of the cut
        ang[:half] = np.linspace(np.radians(gap), np.pi - 0.02, half)
        ang[half:] = np.linspace(np.pi + 0.02, 2 * np.pi - np.radians(gap), cols - half)
    look = lambda rr, x: np.interp(x, np.append(a, 2 * np.pi), np.append(rr, rr[0]))
    t = np.linspace(0, 1, rows)
    pos = np.zeros((rows, cols, 3))
    rng = f.rng
    ph = rng.uniform(0, 6.28, 3)
    for i, k in enumerate(t):
        lowhere = low + (1 - front) * (top - low) * 0.5 * (1 + np.cos(ang)) + 0.008 * np.sin(ang * 5 + ph[0])
        y = top + (lowhere - top) * k
        base = look(r, ang) * (1 - _soft(k, 0, 0.35)) + np.maximum(look(rh, ang), look(r, ang)) * _soft(k, 0, 0.35)
        wave = 0.5 * np.sin(ang * waves + ph[1]) + 0.35 * np.sin(ang * (waves * 1.7) + ph[2] + 2 * k)
        rad = base + flare * k ** 1.2 + (0.006 + 0.026 * k) * _soft(k, 0.0, 0.2) * wave
        z0 = mid[2] * (1 - min(k * 3, 1)) + hip_mid[2] * min(k * 3, 1)
        pos[i] = np.stack([np.sin(ang) * rad, y, z0 + np.cos(ang) * rad], 1)
    # the chains hang at these angles
    n_ch = 8
    if vent:
        w = np.linspace(np.radians(gap) + 0.12, np.pi - 0.22, 4)
        ca = np.concatenate([w, 2 * np.pi - w[::-1]])
    else:
        ca = np.linspace(np.radians(gap) + 0.12, 2 * np.pi - np.radians(gap) - 0.12, n_ch)
    chains = []
    for j, x in enumerate(ca):
        c = np.abs(ang - x).argmin()
        pts = [M.bend(pos[:, c], 40)[int(round(39 * k / bones))] for k in range(bones + 1)]
        chains.append(chain(f, "%s%d" % (name, j), "coat", "hips", pts, angle=float(np.degrees(x))))
    f.wide()
    W = np.zeros((rows * cols, len(f.bones.names)))
    for c, x in enumerate(ang):
        d = np.sort(np.abs(ca - x))
        same = np.ones(n_ch, bool) if not vent else (ca < np.pi) == (x < np.pi)
        o = np.flatnonzero(same)
        k = np.interp(x, ca[o], np.arange(len(o)))
        lo = int(np.floor(k))
        hi = min(lo + 1, len(o) - 1)
        m = k - lo
        for i in range(rows):
            W[i * cols + c] = (1 - m) * hang_weight(f, chains[o[lo]], t[i:i + 1], "hips")[0] + m * hang_weight(f, chains[o[hi]], t[i:i + 1], "hips")[0]
    tri = M.grid(rows, cols, False)
    if vent:
        cut = ((tri % cols) == half - 1).any(1) & ((tri % cols) == half).any(1)
        tri = tri[~cut]
    P = pos.reshape(-1, 3)
    n = M.normals(P, tri)
    out = P - np.array([0, 0, 1]) * hip_mid[2]
    if (n * out * [1, 0, 1]).sum() < 0:
        tri = tri[:, ::-1]
        n = -n
    p = Piece(stuff, P, tri, W, line=1.0)
    p.param = np.stack([np.repeat(t, cols), np.tile(np.linspace(0, 1, cols), rows)], 1)
    p.loose[:] = p.param[:, 0]
    p.edge = edge
    p.waves = waves * 1.3
    f.add(p, name)
    # the inside, with a hem between
    q = P - n * thick
    e = M.rim_of(tri)
    if gap < 2 and not vent:                     # closed all round: only its hem has an edge
        e = np.array([x for x in e if x[0] >= (rows - 1) * cols and x[1] >= (rows - 1) * cols])
    k = len(P)
    ptri = tri[:, ::-1]
    inn = Piece(lining, q, ptri, W.copy(), line=1.0)
    inn.param = p.param.copy()
    inn.loose[:] = p.param[:, 0]
    f.add(inn, name)
    rimp = np.vstack([P, q])
    rt = np.array([(b, a_, a_ + k) for a_, b in e] + [(b, a_ + k, b + k) for a_, b in e])
    use = np.unique(rt)
    new = np.full(2 * k, -1)
    new[use] = np.arange(len(use))
    r_ = Piece(edge or stuff, rimp[use], new[rt], np.vstack([W, W])[use])
    r_.loose[:] = np.concatenate([p.param[:, 0]] * 2)[use]
    f.add(r_, name)
    return p


def ribbon(f, name, stuff, parent, start, way, length, width, bones=4, thick=0.004, kind="ribbon", tip=1.15, twist=0.3, group=""):
    """A flat band with loose end: a sash, a scarf, a tie on a weapon."""
    way = np.asarray(way, float) / np.linalg.norm(way)
    start = np.asarray(start, float)
    n = bones * 3 + 1
    path = np.array([start + way * length * k + np.array([0.004 * np.sin(k * 7), 0, 0.006 * np.sin(k * 6)]) for k in np.linspace(0, 1, n)])
    ids = chain(f, name, kind, parent, [path[int(round(i * (n - 1) / bones))] for i in range(bones + 1)])
    f.wide()
    k = np.linspace(0, 1, n)
    wide = width * (0.75 + (tip - 0.75) * k)
    pos, tri, par = M.tube(path, wide, np.full(n, thick), 8, (np.sin(twist), 0, np.cos(twist)), True, [1, 0.9, 1, 0.9, 1, 0.9, 1, 0.9])
    # a slanted end
    end = (n - 1) * 8
    pos[end:end + 8] += way * (0.35 * ((pos[end:end + 8] - path[-1]) @ np.cross(way, (0, 0, 1)))[:, None])
    p = Piece(stuff, pos, tri, hang_weight(f, ids, par[:, 0], parent, 0.05), way)
    p.param = par
    p.loose[:] = par[:, 0]
    return f.add(p, group or name)


def coat(f, stuff, lining, sleeve=0.0, low=0.27, gap=18, open_=0.045, loose=0.016, collar=True, edge=None, flare=0.07, vent=True, neck=0.835, front=1.0):
    """A long coat, open before her: body, collar and hanging part."""
    b = f.body
    y, x, z = b.pos[:, 1], np.abs(b.pos[:, 0]), b.pos[:, 2]
    torso = b.share("chest", "belly", "spine", "hips", "clav_l", "clav_r", "neck")
    m = both((torso - 0.4) * 0.05, y - 0.612, neck + 0.02 * _soft(z, 0.01, -0.02) - y, (0.3 - b.share("head", "thigh_l", "thigh_r")) * 0.05)
    m = both(m, either(x - open_ * (0.55 + 0.75 * _soft(y, 0.64, 0.80)), 0.01 - z))
    for s in "lr":
        t = b.along("upper_" + s)
        m = either(m, _arm_field(b, s, sleeve)) if sleeve > 0 else both(m, np.where(b.share("upper_" + s) > 0.02, (0.17 - t) * 0.14, 1))
    off = loose + 0.004 + 0.004 * _soft(y, 0.7, 0.8) + 0.005 * np.exp(-((y - 0.62) / 0.03) ** 2)
    if sleeve > 1:
        for s in "lr":
            off = off + loose * 0.8 * b.share("lower_" + s) * _soft(b.along("lower_" + s), 0, 1)
    fold = fold_noise(11, (0, 1, 0), (0.8, 0.8, 0.4), 0.09)
    p = M.shell(b, m, off, stuff, 9, least=0.009, folds=lambda q, n, of: fold(q, n) * 0.004, thick=0.012)
    p.param[:, 0] = p.pos[:, 1]
    p.edge = edge
    f.add(p, "coat")
    f.over.append((p, p.weight[:, [f.bones.id(n) for n in ("chest", "belly", "spine", "hips")]].sum(1) > 0.6))
    skirt(f, stuff, lining, 0.625, low, gap, vent, flare, edge=edge, front=front, cols=44)
    if collar:
        around = 26
        ang = np.linspace(np.radians(38), 2 * np.pi - np.radians(38), around)
        c = f.at("neck") * 0.45 + f.tip("neck") * 0.55
        rows = []
        for h, rx, rz, o in ((-0.034, 0.050, 0.046, 0.0), (-0.010, 0.046, 0.044, 0.004), (0.012, 0.050, 0.050, 0.006), (0.006, 0.060, 0.060, 0.006), (-0.022, 0.071, 0.066, 0.004)):
            drop = -0.03 * np.maximum(np.cos(ang), 0) ** 2
            rows.append(np.stack([np.sin(ang) * rx, c[1] - 0.022 + h + drop, c[2] - 0.006 + np.cos(ang) * rz], 1))
        pos = np.vstack(rows)
        tri = M.grid(len(rows), around, False)
        k = len(pos)
        nn = M.normals(pos, tri)
        pos = np.vstack([pos, pos - nn * 0.003])
        tri = np.vstack([tri, tri[:, ::-1] + k])
        only = b.share("chest", "clav_l", "clav_r", "neck") > 0.6
        pp = Piece(lining, pos, tri, M.near_weight(b, pos, 6, only))
        f.add(pp, "collar")
    return p


# --- plates, hats, things in hand -------------------------------------------------------------------------------------------------

def plate(f, name, stuff, parent, mid, out, up, size, curve=0.5, rows=6, cols=9, rim=None, flies=True, point=0.0, thick=0.008):
    """A bent plate of armour with a bone of its own, so that it can be knocked off. out: where it looks; size: half width, half height."""
    out = np.asarray(out, float) / np.linalg.norm(out)
    up = np.asarray(up, float)
    up = up - out * (up @ out)
    up /= np.linalg.norm(up)
    side = np.cross(up, out)
    mid = np.asarray(mid, float)
    bn = f.bone(name, parent, mid, mid + out * 0.05)
    if flies:
        f.plates.append(name)
    f.wide()
    u, v = np.meshgrid(np.linspace(-1, 1, cols), np.linspace(-1, 1, rows))
    k = np.sqrt(np.maximum(1 - 0.25 * (u * v) ** 2, 0))
    w, h = size
    wide = 1 - 0.12 * v ** 2 - point * np.maximum(-v, 0) ** 2
    d = -curve * (u ** 2 * w + 0.6 * v ** 2 * h)
    pos = mid + (u * w * k * wide)[..., None] * side + (v * h * k)[..., None] * up + d[..., None] * out
    pos = pos.reshape(-1, 3)
    tri = M.grid(rows, cols, False)
    n = M.normals(pos, tri)
    if (n @ out).sum() < 0:
        tri = tri[:, ::-1]
        n = -n
    pos2, tri2, w2, _ = M.hem(pos, tri, f.one(len(pos), name), n, thick)
    back = pos - n * thick
    kk = len(pos2)
    p = Piece(stuff, np.vstack([pos2, back]), np.vstack([tri2, tri[:, ::-1] + kk]), f.one(kk + len(back), name))
    p.param[:len(pos)] = np.stack([v.reshape(-1), u.reshape(-1)], 1)
    f.add(p, "plate")
    if rim:
        e = [(r, 0) for r in range(rows)] + [(rows - 1, c) for c in range(1, cols)] + [(r, cols - 1) for r in range(rows - 2, -1, -1)] + [(0, c) for c in range(cols - 2, 0, -1)]
        line = np.array([pos[r * cols + c] for r, c in e])
        line = np.vstack([line, line[:1]])
        q, t, par = M.tube(line, 0.0055, 0.0055, 5, out, False)
        f.add(Piece(rim, q, t, f.one(len(q), name)), "plate")
        for r, c in ((1, 1), (1, cols - 2), (rows - 2, 1), (rows - 2, cols - 2)):
            q, t = M.ball(pos[r * cols + c] + n[r * cols + c] * 0.002, (0.006,) * 3, 5, 7)
            f.add(Piece(rim, q, t, f.one(len(q), name)), "plate")
    return p


def turned(f, stuff, bone, path, wide, deep=None, around=16, hint=(0, 0, 1), flow=None, group="", shape=None, caps=True, line=1.0):
    """A turned thing that follows one bone: a shaft, a hat, a jug."""
    path = np.asarray(path, float)
    q, t, par = M.tube(path, wide, wide if deep is None else deep, around, hint, caps, shape)
    p = Piece(stuff, q, t, f.one(len(q), bone), path[-1] - path[0] if flow is None else flow, line=line)
    p.param = par
    return f.add(p, group or "thing")


def reed_hat(f, stuff, band, y=0.965, high=0.17, wide=0.155):
    """A pointed hat of woven reed: a tall outline."""
    c = np.array([0, y, 0.012])
    k = np.linspace(0, 1, 9)
    turned(f, stuff, "head", c + np.outer(k, (0, high, -0.015)), wide * (1 - k) ** 0.85 + 0.004, around=22, flow=(0, -1, 0), group="hat")
    turned(f, "shade", "head", c + np.outer([0.02, 0.0], (0, 1, 0)) + [0, -0.001, 0], [wide * 0.6, wide * 0.985], around=22, group="hat", caps=False)
    r = 0.62
    turned(f, band, "head", c + np.array([(0, high * 0.40, -0.006), (0, high * 0.52, -0.0075)]), [wide * r + 0.004, wide * (r - 0.10) + 0.004], around=22, caps=False, group="hat")


def weapon(f, points_y, name="weapon"):
    """The bone of what is in the hand: it stands in the grip, the thing points up from it."""
    f.bone(name, "", (0, 0, 0), (0, points_y, 0))
    f.wide()


def oar(f, wood, metal, wrap, tie, reach=0.82, behind=0.34):
    """The long oar-blade of a ferrywoman: ash wood, a broad blade with a metal edge, leather at the grip."""
    weapon(f, reach)
    top = reach - 0.43
    turned(f, wood, "weapon", [(0, -behind, 0), (0, -behind + 0.02, 0), (0, 0, 0), (0, top + 0.03, 0)], [0.013, 0.0115, 0.0105, 0.012], around=10, group="weapon")
    turned(f, metal, "weapon", [(0, -behind - 0.035, 0), (0, -behind - 0.02, 0), (0, -behind + 0.012, 0)], [0.006, 0.017, 0.015], around=10, group="weapon")
    turned(f, wrap, "weapon", M.bend([(0, -0.10, 0), (0, 0.10, 0)], 9), [0.0135, 0.0145, 0.0135, 0.0145, 0.0135, 0.0145, 0.0135, 0.0145, 0.0135], around=10, flow=(1, 0.4, 0), group="weapon")
    k = np.linspace(0, 1, 13)
    # a leaf of a blade: narrow neck, broad shoulder, a slanted point
    back = 0.016 + 0.040 * _soft(k, 0.02, 0.35) * (1 - 0.35 * _soft(k, 0.6, 1.0)) - 0.034 * _soft(k, 0.84, 1.0)
    edge = 0.016 + 0.052 * _soft(k, 0.02, 0.40) * (1 - 0.15 * _soft(k, 0.55, 0.9)) - 0.066 * _soft(k, 0.80, 1.0) ** 1.3
    y = top + k * (reach - top)
    prof = [(-1.0, 0.0), (-0.80, 0.55), (0.0, 1.0), (0.62, 0.62), (1.0, 0.0), (0.62, -0.62), (0.0, -1.0), (-0.80, -0.55)]
    pos, stu = [], []
    for i in range(len(k)):
        t = 0.012 * (1 - 0.55 * k[i])
        for u, v in prof:
            pos.append((u * (edge[i] if u > 0 else back[i]), y[i] + (0.022 * u * _soft(k[i], 0.75, 1.0)), v * t))
    pos = np.array(pos)
    tri = M.grid(len(k), 8, True)
    n = len(pos)
    pos = np.vstack([pos, pos[-8:].mean(0) + [0, 0.004, 0]])
    tri = np.vstack([tri, [(n, n - 8 + c, n - 8 + (c + 1) % 8) for c in range(8)]])
    if (M.normals(pos, tri)[:, 2] * pos[:, 2]).sum() < 0:
        tri = tri[:, ::-1]
    col = np.arange(n) % 8
    rim = np.isin(col, (3, 4, 5))[tri % (n + 1) % n].all(1) & (tri < n).all(1)
    rim |= (tri >= n - 16).all(1)
    for s, keep in ((metal, rim), (wood, ~rim)):
        ids, t = M.cut(tri[keep], np.ones(len(pos), bool))
        p = Piece(s, pos[ids], t, f.one(len(ids), "weapon"), (0, 1, 0))
        p.param[:, 0] = (pos[ids][:, 1] - top) / (reach - top)
        p.param[:, 1] = pos[ids][:, 0]
        p.blade = (k, back, edge)
        f.add(p, "weapon")
    turned(f, metal, "weapon", [(0, top - 0.035, 0), (0, top - 0.03, 0), (0, top + 0.02, 0), (0, top + 0.026, 0)], [0.013, 0.0175, 0.0175, 0.013], around=10, group="weapon")
    ribbon(f, "tie", tie, "weapon", (0, top - 0.045, 0.012), (0.25, -1, 0.1), 0.17, 0.014, 3)
    ribbon(f, "tie2", tie, "weapon", (0, top - 0.045, -0.012), (-0.2, -1, -0.1), 0.12, 0.011, 2)


def spear(f, wood, metal, tie, reach=0.80, behind=0.62):
    weapon(f, reach)
    top = reach - 0.17
    turned(f, wood, "weapon", [(0, -behind, 0), (0, 0, 0), (0, top, 0)], [0.010, 0.0115, 0.0105], around=9, group="weapon")
    k = np.linspace(0, 1, 9)
    w = np.interp(k, [0, 0.12, 0.35, 0.5, 1], [0.012, 0.036, 0.030, 0.026, 0.001])
    turned(f, metal, "weapon", [(0, top + x * 0.17, 0) for x in k], w, 0.010 * (1 - 0.7 * k), 8, group="weapon", flow=(0, 1, 0))
    # a hook, so it is no plain spear
    turned(f, metal, "weapon", M.bend([(0.01, top + 0.005, 0), (0.05, top + 0.01, 0), (0.07, top - 0.035, 0), (0.05, top - 0.065, 0)], 9), np.linspace(0.011, 0.002, 9), 0.006, 6, group="weapon")
    turned(f, tie, "weapon", [(0, top - 0.05, 0), (0, top, 0)], [0.015, 0.016], around=9, group="weapon", flow=(1, 0.3, 0))
    ribbon(f, "tie", tie, "weapon", (0, top - 0.04, 0.01), (0.2, -1, 0), 0.13, 0.014, 2)


def maul(f, wood, metal, wrap, reach=0.62, behind=0.30):
    """A heavy pole with the iron head of a mooring post."""
    weapon(f, reach)
    turned(f, wood, "weapon", [(0, -behind, 0), (0, 0, 0), (0, reach - 0.05, 0)], [0.016, 0.0155, 0.017], around=10, group="weapon")
    turned(f, wrap, "weapon", M.bend([(0, -0.12, 0), (0, 0.10, 0)], 7), [0.018, 0.0195, 0.018, 0.0195, 0.018, 0.0195, 0.018], around=10, group="weapon", flow=(1, 0.3, 0))
    k = [0, 0.02, 0.05, 0.155, 0.17, 0.2, 0.205]
    turned(f, metal, "weapon", [(0, reach - 0.2 + x, 0) for x in k], [0.03, 0.062, 0.066, 0.066, 0.075, 0.072, 0.03], around=8, group="weapon", flow=(0, 1, 0))
