"""The painted look: a body with pushed proportions, cut into planes like a head of clay, and helper bones that keep elbows and knees round.

    b = Hero(folk)      a ppl_body.Body: b.rest is sculpted, b.n its normals, b.weight has columns for the helper bones of HELP
"""
import numpy as np

import ppl_body
import ppl_data
import relief
from ppl_body import BONE, FLIP, Body, normals, rest_bones, chains, tris

## Helper bones: half the bend of a joint each. name -> (upper bone, lower bone); they are driven by kit/rig/paint/rig_paint.gd
HELP = [("half_%s_%s" % (a, s), b + "_" + s, c + "_" + s) for s in "lr" for a, b, c in (("elbow", "uarm", "farm"), ("knee", "thigh", "shin"), ("wrist", "farm", "hand"), ("shoulder", "clav", "uarm"), ("hip", "hips", "thigh"), ("ankle", "shin", "foot"))]
HELP = [(n, "hips" if a.startswith("hips") else a, b) for n, a, b in HELP]
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


class Hero(Body):
    def __init__(self, folk):
        b = ppl_data.base()
        self.base, self.folk = b, folk
        p = b.points.copy()
        for name, much in folk["targets"].items():
            for one in ([name] if not name.startswith("both-") else ["l-" + name[5:], "r-" + name[5:]]):
                at, move = ppl_data.target(one)
                p[at] += much * move
        p = self.push(p, folk.get("push", {}))
        self.raw = p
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
        self.look.update(folk.get("loose", {}))
        self.bones = rest_bones(self.look)
        self.chain, self.chain_end = chains(self.look, self.bones)
        self.base_tris = tris(b.faces["body"])
        self._fit()
        self.rest = self.move(p)
        low = self.rest[skin, 1].min()
        self.T[:, 1] -= low
        self.rest[:, 1] -= low
        q = b.points[skin]
        self.plain_n = np.zeros_like(p)
        self.plain_n[skin] = normals(b.points, self.base_tris)[skin]
        self.arm = np.clip(self.weight[:, 6:12].sum(1) + self.weight[:, 13:19].sum(1), 0, 1)
        self.mm = np.zeros(len(p))
        self.mm[skin] = relief.relief(q, self.plain_n[skin], self.arm[skin], folk.get("muscle", 1.0))
        self._planes(folk.get("planes", 1.0))
        self.rest += normals(self.rest, self.base_tris) * (self.mm * 0.001)[:, None]
        self.n = normals(self.rest, self.base_tris)
        self.soft = self.weight                          # 27 columns, for moves and measures

    def push(self, p, how):
        """What no shape of the source gives: thicker limbs around their own axis, a neck like a trunk, a waist drawn in. Decimetres, looks to +z."""
        b = self.base
        j = lambda n, e=0: p[b.joints[n][e]].mean(0)
        w = {n: np.zeros(len(p)) for n in ("uarm", "farm", "thigh", "shin", "neck")}
        for name, (at, much) in b.weights.items():
            for k, stem in (("uarm", "upperarm"), ("farm", "lowerarm"), ("thigh", "upperleg"), ("shin", "lowerleg"), ("neck", "neck")):
                if name.startswith(stem):
                    w[k][at] += much
        out = p.copy()
        for side, S in ((1, ".L"), (-1, ".R")):
            for k, a, c in (("uarm", "upperarm01", "lowerarm01"), ("farm", "lowerarm01", "wrist"), ("thigh", "upperleg01", "lowerleg01"), ("shin", "lowerleg01", "foot")):
                much, at, wide = how.get(k, (0, 0.4, 0.3))
                if not much:
                    continue
                A, C = j(a + S), j(c + S)
                d = (C - A) / np.linalg.norm(C - A)
                t = (p - A) @ d / np.linalg.norm(C - A)
                own = (p[:, 0] * side > 0) * w[k] * np.exp(-((t - at) / wide) ** 2)
                axis = A + d * ((p - A) @ d)[:, None]
                out += (p - axis) * (own * much)[:, None]
        if "neck" in how:
            A, C = j("neck01"), j("head")
            own = w["neck"] * smooth(6.6, 6.2, p[:, 1])
            axis = np.stack([np.zeros(len(p)), p[:, 1], np.full(len(p), (A[2] + C[2]) / 2)], 1)
            out += (p - axis) * [1, 0, 1] * (own * how["neck"])[:, None]
        if "waist" in how:                               # drawn in around the height of the navel, sides more than front
            y0 = j("spine03")[1]
            arm = w["uarm"] + w["farm"]
            own = np.exp(-((p[:, 1] - y0) / 0.75) ** 2) * (np.abs(p[:, 0]) < 2.4) * (1 - np.clip(arm * 3, 0, 1)) * (p[:, 1] > -1.5)
            out[:, 0] -= p[:, 0] * own * how["waist"]
        if "head" in how:                                # a head a little larger than life can be read from afar
            c = j("head")
            own = smooth(5.9, 6.7, p[:, 1]) * (np.abs(p[:, 0]) < 1.2)
            out += (out - [0, c[1] - 0.2, c[2]]) * (own * how["head"])[:, None]
        for x0, y0, z0, r, dx, dy, dz in how.get("face", []):      # a thumb in the clay: on both sides
            for s in (1, -1):
                v = p - [x0 * s, y0, z0]
                f = np.exp(-(v ** 2).sum(1) / r ** 2)[:, None]
                out += f * [dx * s, dy, dz] * (1.0 if x0 else 0.5)
        return out

    def _planes(self, much):
        """Bilateral filter of the face normals, then the points follow: soft forms become planes that meet in edges."""
        if much <= 0:
            return
        t = self.base_tris
        used = np.unique(t)
        back = np.full(len(self.rest), -1)
        back[used] = np.arange(len(used))
        f = back[t]
        p = self.rest[used].copy()
        q = self.base.points[used]
        # how strongly: face and trunk much, fingers, ears, lids and lips little
        care = np.full(len(used), 0.9)
        ax = np.abs(q[:, 0])
        ear = (ax > 0.66) & (q[:, 1] > 6.7) & (q[:, 1] < 7.5) & (q[:, 2] < 0.8) & (q[:, 2] > -0.1)
        care[ear] = 0.25
        eye = np.hypot((ax - 0.31) / 0.26, (q[:, 1] - 7.28) / 0.15) < 1
        care[eye & (q[:, 2] > 0.7)] = 0.15
        care[(np.hypot(ax / 0.34, (q[:, 1] - 6.61) / 0.17) < 1) & (q[:, 2] > 0.7)] = 0.35
        w = self._weights(len(self.rest))[used]
        hand = w[:, [BONE[n + s] for s in ("_l", "_r") for n in ("hand", "fing", "tips", "thumb")]].sum(1)
        care = np.where(hand > 0.5, 0.45, care)
        care[w[:, [BONE["toes_l"], BONE["toes_r"]]].sum(1) > 0.4] = 0.3
        inner = (q[:, 1] > 6.3) & (q[:, 1] < 7.0) & (ax < 0.4) & (q[:, 2] < 1.0) & (q[:, 2] > 0.2)      # the mouth from inside
        care[inner] = 0.0
        self.rest[used] = planar(p, f, care * much, **self.folk.get("cut", {}))


def planar(p, f, care, size=0.022, sharp=0.42, rounds=9, steps=12, snap=0.35):
    """p points, f triangles. size: reach in metres; sharp: how different two faces may be and still become one plane; snap: pull to a set of main directions."""
    n = len(p)
    fv = [[] for _ in range(n)]
    for i, t in enumerate(f):
        for v in t:
            fv[v].append(i)
    a, b = [], []
    for i, t in enumerate(f):                            # faces that share a point
        near = set(fv[t[0]]) | set(fv[t[1]]) | set(fv[t[2]])
        a.extend([i] * len(near))
        b.extend(near)
    a, b = np.array(a), np.array(b)
    own = p.copy()
    c = p[f].mean(1)
    cr = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    area = np.linalg.norm(cr, axis=1)
    m = cr / np.maximum(area, 1e-15)[:, None]
    area = area / np.median(area)
    far = np.exp(-((c[a] - c[b]) ** 2).sum(1) / (2 * size ** 2)) * np.minimum(area[b], 4.0)
    for _ in range(rounds):
        like = np.exp(-((m[a] - m[b]) ** 2).sum(1) / (2 * sharp ** 2))
        w = (far * like)[:, None]
        s = np.zeros_like(m)
        np.add.at(s, a, m[b] * w)
        m = unit(s)
    if snap > 0:                                         # main directions, the same left and right
        k = ways()
        d = m @ k.T
        soft = np.exp((d - d.max(1, keepdims=True)) / 0.004)
        q = unit((soft / soft.sum(1, keepdims=True)) @ k)
        m = unit(m * (1 - snap) + q * snap)
        for _ in range(2):
            like = np.exp(-((m[a] - m[b]) ** 2).sum(1) / (2 * sharp ** 2))
            s = np.zeros_like(m)
            np.add.at(s, a, m[b] * (far * like)[:, None])
            m = unit(s)
    corner, face = f.T.reshape(-1), np.tile(np.arange(len(f)), 3)
    count = np.maximum(np.bincount(corner, minlength=n), 1)[:, None]
    x = p.copy()
    for _ in range(steps):
        c = x[f].mean(1)
        d = ((c[face] - x[corner]) * m[face]).sum(1, keepdims=True) * m[face]
        s = np.zeros_like(x)
        np.add.at(s, corner, d)
        x += s / count * 0.9
    d = x - own
    long = np.linalg.norm(d, axis=1, keepdims=True)      # nothing runs away
    d *= np.minimum(1, 0.011 / np.maximum(long, 1e-9))
    return own + d * care[:, None]


def ways():
    """26 directions, more in front: the planes of a head and a trunk."""
    out = []
    for x in (-1, -0.45, 0, 0.45, 1):
        for y in (-1, -0.42, 0, 0.42, 1):
            for z in (-1, 0, 1):
                if (x, y, z) != (0, 0, 0) and max(abs(x), abs(y), abs(z)) == 1:
                    out.append((x, y, z))
    return unit(np.array(out, float))


def helpers(w):
    """[n, 27+] weights -> with the helper bones added: where two bones share a point, the half-turned bone between them takes over."""
    out = np.concatenate([w, np.zeros((len(w), len(HELP)))], 1)
    base = w.shape[1]
    for k, (_, a, b) in enumerate(HELP):
        i, j = BONE[a], BONE[b]
        A, B = out[:, i].copy(), out[:, j].copy()
        s = A + B
        t = B / np.maximum(s, 1e-9)
        out[:, i] = s * np.clip(1 - 2 * t, 0, 1)
        out[:, base + k] = s * (1 - np.abs(2 * t - 1))
        out[:, j] = s * np.clip(2 * t - 1, 0, 1)
    return out


def help_bones(body):
    """[(name, parent, place)] for the file: they hang on the root, the kit drives them."""
    return [(n, -1, body.bones[BONE[b]]) for n, a, b in HELP]


def occlusion(p, n, q, m, area, reach=0.16, power=1.0):
    """Light that comes in at points p, normals n, among small discs q, m, area (Bunnell). 0..1"""
    out = np.zeros(len(p))
    for i in range(0, len(p), 600):
        v = q[None] - p[i:i + 600, None]
        d2 = (v ** 2).sum(-1) + 1e-9
        v /= np.sqrt(d2)[..., None]
        up = np.maximum((v * n[i:i + 600, None]).sum(-1), 0)
        face = np.maximum(-(v * m[None]).sum(-1), 0) * 0.75 + 0.25
        a = area[None] / np.pi
        out[i:i + 600] = ((1 - 1 / np.sqrt(1 + a / d2)) * up * face * np.exp(-d2 / reach ** 2) * (d2 > 2.5e-5)).sum(1)
    return np.exp(-out * 1.9 * power)


def discs(p, f, every=1):
    """The faces of a net as discs: middle, normal, area."""
    f = f[::every]
    c = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    a = np.linalg.norm(c, axis=1)
    return p[f].mean(1), c / np.maximum(a, 1e-12)[:, None], a / 2 * every


def curvature(p, f, rounds=(1, 5)):
    """Per point: > 0 on an edge that stands out, < 0 in a furrow; two scales, metre-free numbers around -1..1."""
    n = normals(p, f)
    a, b = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]).T
    v = p[b] - p[a]
    d = np.linalg.norm(v, axis=1)
    k = -((v * (n[a])).sum(1)) / np.maximum(d, 1e-6) ** 2      # 1/metre
    h = np.zeros(len(p))
    c = np.zeros(len(p))
    np.add.at(h, a, k)
    np.add.at(h, b, -(((-v) * n[b]).sum(1)) / np.maximum(d, 1e-6) ** 2)
    np.add.at(c, a, 1)
    np.add.at(c, b, 1)
    h /= np.maximum(c, 1)
    out, done = [], 0
    for r in rounds:
        while done < r:
            s = np.zeros(len(p))
            np.add.at(s, a, h[b])
            np.add.at(s, b, h[a])
            h = 0.4 * h + 0.6 * s / np.maximum(c, 1)
            done += 1
        out.append(h.copy())
    return out
