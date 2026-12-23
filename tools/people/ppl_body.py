"""One body: shapes mixed, measured, put on the 27 bones of the kit `rig` in their rest pose.

    body = Body({"height": 1.78, "targets": {"asian-female-young": 1.0, ...}})
    body.rest  points in metres, feet at 0, looking to -z      body.weight  [points, 27]      body.look  the numbers RigBones.make() takes
"""
import numpy as np

import ppl_data

NAMES = ["hips", "spine", "chest", "neck", "head", "clav_l", "uarm_l", "farm_l", "hand_l", "fing_l", "tips_l", "thumb_l",
         "clav_r", "uarm_r", "farm_r", "hand_r", "fing_r", "tips_r", "thumb_r", "thigh_l", "shin_l", "foot_l", "toes_l", "thigh_r", "shin_r", "foot_r", "toes_r"]
PARENTS = [-1, 0, 1, 2, 3, 2, 5, 6, 7, 8, 9, 8, 2, 12, 13, 14, 15, 16, 15, 0, 19, 20, 21, 0, 23, 24, 25]
BONE = {n: i for i, n in enumerate(NAMES)}
SIDES = (("_l", ".L", -1.0), ("_r", ".R", 1.0))
ARM = np.radians(50.0)
FLIP = np.array([-0.1, 0.1, -0.1])       # decimetres looking to +z -> metres looking to -z


def arm_dir(side):
    return np.array([side * np.sin(ARM), -np.cos(ARM), 0.0])


def rest_bones(look):
    """RigBones.make() of kit/rig/rig_bones.gd in Python; tests/test_people.py compares the two."""
    size = look["height"] / 1.78
    leg, arm, wide, hand = size * look["legs"], size * look["arms"], size * look["shoulders"], size * look["hands"]
    t = size * (1.0 - (look["legs"] - 1.0) * 1.15)
    o = np.zeros((27, 3))
    o[0] = [0, 0.96 * leg, 0]
    o[1], o[2], o[3], o[4] = np.array([0, .10, 0]) * t, np.array([0, .15, 0]) * t, np.array([0, .25, .012]) * t, np.array([0, .10 * look["neck"], -.012]) * t
    for a, l, side in ((5, 19, -1.0), (12, 23, 1.0)):
        d = arm_dir(side)
        o[a] = [side * .03 * t, .19 * t, 0]
        o[a + 1] = np.array([side * .185 * wide, .195 * t, .012 * t]) - o[a]
        o[a + 2], o[a + 3], o[a + 4], o[a + 5] = d * .285 * arm, d * .255 * arm, d * .09 * hand, d * .042 * hand
        o[a + 6] = (d * .025 + np.array([0, 0, -.028])) * hand
        o[l], o[l + 1], o[l + 2], o[l + 3] = np.array([side * .092 * size * look["hips"], -.03 * leg, 0]), np.array([0, -.43, 0]) * leg, np.array([0, -.415, 0]) * leg, np.array([0, -.055, -.125]) * leg
    rest = np.zeros((27, 3))
    for i in range(27):
        rest[i] = o[i] + (rest[PARENTS[i]] if PARENTS[i] >= 0 else 0)
    return rest


def chains(look, rest):
    """RigTails.plan() of kit/rig: bones for what hangs loose -> [(name, parent, place)], and where each chain ends."""
    k, wide = look["height"] / 1.78, look["height"] / 1.78 * look["hips"]
    out, ends = [], {}

    def add(name, parent, start, way, long, n):
        way = np.array(way, float) / np.linalg.norm(way)
        for i in range(n):
            out.append(("%s_%d" % (name, i), parent if i == 0 else 26 + len(out), start + way * long * i / n))
        ends[name] = start + way * long
    if look.get("coat", 0) > 0:
        for i, a in enumerate((-2.05, -0.55, 0.55, 2.05)):
            add("coat%d" % i, 0, rest[0] + [np.sin(a) * 0.170 * wide, 0.03 * k, np.cos(a) * 0.135 * k], (np.sin(a) * 0.16, -1.0, np.cos(a) * 0.16), look["coat"] * k * look["legs"], 2)
    if look.get("belt_ends", 0) > 0:
        for side in (-1, 1):
            add("belt%d" % side, 0, rest[0] + np.array([0.035 + side * 0.022, 0.035, -0.125 * look.get("belt_out", 1.0)]) * k, (side * 0.18, -1.0, -0.12), look["belt_ends"] * k, 2)
    if look.get("hair_long", 0) > 0:
        add("hair", 4, rest[4] + np.array([0, 0.190, 0.085]) * k * look.get("head", 1.0), (0, -0.75, 0.55), look["hair_long"] * k, 3)
    return out, ends


def bone_of(b):
    """Which of the 27 bones takes over a bone of the source."""
    s = "_l" if b.endswith(".L") else "_r"
    c = b[:-2] if b[-2:] in (".L", ".R") else b
    for start, name in (("root", "hips"), ("spine05", "hips"), ("pelvis", "hips"), ("spine04", "spine"), ("spine03", "spine"), ("spine0", "chest"), ("breast", "chest"), ("neck", "neck")):
        if c.startswith(start):
            return name
    if c.startswith("toe") or c.startswith("finger"):
        return ("toes" if c[0] == "t" else "thumb" if c.startswith("finger1") else "fing" if c.endswith("-1") else "tips") + s
    for start, name in (("clavicle", "clav"), ("shoulder", "clav"), ("upperarm", "uarm"), ("lowerarm", "farm"), ("metacarpal", "hand"), ("wrist", "hand"), ("upperleg", "thigh"), ("lowerleg", "shin"), ("foot", "foot")):
        if c.startswith(start):
            return name + s
    return "head"


def turn_to(a, b):
    """The smallest turn that brings direction a to b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v = np.cross(a, b)
    k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + k + k @ k / (1.0 + a @ b)


def turn_about(axis, angle):
    k = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
    return np.eye(3) + np.sin(angle) * k + (1 - np.cos(angle)) * k @ k


class Body:
    def __init__(self, folk):
        b = ppl_data.base()
        self.base = b
        self.folk = folk
        p = b.points.copy()
        for name, much in folk["targets"].items():
            for one in ([name] if not name.startswith("both-") else ["l-" + name[5:], "r-" + name[5:]]):
                at, move = ppl_data.target(one)
                p[at] += much * move
        if folk.get("cut_deep", 0) > 0:
            p = self._deeper(p, folk["cut_deep"])
        self.raw = p                                     # before the bones, in the space of the shapes: face moves are added here
        p = p * FLIP
        skin = np.unique(b.faces["body"])
        floor = p[skin, 1].min()
        p[:, 1] -= floor
        self.scale = folk["height"] / p[skin, 1].max()
        p *= self.scale
        self.floor = floor
        self.posed = p
        self.weight = self._weights(len(p))
        self.look = self._measure()
        self.look.update(folk.get("loose", {}))          # what hangs: hair_long, belt_ends, coat; see RigTails
        self.bones = rest_bones(self.look)
        self.chain, self.chain_end = chains(self.look, self.bones)
        self.base_tris = tris(b.faces["body"])
        self._fit()
        self.rest = self.move(p)
        low = self.rest[skin, 1].min()
        self.T[:, 1] -= low                              # soles on the floor
        self.rest[:, 1] -= low

    def _deeper(self, p, much):
        """Muscles cut deeper than nature has them: what stands out from its surroundings stands out more. Not on head, hands and feet."""
        f = self.base.faces["body"]
        e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 3]], f[:, [3, 0]]])
        a, b = np.concatenate([e, e[:, ::-1]]).T
        n = len(p)
        count = np.maximum(np.bincount(a, minlength=n), 1)[:, None]
        mean = lambda v: np.stack([np.bincount(a, v[b, k], n) for k in range(3)], 1) / count
        w = self._weights(n)
        calm = w[:, [BONE[x] for x in ("head", "neck", "hand_l", "hand_r", "fing_l", "fing_r", "tips_l", "tips_r", "thumb_l", "thumb_r", "foot_l", "foot_r", "toes_l", "toes_r")]].sum(1)
        body_ = np.bincount(a, minlength=n) > 0
        s = p.copy()
        layers = [p]
        for k in range(1, 41):
            s = np.where(body_[:, None], 0.35 * s + 0.65 * mean(s), s)
            if k in (3, 12, 40):
                layers.append(s.copy())
        d = 0.9 * (layers[0] - layers[1]) + 1.0 * (layers[1] - layers[2]) + 0.45 * (layers[2] - layers[3])
        far = np.linalg.norm(d, axis=1, keepdims=True)
        d = d * np.minimum(1, 0.10 / np.maximum(far, 1e-9))
        keep = np.clip(1 - calm * 1.4, 0, 1)[:, None] * body_[:, None]
        for _ in range(3):
            keep = np.where(body_[:, None], mean(np.repeat(keep, 3, 1))[:, :1], keep)
        return p + d * keep * much

    def j(self, bone, end=0):
        return self.posed[self.base.joints[bone][end]].mean(0)

    def _weights(self, n):
        w = np.zeros((n, 27))
        for name, (at, much) in self.base.weights.items():
            np.add.at(w[:, BONE[bone_of(name)]], at, much)
        return w / np.maximum(w.sum(1, keepdims=True), 1e-9)

    def _measure(self):
        size = self.folk["height"] / 1.78
        dist = lambda a, b: np.linalg.norm(self.j(a) - self.j(b))
        return {"height": self.folk["height"], "legs": round(float(self.j("upperleg01.L")[1] / 0.93 / size), 3),
                "arms": round((dist("upperarm01.L", "lowerarm01.L") + dist("lowerarm01.L", "wrist.L")) / 0.54 / size, 3),
                "shoulders": round(float(abs(self.j("upperarm01.L")[0]) / 0.185 / size), 3), "hips": round(abs(self.j("upperleg01.L")[0]) / 0.092 / size, 3),
                "hands": round(dist("wrist.L", "finger3-1.L") / 0.09 / size, 3), "neck": 1.0}

    def _fit(self):
        """For every bone the turn, stretch and shift that brings it from where it is to where the kit wants it."""
        r = self.bones
        self.A, self.T = np.zeros((27, 3, 3)), np.zeros((27, 3))
        part = {}
        # the trunk stays as it is, only as high as the kit's: hips and shoulders give the scale; the kit stands a little farther back
        hip, top = self.j("upperleg01.L"), self.j("upperarm01.L")
        high = (r[6, 1] - r[19, 1]) / (top[1] - hip[1])
        for i in range(5):
            self.A[i] = np.diag([1.0, high if i < 3 else 1.0, 1.0])
            back = [r[19, 2] - hip[2], r[6, 2] - top[2]]
            self.T[i] = [0, r[6, 1] - top[1] if i > 2 else r[6, 1] - high * top[1], back[0] + (back[1] - back[0]) * min(i, 2) / 2]
        for s, S, _ in SIDES:
            i = BONE["clav" + s]
            self.A[i] = self.A[2]
            self.T[i] = r[i + 1] - self.A[i] @ self.j("upperarm01" + S)
            part.update({"uarm" + s: ("upperarm01" + S, "lowerarm01" + S), "farm" + s: ("lowerarm01" + S, "wrist" + S), "hand" + s: ("wrist" + S, "finger3-1" + S),
                         "thigh" + s: ("upperleg01" + S, "lowerleg01" + S), "shin" + s: ("lowerleg01" + S, "foot" + S), "foot" + s: ("foot" + S, "toe2-1" + S)})
        after = {"uarm": "farm", "farm": "hand", "hand": "fing", "thigh": "shin", "shin": "foot", "foot": "toes"}
        for n, (a, b) in part.items():
            stem, s = n[:-2], n[-2:]
            i, k = BONE[n], BONE[after[stem] + s]
            p, d = self.j(a), self.j(b) - self.j(a)
            want = r[k] - r[i]
            long, need = np.linalg.norm(d), np.linalg.norm(want)
            turn, stretch = np.eye(3), np.eye(3)
            if stem in ("uarm", "farm", "hand", "thigh", "shin"):
                turn = turn_to(d, want)
            if stem == "foot":
                turn = turn_to(d * [1, 0, 1], np.array([0, 0, -1.0]))
            if stem not in ("hand", "foot"):
                u = d / long
                stretch += (need / long - 1.0) * np.outer(u, u)
            self.A[i] = turn @ stretch
            self.T[i] = r[i] - self.A[i] @ p
        for s, S, side in SIDES:                         # palms look at the body; half of the turn lies in the fore arm already
            h, d = BONE["hand" + s], arm_dir(side)
            across = self.A[h] @ (self.j("metacarpal1" + S, 1) - self.j("metacarpal4" + S, 1))
            across -= d * (across @ d)
            much = np.arctan2(np.cross(across, [0, 0, -1.0]) @ d, across @ [0, 0, -1.0])
            for n, share in (("farm", 0.5), ("hand", 1.0)):
                i = BONE[n + s]
                t = turn_about(d, much * share)
                self.A[i], self.T[i] = t @ self.A[i], t @ (self.T[i] - r[i]) + r[i]
            for n in ("fing", "tips", "thumb"):          # the hand is one piece; its shapes are made by ppl_hand
                self.A[BONE[n + s]], self.T[BONE[n + s]] = self.A[h], self.T[h]
            self.A[BONE["toes" + s]], self.T[BONE["toes" + s]] = self.A[BONE["foot" + s]], self.T[BONE["foot" + s]]

    def move(self, p, weight=None):
        """Points of the shaped body -> rest pose."""
        w = self.weight if weight is None else weight
        return np.einsum("nb,bij,nj->ni", w, self.A, p) + w @ self.T

    def turned(self, d, weight):
        """The same for small moves (face shapes), given in decimetres of the source."""
        return np.einsum("nb,bij,nj->ni", weight, self.A, d * FLIP * self.scale)


def tris(quads):
    """Two triangles a quad, cut along the shorter way by the caller's choice of points; quads with a point twice give one."""
    a = np.concatenate([quads[:, [0, 1, 2]], quads[:, [0, 2, 3]]])
    return a[(a[:, 0] != a[:, 1]) & (a[:, 1] != a[:, 2]) & (a[:, 0] != a[:, 2])]


def normals(p, faces):
    n = np.zeros_like(p)
    f = np.cross(p[faces[:, 1]] - p[faces[:, 0]], p[faces[:, 2]] - p[faces[:, 0]])
    for k in range(3):
        np.add.at(n, faces[:, k], f)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
