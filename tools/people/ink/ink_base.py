"""Ink and light: what all parts share. The atlas of the skin twice as fine, a body with helper bones at elbow and knee, soft normals, a quick look without Godot."""
import hashlib
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import ppl_atlas            # noqa: E402
import ppl_body             # noqa: E402
import ppl_data             # noqa: E402
from ppl_body import BONE, arm_dir      # noqa: E402

SIZE = 2048
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a + 1e-12), 0, 1))
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
HELP = ["elbow_l", "elbow_r", "knee_l", "knee_r"]
HELP_OF = {"elbow_l": ("uarm_l", "farm_l"), "elbow_r": ("uarm_r", "farm_r"), "knee_l": ("thigh_l", "shin_l"), "knee_r": ("thigh_r", "shin_r")}

_fine = None


class Fine:
    """The atlas of tools/people with twice the pixels: which triangle covers a pixel, and where on the plain body it lies."""

    def __init__(self):
        a = ppl_atlas.atlas()
        self.a, self.uv, self.tri, self.tri_uv, self.part, self.uv_part = a, a.uv, a.tri, a.tri_uv, a.part, a.uv_part
        keep = os.path.join(ppl_data.home(), "ink_atlas_%d.npz" % SIZE)
        if os.path.exists(keep):
            z = np.load(keep)
            self.face, self.bary = z["face"], z["bary"]
        else:
            self.face, self.bary = ppl_atlas._raster(a.uv[a.tri_uv] * SIZE, SIZE, 1.0)
            np.savez(keep, face=self.face, bary=self.bary)
        self.inside = np.flatnonzero(self.face >= 0)
        f = self.face[self.inside]
        self.where = a.part[f].astype(str)
        self.place = self.of(ppl_data.base().points).astype(np.float32)
        self.facing = self.of(ppl_body.normals(ppl_data.base().points, a.tri)).astype(np.float32)

    def of(self, values):
        """Values of the points -> values of the covered pixels."""
        v = np.asarray(values)[self.tri[self.face[self.inside]]]
        return np.einsum("nk,nk...->n...", self.bary[self.inside], v)

    def picture(self, values, rounds=12):
        """Values of the covered pixels -> a picture, with the colours run over the edges."""
        v = np.asarray(values, np.float32).reshape(len(self.inside), -1)
        out = np.zeros((SIZE * SIZE, v.shape[1]), np.float32)
        out[self.inside] = v
        return ppl_atlas.fill(out.reshape(SIZE, SIZE, -1), (self.face >= 0).reshape(SIZE, SIZE), rounds)


def fine():
    global _fine
    _fine = _fine or Fine()
    return _fine


def neighbours(faces, n):
    e = np.concatenate([faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]])
    e = np.unique(np.sort(e, 1), axis=0)
    return e[:, 0], e[:, 1], np.maximum(np.bincount(e[:, 0], minlength=n) + np.bincount(e[:, 1], minlength=n), 1)


def relax(v, faces, rounds, much=0.6, keep=None):
    """Smooths values over a net. keep: 0..1 for each point, how much it stays."""
    a, b, count = neighbours(faces, len(v))
    v = v.copy()
    k = much if keep is None else much * (1 - keep)[(...,) + (None,) * (v.ndim - 1)]
    c = count[(...,) + (None,) * (v.ndim - 1)]
    for _ in range(rounds):
        s = np.zeros_like(v)
        np.add.at(s, a, v[b])
        np.add.at(s, b, v[a])
        v = v + (s / c - v) * k
    return v


def with_help(body, p, w27):
    """Weights of 27 bones -> with those of elbow and knee, which turn half the way: a bent joint keeps its thickness."""
    first = 27 + len(body.chain)
    w = np.zeros((len(p), first + len(HELP)))
    w[:, :27] = w27[:, :27]
    r = body.bones
    for k, name in enumerate(HELP):
        a, b = (BONE[x] for x in HELP_OF[name])
        d = unit(r[b] - r[a])
        both = w[:, a] + w[:, b]
        far = (p - r[b]) @ d
        h = 0.075 if name.startswith("elbow") else 0.095
        up, low = smooth(0, 1, np.clip(-far / h, 0, 1)), smooth(0, 1, np.clip(far / h, 0, 1))
        some = (both > 1e-4) & (np.abs(far) < np.linalg.norm(r[b + 1] - r[b]) * 0.8)
        w[some, a], w[some, b], w[some, first + k] = both[some] * up[some], both[some] * low[some], both[some] * (1 - up - low)[some]
    return w


def stand_in(body):
    """Gives a body its helper bones; body.weight27 keeps the old weights."""
    body.weight27 = body.weight
    body.weight = with_help(body, body.rest, body.weight27)
    return [(n, BONE[HELP_OF[n][0]], body.bones[BONE[HELP_OF[n][1]]]) for n in HELP]


def look(p, n, colour, out, views=("front", "side", "back"), high=900, box=None, tris=None):
    """Splats coloured places of the skin into a picture: a look in a second. p metres, looking to -z."""
    ims = []
    for v in views:
        s, c = {"front": (0, 1), "back": (0, -1), "side": (1, 0), "left": (-1, 0), "three": (0.6, 0.8), "face": (0.45, 0.89)}[v]
        x = -(p[:, 0] * c + p[:, 2] * s)
        z = -(p[:, 0] * -s + p[:, 2] * c)
        y = p[:, 1]
        x0, x1, y0, y1 = box or (-1.0, 1.0, 0, 2.0)
        k = high / (y1 - y0)
        w = int((x1 - x0) * k)
        i, j = ((x - x0) * k).astype(int), ((y1 - y) * k).astype(int)
        some = np.flatnonzero((i >= 0) & (i < w) & (j >= 0) & (j < high))
        o = some[np.argsort(z[some])]
        im = np.full((high, w, 3), 90, np.uint8)
        dep = np.full((high, w), -9.0)
        for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
            a, b = np.clip(i[o] + dx, 0, w - 1), np.clip(j[o] + dy, 0, high - 1)
            layer, zz = np.zeros((high, w), int) - 1, np.full((high, w), -9.0)
            layer[b, a], zz[b, a] = o, z[o]
            better = (layer >= 0) & (zz > dep + 0.004)
            im[better] = np.clip(colour[layer[better]] * 255, 0, 255)
            dep[better] = zz[better]
        ims.append(im)
    Image.fromarray(np.concatenate(ims, 1)).save(out)


def kept(make, *of):
    """Slow work is done once: the result lies in the data folder under the hash of all it was made from (and of the code that made it)."""
    code = open(sys.modules[make.__module__].__file__, "rb").read()
    key = hashlib.sha1(repr(of).encode() + code).hexdigest()[:20]
    path = os.path.join(ppl_data.home(), "kept_%s.npy" % key)
    if os.path.exists(path):
        return np.load(path, allow_pickle=True).item()
    out = make()
    np.save(path, np.array(out, dtype=object), allow_pickle=True)
    return out


def crotch(body):
    """How high the legs part."""
    p = body.rest[np.unique(body.base.faces["body"])]
    return float(p[(np.abs(p[:, 0]) < 0.014) & (p[:, 1] > 0.4), 1].min())
