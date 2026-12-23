"""A net spread out on a picture: for each pixel the triangle, its weights, how the picture lies on the body there. Values of points become pictures."""
import hashlib
import os

import numpy as np

import ppl_atlas
import ppl_data

SIZE = 1024 if os.environ.get("SMALL") else 2048       # SMALL=1: a quick sketch with pictures of half the size

unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


class Sheet:
    def __init__(self, p, tris, uv, size, keep=False, fat=1.0):
        """p [n, 3] metres; tris [m, 3]; uv [m, 3, 2] places of the corners in pixels of a square picture"""
        self.p, self.tris, self.uv, self.size = p, np.asarray(tris), np.asarray(uv, float), size
        name = None
        if keep:
            name = os.path.join(ppl_data.home(), "sheet_%s_%d.npz" % (hashlib.md5(self.uv.astype(np.float32).tobytes()).hexdigest()[:12], size))
        if name and os.path.exists(name):
            z = np.load(name)
            self.face, self.bary = z["face"], z["bary"]
        else:
            self.face, self.bary = ppl_atlas._raster(self.uv, size, fat)
            if name:
                np.savez(name, face=self.face, bary=self.bary)
        self.at = np.flatnonzero(self.face >= 0)
        self.f = self.face[self.at]
        self.b = self.bary[self.at]
        a, b, c = p[self.tris].transpose(1, 0, 2)
        e1, e2 = b - a, c - a
        d1, d2 = self.uv[:, 1] - self.uv[:, 0], self.uv[:, 2] - self.uv[:, 0]
        det = d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]
        det = np.where(np.abs(det) < 1e-9, 1e-9, det)
        self.tu = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / det[:, None]        # metres in space for a pixel to the right
        self.tv = (e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) / det[:, None]        # and downwards
        n = np.cross(e1, e2)
        area = np.linalg.norm(n, axis=1)
        self.fn = n / np.maximum(area, 1e-12)[:, None]
        E, F, G = (self.tu ** 2).sum(1), (self.tu * self.tv).sum(1), (self.tv ** 2).sum(1)
        k = np.maximum(E * G - F * F, 1e-20)[:, None]
        self.gu = (self.tu * G[:, None] - self.tv * F[:, None]) / k          # pixels to the right for a metre in space
        self.gv = (self.tv * E[:, None] - self.tu * F[:, None]) / k
        self.dense = np.clip(np.sqrt(np.abs(det) / np.maximum(area, 1e-12)), 1, 1e5)      # pixels for a metre

    def flat(self, values):
        """Values of the points -> one row for each covered pixel."""
        v = np.asarray(values, np.float32)[self.tris[self.f]]
        return np.einsum("nk,nk...->n...", self.b, v)

    def of_faces(self, values):
        return np.asarray(values)[self.f]

    def picture(self, rows, empty=0.0):
        rows = np.asarray(rows, np.float32)
        out = np.full((self.size * self.size,) + rows.shape[1:], empty, np.float32)
        out[self.at] = rows
        return out.reshape((self.size, self.size) + rows.shape[1:])

    def angle(self, way):
        """[pixels, 3] a direction in space -> the angle it has on the picture."""
        return np.arctan2((self.gv[self.f] * way).sum(1), (self.gu[self.f] * way).sum(1))

    def slopes(self, height):
        """A picture of heights in metres -> per pixel its slope to the right and down (no unit), and the gradient in space."""
        inside = (self.face >= 0).reshape(self.size, -1)
        h = ppl_atlas.fill(np.where(inside, height, 0)[..., None], inside)[..., 0] if self.size in (512, 1024, 2048) else height
        du = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2
        dv = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
        du, dv = du.ravel()[self.at], dv.ravel()[self.at]
        g = self.gu[self.f] * du[:, None] + self.gv[self.f] * dv[:, None]
        long = np.linalg.norm(g, axis=1, keepdims=True)
        g = g * np.minimum(1, 1.2 / np.maximum(long, 1e-9))
        k = self.dense[self.f]
        return np.clip(np.stack([du * k, dv * k], 1), -1.2, 1.2), g


def fill(picture, inside):
    return ppl_atlas.fill(picture, inside, 12)
