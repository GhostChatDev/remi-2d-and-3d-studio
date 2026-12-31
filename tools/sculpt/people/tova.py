"""TOVA, a young ranger: golden bob, quilted blue coat, leather vest, red scarf, one steel shoulder, a sabre. Made to be changed and copied: every number is
in metres on the bones of starters/adventure/art/hero.glb (feet on y 0, eyes on 1.476, she looks along +x). _n is her side z+, the other one is its mirror."""
import numpy as np
from clay import *
from sheet import Path, Piece, norm
from stuff import *

NAME, HEADS, BONES = "Tova", 5.0, "starters/adventure/art/hero.glb"
SHOULDER, ELBOW, WRIST = (-0.008, 1.296, 0.128), (-0.008, 1.091, 0.254), (-0.008, 0.907, 0.361)
HIP, KNEE, ANKLE = (0.0, 0.90, 0.070), (0.010, 0.495, 0.078), (-0.012, 0.085, 0.082)
EYE, EYE_R = V(0.0655, 1.474, 0.0415), 0.0290
SKIN, HAIR, BLUE, VEST, STRAP, BOOT, RED, WOOL = "#f3c3a0", "#c8842e", "#2c4c86", "#8a5428", "#3c2216", "#51301f", "#b02620", "#3f3d4a"
STEEL, BRASS = "#b4bdc9", "#c98d38"


# ---------------------------------------------------------------- bones
def chain(names, joints, blur=0.035):
    """Weights along a limb: at each joint one bone hands over to the next, softly."""
    pts = [V(*j[0]) for j in joints]
    ways = [norm(V(*j[1])) for j in joints]
    def of(p, u, v):
        out, rest = {}, np.ones(p.shape[:-1], np.float32)
        for name, at, to in zip(names, pts, ways):
            t = soft(-blur, blur, (p - at) @ to)
            out[name] = rest * (1 - t)
            rest = rest * t
        out[names[-1]] = out.get(names[-1], 0) + rest
        return out
    return of


only = lambda name: lambda p, u, v: {name: np.ones(p.shape[:-1], np.float32)}
a1, a2 = np.subtract(ELBOW, SHOULDER), np.subtract(WRIST, ELBOW)
arm = chain(["trunk", "upper_n", "lower_n", "hand_n"], [((-0.008, 1.300, 0.098), (0, 0, 1)), (ELBOW, a1 + a2), (WRIST, a2)])
leg = chain(["trunk", "thigh_n", "shin_n", "foot_n"], [((0, 0.905, 0.07), (0, -1, 0)), (KNEE, (0, -1, 0)), ((0, 0.10, 0.08), (0, -1, 0))], 0.05)
neck = chain(["trunk", "head"], [((-0.01, 1.365, 0), (0, 1, 0))], 0.03)


def skirt(p, u, v):
    """Under the belt: the thigh on that side takes a part of it along, and the tails what is behind."""
    down = soft(0.94, 0.76, p[..., 1])
    side = soft(-0.05, 0.05, p[..., 2])
    back = soft(0.0, -0.09, p[..., 0]) * down
    legs = down * 0.62 * (1 - back)
    return {"trunk": 1 - legs - back * 0.8, "thigh_n": legs * side, "thigh_f": legs * (1 - side), "tails_0": back * 0.8}


# ---------------------------------------------------------------- face
WIDE = 0.0262                            # half of the opening of an eye


def lid(z, top):
    k = np.clip(1 - (z / WIDE) ** 2, 0, 1)
    return 0.0190 * k ** 0.60 + 0.06 * z if top else 0.0122 * k ** 0.80 - 0.06 * z


def skull(p):
    """The head without its eyes."""
    q = p * V(1, 1, 0) + np.abs(p) * V(0, 0, 1)
    d = ball(q, (-0.016, 1.553, 0), (0.106, 0.108, 0.099))
    d = melt(d, ball(q, (0.018, 1.464, 0), (0.079, 0.084, 0.074)), 0.05)
    d = melt(d, bone(q, (0.000, 1.446, 0.044), (0.062, 1.402, 0.010), 0.028, 0.022), 0.035)
    d = melt(d, ball(q, (0.073, 1.3985, 0), 0.0205), 0.028)
    d = melt(d, ball(q, (0.054, 1.446, 0.040), 0.0365), 0.035)
    d = melt(d, bone(q, (0.086, 1.516, 0.014), (0.070, 1.516, 0.062), 0.008, 0.008), 0.035)
    d = carve(d, ball(q, (0.126, 1.476, 0.040), (0.030, 0.020, 0.028)), 0.03)
    d = melt(d, bone(q, (0.090, 1.488, 0), (0.1095, 1.4475, 0), 0.0060, 0.0086), 0.020)
    d = melt(d, ball(q, (0.1125, 1.4440, 0), (0.0108, 0.0094, 0.0104)), 0.007)
    d = melt(d, ball(q, (0.1035, 1.4405, 0.0094), (0.0088, 0.0068, 0.0060)), 0.006)
    d = carve(d, ball(q, (0.1085, 1.4335, 0.0054), (0.0044, 0.0032, 0.0028)), 0.003)
    d = carve(d, bone(q, (0.1105, 1.4245, 0), (0.1095, 1.4310, 0), 0.0020, 0.0016), 0.005)
    d = melt(d, way(q, [(0.0970, 1.4190, 0.0), (0.0960, 1.4205, 0.0042), (0.0865, 1.4170, 0.0190)], [0.0062, 0.0062, 0.0020]), 0.005)
    d = melt(d, bone(q, (0.0955, 1.4088, 0.0), (0.0865, 1.4145, 0.0165), 0.0080, 0.0024), 0.005)
    d = carve(d, way(q, [(0.1055, 1.4146, 0.0), (0.1025, 1.4148, 0.0100), (0.0915, 1.4176, 0.0220)], [0.0013, 0.0012, 0.0008]), 0.0025)
    return melt(d, bone(p, (-0.022, 1.27, 0), (-0.008, 1.42, 0), 0.044, 0.041), 0.02)


def face(p):
    """The same with a round hole for each eye; the lids lie over its edge (lids)."""
    e = p * V(1, 1, 0) + np.abs(p) * V(0, 0, 1) - EYE
    return np.minimum(carve(skull(p), np.linalg.norm(e, axis=-1) - (EYE_R - 0.0004), 0.001), np.linalg.norm(e, axis=-1) - (EYE_R - 0.004))


def lids(piece, u, v):
    """Rings round the eye, from the edge of the lids out to the face: v 0 touches the ball, 0.1 is the edge, 1 lies in the face."""
    a = 2 * np.pi * u
    z = WIDE * np.cos(a)
    y = np.where(np.sin(a) >= 0, lid(z, True), -lid(z, False))
    far_z, far_y = 0.0365 * np.cos(a), 0.0335 * np.sin(a) + 0.001
    k = np.clip((v - 0.10) / 0.90, 0, 1)
    z, y = z + (far_z - z) * k, y + (far_y - y) * k
    r = EYE_R - 0.0012 + 0.0046 * soft(0.0, 0.10, v)
    r = r - 0.0016 * np.exp(-((k - 0.40) / 0.085) ** 2) * soft(0.2, 0.7, np.sin(a))         # the fold of the upper lid
    over = np.sqrt(np.clip(r ** 2 - y ** 2 - z ** 2, 1e-7, None)) + EYE[0]
    shape = y.shape
    flat = np.stack([np.full(y.size, 0.17), (y + EYE[1]).ravel(), (z + EYE[2]).ravel()], -1).astype(np.float32)
    for _ in range(60):
        flat[:, 0] -= skull(flat) * 0.8
    t = soft(0.30, 0.92, k)
    x = np.maximum(over, 0) * (1 - t) + (flat[:, 0].reshape(shape) + 0.0006 * (1 - k)) * t
    return np.stack([x, y + EYE[1], z + EYE[2]], -1).astype(np.float32)


def on_face(y, z, over=0.0):
    p = np.stack([np.full(np.shape(y), 0.17), y, z], -1).astype(np.float32)
    for _ in range(80):
        p[..., 0] -= (skull(p) - over) * 0.8
    return p


def face_fine(at):
    pores = -np.abs(noise(at.p, 0.0016, 61)) * 0.00004
    lines = -np.exp(-((at.p[..., 1] - 1.415) / 0.008) ** 2) * soft(0.08, 0.095, at.p[..., 0]) * np.abs(np.sin(at.p[..., 2] * 2600)) * 0.00010
    return pores + lines


def face_paint(at):
    p, z = at.p, np.abs(at.p[..., 2])
    near = lambda x, y, zz, r: np.exp(-(((p - V(x, y, 0)) * V(1, 1, 0) + (z - zz)[..., None] * V(0, 0, 1)) ** 2).sum(-1) / r ** 2)
    c = full(tone(SKIN), at) * (1 + 0.05 * clouds(p, 0.03, 71))[..., None]
    c = mix(c, tone("#d9694c"), np.clip(near(0.070, 1.444, 0.052, 0.022) * 0.40 + near(0.114, 1.443, 0, 0.012) * 0.30 + near(-0.01, 1.46, 0.105, 0.025) * 0.4 + near(0.08, 1.396, 0, 0.016) * 0.12, 0, 1))
    dots = soft(0.60, 0.74, noise(p, 0.0046, 75)) * near(0.090, 1.455, 0.026, 0.026)
    c = mix(c, tone("#a85c34"), dots * 0.45)
    e = p * V(1, 1, 0) + z[..., None] * V(0, 0, 1) - EYE
    up = e[..., 1] - lid(e[..., 2], True)
    c = mix(c, tone("#b4694e"), np.exp(-((up - 0.004) / 0.006) ** 2) * soft(0.036, 0.018, np.abs(e[..., 2])) * soft(0.0, 0.01, e[..., 0]) * 0.50)
    lips = np.maximum(p[..., 1] - (1.4146 + 0.0082 * np.clip(1 - (z / 0.0210) ** 1.6, 0, 1) - 0.0022 * np.exp(-(z / 0.0032) ** 2) + 0.12 * z), (1.4146 - 0.0108 * np.clip(1 - (z / 0.0200) ** 2, 0, 1) + 0.12 * z) - p[..., 1])
    lips = soft(0.0009, -0.0009, lips) * soft(0.078, 0.086, p[..., 0]) * (z < 0.0210)
    c = mix(c, tone("#c9604f"), lips * 0.8)
    slit = np.exp(-((p[..., 1] - 1.4147 - 0.12 * z) / 0.0009) ** 2) * (z < 0.0215) * soft(0.08, 0.09, p[..., 0])
    c = mix(c, tone("#54201c"), np.clip(slit * 0.8 + near(0.1085, 1.4335, 0.0054, 0.0030) * 0.85, 0, 1))
    c = mix(c, tone("#4a221a"), soft(EYE_R + 0.0024, EYE_R + 0.0004, np.linalg.norm(e, axis=-1)) * soft(0, 0.01, e[..., 0]) * 0.9)
    c = mix(c, tone(HAIR) * 0.55, soft(1.595, 1.625, p[..., 1] + 0.35 * (0.07 - p[..., 0]).clip(0)) * 0.9)
    return c, 0.50 - 0.20 * lips - 0.06 * near(0.113, 1.443, 0, 0.02) + 0.03 * clouds(p, 0.01, 77), 0.0


def eye_paint(at):
    """v 0 is the middle of the pupil. Iris with rays, a dark ring round it, a soft shade under the lid, and one clear window of light."""
    r = at.v * np.pi * EYE_R
    a = at.u * 2 * np.pi
    high = (at.p[..., 1] - EYE[1])
    white = mix(full(tone("#f4efe8"), at), tone("#d8a090"), soft(0.020, 0.034, r) * 0.6)
    ring = np.stack([np.cos(a), np.sin(a)], -1)
    ray = clouds(np.concatenate([ring * 5.0, (r * 120)[..., None]], -1), 1.0, 81)
    iris = mix(full(tone("#7a3f10"), at), tone("#e2a03c"), np.clip(soft(0.0055, 0.0125, r) * 0.55 + ray * 0.45 + soft(0.004, -0.010, high) * 0.45, 0, 1))
    iris = mix(iris, tone("#2a1206"), soft(0.0128, 0.0152, r))
    c = mix(white, iris, soft(0.0158, 0.0147, r))
    c = mix(c, tone("#060304"), soft(0.0068, 0.0059, r))
    c = c * (1 - 0.55 * soft(0.008, 0.0195, high))[..., None]
    x, y = at.p[..., 2] - EYE[2] + 0.0056, high - 0.0070
    window = soft(0.0006, -0.0006, np.maximum(np.abs(x) - 0.0032, np.abs(y) - 0.0038)) * soft(0.00015, 0.0005, np.minimum(np.abs(x), np.abs(y) + 0.0002))
    return mix(c, tone("#ffffff"), window * 0.97), 0.10, 0.0


def tube(width, thick, end0=0.0, end1=0.0):
    """A flat tube along the path of the piece: half width and half thickness as functions of v; the picture of u goes round it."""
    def form(piece, u, v):
        s = np.clip(v, 0, 1)
        o, t, e, f = piece.path.at(s)
        a = 2 * np.pi * u + np.pi
        return (o + e * (np.cos(a) * thick(s))[..., None] + f * (np.sin(a) * width(s))[..., None]).astype(np.float32)
    return form


# ---------------------------------------------------------------- hair
CROWN = V(-0.020, 1.560, 0.0)


def bob(p):
    d = ball(p, (-0.020, 1.572, 0), (0.124, 0.122, 0.116))
    d = melt(d, ball(p, (-0.040, 1.470, 0), (0.092, 0.110, 0.112)), 0.06)
    return d


def on_bob(around, down, lift):
    """A place on the hair: around 0 is the front, 90 her side z+; down 0 is the top. Degrees."""
    a, t = np.radians(around), np.radians(down)
    d = np.stack([np.sin(t) * np.cos(a), np.cos(t), np.sin(t) * np.sin(a)], -1).astype(np.float32)
    r = np.full(len(d), 0.30, np.float32)
    for _ in range(80):
        r -= bob(CROWN + d * r[:, None]) * 0.8
    return CROWN + d * (r + lift)[:, None]


def strands(at, seed=0, many=26):
    a = at.u * 2 * np.pi
    q = np.stack([np.cos(a) * many / 6.3, np.sin(a) * many / 6.3, at.v * 1.6], -1)
    return clouds(q, 1.0, seed) + 0.5 * noise(q * V(3, 3, 1), 1.0, seed + 5)


def hair_paint(seed):
    def paint(at):
        s = strands(at, seed)
        c = full(tone(HAIR), at) * (1 + 0.10 * ((seed * 37 % 11) / 5 - 1))
        c = mix(c, tone("#f2bf5e"), np.clip(0.30 + 0.55 * s + 0.35 * soft(0.25, 1.0, at.v), 0, 1) * 0.75)
        c = mix(c, tone("#5c300e"), np.clip(soft(-0.1, -0.9, s) * 0.8 + soft(0.16, 0.0, at.v) * 0.5 + (1 - at.open) * 0.8, 0, 1) * 0.8)
        return c, 0.36 + 0.10 * s, 0.0
    return paint


def lock(name, around, down, wide, lift=(0.004, 0.010, 0.004), thick=0.0085, seed=0, bones=None, tip=0.10, mirror=False, net=(6, 12)):
    n = len(around)
    lifts = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(lift)), lift)
    path = Path(on_bob(np.array(around, float), np.array(down, float), lifts), away=CROWN)
    width = lambda s: wide * (0.45 + 0.55 * soft(0, 0.28, s)) * (tip + (1 - tip) * np.sqrt(np.clip(1 - soft(0.45, 1.0, s) ** 1.6, 0, 1)))
    thin = lambda s: thick * (0.5 + 0.5 * soft(0, 0.3, s)) * (0.25 + 0.75 * np.sqrt(np.clip(1 - soft(0.6, 1.0, s) ** 2, 0, 1)))
    return Piece(name, "hair", None, path, wide * 1.3, net, fine=lambda at: strands(at, seed) * 0.0007, paint=hair_paint(seed), bones=bones or only("head"), form=tube(width, thin), mirror=mirror, dense=0.8, round1=True)


def hangs(p, u, v):
    t = soft(1.50, 1.36, p[..., 1]) * soft(-0.04, -0.09, p[..., 0]) * 0.55
    return {"head": 1 - t, "mane_0": t}


def hair():
    edge = np.radians([168, 166, 132, 112, 96, 74, 62, 62, 78, 98, 114, 132, 166, 168])      # how far down the hair goes, once round from behind
    reach = lambda u: np.interp(u % 1.0, np.linspace(0, 1, len(edge)), edge)
    out = [Piece("cap", "hair", bob, Path([CROWN, CROWN + V(0, 0.01, 0)]), 0.26, (32, 14), fine=lambda at: strands(at, 3, 150) * 0.0008, paint=hair_paint(3), bones=hangs, reach=reach, hem=0.006, dense=0.55)]
    # the parting is on her side z+: from there waves go over the brow, the long ones to the other side, and frame the face
    L = (0.003, 0.013, 0.014, 0.010, 0.003)
    out += [lock("wave_1", [50, 30, 2, -24, -46, -62], [12, 38, 60, 76, 92, 112], 0.040, L, 0.012, 1),
            lock("wave_2", [54, 22, -14, -42, -62, -74], [10, 32, 54, 76, 100, 128], 0.042, tuple(k + 0.003 for k in L), 0.013, 2),
            lock("wave_3", [60, 4, -36, -62, -78, -88], [8, 30, 54, 82, 112, 140], 0.042, tuple(k + 0.004 for k in L), 0.013, 6),
            lock("wave_4", [46, 36, 36, 46, 58, 66], [14, 40, 62, 82, 104, 128], 0.036, L, 0.012, 4),
            lock("wave_5", [58, 52, 56, 66, 76, 84], [12, 36, 60, 86, 112, 138], 0.040, tuple(k + 0.003 for k in L), 0.013, 5),
            lock("wisp", [44, 14, -4, -14], [16, 44, 64, 82], 0.013, (0.010, 0.020, 0.018, 0.010), 0.007, 8, net=(5, 10))]
    for i, a in enumerate(np.linspace(84, 180, 6)):                      # her side, and round the back
        out.append(lock("side_n%d" % i, [70 + i * 9, a - 6, a, a + 2, a + 3], [10, 40, 78, 116, 146 - abs(i - 2) * 2], 0.042, (0.002, 0.013, 0.015, 0.003), 0.014, 10 + i, hangs))
    for i, a in enumerate(np.linspace(-84, -168, 6)):
        out.append(lock("side_f%d" % i, [40 - i * 34, a + 8, a, a - 2, a - 3], [10, 40, 78, 116, 146 - abs(i - 2) * 2], 0.042, (0.003, 0.014, 0.015, 0.003), 0.014, 20 + i, hangs))
    return out


# ---------------------------------------------------------------- clothes
def body(p):
    q = p * V(1, 1, 0) + np.abs(p) * V(0, 0, 1)
    d = ball(p, (-0.006, 1.215, 0), (0.090, 0.135, 0.122))
    d = melt(d, ball(q, (0.040, 1.205, 0.045), (0.052, 0.052, 0.050)), 0.05)
    d = melt(d, ball(p, (-0.002, 1.05, 0), (0.074, 0.13, 0.100)), 0.05)
    d = melt(d, ball(p, (-0.008, 0.945, 0), (0.096, 0.10, 0.132)), 0.06)
    d = melt(d, bone(q, (-0.012, 1.325, 0.03), (-0.010, 1.300, 0.108), 0.036, 0.044), 0.04)
    return d


def vest(p):
    low = np.maximum(0.96 - p[..., 1], 0)
    fold = 0.010 * np.sin(np.arctan2(p[..., 2], p[..., 0]) * 7 + 0.6) * soft(0.94, 0.78, p[..., 1])
    flare = np.sqrt((p[..., 0] / (0.104 + low * 0.30)) ** 2 + (p[..., 2] / (0.142 + low * 0.26)) ** 2)
    cone = np.maximum((flare - 1) * 0.105 - fold, np.maximum(p[..., 1] - 0.99, 0.68 - p[..., 1]))
    return melt(body(p) - 0.012, cone, 0.03) - 0.0025 * clouds(p, 0.07, 90)


def vest_fine(at):
    p = at.p
    front = p[..., 0] > 0
    x = np.abs(p[..., 2]) + (~front) * 1.0
    lip = 0.0016 * soft(0.021, 0.018, x) - 0.0030 * np.exp(-(x / 0.0016) ** 2)
    end = at.long - at.y
    rim = 0.0014 * soft(0.016, 0.013, np.minimum(end, at.y + 0.003))
    panel = -0.0022 * np.exp(-((np.abs(at.x) - at.round * 0.155 - 0.02 * np.sin(p[..., 1] * 9)) / 0.0014) ** 2) * soft(0.93, 0.97, p[..., 1])
    at.thread = np.clip(seam(at, end - 0.0095) + seam(at, at.y - 0.007), 0, 1)
    up = at.y[..., None] * V(1, 0) + x[..., None] * V(0, 1)
    at.thread = np.clip(at.thread + np.exp(-((x - 0.0135) / 0.0010) ** 2) * soft(0.3, 0.42, 1 - np.abs((at.y / 0.0085) % 1 - 0.5) * 1.84), 0, 1)
    return leather_fine(at, 1.3) + lip + rim + panel + at.thread * 0.0008


def threaded(paint, thread="#d9b06a"):
    def of(at):
        c, r, m = paint(at)
        return mix(c, tone(thread) * (0.6 + 0.4 * at.open[..., None]), at.thread * 0.9), r + 0.2 * at.thread, m
    return of


def strap_fine(edge=0.006):
    def of(at):
        e = np.minimum(at.y, at.long - at.y)
        at.thread = seam(at, e - edge)
        return leather_fine(at, 0.8) + 0.0012 * soft(0.0, 0.003, e) + at.thread * 0.0006
    return of


def quilt(many, step):
    def of(at):
        a, b = at.u * many + at.y / step, at.u * many - at.y / step
        puff = np.sqrt(np.abs(np.sin(np.pi * a) * np.sin(np.pi * b)) + 1e-4)
        at.thread = soft(0.16, 0.05, puff) * soft(0.2, 0.5, np.abs(np.sin(at.y / 0.0032 * np.pi)))
        return 0.0034 * puff + cloth_fine(at)
    return of


def folds(d, p, much, size, seed):
    return d - much * clouds(p * V(1, 0.45, 1), size, seed)


def sleeve(p):
    d = melt(way(p, [SHOULDER, ELBOW, WRIST], [0.050, 0.043, 0.035]), ball(p, (-0.010, 1.292, 0.128), 0.055), 0.03)
    return d - 0.0055 * np.sin((p[..., 1] - 1.09) * 150 + 2 * noise(p, 0.05, 4)) * np.exp(-((p[..., 1] - 1.10) / 0.05) ** 2)


def limb(p, more):
    return way(p, [SHOULDER, ELBOW, WRIST], [0.050 + more, 0.044 + more, 0.036 + more])


along_arm = lambda t: tuple(np.add(ELBOW, np.multiply(a2, t))) if t >= 0 else tuple(np.add(ELBOW, np.multiply(a1, t)))


def trousers(p):
    q = p * V(1, 1, 0) + np.abs(p) * V(0, 0, 1)
    d = way(q, [HIP, (0.012, 0.70, 0.075), KNEE, (0.0, 0.36, 0.080)], [0.082, 0.068, 0.052, 0.050])
    d = melt(d, ball(p, (-0.010, 0.93, 0), (0.092, 0.085, 0.128)), 0.05)
    bends = np.exp(-((p[..., 1] - 0.50) / 0.05) ** 2) + 0.8 * np.exp(-((p[..., 1] - 0.40) / 0.035) ** 2)
    d = d - 0.0050 * bends * np.sin(p[..., 1] * 170 + 3 * noise(p, 0.06, 7)) - 0.004 * clouds(p, 0.09, 9)
    return np.maximum(d, -0.003 - p[..., 2])           # a leg must not see the other one: its rays would catch it


def shaft(p):
    d = way(p, [(0.004, 0.43, 0.080), (-0.004, 0.30, 0.081), (-0.010, 0.13, 0.082), (-0.008, 0.05, 0.082)], [0.066, 0.061, 0.045, 0.045])
    return d - 0.0045 * np.exp(-((p[..., 1] - 0.14) / 0.045) ** 2) * np.sin(p[..., 1] * 190 + 2 * noise(p, 0.05, 12))


def foot(p):
    d = way(p, [(-0.040, 0.050, 0.081), (0.030, 0.052, 0.083), (0.100, 0.036, 0.086)], [0.040, 0.043, 0.036])
    d = melt(d, bone(p, (-0.012, 0.13, 0.082), (0.02, 0.07, 0.082), 0.042, 0.038), 0.03)
    return np.maximum(d, 0.014 - p[..., 1])


def sole(p):
    x = p[..., 0]
    wide = 0.041 + 0.006 * np.sin((x + 0.03) * 20)
    d = np.sqrt((np.maximum(np.abs(x - 0.030) - 0.070, 0)) ** 2 + (p[..., 2] - 0.084) ** 2) - wide
    heel = 0.006 * soft(-0.01, -0.02, x)
    return keep(d, np.abs(p[..., 1] - 0.011 - heel / 2) - 0.010 - heel / 2, 0.004)


def fist(p):
    d = box(p, (-0.004, 0.872, 0.382), (0.036, 0.034, 0.018), 0.016)
    return melt(d, bone(p, WRIST, (-0.006, 0.88, 0.376), 0.030, 0.030), 0.02)


def finger(i, x):
    """One finger, bent round a grip that lies along x."""
    a = np.radians(np.linspace(35, 285, 7))
    r = 0.0265 + 0.001 * (i % 2)
    pts = np.stack([np.full(7, x), 0.850 + r * np.sin(a), 0.396 + r * np.cos(a)], 1)
    return Piece("finger_%d" % i, "cloth", lambda p: way(p, pts, [0.0112, 0.0114, 0.0112, 0.011, 0.0108, 0.0104, 0.0098]), Path(pts, front=(0, 1, 0.3)), 0.017, (6, 8), fine=leather_fine,
        paint=lambda at: leather(at, STRAP, 0.06), bones=only("hand_n"), round0=True, round1=True, mirror=True, dense=0.6)


def thumb():
    pts = [(0.020, 0.885, 0.372), (0.040, 0.868, 0.388), (0.046, 0.845, 0.408)]
    return Piece("thumb", "cloth", lambda p: way(p, pts, [0.016, 0.0135, 0.0115]), Path(pts, front=(0, 1, 0)), 0.022, (6, 6), fine=leather_fine, paint=lambda at: leather(at, STRAP, 0.06), bones=only("hand_n"), round0=True, round1=True, mirror=True, dense=0.6)


def scarf(y, x, tilt, thick, seed):
    a = np.linspace(0, 2 * np.pi, 25) + np.pi          # it closes behind
    pts = np.stack([x + 0.080 * np.cos(a), y - tilt * np.cos(a), 0.078 * np.sin(a)], 1)
    ripple = lambda s, a_: 1 + 0.13 * np.sin(a_ * 5 + s * 20 + seed) + 0.09 * np.sin(a_ * 9 - s * 31)
    def form(piece, u, v):
        o, t, e, f = piece.path.at(v % 1.0 if np.ndim(v) else v)
        b = 2 * np.pi * u
        r = thick * ripple(v % 1.0, b)
        return (o + e * (np.cos(b) * r * 0.80)[..., None] + f * (np.sin(b) * r)[..., None]).astype(np.float32)
    return Piece("scarf_%d" % seed, "cloth", None, Path(pts, front=(1, 0, 0), bend=False, away=(x, y, 0)), thick * 1.4, (10, 24), fine=lambda at: cloth_fine(at, 0.0024) + 0.0016 * np.abs(noise(at.xy * V(1, 0.22), 0.008, 14)),
        paint=lambda at: cloth(at, RED, "#d2472f"), bones=neck, form=form, dense=0.8)


def tail(name, z, bones, long, seed):
    pts = [(-0.098, 1.375, z * 0.6), (-0.122, 1.34, z), (-0.134, 1.25, z * 1.1), (-0.138, 1.35 - long * 0.7, z), (-0.142, 1.35 - long, z * 1.2)]
    joints = {n: 1.35 - i * (0.15 if len(bones) > 3 else 0.13) for i, n in enumerate(bones)}
    def of(p, u, v):
        out, y = {}, p[..., 1]
        ys = list(joints.values())
        for i, n in enumerate(bones):
            up = 1.0 if i == 0 else soft(ys[i] + 0.05, ys[i] - 0.05, y)
            down = 0.0 if i == len(bones) - 1 else soft(ys[i + 1] + 0.05, ys[i + 1] - 0.05, y)
            out[n] = up - down if i else 1 - down
        return out
    return Piece(name, "cloth", None, Path(pts, front=(-1, 0, 0)), 0.05, (8, 16), fine=lambda at: cloth_fine(at, 0.0024) + 0.0014 * np.abs(noise(at.xy * V(1, 0.15), 0.008, seed)), paint=lambda at: cloth(at, RED, "#d2472f"),
        bones=of, form=tube(lambda s: 0.022 + 0.014 * soft(0, 1, s), lambda s: 0.0065 - 0.003 * s), dense=0.7)


def studs(at, y, step, r, high):
    """Round heads in a row along the line y: how high they stand."""
    n = max(round(at.round / step), 1)
    x = ((at.u * n) % 1 - 0.5) * at.round / n
    d = np.hypot(x, y)
    return high * np.sqrt(np.clip(1 - (d / r) ** 2, 0, 1)), soft(r * 1.15, r * 0.9, d)


def plate(name, at_, to, r, reach, seed):
    middle = V(*at_)
    far = max(np.atleast_1d(r)) + 0.03
    def fine(at):
        e = at.long - at.y
        at.rim = soft(0.0095, 0.0080, e)
        bumps, at.stud = studs(at, e - 0.0150, 0.030, 0.0034, 0.0020)
        return hammered(at) * (1 - at.rim) + 0.0016 * at.rim + bumps - 0.0010 * np.exp(-((e - 0.0105) / 0.0009) ** 2)
    return Piece(name, "metal", lambda p: ball(p, at_, r), Path([middle, middle + norm(V(*to)) * 0.01]), far, (22, 6), fine=fine, paint=lambda at: both(metal(at, STEEL, 0.24), metal(at, BRASS, 0.30), np.clip(at.rim + at.stud, 0, 1)),
        bones=lambda p, u, v: {"upper_n": np.full(p.shape[:-1], 0.7), "trunk": np.full(p.shape[:-1], 0.3)}, reach=lambda u: np.full(np.shape(u), np.radians(reach)), hem=0.0035, dense=1.25)


def knob(name, at_, r, stuff=BRASS, bones=only("trunk"), mirror=False, half=None):
    d = (lambda p: ball(p, at_, r)) if half is None else (lambda p: box(p, at_, half, 0.004))
    return Piece(name, "metal", d, Path([V(*at_) - V(0, 0.0005, 0), V(*at_) + V(0, 0.0005, 0)]), max(np.max(r), 0 if half is None else np.linalg.norm(half)) * 1.4, (8, 5), fine=lambda at: hammered(at) * 0.4, paint=lambda at: metal(at, stuff, 0.26), bones=bones, round0=True, round1=True, mirror=mirror, dense=0.8)


def blade(piece, u, v):
    s = np.clip(v, 0, 1)
    o, t, e, f = piece.path.at(s)
    a = 2 * np.pi * u + np.pi
    c, d = np.cos(a), np.sin(a)
    k = 1 / (np.abs(c) + np.abs(d))
    high = (0.021 + 0.012 * np.sin(np.pi * s ** 1.5)) * np.sqrt(np.clip(1 - soft(0.80, 1.0, s) ** 1.5, 0, 1)) + 0.0006
    thin = 0.0052 * (1 - 0.55 * s) * np.clip(high / 0.02, 0.1, 1)
    return (o + e * (c * k * high)[..., None] + f * (d * k * thin)[..., None]).astype(np.float32)


def blade_fine(at):
    side = np.abs(np.sin(2 * np.pi * at.u))
    return -0.0011 * np.exp(-((side - 0.92) / 0.10) ** 2) * soft(0.02, 0.06, at.v) * soft(0.72, 0.62, at.v) + hammered(at) * 0.12


def pieces():
    out = [
        Piece("face", "skin", face, Path([(-0.014, 1.30, 0), (-0.004, 1.40, 0), (0.006, 1.47, 0), (-0.008, 1.560, 0)]), 0.135, (52, 42), fine=face_fine, paint=face_paint, bones=neck, round1=True, dense=2.3, density=close_to_face),
        Piece("eye", "eye", lambda p: ball(p, EYE, EYE_R), Path([EYE, EYE - norm(V(1.0, -0.02, 0.05)) * 0.0004], front=(0, 1, 0)), 0.037, (18, 9), paint=eye_paint, bones=only("head"), round0=True, round1=True, mirror=True, dense=2.6),
        Piece("lids", "skin", None, Path([EYE - V(0.001, 0, 0), EYE], front=(0, 1, 0)), 0.04, (28, 8), fine=face_fine, paint=face_paint, bones=only("head"), form=lids, mirror=True, dense=2.3),
        Piece("ear", "skin", lambda p: carve(ball(p, (-0.012, 1.468, 0.093), (0.019, 0.031, 0.012)), ball(p, (-0.007, 1.468, 0.106), (0.011, 0.020, 0.008)), 0.005), Path([(-0.012, 1.455, 0.090), (-0.012, 1.480, 0.090)]), 0.036, (14, 12), fine=face_fine,
              paint=lambda at: (mix(full(tone(SKIN), at), tone("#c9583f"), 0.25 + 0.5 * (1 - at.open)), 0.5, 0.0), bones=only("head"), round0=True, round1=True, mirror=True)]
    z = np.linspace(-WIDE + 0.001, WIDE + 0.0035, 11)
    up = lid(np.clip(z, -WIDE + 0.0004, WIDE - 0.0004), True) + soft(0.018, 0.0297, z) * 0.0032
    x = np.sqrt(np.clip((EYE_R + 0.0034) ** 2 - up ** 2 - z ** 2, 1e-5, None))
    out.append(Piece("lash", "hair", None, Path(np.stack([EYE[0] + x, EYE[1] + up, EYE[2] + z], 1), away=EYE), 0.004, (6, 18), paint=lambda at: (full(tone("#1c0d0a"), at), 0.55, 0.0), bones=only("head"), form=tube(lambda s: 0.0010 + 0.0019 * soft(0, 0.8, s) * soft(1.02, 0.86, s), lambda s: 0.0036 * soft(-0.05, 0.4, s) * soft(1.02, 0.86, s) + 0.0004), mirror=True, dense=0.8))
    by, bz = np.array([1.5150, 1.5205, 1.5240, 1.5225, 1.5150]), np.array([0.0150, 0.0275, 0.0405, 0.0535, 0.0650])
    out.append(Piece("brow", "hair", None, Path(on_face(by, bz, 0.0006), away=(0, 1.50, 0.02)), 0.006, (8, 14), fine=lambda at: 0.0005 * noise(at.xy @ np.array([[1, 0.5], [0, 0.25]]), 0.0009, 5), paint=lambda at: (full(tone("#8f561c"), at) * (1 + 0.5 * noise(at.xy @ np.array([[1, 0.5], [0, 0.25]]), 0.0009, 5))[..., None], 0.6, 0.0),
        bones=only("head"), form=tube(lambda s: 0.0040 * soft(-0.25, 0.25, s) * soft(1.05, 0.35, s) + 0.0005, lambda s: 0.0021 * soft(1.1, 0.5, s) + 0.0003), mirror=True))
    out += hair()
    blue = lambda many, step: dict(fine=quilt(many, step), paint=threaded(lambda at: cloth(at, BLUE, "#3f6aa8"), "#6d92c8"))
    leg_paint = lambda at: cloth(at, WOOL, "#4b4a5a")
    out += [
        Piece("sleeve", "cloth", sleeve, Path([(-0.008, 1.312, 0.088), SHOULDER, ELBOW, WRIST], front=(1, 0, 0)), 0.085, (16, 20), bones=arm, mirror=True, hem=0.004, **blue(8, 0.034)),
        Piece("collar", "cloth", lambda p: bone(p, (-0.014, 1.31, 0), (-0.010, 1.40, 0), 0.066, 0.060), Path([(-0.014, 1.325, 0), (-0.010, 1.385, 0)]), 0.09, (24, 5), bones=neck, hem=0.006, dense=0.6, **blue(14, 0.034)),
        Piece("vest", "cloth", vest, Path([(-0.010, 1.352, 0), (-0.006, 1.20, 0), (0.0, 1.0, 0), (0.0, 0.70, 0)], front=(1, 0, 0)), 0.27, (36, 22), fine=vest_fine, paint=threaded(lambda at: leather(at, VEST, 0.05)), bones=skirt, hem=0.005,
              trim=lambda u: 0.93 - 0.16 * np.exp(-((u - 0.5) / 0.050) ** 2) - 0.10 * np.exp(-((np.abs(u - 0.5) - 0.25) / 0.035) ** 2), dense=1.15),
        Piece("belt", "cloth", lambda p: vest(p) - 0.0065, Path([(0, 0.998, 0), (0, 0.956, 0)]), 0.20, (32, 2), fine=strap_fine(), paint=threaded(lambda at: leather(at, STRAP, 0.08)), bones=only("trunk"), hem=0.006, dense=1.2),
        Piece("strap", "cloth", lambda p: melt(vest(p) - 0.0065, body(p) - 0.018, 0.01), Path([V(-0.004, 1.155, 0.004) - norm(V(0.05, 0.62, -0.60)) * 0.017, V(-0.004, 1.155, 0.004) + norm(V(0.05, 0.62, -0.60)) * 0.017], front=(1, 0, 0)), 0.26, (40, 2), fine=strap_fine(), paint=threaded(lambda at: leather(at, STRAP, 0.08)), bones=only("trunk"), hem=0.006, dense=1.2),
        Piece("trousers", "cloth", trousers, Path([(0, 0.985, 0.030), (0.004, 0.86, 0.066), (0.012, 0.70, 0.075), KNEE, (0.0, 0.36, 0.080)]), 0.16, (16, 20), fine=cloth_fine, paint=leg_paint, bones=leg, mirror=True, dense=0.75),
        Piece("shaft", "cloth", shaft, Path([(0.004, 0.425, 0.080), (-0.004, 0.30, 0.081), (-0.010, 0.13, 0.082), (-0.008, 0.055, 0.082)]), 0.10, (14, 12), fine=leather_fine, paint=lambda at: leather(at, BOOT, 0.10), bones=leg, mirror=True, hem=0.006, dense=0.9),
        Piece("cuff", "cloth", lambda p: bone(p, (0.003, 0.445, 0.080), (0.001, 0.355, 0.081), 0.070, 0.079), Path([(0.003, 0.440, 0.080), (0.001, 0.372, 0.081)]), 0.11, (18, 3), fine=strap_fine(0.007), paint=threaded(lambda at: leather(at, VEST, 0.04)), bones=leg, mirror=True, hem=0.006, dense=0.9, trim=lambda u: 1.0 - 0.28 * np.exp(-((u % 1 - 0.0) / 0.05) ** 2) - 0.28 * np.exp(-((u % 1 - 1.0) / 0.05) ** 2)),
        Piece("foot", "cloth", foot, Path([(-0.040, 0.054, 0.081), (0.030, 0.056, 0.083), (0.100, 0.040, 0.086)], front=(0, 1, 0)), 0.095, (14, 12), fine=leather_fine, paint=lambda at: leather(at, BOOT, 0.12), bones=only("foot_n"), round0=True, round1=True, mirror=True, dense=0.9),
        Piece("sole", "cloth", sole, Path([(0.029, 0.0105, 0.084), (0.031, 0.0105, 0.084)], front=(0, 1, 0)), 0.14, (18, 6), fine=leather_fine, paint=lambda at: leather(at, "#2a1c14", -0.1), bones=only("foot_n"), round0=True, round1=True, mirror=True, dense=0.45),
        Piece("bracer", "cloth", lambda p: limb(p, 0.0075) - 0.002 * soft(0.30, 0.24, np.abs((p @ norm(V(*a2))) - (V(*along_arm(0.55)) @ norm(V(*a2)))) * 5), Path([along_arm(0.22), along_arm(0.90)], front=(1, 0, 0)), 0.075, (16, 4), fine=strap_fine(0.008), paint=threaded(lambda at: leather(at, VEST, 0.08)), bones=arm, mirror=True, hem=0.005, dense=1.1),
        Piece("tie_1", "cloth", lambda p: limb(p, 0.0135), Path([along_arm(0.34), along_arm(0.42)], front=(1, 0, 0)), 0.08, (14, 1), fine=strap_fine(0.004), paint=threaded(lambda at: leather(at, STRAP, 0.08)), bones=arm, mirror=True, hem=0.005, dense=0.8),
        Piece("tie_2", "cloth", lambda p: limb(p, 0.0135), Path([along_arm(0.68), along_arm(0.76)], front=(1, 0, 0)), 0.08, (14, 1), fine=strap_fine(0.004), paint=threaded(lambda at: leather(at, STRAP, 0.08)), bones=arm, mirror=True, hem=0.005, dense=0.8),
        Piece("roll", "cloth", lambda p: limb(p, 0.012), Path([along_arm(-0.90), along_arm(-0.80)], front=(1, 0, 0)), 0.09, (16, 1), fine=strap_fine(0.005), paint=threaded(lambda at: leather(at, VEST, 0.05)), bones=arm, mirror=True, hem=0.006, dense=0.8),
        Piece("palm", "cloth", fist, Path([WRIST, (-0.004, 0.866, 0.384)], front=(1, 0, 0)), 0.065, (12, 6), fine=leather_fine, paint=lambda at: leather(at, STRAP, 0.06), bones=arm, round1=True, mirror=True, dense=0.7),
        thumb()] + [finger(i, x) for i, x in enumerate((-0.0345, -0.0135, 0.0075, 0.0285))]
    out += [scarf(1.352, 0.006, 0.016, 0.031, 1), scarf(1.374, 0.000, 0.012, 0.024, 2), tail("tail_1", 0.035, ["sash_0", "sash_1", "sash_2", "sash_3"], 0.46, 41), tail("tail_2", -0.040, ["sash_end_0", "sash_end_1", "sash_end_2"], 0.32, 43),
        plate("plate_1", (-0.008, 1.292, 0.132), (0, 0.80, 0.60), (0.080, 0.076, 0.078), 74, 1), plate("plate_2", (-0.008, 1.262, 0.146), (0, 0.45, 0.89), (0.076, 0.074, 0.072), 80, 2), plate("plate_3", (-0.008, 1.228, 0.162), (0, 0.25, 0.97), (0.070, 0.070, 0.064), 84, 3)]
    out += [knob("buckle", (0.1175, 0.977, 0), 0.026, half=(0.008, 0.026, 0.030)), knob("pin", (0.127, 0.977, 0.0), 0.02, STEEL, half=(0.004, 0.0035, 0.024))]
    for i, y in enumerate((1.29, 1.235, 1.18, 1.125, 1.07)):
        x = 0.2
        for _ in range(60):
            x -= float(vest(np.array([[x, y, 0.012]], np.float32))[0]) * 0.8
        out.append(knob("button_%d" % i, (x + 0.001, y, 0.012), (0.0045, 0.0075, 0.0075)))
    out.append(Piece("pouch", "cloth", lambda p: melt(box(p, (0.030, 0.915, -0.150), (0.038, 0.042, 0.022), 0.014), box(p, (0.030, 0.940, -0.156), (0.041, 0.022, 0.024), 0.012), 0.003), Path([(0.030, 0.900, -0.150), (0.030, 0.932, -0.150)]), 0.066, (18, 12), fine=leather_fine, paint=lambda at: leather(at, VEST, 0.02), bones=only("trunk"), round0=True, round1=True))
    out.append(knob("clasp", (0.030, 0.922, -0.181), (0.007, 0.009, 0.004)))
    sword = only("weapon")
    out += [
        Piece("blade", "metal", None, Path([(0.075, 0.850, 0.396), (0.30, 0.852, 0.396), (0.55, 0.900, 0.396), (0.78, 0.995, 0.396), (0.985, 1.135, 0.396)], front=(0, 1, 0)), 0.04, (8, 22), fine=blade_fine, paint=lambda at: metal(at, "#c6ced8", 0.20), bones=sword, form=blade, dense=0.9),
        Piece("grip", "cloth", lambda p: bone(p, (-0.075, 0.850, 0.396), (0.062, 0.850, 0.396), 0.0145, 0.0135) - 0.0014 * np.sin(p[..., 0] * 520 + np.arctan2(p[..., 1] - 0.85, p[..., 2] - 0.396)), Path([(-0.072, 0.850, 0.396), (0.060, 0.850, 0.396)], front=(0, 1, 0)), 0.03, (12, 10), fine=leather_fine, paint=lambda at: leather(at, "#5a1c18", 0.05), bones=sword, dense=0.7),
        Piece("guard", "metal", lambda p: ball(p, (0.068, 0.850, 0.396), (0.009, 0.040, 0.034)), Path([(0.0675, 0.850, 0.396), (0.0685, 0.850, 0.396)], front=(0, 1, 0)), 0.05, (18, 8), fine=hammered, paint=lambda at: metal(at, BRASS, 0.26), bones=sword, round0=True, round1=True),
        Piece("bow", "metal", None, Path([(0.066, 0.818, 0.396), (0.030, 0.796, 0.398), (-0.030, 0.797, 0.398), (-0.072, 0.822, 0.397), (-0.082, 0.846, 0.396)], front=(0, -1, 0)), 0.012, (8, 14), fine=lambda at: hammered(at) * 0.5, paint=lambda at: metal(at, BRASS, 0.28), bones=sword, form=tube(lambda s: 0.0070 - 0.002 * s, lambda s: 0.0032 + 0 * s)),
        knob("pommel", (-0.086, 0.852, 0.396), (0.013, 0.0165, 0.0165), BRASS, sword)]
    return out


def close_to_face(us, vs):
    """Rings and lines lie closer together where eyes, nose and mouth are."""
    def bend(t, spots):
        x = np.linspace(0, 1, 2001)
        w = 0.55 + sum(k * np.exp(-((x - at) / r) ** 2) for at, r, k in spots)
        c = np.concatenate([[0], np.cumsum((w[1:] + w[:-1]) / 2)])
        return np.interp(t, c / c[-1], x)
    return bend(us, [(0.5, 0.05, 1.6), (0.43, 0.035, 1.3), (0.57, 0.035, 1.3)]), bend(vs, [(0.45, 0.10, 2.2), (0.35, 0.05, 1.8)])
