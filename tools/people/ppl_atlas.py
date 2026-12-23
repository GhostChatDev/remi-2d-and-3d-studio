"""One picture of 1024 x 1024 for the whole skin: half of it for the head, most of that for the face. Both hands share a place, both feet too.

    a = atlas()        a.uv [n, 2] new places; a.face, a.bary: which triangle covers a pixel and where; a.spread(values per point) -> picture
"""
import os

import numpy as np

import ppl_data
from ppl_body import tris

SIZE = 2048
K = SIZE // 1024                                         # every place below is written for 1024
HEAD_HIGH = 560 * K
## Islands of the source picture (v counted downwards): x, y, width, height there -> x, y, pixels for one unit here.
ISLANDS = {"body": ((0.0, 0.015, 0.765, 0.86), (2, 566, 536)), "hand": ((0.355, 0.795, 0.205, 0.205), (424, 566, 1130)), "foot": ((0.018, 0.825, 0.18, 0.17), (664, 566, 1130)),
           "mouth": ((0.75, 0.855, 0.18, 0.14), (880, 566, 780)), "small": ((0.008, 0.36, 0.148, 0.1), (880, 690, 780))}


def _warp(lo, hi, middle, width, much):
    """Gives the middle more room: a rising curve 0..1 over lo..hi."""
    t = np.linspace(lo, hi, 2001)
    d = 1.0 + much * np.exp(-((t - middle) / width) ** 2)
    c = np.concatenate([[0], np.cumsum((d[1:] + d[:-1]) / 2)])
    return t, c / c[-1]


def _head(uv):
    a, b = _warp(0.140, 0.860, 0.516, 0.115, 1.55), _warp(0.638, 0.996, 0.895, 0.070, 1.55)
    return np.stack([np.interp(uv[:, 1], *a) * (SIZE - 4) + 2, np.interp(uv[:, 0], *b) * (HEAD_HIGH - 4) + 2], 1)


class Atlas:
    def spread(self, values):
        """Values of the points -> a picture, float32; empty places are 0."""
        values = np.asarray(values, np.float32)
        out = np.zeros((SIZE * SIZE,) + values.shape[1:], np.float32)
        at = self.inside
        v = values[self.tri[self.face[at]]]
        b = self.bary[at]
        out[at] = np.einsum("nk,nk...->n...", b, v)
        return out.reshape((SIZE, SIZE) + values.shape[1:])


_atlas = None


def atlas():
    global _atlas
    if _atlas:
        return _atlas
    b = ppl_data.base()
    a = Atlas()
    old = b.uv * [1, -1] + [0, 1]
    q, qt = b.faces["body"], b.face_uv["body"]
    a.tri, a.tri_uv = tris4(q, qt)
    left = _islands(old, a.tri_uv)
    a.part = left[a.tri_uv[:, 0]]
    a.uv_part = left
    new = np.zeros((len(old), 2))
    some = left == "head"
    new[some] = _head(old[some])
    for name, ((x, y, w, h), (px, py, k)) in ISLANDS.items():
        some = left == name
        o = old[some].copy()
        if name == "hand":                               # the second hand lies on the first, mirrored
            o[:, 0] = np.where(o[:, 0] > 0.5625, 1.125 - o[:, 0], o[:, 0])
        if name == "foot":
            o[:, 0] = np.where(o[:, 0] > 0.1975, 0.395 - o[:, 0], o[:, 0])
        new[some] = ((o - [x, y]) * k + [px, py]) * K
    a.uv = new / SIZE
    keep = os.path.join(ppl_data.home(), "atlas_%d.npz" % (int(np.abs(new).sum() * 1000) % 10 ** 9))
    if os.path.exists(keep):
        z = np.load(keep)
        a.face, a.bary = z["face"], z["bary"]
    else:
        a.face, a.bary = _raster(new[a.tri_uv], SIZE)
        np.savez(keep, face=a.face, bary=a.bary)
    a.inside = np.flatnonzero(a.face >= 0)
    _atlas = a
    return a


def _islands(uv, faces):
    """The name of the island of each picture place."""
    label = np.arange(len(uv))
    while True:                                          # the smallest number runs through each island
        least = label[faces].min(1)
        was = label.copy()
        for k in range(3):
            np.minimum.at(label, faces[:, k], least)
        label = label[label]
        if (label == was).all():
            break
    out = np.full(len(uv), "", dtype=object)
    for one in np.unique(label[faces]):
        some = label == one
        x, y = (uv[some].min(0) + uv[some].max(0)) / 2
        out[some] = "head" if x > 0.64 and y < 0.7 else "mouth" if x > 0.77 else "small" if x < 0.2 and y < 0.5 else "body" if y < 0.7 else "foot" if x < 0.38 else "hand"
    return out


def tris4(q, qt):
    a = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
    b = np.concatenate([qt[:, [0, 1, 2]], qt[:, [0, 2, 3]]])
    ok = (a[:, 0] != a[:, 1]) & (a[:, 1] != a[:, 2]) & (a[:, 0] != a[:, 2])
    return a[ok], b[ok]


def _raster(t, size, fat=0.75):
    """Triangles [m, 3, 2] in pixels -> face number and weights of each pixel; edges are a little fat so that no seam stays empty."""
    face = np.full(size * size, -1, np.int32)
    bary = np.zeros((size * size, 3), np.float32)
    best = np.full(size * size, -1e9, np.float32)
    for i, (a, b, c) in enumerate(t):
        lo = np.maximum(np.floor(np.min((a, b, c), 0) - fat - 0.5), 0).astype(int)
        hi = np.minimum(np.ceil(np.max((a, b, c), 0) + fat), size - 1).astype(int)
        if (hi < lo).any():
            continue
        x, y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
        px, py = x.ravel() + 0.5, y.ravel() + 0.5
        d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(d) < 1e-9:
            continue
        w1 = ((px - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (py - a[1])) / d
        w2 = ((b[0] - a[0]) * (py - a[1]) - (px - a[0]) * (b[1] - a[1])) / d
        w = np.stack([1 - w1 - w2, w1, w2], 1)
        # distance outside in pixels: weight times the height of the triangle over that side
        high = np.array([abs(d) / max(np.linalg.norm(c - b), 1e-6), abs(d) / max(np.linalg.norm(a - c), 1e-6), abs(d) / max(np.linalg.norm(b - a), 1e-6)])
        out = np.minimum((w * high).min(1), 0)
        k = y.ravel() * size + x.ravel()
        ok = (out > -fat) & (out > best[k])
        k, w = k[ok], np.clip(w[ok], 0, 1)
        face[k], best[k] = i, out[ok]
        bary[k] = w / w.sum(1, keepdims=True)
    return face, bary


def fill(picture, inside, rounds=11):
    """Runs the colour over the edges of the islands, so that a small copy of the picture shows no seam."""
    levels = [(picture * inside[..., None], inside.astype(np.float32))]
    while levels[-1][0].shape[0] > 1 and len(levels) < rounds:
        p, w = levels[-1]
        s = p.shape[0] // 2
        w2 = w.reshape(s, 2, s, 2).sum((1, 3))
        p2 = p.reshape(s, 2, s, 2, -1).sum((1, 3))
        full = np.minimum(w2, 1.0)
        levels.append((p2 / np.maximum(w2, 1e-6)[..., None] * full[..., None], full))
    p, w = levels[-1]
    out = p / np.maximum(w, 1e-6)[..., None]
    for p, w in levels[-2::-1]:
        out = np.repeat(np.repeat(out, 2, 0), 2, 1)
        out = p + out * (1 - w)[..., None]
    return out
