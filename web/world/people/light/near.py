"""Reads a finished person (.glb) and lays a dense dust of dots over everything that can be seen of it.
Every dot knows its colour, its tilt, its roughness, its bones and which garment it belongs to. All later steps only ask these dots."""
import io
import json
import re
import struct
import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

GONE = re.compile(r"^(Root|eye_.*|.*_twist_.*|(index|middle|ring|pinky|thumb)_\d\d_.*)$")      # bones a light person does without
SKIN, HAIR, HAT, TOP, UNDER, LEGS, SHOES = range(7)                                             # what a dot belongs to


def turn(q):
    """Turning matrices from quaternions (x, y, z, w)."""
    x, y, z, w = np.moveaxis(np.asarray(q, float), -1, 0)
    return np.stack([np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], -1),
                     np.stack([2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], -1),
                     np.stack([2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)], -1)], -2)


class File:
    def __init__(self, path):
        raw = open(path, "rb").read()
        n = struct.unpack("<I", raw[12:16])[0]
        self.j = json.loads(raw[20:20 + n])
        self.d = raw[20 + n + 8:]
        self.pics = {}

    def values(self, i):
        a = self.j["accessors"][i]
        v = self.j["bufferViews"][a["bufferView"]]
        t = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}[a["componentType"]]
        k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        r = np.frombuffer(self.d, t, a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)
        return r / (65535.0 if t == "<u2" else 255.0) if a.get("normalized") else r

    def picture(self, tex):
        if tex is None:
            return None
        if tex not in self.pics:
            v = self.j["bufferViews"][self.j["images"][self.j["textures"][tex]["source"]]["bufferView"]]
            o = v.get("byteOffset", 0)
            im = Image.open(io.BytesIO(self.d[o:o + v["byteLength"]]))
            self.pics[tex] = np.asarray(im.convert("RGBA"), np.float32) / 255
        return self.pics[tex]

    def move(self, name):
        """times, {node: (path, values)} of one move."""
        a = [m for m in self.j["animations"] if m["name"] == name][0]
        out, time = {}, 0.0
        for c in a["channels"]:
            s = a["samplers"][c["sampler"]]
            t, v = self.values(s["input"])[:, 0], self.values(s["output"])
            out[(c["target"]["node"], c["target"]["path"])] = (t, v)
            time = max(time, float(t[-1]))
        return time, out


class Bones:
    def __init__(self, f):
        self.f = f
        self.nodes = f.j["skins"][0]["joints"]
        self.names = [f.j["nodes"][n]["name"] for n in self.nodes]
        self.id = {n: i for i, n in enumerate(self.names)}
        up = {c: i for i, n in enumerate(f.j["nodes"]) for c in n.get("children", [])}
        back = {n: i for i, n in enumerate(self.nodes)}
        self.parent = [back.get(up.get(n), -1) for n in self.nodes]
        self.rest = np.array([f.j["nodes"][n].get("translation", [0, 0, 0]) for n in self.nodes], float)
        self.at = np.zeros((len(self.nodes), 3))
        for i, p in enumerate(self.parent):
            self.at[i] = self.rest[i] + (self.at[p] if p >= 0 else 0)
        self.keep = [i for i, n in enumerate(self.names) if not GONE.match(n)]
        self.to = np.zeros(len(self.names), int)          # near bone -> light bone
        for i in range(len(self.names)):
            k = i
            while k >= 0 and k not in self.keep:
                k = self.parent[k]
            self.to[i] = self.keep.index(k) if k >= 0 else 0

    def pose(self, move, share, only=None):
        """Where every bone is and how it is turned, at a share of a move. only: rule for the names that move, the others rest."""
        time, tr = self.f.move(move)
        R, T = np.zeros((len(self.nodes), 3, 3)), np.zeros((len(self.nodes), 3))
        for i, n in enumerate(self.nodes):
            q, t = np.array([0, 0, 0, 1.0]), self.rest[i]
            if only is None or only(self.names[i]):
                for path in ("rotation", "translation"):
                    if (n, path) in tr:
                        s, v = tr[(n, path)]
                        x = np.array([np.interp(share * time, s, v[:, k]) for k in range(v.shape[1])]) if len(s) > 1 else v[0]
                        if path == "rotation": q = x / np.linalg.norm(x)
                        else: t = x
            r = turn(q)
            p = self.parent[i]
            R[i] = R[p] @ r if p >= 0 else r
            T[i] = T[p] + R[p] @ t if p >= 0 else t
        return R, T

    def bend(self, pos, weight, pose, which=None):
        """Points carried along by the bones. weight: (V, bones) table; which: number of the bone of every column."""
        R, T = pose
        w = range(len(self.names)) if which is None else which
        out = np.zeros_like(pos)
        for c, b in enumerate(w):
            k = weight[:, c]
            m = k > 0
            if m.any():
                out[m] += k[m, None] * ((pos[m] - self.at[b]) @ R[b].T + T[b])
        return out


def look_up(img, uv):
    h, w = img.shape[:2]
    x, y = uv[:, 0] * w - 0.5, uv[:, 1] * h - 0.5
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = (x - x0)[:, None].astype(np.float32), (y - y0)[:, None].astype(np.float32)
    f = lambda a, b: img[np.clip(b, 0, h - 1), np.clip(a, 0, w - 1)]
    return (f(x0, y0) * (1 - fx) + f(x0 + 1, y0) * fx) * (1 - fy) + (f(x0, y0 + 1) * (1 - fx) + f(x0 + 1, y0 + 1) * fx) * fy


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def pieces(pos, tri):
    _, inv = np.unique(np.round(pos, 5), axis=0, return_inverse=True)
    t = inv.reshape(-1)[tri]
    n = t.max() + 1
    _, l = connected_components(coo_matrix((np.ones(2 * len(t)), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), (n, n)), False)
    return l[t[:, 0]]


def light(c):
    """Colours of a picture as amounts of light, so that mixing them is right."""
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def dark(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def spread_over(tri_pos, step):
    """Dots over triangles, at most step apart: (triangle of each dot, its three shares)."""
    e = np.max([np.linalg.norm(tri_pos[:, i] - tri_pos[:, i - 1], axis=1) for i in range(3)], 0)
    n = np.clip(np.ceil(e / step).astype(int), 1, 60)
    who, k = [np.zeros(0, int)], [np.zeros((0, 3))]
    for m in np.unique(n):
        t = np.nonzero(n == m)[0]
        a, b = np.meshgrid(np.arange(m), np.arange(m), indexing="ij")
        up = (a + b) < m
        dn = (a + b) < m - 1
        g = np.concatenate([np.stack([a[up] + 1 / 3, b[up] + 1 / 3], 1), np.stack([a[dn] + 2 / 3, b[dn] + 2 / 3], 1)]) / m
        g = np.column_stack([1 - g.sum(1), g])
        who.append(np.repeat(t, len(g)))
        k.append(np.tile(g, (len(t), 1)))
    return np.concatenate(who), np.concatenate(k).astype(np.float32)


class Dust:
    """pos, normal (soft), bump (with the small folds), color (amount of light), rough, shade, weight, kind, on (thin things painted over the face)."""

    def __init__(self, f, bones, step=0.0024):
        self.bones = bones
        fingers = lambda n: re.match(r"^(index|middle|ring|pinky|thumb)_", n)
        hand = bones.pose("idle", 0.0, fingers)           # hands hang loosely, as in the moves
        got = []
        self.near = 0
        self.sheets = []                                  # what every triangle looks like, for eyes that look straight at it
        for m in f.j["meshes"]:
            if m["name"] == "far":
                continue
            for p in m["primitives"]:
                a = p["attributes"]
                mat = f.j["materials"][p["material"]]
                tri = f.values(p["indices"]).reshape(-1, 3).astype(int)
                self.near += len(tri)
                w = np.zeros((len(f.values(a["POSITION"])), len(bones.names)), np.float32)
                jo, we = f.values(a["JOINTS_0"]).astype(int), f.values(a["WEIGHTS_0"])
                for i in range(4):
                    np.add.at(w, (np.arange(len(w)), jo[:, i]), we[:, i])
                pos = bones.bend(f.values(a["POSITION"]).astype(float), w, hand)
                R = hand[0]
                n0 = f.values(a["NORMAL"]).astype(float)
                nor = unit(np.einsum("vb,bij,vj->vi", w, R, n0, optimize=True))
                got += self.one(f, mat, pos, nor, f.values(a["TEXCOORD_0"]).astype(float), f.values(a["COLOR_0"]), w, tri, step)
        for k in ("pos", "normal", "bump", "color", "rough", "shade", "weight", "kind", "on", "piece"):
            setattr(self, k, np.concatenate([g[k] for g in got]))

    def at(self, tri, k):
        """The same facts at any place of the near person. tri: number of the triangle, counted through all sheets; k: its three shares."""
        out, start = {}, 0
        for s in self.sheets:
            m = (tri >= start) & (tri < start + len(s["corners"]))
            if m.any():
                for n, v in self.look(tri[m] - start, k[m], *s["look"]).items():
                    out.setdefault(n, np.zeros((len(tri),) + v.shape[1:], v.dtype))[m] = v
            start += len(s["corners"])
        return out

    def one(self, f, mat, pos, nor, uv, col, w, tri, step):
        b, what = self.bones, mat["name"]
        pb = mat["pbrMetallicRoughness"]
        pic = f.picture(pb["baseColorTexture"]["index"])
        orm = f.picture(pb["metallicRoughnessTexture"]["index"]) if "metallicRoughnessTexture" in pb else None
        nm = f.picture(mat["normalTexture"]["index"]) if "normalTexture" in mat else None
        lp = pieces(pos, tri)
        kind = np.zeros(len(tri), int)
        on = np.zeros(len(tri), bool)
        drop = np.zeros(len(tri), bool)
        eye = b.at[b.id["eye_l"]]
        hip = b.at[b.id["thigh_l"], 1]
        c = pos[tri]
        green = col[tri][:, :, 1].mean(1)
        if what == "skin":
            drop = np.abs(green - 0.5) < 0.2                  # teeth
        elif what == "hair":
            kind[:] = HAIR
        elif what == "soft":
            on[:] = True
            drop = np.abs(green - 0.75) < 0.1                 # panes of glasses
        else:
            for q in np.unique(lp):
                m = lp == q
                lo, hi = c[m].reshape(-1, 3).min(0), c[m].reshape(-1, 3).max(0)
                heads = w[tri[m]].reshape(-1, w.shape[1]).sum(0)
                if heads[b.id["head"]] > 0.6 * heads.sum():
                    if hi[2] - lo[2] < 0.03 and lo[0] < -0.03 and hi[0] > 0.03 and lo[1] < eye[1] + 0.02 and lo[2] > eye[2]:
                        on[m] = True                          # the frame of glasses
                    elif hi[0] - lo[0] < 0.025 and hi[2] - lo[2] > 0.07 and hi[1] - lo[1] < 0.06:
                        on[m] = True                          # and its arms
                    else:
                        kind[m] = HAT
                elif hi[1] < 0.24:
                    kind[m] = SHOES
                elif lo[1] < 0.35 * hip and hi[1] < hip + 0.35:
                    kind[m] = LEGS
                elif np.abs(c[m][..., 0]).max() > 0.21:
                    kind[m] = TOP
                else:
                    kind[m] = UNDER
        size = np.linalg.norm(np.cross(c[:, 1] - c[:, 0], c[:, 2] - c[:, 0]), axis=1)
        plain = light(look_up(pic, uv[tri].mean(1))[:, :3])
        shirt = np.zeros((len(tri), 3), np.float32)           # the usual colour of the whole piece of cloth
        for q in np.unique(lp):
            m = lp == q
            o = np.argsort(plain[m] @ [0.2126, 0.7152, 0.0722])
            shirt[m] = plain[m][o[np.searchsorted(np.cumsum(size[m][o]), size[m].sum() / 2)]]
        t = np.nonzero(~drop)[0]
        up = c[t][:, :, 1].min(1) > b.at[b.id["neck_01"], 1]            # the head gets more dots than the rest
        a, z = spread_over(c[t[~up]], step), spread_over(c[t[up]], step * 0.6)
        t = np.concatenate([t[~up], t[up]])
        who, k = np.concatenate([a[0], z[0] + (~up).sum()]), np.concatenate([a[1], z[1]])
        who = t[who]
        look = (what, pic, orm, nm, pos, nor, uv, col, w, tri, c, kind, on, shirt)
        self.sheets.append({"corners": c, "drop": drop, "kind": kind, "on": on, "look": look})
        r = self.look(who, k, *look)
        keep = r.pop("full") > (0.45 if what == "hair" else 0.30 if what == "soft" else -1)
        return [{k_: v[keep] for k_, v in r.items()}]

    def look(self, who, k, what, pic, orm, nm, pos, nor, uv, col, w, tri, c, kind, on, shirt):
        b = self.bones
        mix = lambda v: np.einsum("ij,ijk->ik", k, v[tri[who]].astype(np.float32))
        P, N, UV, C = mix(pos), unit(mix(nor)), mix(uv), mix(col)
        tex = look_up(pic, UV)
        rgb = light(tex[:, :3])
        s = C[:, :1]
        rough = np.full(len(P), 0.62, np.float32)
        ao = s[:, 0].copy()
        if what == "skin":                                    # the same sums as in skin.gdshader and cloth.gdshader (0.53: its light creeps round and is weaker)
            iris = np.clip((C[:, 1:2] - 0.7) / 0.2, 0, 1)
            deep = np.maximum(s, 0.02) ** np.array([0.62, 1.0, 1.12])
            rgb = rgb * (1 + (np.where(iris > 0.5, s, deep) - 1) * 0.55) * np.where(iris > 0.5, 0.62, 0.53)
            sun = 0.3 + 0.7 * np.clip(s / 0.2, 0, 1)              # so deep that no sun gets there
            rgb = rgb * np.where(iris > 0.5, 1, sun)
            ao = np.where(iris[:, 0] > 0.5, ao, ao * (0.15 + 0.85 * np.clip((ao - 0.20) / 0.14, 0, 1)))
            rough = look_up(orm, UV)[:, 1]
            rough = np.where(iris[:, 0] > 0.5, 0.80, rough)      # a mirror as large as a dot of the picture would hide the eye
        elif what == "cloth":
            o = look_up(orm, UV)
            rgb = rgb * (0.62 + 0.38 * s) * (0.3 + 0.7 * np.clip(s / 0.2, 0, 1))      # so deep (or so thin) that no sun gets there
            rough, ao = np.maximum(o[:, 1], 0.55 * o[:, 2]), ao * o[:, 0]
            rgb = rgb * (1 - 0.6 * o[:, 2:3])                  # buckles and zips are metal on the near person: they mirror a dark street and are no white spots
        elif what == "hair":
            rgb = rgb * (0.45 + 0.55 * s)
            rough[:] = 0.97                                    # hair, see picture "mix"
        else:
            rgb = rgb * (0.45 + 0.55 * s)
            rough[:] = 0.8
            ao = np.where(C[:, 1] > 0.8, 0.55, 0.94)          # how strongly lashes and brows cover the face
        ao = np.where(on[who], 0.9 if what == "cloth" else ao, ao)
        B = N.copy()
        if nm is not None:
            q = look_up(nm, UV)[:, :2] * 2 - 1
            e1, e2 = c[:, 1] - c[:, 0], c[:, 2] - c[:, 0]
            u = uv[tri]
            d1, d2 = u[:, 1] - u[:, 0], u[:, 2] - u[:, 0]
            r = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
            r = np.where(np.abs(r) < 1e-14, 1e-14, r)[:, None]
            T, D = unit((e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / r), unit((e2 * d1[:, :1] - e1 * d2[:, :1]) / r)
            z = np.sqrt(np.clip(1 - (q ** 2).sum(1), 0.05, 1))
            B = unit(T[who] * q[:, :1] - D[who] * q[:, 1:2] + N * z[:, None])
        W = np.zeros((len(P), len(b.keep)), np.float32)
        full = mix(w)
        for i, j in enumerate(b.to):
            W[:, j] += full[:, i]
        r = dict(pos=P, normal=N, bump=B, color=rgb, rough=rough, shade=ao, weight=W, kind=kind[who], on=on[who], piece=shirt[who], full=tex[:, 3])
        return {k_: np.asarray(v, np.float32 if k_ not in ("kind", "on") else None) for k_, v in r.items()}
