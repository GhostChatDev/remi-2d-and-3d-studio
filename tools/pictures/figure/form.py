# A person in clay: every form by formula, sized in metres, standing with arms a little out. x ahead, y to the side (-y: his right hand), z up.
import math

import numpy as np

from clay import ball, bone, box, bump, carve, common, grid, lock, melt, skin, way

A = math.radians(30)


def frame(p):
    """Where the joints are."""
    b, tall = p.get("broad", 1.0), p.get("tall", 1.0)
    j = {"pelvis": [0, 0, 0.93], "waist": [0, 0, 1.05], "neck": [-0.014, 0, 1.335], "head": [-0.008, 0, 1.43], "crown": [-0.01, 0, 1.64]}
    for s, y in (("n", -1), ("f", 1)):
        sh = np.array([-0.008, y * (0.118 if p.get("soft") else 0.138) * b, 1.292])
        d = np.array([0.0, y * math.sin(A), -math.cos(A)])
        j |= {"shoulder_" + s: sh, "elbow_" + s: sh + d * 0.232, "wrist_" + s: sh + d * 0.445, "fist_" + s: sh + d * 0.515,
              "hip_" + s: [0.0, y * 0.068 * b, 0.90], "knee_" + s: [0.008, y * 0.076 * b, 0.495], "ankle_" + s: [-0.012, y * 0.082 * b, 0.085], "toe_" + s: [0.10, y * 0.09 * b, 0.03]}
    return {k: np.asarray(v, float) for k, v in j.items()}


def bare(q):
    """A small face without nose and mouth: a round skull, soft cheeks, a jaw that runs to a fine chin."""
    d = ball(q, [-0.016, 0, 1.537], [0.098, 0.085, 0.097])
    d = melt(d, ball(q, [0.012, 0, 1.480], [0.079, 0.071, 0.062]), 0.030)
    for y in (-1, 1):
        d = melt(d, bone(q, [-0.022, y * 0.050, 1.466], [0.050, y * 0.007, 1.4035], 0.020, 0.0110), 0.030)      # the jaw
        d = melt(d, ball(q, [0.049, y * 0.031, 1.4500], [0.030, 0.026, 0.024]), 0.022)      # the cheek
    d = melt(d, ball(q, [0.050, 0, 1.4290], [0.0315, 0.0200, 0.0190]), 0.018)               # the mouth has something to lie on
    d = melt(d, ball(q, [0.0655, 0, 1.4015], [0.0120, 0.0105, 0.0095]), 0.014)
    for y in (-1, 1):
        d = carve(d, ball(q, [0.107, y * 0.036, 1.4720], [0.020, 0.026, 0.017]), 0.018)      # the eyes lie a little back
    return d


def ahead(z):
    """How far ahead the bare face is in its middle at this height."""
    x = np.linspace(0.03, 0.12, 400)
    return float(x[np.argmax(bare(np.stack([x, 0 * x, 0 * x + z], -1)) > 0)])


def head(q, p=None):
    d, n, u, l = bare(q), ahead(1.4440), ahead(1.4274), ahead(1.4220)
    d = melt(d, bone(q, [ahead(1.4640) - 0.0015, 0, 1.4640], [n + 0.0040, 0, 1.4452], 0.0010, 0.0030), 0.009)      # a nose that is only a hint
    d = melt(d, ball(q, [u - 0.0012, 0, 1.4276], [0.0030, 0.0085, 0.0019]), 0.004)
    return melt(d, ball(q, [l - 0.0010, 0, 1.4222], [0.0032, 0.0068, 0.0022]), 0.004)


def torso(q, p):
    b, soft = p.get("broad", 1.0), p.get("soft", False)
    d = ball(q, [-0.008, 0, 1.215], [0.076 if soft else 0.084, (0.098 if soft else 0.116) * b, 0.115])
    d = melt(d, ball(q, [0.0, 0, 1.075], [0.058 if soft else 0.066, (0.070 if soft else 0.092) * b, 0.13]), 0.05)
    d = melt(d, ball(q, [-0.006, 0, 0.935], [0.086, (0.124 if soft else 0.112) * b, 0.095]), 0.05)
    for y in (-1, 1):
        d = melt(d, bone(q, [-0.012, y * 0.02, 1.318], [-0.008, y * (0.118 if soft else 0.138) * b, 1.292], 0.034 if soft else 0.040, 0.036 if soft else 0.043), 0.045)
        if soft:
            d = melt(d, ball(q, [0.046, y * 0.040, 1.200], [0.034, 0.036, 0.036]), 0.028)
        else:
            d = melt(d, ball(q, [0.045, y * 0.05 * b, 1.225], [0.040, 0.055 * b, 0.045]), 0.03)
    return d


def neck(q):
    return bone(q, [-0.022, 0, 1.30], [-0.018, 0, 1.45], 0.037, 0.0315)


def arm(q, j, s, r=(0.040, 0.034, 0.026), more=0.0):
    return way(q, [j["shoulder_" + s], j["elbow_" + s], j["wrist_" + s]], [x + more for x in r])


def leg(q, j, s, more=0.0, soft=False):
    y = j["hip_" + s][1]
    d = way(q, [j["hip_" + s], j["knee_" + s], j["ankle_" + s]], [0.072 + more, 0.047 + more, 0.033 + more])
    return melt(d, bone(q, [-0.018, y * 1.08, 0.40], [-0.022, y * 1.12, 0.28], 0.044 + more, 0.036 + more), 0.03)      # the calf


def hand(q, j, s):
    """A fist that can hold a grip along x."""
    c, w = j["fist_" + s], j["wrist_" + s]
    d = (c - w) / np.linalg.norm(c - w)
    side = np.array([0.0, math.copysign(1, c[1]) * d[2] * -1, abs(d[1])])
    side /= np.linalg.norm(side)
    ahead = np.array([1.0, 0, 0])
    e = melt(bone(q, w - d * 0.01, w + d * 0.025, 0.023, 0.027), ball(q, c - d * 0.018, [0.033, 0.028, 0.036]), 0.02)
    for i in range(4):
        k = c + ahead * (0.026 - i * 0.0178)
        r = 0.0112 - 0.0009 * abs(i - 1)
        f = way(q, [k + side * 0.018 - d * 0.008, k + side * 0.023 + d * 0.020, k + side * 0.002 + d * 0.033, k - side * 0.018 + d * 0.020, k - side * 0.015 + d * 0.004], [r, r, r, r * 0.95, r * 0.85])
        e = melt(e, f, 0.005)
    t = way(q, [c + ahead * 0.022 - side * 0.012 - d * 0.03, c + ahead * 0.040 - side * 0.018 - d * 0.004, c + ahead * 0.030 - side * 0.030 + d * 0.014], [0.0125, 0.0115, 0.0095])
    return melt(e, t, 0.006)


def folds(q, at, wide, deep, many, tilt=0.0, turn=0.0):
    """Cloth that gathers: ridges round a place, stronger where it bends."""
    z = (q[..., 2] - at[2]) / wide
    a = np.arctan2(q[..., 1] - at[1], q[..., 0] - at[0])
    r = np.sin(z * many + tilt * np.sin(a + turn) * 2.2 + 0.9 * np.sin(2 * a + turn))
    return deep * np.exp(-z * z) * (np.maximum(r, -0.3) * (0.55 + 0.45 * np.cos(a - turn)))


def body(p, step=0.0048):
    """name -> (points, faces, material, bones that may move it)"""
    j, out, soft, b = frame(p), {}, p.get("soft", False), p.get("broad", 1.0)

    def make(name, low, high, f, colour, bones, fine=step):
        axes, q = grid(low, high, fine)
        spots, faces = skin(f(q), axes)
        out[name] = (spots, faces, colour, bones)
    make("face", [-0.13, -0.11, 1.36], [0.115, 0.11, 1.65], head, "skin", ["head"], 0.0030)
    make("ears", [-0.05, -0.105, 1.42], [0.03, 0.105, 1.52], lambda q: np.minimum(*(carve(ball(q, [-0.014, y * 0.082, 1.470], [0.019, 0.010, 0.030]), ball(q, [-0.006, y * 0.094, 1.472], [0.011, 0.008, 0.020]), 0.004) for y in (-1, 1))), "skin", ["head"], 0.0026)
    make("neck", [-0.08, -0.07, 1.27], [0.05, 0.07, 1.46], neck, "skin", ["trunk", "head"], 0.0045)
    make("shirt", [-0.12, -0.16, 0.93], [0.12, 0.16, 1.37], lambda q: common(torso(q, p) - 0.004 - folds(q, [0, 0, 1.06], 0.07, 0.004, 5.0, 0.6), q[..., 2] - 1.338 + 0.30 * np.maximum(q[..., 0], 0), 0.006), "shirt", ["trunk"])

    def trousers(q):
        d = torso(q, p) - 0.008
        d = np.maximum(d, q[..., 2] - 0.99)
        for s in "nf":
            e = leg(q, j, s, 0.003 if p.get("outfit") == "dress" else 0.014, soft) - (0.12 if p.get("outfit") == "dress" else 1.0) * ( folds(q, j["knee_" + s] + [0, 0, 0.03], 0.085, 0.0065, 5.2, 0.8, 0.4) + folds(q, j["knee_" + s] + [0, 0, -0.10], 0.07, 0.010, 5.5, 0.9, 2.0) + folds(q, j["hip_" + s] + [0, 0, -0.06], 0.09, 0.005, 4.0, 1.2, 0.0))
            d = melt(d, e, 0.022)
        return np.maximum(d, 0.33 - q[..., 2])
    make("trousers", [-0.15, -0.20, 0.32], [0.15, 0.20, 1.0], trousers, "legs", ["trunk", "thigh_n", "thigh_f", "shin_n", "shin_f"])
    for s, y in (("n", -1), ("f", 1)):
        k, a = j["knee_" + s], j["ankle_" + s]
        top = 0.375

        def boot(q):
            shaft = leg(q, j, s, 0.008 if p.get("outfit") == "dress" else 0.017) - folds(q, a + [0, 0, 0.055], 0.05, 0.006, 5.0, 0.7, 0.2)
            shaft = np.maximum(shaft, q[..., 2] - top + 0.10 * q[..., 0])
            return np.maximum(melt(shaft, foot(q, a, y), 0.035), 0.012 - q[..., 2])
        low, high = [-0.12, a[1] - 0.085, 0.0], [0.17, a[1] + 0.085, 0.42]
        make("boot_" + s, low, high, boot, "boots", ["shin_" + s, "foot_" + s], 0.0044)
        make("sole_" + s, [-0.12, a[1] - 0.085, -0.01], [0.17, a[1] + 0.085, 0.06], lambda q: np.maximum(np.maximum(foot(q, a, y) - 0.0045, q[..., 2] - np.where(q[..., 0] < 0.035, 0.030, 0.022)), 0.001 - q[..., 2]), "sole", ["foot_" + s], 0.004)
        make("cuff_" + s, [-0.12, k[1] - 0.10, 0.30], [0.12, k[1] + 0.10, 0.44], lambda q: common(carve(leg(q, j, s, 0.013 if p.get("outfit") == "dress" else 0.030), leg(q, j, s, 0.004 if p.get("outfit") == "dress" else 0.012), 0.004), np.abs(q[..., 2] - top + 0.10 * q[..., 0] + 0.012) - 0.026, 0.008), "trim", ["shin_" + s], 0.0040)
        make("hand_" + s, j["fist_" + s] - 0.085, j["fist_" + s] + 0.085, lambda q: hand(q, j, s), "skin", ["hand_" + s], 0.0032)

    def jacket(q, more):
        d = torso(q, p) - 0.016 - more - (folds(q, [0, 0, 1.07], 0.06, 0.007, 4.6, 0.8, 1.0) if more else 0)
        for s in "nf":
            e = arm(q, j, s, (0.046, 0.040, 0.041), 0.004 + more)
            if more:
                e = e - along(q, j, s, 0.0075)
            d = melt(d, e, 0.026)
        return d

    def coat(q):
        d = carve(jacket(q, 0.008), jacket(q, 0.0) + 0.006, 0.002)
        open_ = 0.010 + np.clip(q[..., 2] - 1.10, 0, 1) * 0.30                 # it stands open in a V
        d = np.where(q[..., 0] > -0.015, np.maximum(d, open_ - np.abs(q[..., 1])), d)
        d = np.maximum(d, 0.965 - q[..., 2])
        d = np.maximum(d, neck(q) * -1 + 0.012)
        for s in "nf":
            w, e = j["wrist_" + s], j["elbow_" + s]
            n = (w - e) / np.linalg.norm(w - e)
            d = np.where((q - w) @ n > -0.03, np.maximum(d, (q - w) @ n + 0.004), d)
        return d
    if p.get("outfit") == "dress":
        dress(p, j, make)
        return j, out
    reach = abs(j["fist_n"][1]) + 0.04
    make("coat", [-0.16, -reach, 0.84], [0.16, reach, 1.40], coat, "coat", ["trunk", "upper_n", "lower_n", "upper_f", "lower_f"], 0.0050)
    for s in "nf":
        w, e = j["wrist_" + s], j["elbow_" + s]
        n = (w - e) / np.linalg.norm(w - e)
        make("sleeve_" + s, w - 0.09, w + 0.09, lambda q: common(carve(bone(q, w - n * 0.075, w + n * 0.03, 0.050, 0.054), bone(q, w - n * 0.09, w + n * 0.05, 0.040, 0.044), 0.004), np.abs((q - w) @ n + 0.022) - 0.028, 0.008), "trim", ["lower_" + s], 0.0040)

    def tail(q):
        z = q[..., 2]
        t = np.clip((1.0 - z) / 0.50, 0, 1)
        x, y = q[..., 0] + 0.006, q[..., 1] / (1.30 * b - 0.18 * t)
        a, r = np.arctan2(y, x), np.hypot(x, y)
        want = 0.106 + 0.010 * np.minimum(t * 6, 1) + 0.075 * t ** 1.2 + (0.002 + 0.019 * t) * np.sin(a * 6 + 0.9 + t * 0.9) * np.where(np.abs(a) > 0.6, 1, 0.5)
        d = np.maximum((np.abs(r - want) - 0.0068) * 0.85, z - 0.966)
        d = np.maximum(d, (0.20 + 0.62 * t ** 0.8 - np.abs(a)) * r)                                   # open ahead, wider and wider
        d = np.where(t > 0.34, np.maximum(d, (0.05 * (t - 0.34) * 3 + 0.02 - np.abs(np.abs(a) - np.pi)) * r), d)      # a slit behind
        return np.maximum(d, 0.50 + 0.06 * np.cos(a) - z)
    if p.get("cape"):
        def cape(q):
            z = q[..., 2]
            t = np.clip((1.30 - z) / 0.78, 0, 1)
            a, r = np.arctan2(q[..., 1] / (1.35 * b - 0.25 * t), -q[..., 0] - 0.0), np.hypot(q[..., 1] / (1.35 * b - 0.25 * t), q[..., 0])
            want = 0.118 + 0.018 * np.minimum(t * 5, 1) + 0.105 * t ** 1.3 + 0.026 * t * np.sin(a * 7 + 0.5 + t)
            d = np.maximum((np.abs(r - want) - 0.0064) * 0.85, z - 1.325)
            return np.maximum(np.maximum(d, (np.abs(a) - 1.15 + 0.25 * t) * r), 0.50 + 0.03 * np.sin(a * 5) - z)
        make("cape", [-0.33, -0.36, 0.44], [0.12, 0.36, 1.34], cape, "lining", ["trunk", "tails_0", "tails_1"], 0.0050)
    if p.get("cape"):
        pass
    elif not p.get("skirt"):
        make("tails", [-0.27, -0.29, 0.44], [0.27, 0.29, 1.0], tail, "coat", ["trunk", "tails_0", "tails_1", "thigh_n", "thigh_f"], 0.0050)
    else:
        def skirt(q):
            z = q[..., 2]
            t = np.clip((1.0 - z) / 0.28, 0, 1)
            a, r = np.arctan2(q[..., 1] / (1.1 * b), q[..., 0]), np.hypot(q[..., 1] / (1.1 * b), q[..., 0])
            d = np.abs(r - 0.104 - 0.10 * t - 0.016 * t * np.sin(a * 11)) - 0.0042
            return np.maximum(np.maximum(d * 0.8, z - 0.985), 0.72 - z)
        make("skirt", [-0.27, -0.28, 0.70], [0.27, 0.28, 1.0], skirt, "coat", ["trunk", "thigh_n", "thigh_f"], 0.0048)
    make("belt", [-0.16, -0.19, 0.93], [0.16, 0.19, 1.03], lambda q: common(carve(torso(q, p) - 0.040, torso(q, p) - 0.018, 0.002), np.abs(q[..., 2] - 0.982) - 0.021, 0.006), "belt", ["trunk"], 0.0042)
    make("buckle", [0.06, -0.05, 0.94], [0.17, 0.05, 1.03], lambda q: carve(box(q, [0.116, 0, 0.982], [0.010, 0.028, 0.026], 0.006), box(q, [0.122, 0, 0.982], [0.012, 0.017, 0.015], 0.003), 0.002), "gold", ["trunk"], 0.0026)
    if p.get("scarf") is not None:
        def scarf(q):
            c = q - np.array([-0.012, 0, 1.352])
            a = np.arctan2(c[..., 1], c[..., 0])
            r, z = np.hypot(c[..., 0], c[..., 1] * 0.93), c[..., 2] + 0.022 * np.cos(a)
            tube = np.hypot((r - 0.070 - 0.006 * np.cos(a)) / 1.0, z / 1.25)
            swirl = np.arctan2(z, r - 0.070)
            return tube - 0.034 - 0.0045 * np.sin(4 * swirl + 2.0 * a + 0.8) - 0.0025 * np.sin(9 * a + 2 * swirl)
        make("scarf", [-0.15, -0.14, 1.27], [0.13, 0.14, 1.43], scarf, "scarf", ["trunk"], 0.0036)
    if p["hair"] == "hat":
        def hat(q):
            c = (q - np.array([-0.022, 0, 1.585])) @ np.array([[math.cos(0.14), 0, math.sin(0.14)], [0, 1, 0], [-math.sin(0.14), 0, math.cos(0.14)]])
            r, z = np.hypot(c[..., 0], c[..., 1]), c[..., 2]
            brim = (np.abs(z + 0.10 * r - 0.004 - 0.30 * np.maximum(r - 0.15, 0) ** 1.5 * np.cos(2 * np.arctan2(c[..., 1], c[..., 0]))) - 0.0062) * 0.9
            brim = np.maximum(brim, r - 0.225)
            tip = np.stack([c[..., 0] + 0.9 * np.maximum(z - 0.08, 0) ** 1.5, c[..., 1], z], -1)
            cone = bone(tip, [0, 0, -0.02], [0, 0, 0.215], 0.130, 0.010) - folds(tip, [0, 0, 0.10], 0.07, 0.007, 4.0, 1.0, 1.2)
            return melt(brim, np.maximum(cone, -0.012 - z), 0.018)
        make("hat", [-0.33, -0.26, 1.50], [0.24, 0.26, 1.90], hat, "straw", ["head"], 0.0046)
        make("band", [-0.17, -0.14, 1.55], [0.13, 0.14, 1.68], lambda q: np.maximum(np.abs(np.hypot(q[..., 0] + 0.028, q[..., 1]) - 0.130 + 0.45 * (q[..., 2] - 1.605)) - 0.008, np.abs(q[..., 2] - 1.612 - 0.14 * (q[..., 0] + 0.022)) - 0.013), "trim", ["head"], 0.0040)
    if p.get("plates"):
        for s, y in (("n", -1), ("f", 1)):
            c = j["shoulder_" + s] + [0, y * 0.012, 0.012]
            make("plate_" + s, c - 0.12, c + 0.12, lambda q: np.minimum(*(np.maximum(carve(ball(q, c + [0, y * i * 0.022, -i * 0.040], [0.080, 0.074, 0.072]), ball(q, c + [0, y * i * 0.022, -i * 0.040], [0.072, 0.066, 0.064]), 0.002), c[2] - 0.012 - i * 0.040 - q[..., 2]) for i in (0, 1))), "plate", ["upper_" + s], 0.0040)
    return j, out


def dress(p, j, make):
    """A close white dress with a high collar and a long embroidered panel before and behind, dark gloves up to over the elbow, a red shawl that hangs from both arms."""
    body_ = lambda q: torso(q, p)

    def white(q):
        d = body_(q) - 0.0075 - folds(q, [0, 0, 1.055], 0.055, 0.0035, 4.6, 0.7, 0.8)
        for y in (-1, 1):                                     # bare shoulders: it is cut in from the collar to under the arm
            d = np.maximum(d, (q[..., 2] - 1.315) + 1.25 * (np.abs(q[..., 1]) - 0.048))
        return np.maximum(np.maximum(d, q[..., 2] - 1.345), 0.86 - q[..., 2])
    make("dress", [-0.12, -0.17, 0.85], [0.13, 0.17, 1.36], white, "dress", ["trunk"], 0.0042)
    collar = lambda q, more: np.maximum(np.abs(neck(q) - 0.0055 - more) - 0.0040, np.abs(q[..., 2] - 1.360 - 0.12 * q[..., 0]) - 0.024)
    make("collar", [-0.08, -0.07, 1.31], [0.05, 0.07, 1.41], lambda q: collar(q, 0.0), "dress", ["trunk", "head"], 0.0032)
    make("collar_edge", [-0.08, -0.07, 1.31], [0.05, 0.07, 1.41], lambda q: np.maximum(collar(q, 0.0014), np.minimum(np.abs(q[..., 2] - 1.381 - 0.12 * q[..., 0]), np.abs(q[..., 2] - 1.339 - 0.12 * q[..., 0])) - 0.0032), "gold", ["trunk", "head"], 0.0026)
    make("yoke", [0.0, -0.10, 1.24], [0.12, 0.10, 1.345], lambda q: np.maximum(np.maximum(body_(q) - 0.0098, -(body_(q) - 0.004)), np.maximum(np.abs(q[..., 1]) + 0.9 * np.abs(q[..., 2] - 1.330) - 0.050, 1.262 + 0.9 * np.abs(q[..., 1]) - q[..., 2])), "panel", ["trunk"], 0.0032)

    def sheet(q, front, more=0.0):                            # how far the panel lies ahead, softly waved below
        z, y = q[..., 2], q[..., 1]
        t = np.clip((0.95 - z) / 0.42, 0, 1)
        x = (0.092 + 0.020 * t - 2.2 * y * y + 0.006 * t * np.sin(y * 55 + 1)) if front else -(0.098 + 0.020 * t - 2.2 * y * y + 0.006 * t * np.sin(y * 50))
        return np.abs(q[..., 0] - x) * 0.92 - 0.0045 - more, 0.070 + 0.010 * t, z, y
    for name, front in (("front", True), ("back", False)):
        low, high = ([0.02, -0.10, 0.50], [0.15, 0.10, 0.97]) if front else ([-0.15, -0.10, 0.50], [-0.02, 0.10, 0.97])
        bones = ["trunk", "thigh_n", "thigh_f"] if front else ["trunk", "tails_0", "tails_1"]

        def panel(q):
            d, wide, z, y = sheet(q, front)
            return np.maximum(np.maximum(d, np.abs(y) - wide), np.maximum(z - 0.955, 0.535 - z))

        def edge(q):
            d, wide, z, y = sheet(q, front, 0.0014)
            return np.maximum(np.maximum(d, np.maximum(np.abs(y) - wide - 0.001, 0.533 - z)), np.maximum(z - 0.955, np.minimum(wide - 0.0085 - np.abs(y), z - 0.5440)))

        def stitched(q):                                      # its picture: two rows of waves, and a branch that grows out of them
            d, wide, z, y = sheet(q, front, 0.0013)
            m = np.full(z.shape, 1.0)
            for k in range(5):
                c, up = -0.048 + 0.024 * k, 0.562
                for r_ in (0.0125, 0.0070):
                    m = np.minimum(m, np.where(z > up, np.abs(np.hypot(y - c, z - up) - r_) - 0.0016, 1.0))
            stem = np.abs(y - 0.022 * np.sin((z - 0.58) * 26)) * 0.85 - 0.0017
            m = np.minimum(m, np.maximum(stem, np.maximum(0.578 - z, z - 0.735)))
            for k in range(7):
                h = 0.598 + 0.021 * k
                c, s = 0.022 * math.sin((h - 0.58) * 26), 1 if k % 2 else -1
                u, v = (y - c - s * 0.012), (z - h - 0.006)
                a, b_ = u * 0.86 + v * 0.5 * s, v * 0.86 - u * 0.5 * s
                m = np.minimum(m, (np.sqrt((a / 0.0105) ** 2 + (b_ / 0.0042) ** 2) - 1) * 0.0042)
            m = np.minimum(m, np.hypot(y - 0.022 * math.sin(0.155 * 26), z - 0.742) - 0.0085)
            return np.maximum(d, np.maximum(m, np.abs(y) - wide + 0.012))
        make("panel_" + name, low, high, panel, "panel", bones, 0.0038)
        make("edge_" + name, low, high, edge, "gold", bones, 0.0034)
        make("stitch_" + name, low, high, stitched, "gold", bones, 0.0026)
    make("sash_belt", [-0.14, -0.17, 0.93], [0.15, 0.17, 1.03], lambda q: np.maximum(np.maximum(body_(q) - 0.0165 - 0.002 * np.sin(q[..., 2] * 420), 0.006 - body_(q)), np.abs(q[..., 2] - 0.978 + 0.10 * q[..., 1]) - 0.0165), "legs", ["trunk"], 0.0036)
    make("knot", [0.05, -0.12, 0.90], [0.14, 0.02, 1.04], lambda q: np.minimum(ball(q, [0.092, -0.048, 0.982], [0.013, 0.014, 0.013]), np.minimum(np.abs(np.linalg.norm((q - [0.092, -0.066, 0.990]) / [0.6, 1, 0.8], axis=-1) - 0.015) - 0.0042, np.abs(np.linalg.norm((q - [0.092, -0.030, 0.990]) / [0.6, 1, 0.8], axis=-1) - 0.015) - 0.0042)), "gold", ["trunk"], 0.0026)
    for s, y in (("n", -1), ("f", 1)):
        sh, e, w = j["shoulder_" + s], j["elbow_" + s], j["wrist_" + s]
        n = (w - sh) / np.linalg.norm(w - sh)
        slim = (0.0335, 0.0285, 0.0215)
        low, high = np.minimum(sh, w) - 0.075, np.maximum(sh, w) + 0.075
        make("arm_" + s, low, high, lambda q: np.maximum(melt(arm(q, j, s, slim), ball(q, sh + [0, -y * 0.006, -0.006], [0.036, 0.036, 0.038]), 0.02), (q - e) @ n + 0.01), "skin", ["trunk", "upper_" + s], 0.0042)
        make("glove_" + s, low, high, lambda q: np.maximum(np.maximum(arm(q, j, s, slim, 0.0042) - along(q, j, s, 0.0022), -((q - sh) @ n) + 0.118), (q - w) @ n - 0.022), "legs", ["upper_" + s, "lower_" + s], 0.0038)
        ring_ = sh + n * 0.105
        make("band_" + s, ring_ - 0.085, ring_ + 0.085, lambda q: np.hypot(np.linalg.norm((q - ring_) - ((q - ring_) @ n)[..., None] * n, axis=-1) - 0.043, ((q - ring_) @ n) / 1.35) - 0.0165 - 0.0030 * np.sin(np.arctan2((q - ring_) @ n, np.linalg.norm((q - ring_) - ((q - ring_) @ n)[..., None] * n, axis=-1) - 0.043) * 3 + np.arctan2(q[..., 0] - ring_[0], q[..., 1] - ring_[1]) * 2), "lining", ["upper_" + s], 0.0036)

    def shawl(q, inside):
        z = q[..., 2]
        t = np.clip((1.18 - z) / 0.70, 0, 1)
        flat = 1.55 - 0.30 * t
        a, r = np.arctan2(q[..., 1] / flat, -q[..., 0]), np.hypot(q[..., 1] / flat, q[..., 0])
        want = 0.118 + 0.125 * t ** 1.15 + (0.004 + 0.030 * t) * np.sin(a * 6 + 0.4 + t) - (0.0062 if inside else 0)
        d = np.maximum((np.abs(r - want) - 0.0052) * 0.85, z - 1.165 + 0.10 * np.cos(a * 1.4) ** 2)
        return np.maximum(np.maximum(d, (np.abs(a) - 1.36 + 0.42 * t) * r), 0.47 + 0.05 * np.cos(a * 2) + (0.012 if inside else 0) - z)
    for name, inside in (("shawl", False), ("shawl_in", True)):
        make(name, [-0.38, -0.42, 0.40], [0.13, 0.42, 1.19], lambda q: shawl(q, inside), "legs" if inside else "lining", ["upper_n", "upper_f", "tails_0", "tails_1"], 0.0050)
    for s, y in (("n", -1), ("f", 1)):                        # a gold band at the ankle
        a = j["ankle_" + s]
        make("anklet_" + s, a + [-0.075, -0.075, 0.03], a + [0.085, 0.075, 0.13], lambda q: np.minimum(np.maximum(np.abs(leg(q, j, s, 0.0205)) - 0.0035, np.abs(q[..., 2] - a[2] - 0.078 + 0.25 * q[..., 0]) - 0.0052), ball(q, a + [0.055, y * -0.012, 0.062], [0.010, 0.010, 0.012])), "gold", ["shin_" + s], 0.0028)


def foot(q, a, y):
    heel, ball_, toe = a + [-0.024, 0, -0.040], a + [0.048, y * 0.005, -0.050], a + [0.122, y * 0.010, -0.060]
    return melt(bone(q, heel, ball_, 0.041, 0.040), bone(q, ball_, toe, 0.040, 0.031, [1, 1.10, 1]), 0.02)


def along(q, j, s, deep):
    """Folds of a sleeve: round the elbow, and pushed together above the cuff."""
    a, e, w = j["shoulder_" + s], j["elbow_" + s], j["wrist_" + s]
    n = (w - a) / np.linalg.norm(w - a)
    z = (q - e) @ n
    ang = np.arctan2(q[..., 0] - e[0], (q - e) @ np.cross(n, [1.0, 0, 0]))
    r = np.sin(z * 95 + 1.3 * np.sin(ang + 0.6)) * np.exp(-(z / 0.055) ** 2) + 0.8 * np.sin(z * 110 + 1.5 * np.sin(ang - 1.0)) * np.exp(-((z - 0.15) / 0.05) ** 2)
    return deep * np.maximum(r, -0.35)


# --- hair -------------------------------------------------------------------------------------------------------------------------------

MIDDLE = np.array([-0.014, 0, 1.525])


def on_head(turn, up, off=0.0):
    """A place on the head: turn 0 ahead, 180 behind (degrees), up 90 at the crown."""
    a, u = math.radians(turn), math.radians(up)
    r = np.array([0.108, 0.095, 0.118]) + off
    return MIDDLE + r * np.array([math.cos(a) * math.cos(u), math.sin(a) * math.cos(u), math.sin(u)])


def hair(p):
    kind, rnd, out = p["hair"], np.random.default_rng(p.get("seed", 5)), []

    def cap(q):
        d = ball(q, MIDDLE, [0.106, 0.093, 0.115])
        d = np.maximum(d, -(ball(q, MIDDLE, [0.094, 0.082, 0.103])))
        front = q[..., 2] - 1.545 - 0.9 * np.maximum(0, -(q[..., 0] - 0.035)) * -1
        face = np.maximum(q[..., 0] - -0.004, 0) > 0
        d = np.where(face & (q[..., 2] < 1.548), np.maximum(d, np.minimum(1.0, (q[..., 0] + 0.004))), d)
        return np.maximum(d, 1.425 - q[..., 2])
    axes, q = grid([-0.14, -0.11, 1.41], [0.11, 0.11, 1.65], 0.0042)
    s, f = skin(cap(q), axes)
    out.append((s, f, "hair", ["head"]))
    add = lambda path, wide, deep=(0.010, 0.022, 0.018, 0.002), bones=("head",), c="hair", lean=0.0: out.append((*lock(path, wide, deep, MIDDLE - [0, 0, 0.02], lean=lean), c, list(bones)))
    j = lambda v, a: v + rnd.uniform(-a, a)
    long = kind in ("long", "hat")
    # the back, from low to high, each layer over the one below
    if kind in ("spiky", "short"):
        far = 1.0 if kind == "spiky" else 0.5
        for up, many, start, stop, reach, down in ((-16, 8, 86, 274, 0.050, 0.98), (4, 9, 82, 278, 0.074, 0.85), (24, 10, 66, 294, 0.082, 0.76), (44, 9, 44, 316, 0.082, 0.70), (62, 8, 10, 350, 0.074, 0.62), (80, 6, 0, 360, 0.062, 0.45)):
            for i in range(many):
                t = start + (i + 0.5) * (stop - start) / many + j(0, 5)
                m, above = on_head(t, up, 0.012), on_head(t, up + 8, 0.012)
                n = (m - MIDDLE) / np.linalg.norm(m - MIDDLE)
                fall = (m - above) / np.linalg.norm(m - above)
                go = n * (1 - down) + fall * down + np.array([-0.36, 0, 0.22])              # everything is swept back a little
                go /= np.linalg.norm(go)
                long = reach * far * j(1, 0.25)
                tip = m + go * long
                a = on_head(t, min(up + 36, 88), 0.000)
                add([a, on_head(t, up + 16, 0.012), m, m + (n * 0.35 + fall * 0.65) * long * 0.45, tip], [0.018, 0.044, 0.050, 0.036, 0.0015], (0.006, 0.020, 0.024, 0.017, 0.001), lean=j(0, 0.2))
    else:
        low = {"long": 0.62, "hat": 0.50, "parted": 0.13, "bun": 0.05, "bob": 0.17}[kind]
        for layer, (off, w) in enumerate(((0.003, 0.044), (0.009, 0.036), (0.014, 0.026))):
            many = 14
            for i in range(many):
                t = 74 + (i + 0.33 * layer + 0.2) * 212 / many
                side = math.sin(math.radians(t))
                a, m, k = on_head(t, 88, 0.000), on_head(t, 36, off + 0.004), on_head(j(t, 2), -14, off + 0.008)
                end = k + np.array([-0.018 + 0.03 * math.cos(math.radians(t)), side * 0.014 + j(0, 0.008), -low * j(0.93, 0.10)])
                bend = (k + end) / 2 + np.array([-0.020, side * 0.022 + j(0, 0.010), 0])
                near = k + (end - k) * 0.22 + np.array([-0.004, side * 0.006, 0])
                bones = ("head", "mane_0", "mane_1", "mane_2", "mane_3") if low > 0.3 else ("head",)
                add([a, m, k, near, bend, end] if low > 0.2 else [a, m, k, end + [0.012, -side * 0.014, 0]], [0.016, w, w * 1.05, w, w * 0.95, 0.004] if low > 0.2 else [0.016, w, w * 1.05, 0.005], (0.004, 0.013, 0.016, 0.016, 0.013, 0.001), bones, lean=j(0, 0.2))
    if kind == "bun":
        c = on_head(180, 48, 0.052)
        for i in range(7):
            a = i * math.tau / 7
            u, v = np.array([0, 1.0, 0]), np.array([0.62, 0, 0.78])
            rim = [c + (u * math.cos(a + t) + v * math.sin(a + t)) * 0.036 * (1 if k else 0.8) + np.array([-0.55, 0, 0.45]) * (0.02 - 0.01 * k) for k, t in enumerate((0, 0.8, 1.6, 2.4))]
            out.append((*lock(rim, [0.012, 0.036, 0.036, 0.006], (0.01, 0.026, 0.026, 0.004), c), "hair", ["head"]))
    # crown to brow: the fringe, points of different length that part at one side
    part = {"parted": -24, "bun": -20, "bob": 22}.get(kind, 12)
    fine = [(-70, 1.448, 0.020), (-60, 1.466, 0.026), (-50, 1.474, 0.022), (-41, 1.482, 0.026), (-32, 1.490, 0.020), (-23, 1.484, 0.027), (-14, 1.494, 0.021), (-5, 1.486, 0.026), (4, 1.478, 0.022), (13, 1.488, 0.027),
            (23, 1.494, 0.020), (32, 1.486, 0.026), (41, 1.480, 0.021), (51, 1.472, 0.026), (61, 1.464, 0.022), (71, 1.446, 0.020)]
    swept = kind in ("parted", "bun", "bob")
    for i, (t, z, w) in enumerate(fine):
        away = 1 if t > part else -1
        near = abs(t - part)
        over = 0.0025 * (i % 2)
        a, m = on_head(part + (t - part) * 0.20, 87, 0.000), on_head(part + (t - part) * 0.86, 46, 0.010 + over)
        k = on_head(t + away * (4 if swept else 1), 16, 0.0125 + over)
        tip = on_head(t + away * (13 if swept else 3) + j(0, 2), -12, 0.0095 + over)
        tip[2] = z + (0.022 * max(0, 1 - near / 30) if swept else 0) + j(0, 0.004)
        bend = (k + tip) / 2 + (k - MIDDLE) * 0.030
        add([a, m, k, bend, tip], [0.010, w * 0.95, w * 1.15, w * 0.85, 0.0012], (0.003, 0.012, 0.013, 0.009, 0.001), lean=0.2 * away)
    for y in (-1, 1):                                             # before the ears
        for n, (t, z, w) in enumerate(((78, {"long": 1.28, "hat": 1.25, "parted": 1.37, "bun": 1.33, "bob": 1.30}.get(kind, 1.415), 0.026), (92, {"long": 1.33, "hat": 1.30, "parted": 1.40, "bob": 1.325}.get(kind, 1.43), 0.028))):
            a, m, k = on_head(y * t * 0.8, 87, 0.000), on_head(y * t, 32, 0.012), on_head(y * t, -6, 0.014)
            tip = np.array([k[0] + 0.012, k[1] - y * 0.006, z])
            mid = (k + tip) / 2 + np.array([0.004, y * 0.008, 0])
            add([a, m, k, mid, tip], [0.012, w, w, w * 0.9, 0.003], (0.004, 0.016, 0.018, 0.014, 0.0015))
    if kind == "bob":                                               # two tails low at the neck, bound, that bow out a little
        for y in (-1, 1):
            a = np.array([-0.055, y * 0.070, 1.415])
            for i in range(5):
                q = np.array([0.012 * math.cos(i * 1.26), 0.012 * math.sin(i * 1.26), 0])
                add([a + q * 0.4 + [0, 0, 0.02], a + q + [0, y * 0.022, -0.035], a + q * 1.3 + [0.004, y * 0.034, -0.085], a + q + [0.010, y * 0.020, -0.135], a + [0.018, y * 0.002, -0.165 - 0.012 * (i % 3)]], [0.016, 0.028, 0.032, 0.024, 0.001], (0.012, 0.022, 0.022, 0.014, 0.001))
            out.append((*lock([a + [0.016 * math.cos(u), 0.016 * math.sin(u), 0.004] for u in np.linspace(0, math.tau * 0.98, 7)], [0.012] * 4, (0.006,) * 4, a), "scarf", ["head"]))
    if kind not in ("hat", "bob", "long"):                          # one that never lies down
        a = on_head(part, 84, 0.004)
        add([a, a + [0.012, 0.006, 0.030], a + [0.045, 0.016, 0.040], a + [0.070, 0.018, 0.018]], [0.010, 0.014, 0.012, 0.002], (0.006, 0.010, 0.008, 0.001))
    return out


def eyes(p, front):
    """Flat shapes laid on the face. front(y, z) says how far ahead the face is there. An eye is cut by its lids: the iris never floats in the white."""
    calm, out = p.get("calm", 0.5), []
    cy, cz = 0.0345, 1.4655
    w, up, low = 0.0195, 0.0165 - 0.0050 * calm, 0.0135

    def lid(x):                                               # the upper lid: highest a little outside of the middle, its outer corner higher than the inner one
        t = np.clip((np.asarray(x, float) + w) / (2 * w), 0, 1)
        return -0.0030 + 0.0065 * t + (up - 0.0005) * np.sin(math.pi * t ** 0.86) ** 0.72

    def floor(x):
        t = np.clip((np.asarray(x, float) + w) / (2 * w), 0, 1)
        return -0.0030 + 0.0065 * t - low * np.sin(math.pi * t ** 1.12) ** 0.80

    def flat(pts, colour, lift, s, cut=True):
        pts = np.asarray(pts, float)
        if cut:
            pts[:, 0] = np.clip(pts[:, 0], -w * 0.985, w * 0.985)
            pts[:, 1] = np.clip(pts[:, 1], floor(pts[:, 0]), lid(pts[:, 0]))
        c, rings, n = pts.mean(0), 7, len(pts)
        q = np.concatenate([[c]] + [c + (pts - c) * (r / rings) for r in range(1, rings + 1)])
        y, z = s * (cy + q[:, 0]), cz + q[:, 1]
        faces = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)] + [(1 + (r - 1) * n + i, 1 + r * n + i, 1 + r * n + (i + 1) % n, 1 + (r - 1) * n + (i + 1) % n) for r in range(1, rings) for i in range(n)]
        out.append((np.stack([front(y, z) + lift, y, z], -1), faces if s > 0 else [f[::-1] for f in faces], colour, ["head"]))
    ring = lambda x, z, a, b, n=40: [[x + a * math.cos(t), z + b * math.sin(t)] for t in np.linspace(0, math.tau, n, endpoint=False)]
    xs = np.linspace(-w, w, 24)
    for s in (-1, 1):
        look = -0.0012                                        # both look a little inwards: that is a gaze
        flat([[x, lid(x)] for x in xs] + [[x, floor(x)] for x in xs[::-1]], "white", 0.0008, s)
        flat([[x, lid(x)] for x in xs] + [[x, lid(x) - 0.0042] for x in xs[::-1]], "white_shade", 0.0011, s)
        flat(ring(look, 0.0005, 0.0118, 0.0172), "iris_dark", 0.0014, s)
        flat(ring(look, -0.0022, 0.0104, 0.0138), "iris", 0.0017, s)
        flat(ring(look, -0.0076, 0.0082, 0.0066), "iris_light", 0.0020, s)
        flat(ring(look, 0.0012, 0.0042, 0.0072), "pupil", 0.0023, s)
        flat([[x, lid(x)] for x in np.linspace(look - 0.0115, look + 0.0115, 16)] + [[x, lid(x) - 0.0046] for x in np.linspace(look + 0.0115, look - 0.0115, 16)], "iris_dark", 0.0025, s)
        flat(ring(look - s * 0.0042, 0.0046, 0.0030, 0.0034, 16), "glint", 0.0030, s)
        flat(ring(look + s * 0.0044, -0.0086, 0.0016, 0.0018, 12), "glint", 0.0030, s)
        # the upper lash: a fine beginning at the nose, broad outside, and it runs out in a point
        long = np.linspace(-w * 1.02, w * 1.30, 30)
        t = (long - long[0]) / (long[-1] - long[0])
        edge = np.where(long <= w, lid(np.minimum(long, w)), lid(w) + (long - w) * 0.42)
        thick = (0.0014 + 0.0042 * t ** 0.9) * np.clip((1 - t) * 6, 0, 1)
        strip(out, np.stack([long, edge + thick], 1), np.stack([long, edge - 0.0008], 1), "lash", 0.0034, s, cy, cz, front)
        red = long[(t > 0.50)]
        tr = t[t > 0.50]
        e2 = np.where(red <= w, lid(np.minimum(red, w)), lid(w) + (red - w) * 0.42) + (0.0014 + 0.0042 * tr ** 0.9) * np.clip((1 - tr) * 6, 0, 1)
        strip(out, np.stack([red, e2 + 0.0016 * np.sin(math.pi * (tr - 0.5) * 2)], 1), np.stack([red, e2 - 0.0002], 1), "lid", 0.0033, s, cy, cz, front)
        fold = np.linspace(-w * 0.55, w * 0.95, 20)             # the fold above it
        strip(out, np.stack([fold, lid(fold) + 0.0083], 1), np.stack([fold, lid(fold) + 0.0074 - 0.0002 * np.sin(math.pi * np.linspace(0, 1, 20))], 1), "fold", 0.0022, s, cy, cz, front)
        under = np.linspace(w * 0.05, w * 0.98, 18)             # below only outside, and thin
        k = np.linspace(0, 1, 18)
        strip(out, np.stack([under, floor(under) + 0.0004], 1), np.stack([under, floor(under) - 0.0004 - 0.0012 * k], 1), "lash", 0.0028, s, cy, cz, front)
        by, soft = up + 0.0175, p.get("soft", False)
        tilt = -0.0026 if soft else 0.0010                      # hers sink a little to the outside, his rise
        b = np.linspace(0, 1, 20)
        middle = by + tilt * b + 0.0044 * np.sin(math.pi * b ** 0.8)
        fat = (0.0013 if soft else 0.0021) * np.clip(np.minimum(b * 5, (1 - b) * 2.2), 0.15, 1)
        across = -w * 0.80 + b * w * 2.05
        strip(out, np.stack([across, middle + fat], 1), np.stack([across, middle - fat], 1), "brow", 0.0028, s, cy, cz, front)
    m = np.linspace(-1, 1, 20)
    strip(out, np.stack([m * 0.0078, 1.4249 - cz + 0.0007 * m * m + 0.0003 * np.cos(m * 6)], 1), np.stack([m * 0.0078, 1.4249 - cz + 0.0007 * m * m - 0.0009 * (1 - m * m) - 0.0002], 1), "mouth", 0.0016, 1, 0, cz, front)
    if p.get("soft"):
        strip(out, np.stack([m * 0.0050, 1.4222 - cz + 0 * m], 1), np.stack([m * 0.0050, 1.4222 - cz - 0.0016 * (1 - m * m)], 1), "lip", 0.0015, 1, 0, cz, front)
    return out


def strip(out, top, low, colour, lift, s, cy, cz, front, many=26):
    line = lambda v: np.stack([np.interp(np.linspace(0, 1, many), np.linspace(0, 1, len(v)), np.asarray(v)[:, i]) for i in (0, 1)], -1)
    a, b = line(top), line(low)
    rows = [a + (b - a) * t for t in (0, 0.33, 0.67, 1)]
    q = np.concatenate(rows)
    y, z = s * (cy + q[:, 0]) if cy else q[:, 0], cz + q[:, 1]
    spots = np.stack([front(y, z) + lift, y, z], -1)
    faces = [(r * many + i, (r + 1) * many + i, (r + 1) * many + i + 1, r * many + i + 1) for r in range(3) for i in range(many - 1)]
    out.append((spots, faces if s > 0 else [f[::-1] for f in faces], colour, ["head"]))
