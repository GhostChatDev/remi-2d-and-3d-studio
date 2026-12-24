"""Reads the open MakeHuman data files (base body, shape targets, fitted clothes, bones, weights) and builds one body.

Only data files are read (all CC0). Nothing here is copied from the MakeHuman or MPFB programs:
the file forms are plain text and explained where they are read.
Units: the files count in decimetres, everything leaving this file is in metres, y up, the face towards +z.
"""
import json
import os
import numpy as np

SPOTS = 19158          # points of the base body with its helper surfaces
SKIN_END = 13380       # points before this one are true skin
AGES = [("child", 10.0), ("young", 25.0), ("old", 90.0)]


class Obj:
    """A .obj file: points, uv points, and faces as lists of (point, uv)."""

    def __init__(self, path):
        v, t, f, fuv, grp = [], [], [], [], []
        g = ""
        for line in open(path, encoding="utf-8", errors="replace"):
            p = line.split()
            if not p:
                continue
            if p[0] == "v":
                v.append((float(p[1]), float(p[2]), float(p[3])))
            elif p[0] == "vt":
                t.append((float(p[1]), float(p[2])))
            elif p[0] == "g":
                g = p[1] if len(p) > 1 else ""
            elif p[0] == "f":
                a, b = [], []
                for c in p[1:]:
                    q = c.split("/")
                    a.append(int(q[0]) - 1)
                    b.append(int(q[1]) - 1 if len(q) > 1 and q[1] else 0)
                for k in range(1, len(a) - 1):
                    f.append((a[0], a[k], a[k + 1]))
                    fuv.append((b[0], b[k], b[k + 1]))
                    grp.append(g)
        self.v = np.array(v, float)
        self.t = np.array(t if t else [(0, 0)], float)
        self.f = np.array(f, int)
        self.fuv = np.array(fuv, int)
        self.group = np.array(grp)

    def corners(self):
        """uv of every corner of every triangle, v counted from the top of the picture."""
        c = self.t[self.fuv].copy()
        c[..., 1] = 1.0 - c[..., 1]
        return c


def read_target(path):
    """A target file: one line for every moved point: number, dx, dy, dz."""
    out = np.zeros((SPOTS, 3))
    for line in open(path):
        p = line.split()
        if len(p) == 4 and p[0].isdigit():
            i = int(p[0])
            if i < SPOTS:
                out[i] = (float(p[1]), float(p[2]), float(p[3]))
    return out


class Source:
    """All the folders, and a small memory of what was read."""

    def __init__(self, makehuman, mpfb, pack):
        self.mh = os.path.join(makehuman, "makehuman", "data")
        self.mpfb = os.path.join(mpfb, "src", "mpfb", "data")
        self.pack = pack
        self.base = Obj(os.path.join(self.mh, "3dobjs", "base.obj"))
        self._t = {}
        rig = os.path.join(self.mpfb, "rigs", "standard")
        self.bones = json.load(open(os.path.join(rig, "rig.game_engine.json")))
        self.weights = json.load(open(os.path.join(rig, "weights.game_engine.json")))["weights"]
        self.groups = json.load(open(os.path.join(self.mpfb, "mesh_metadata", "basemesh_vertex_groups.json")))
        self.licence = {}
        for n in sorted(os.listdir(os.path.join(pack, "packs"))):
            if n.endswith(".json"):
                for k, d in json.load(open(os.path.join(pack, "packs", n))).items():
                    self.licence[k] = dict(d, pack=n)

    def target(self, name):
        if name not in self._t:
            p = os.path.join(self.mh, "targets", name + ".target")
            if not os.path.exists(p):
                p = os.path.join(self.pack, "targets", name + ".target")
            self._t[name] = read_target(p)
        return self._t[name]

    def spots(self, group):
        out = []
        for a, b in self.groups[group]:
            out += range(a, b + 1)
        return np.array(out)

    def must_be_free(self, name):
        """Stops the tool when a thing from the packs is not plainly CC0."""
        d = self.licence.get(name)
        if d is None:
            raise SystemExit("No licence known for " + name)
        if d["license"].strip().upper().replace(" ", "") not in ("CC0", "CC0-1.0", "CC01.0"):
            raise SystemExit("%s is %s, not CC0" % (name, d["license"]))
        return d


def _between(x, steps):
    """How much of each named step the value x is, e.g. age 35 is 0.85 young and 0.15 old."""
    out = {}
    x = min(max(x, steps[0][1]), steps[-1][1])
    for (na, a), (nb, b) in zip(steps, steps[1:]):
        if a <= x <= b:
            k = (x - a) / (b - a)
            for n, w in ((na, 1 - k), (nb, k)):
                if w > 0:
                    out[n] = out.get(n, 0) + w
            break
    return out


THREE = lambda n: [("min" + n, 0.0), ("average" + n, 0.5), ("max" + n, 1.0)]


def shape(src, look):
    """All 19158 points of one body, in decimetres."""
    v = src.base.v.copy()
    male = look["male"]
    sexes = [(n, w) for n, w in (("male", male), ("female", 1 - male)) if w > 0]
    ages = _between(look["age"], AGES)
    muscle = _between(look.get("muscle", 0.5), THREE("muscle"))
    weight = _between(look.get("weight", 0.5), THREE("weight"))
    high = look.get("height", 0.5)
    prop = look.get("proportions", 0.6)
    for s, ws in sexes:
        for a, wa in ages.items():
            for r, wr in look["race"].items():
                v += src.target("macrodetails/%s-%s-%s" % (r, s, a)) * (ws * wa * wr)
            for m, wm in muscle.items():
                for g, wg in weight.items():
                    w = ws * wa * wm * wg
                    v += src.target("macrodetails/universal-%s-%s-%s-%s" % (s, a, m, g)) * w
                    if high != 0.5:
                        end = "maxheight" if high > 0.5 else "minheight"
                        v += src.target("macrodetails/height/%s-%s-%s-%s-%s" % (s, a, m, g, end)) * (w * abs(high - 0.5) * 2)
                    if prop != 0.5:
                        end = "idealproportions" if prop > 0.5 else "uncommonproportions"
                        v += src.target("macrodetails/proportions/%s-%s-%s-%s-%s" % (s, a, m, g, end)) * (w * abs(prop - 0.5) * 2)
    for name, w in look.get("face", {}).items():
        d, n = name.split("/")
        # "lr-" stands for both sides at once
        for one in ([n] if not n.startswith("lr-") else ["l-" + n[3:], "r-" + n[3:]]):
            v += src.target(d + "/" + one) * w
    return v + src.target("faceunits/mouthClose") * look.get("lips", 0.0)       # the lips of the base body stand a little open


# What each face shape in the finished file is made of. The parts are the face units of the pack.
SHAPES = {
    "blink": {"eyeBlinkLeft": 1.0, "eyeBlinkRight": 1.0},
    "talk": {"jawOpen": 0.34, "mouthLowerDownLeft": 0.08, "mouthLowerDownRight": 0.08, "mouthUpperUpLeft": 0.42, "mouthUpperUpRight": 0.42},
    "round": {"jawOpen": 0.16, "mouthPucker": 0.65, "mouthFunnel": 0.35},
    "smile": {"mouthSmileLeft": 0.75, "mouthSmileRight": 0.68, "cheekSquintLeft": 0.55, "cheekSquintRight": 0.55, "eyeSquintLeft": 0.4, "eyeSquintRight": 0.4, "mouthDimpleLeft": 0.2, "mouthDimpleRight": 0.2},
    "anger": {"browDownLeft": 1.0, "browDownRight": 1.0, "noseSneerLeft": 0.55, "noseSneerRight": 0.55, "mouthPressLeft": 0.6, "mouthPressRight": 0.6, "eyeSquintLeft": 0.55, "eyeSquintRight": 0.55},
    "worry": {"browInnerUp": 0.95, "mouthFrownLeft": 0.55, "mouthFrownRight": 0.55, "mouthShrugLower": 0.25},
}


def face_shapes(src):
    out = {}
    for n, parts in SHAPES.items():
        d = np.zeros((SPOTS, 3))
        for p, w in parts.items():
            d += src.target("faceunits/" + p) * w
        out[n] = d
    return out


class Fitted:
    """A .mhclo file: every point of the thing hangs on three points of the body, with weights and a small offset."""

    def __init__(self, path):
        self.path = path
        self.dir = os.path.dirname(path)
        self.scale = {}
        self.cut = np.zeros(SPOTS, bool)
        rows, mode = [], ""
        obj = mat = None
        for line in open(path, encoding="utf-8", errors="replace"):
            p = line.split("#")[0].split()
            if not p:
                continue
            k = p[0]
            if k == "obj_file":
                obj = line.split(None, 1)[1].strip()
            elif k == "material":
                mat = line.split(None, 1)[1].strip()
            elif k in ("x_scale", "y_scale", "z_scale"):
                self.scale["xyz".index(k[0])] = (int(p[1]), int(p[2]), float(p[3]))
            elif k == "verts":
                mode = "verts"
            elif k == "delete_verts":
                mode = "cut"
            elif mode == "verts" and k.lstrip("-").isdigit():
                rows.append([float(x) for x in p] if len(p) >= 9 else [int(p[0])] * 3 + [1.0, 0, 0, 0, 0, 0])
            elif mode == "cut" and k.isdigit():
                q = " ".join(p).replace("-", " - ").split()
                i = 0
                while i < len(q):
                    if i + 2 < len(q) and q[i + 1] == "-":
                        self.cut[int(q[i]):int(q[i + 2]) + 1] = True
                        i += 3
                    else:
                        self.cut[int(q[i])] = True
                        i += 1
        r = np.array([x[:9] for x in rows])
        self.at = r[:, :3].astype(int)
        self.w = r[:, 3:6]
        self.off = r[:, 6:9]
        names = os.listdir(self.dir)
        if obj not in names:          # some files kept a name the pack has cleaned
            obj = [n for n in names if n.endswith(".obj")][0]
        self.obj = Obj(os.path.join(self.dir, obj))
        self.mat = self._mat(os.path.join(self.dir, mat)) if mat and os.path.exists(os.path.join(self.dir, mat)) else {}

    @staticmethod
    def _mat(path):
        out = {}
        for line in open(path, encoding="utf-8", errors="replace"):
            p = line.split(None, 1)
            if len(p) == 2 and p[0].endswith("Texture") and p[0] != "litsphereTexture":
                out[p[0]] = os.path.join(os.path.dirname(path), os.path.basename(p[1].strip()))
        return out

    def place(self, body):
        """Points of the thing on this body (decimetres)."""
        k = np.ones(3)
        for ax, (a, b, den) in self.scale.items():
            k[ax] = abs(body[a, ax] - body[b, ax]) / den
        return (body[self.at] * self.w[..., None]).sum(1) + self.off * k

    def carry(self, values):
        """Any value of the body (weights of bones, say) carried over to the thing."""
        w = np.clip(self.w, 0, None)
        w = w / np.maximum(w.sum(1, keepdims=True), 1e-6)
        return (values[self.at] * w[..., None]).sum(1)


# --- bones -------------------------------------------------------------------------------------------------------

EXTRA = [("eye_l", "head"), ("eye_r", "head"), ("upperarm_twist_l", "upperarm_l"), ("upperarm_twist_r", "upperarm_r"),
         ("lowerarm_twist_l", "lowerarm_l"), ("lowerarm_twist_r", "lowerarm_r")]


class Bones:
    """One skeleton for all: 53 bones of the game_engine rig, two eyes, four that share the twist of the arms.
    Every bone rests without a turn (only a place), so a turn of a bone is always meant in the body's own axes."""

    def __init__(self, src, body, more=()):
        """more: names of bones that hang on the hips and get their place later (the skirt of a coat)."""
        self.names, self.parent, self.at, self.tip = [], [], [], []
        left = dict(src.bones)
        while left:
            for n in sorted(left):
                p = left[n].get("parent") or ""
                if p == "" or p in self.names:
                    self.names.append(n)
                    self.parent.append(self.names.index(p) if p else -1)
                    d = left.pop(n)
                    self.at.append(self._spot(src, body, d["head"]))
                    self.tip.append(self._spot(src, body, d["tail"]))
                    break
        for n, p in EXTRA:
            i = self.names.index(p)
            self.names.append(n)
            self.parent.append(i)
            if n.startswith("eye"):
                g = src.spots("helper-%s-eye" % n[-1])
                a = (body[g].max(0) + body[g].min(0)) / 2
                b = a + np.array([0, 0, 0.3])
            else:
                # the arm twist sits at the shoulder, the forearm twist half way to the wrist
                a = self.at[i].copy() if n.startswith("upper") else self.at[i] * 0.5 + self.tip[i] * 0.5
                b = self.tip[i]
            self.at.append(a)
            self.tip.append(b)
        for n in more:
            i = self.names.index("pelvis")
            self.names.append(n)
            self.parent.append(i)
            self.at.append(self.at[i].copy())
            self.tip.append(self.at[i].copy())
        self.at = np.array(self.at)
        self.tip = np.array(self.tip)
        self.at[0] = 0
        self.id = {n: i for i, n in enumerate(self.names)}

    @staticmethod
    def _spot(src, body, d):
        if d.get("strategy") == "CUBE":
            return body[src.spots(d["cube_name"])].mean(0)
        return np.zeros(3)

    def weigh(self, src, body):
        """How much each body point follows each bone."""
        w = np.zeros((SPOTS, len(self.names)))
        for n, rows in src.weights.items():
            if n in self.id and rows:
                r = np.array(rows)
                w[r[:, 0].astype(int), self.id[n]] = r[:, 1]
        for s in "lr":
            g = src.spots("helper-%s-eye" % s)
            w[g] = 0
            w[g, self.id["eye_" + s]] = 1
            for part in ("upperarm", "lowerarm"):
                a, b = self.id[part + "_" + s], self.id[part + "_twist_" + s]
                d = self.tip[a] - self.at[a]
                k = ((body - self.at[a]) @ d) / (d @ d)
                k = np.clip((k - 0.15) / 0.7, 0, 1)
                if part == "upperarm":      # the twist fades from the shoulder to the elbow
                    k = 1 - k
                w[:, b] = w[:, a] * k
                w[:, a] *= 1 - k
        return w
