"""The head of a young figure with large eyes ("eyes: #12c2b4, size 1.6"): sculpted in Blender (blender/doll_head.py), put on the neck of the usual body.

Its skin is painted bare, only with blush. Eyes, brows, nose and mouth are drawn in the game (pnt_skin.gdshader, big > 1.05), sharp at every size.
"""
import json
import os

import numpy as np

from pnt_brush import mix, rgb, soft
from pnt_mesh import Piece

MADE_FOR = 1.5                        # "head: 1.5"
WIDE_EYES = 0.0445                    # from the middle of the face to that of an eye
MOUTH = 0.052                         # so far under the eyes


def is_one(d):
    return d.get("eyes", {}).get("size", 1.0) > 1.05


class Doll:
    def __init__(self, f, d):
        with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "pnt_doll.json")) as file:
            j = json.load(file)
        k = d.get("head", {}).get("number", 1.0) / MADE_FOR
        root = f.at("head") * [0, 1, 0]
        self.k = k
        self.pos = (np.array(j["pos"], float).reshape(-1, 3) / 10000 - root) * k + root
        self.tri = np.array(j["tri"], int).reshape(-1, 3)
        self.eyes = (np.array(j["eyes"]) - root) * k + root

    def put(self, f):
        """Instead of the head of the body, of which only the neck stays."""
        b = f.body
        y = f.at("head")[1]
        chin = self.pos[:, 1].min()
        f.hidden |= (b.pos[:, 1] > y - 0.004) | (b.pos[:, 1] > chin - 0.02) & ((b.share("head") > 0.25) | (b.pos[:, 2] > 0.045))
        p = Piece("skin", self.pos, self.tri, f.one(len(self.pos), "head"), (0, -1, 0), line=0.8, fine=1.6)
        r = p.pos - self.eyes
        p.flow = np.stack([-r[:, 1] * np.sign(r[:, 0] + 1e-6) * 0.6, -0.05 - np.abs(r[:, 0]), 0 * r[:, 0]], 1)
        p.shapes = {k: np.zeros((len(p.pos), 3)) for k in b.shapes}
        p.open = 0.62
        f.head = p
        f.add(p, "skin_head")

    def marks(self, big):
        """What the drawn face must know: where its eyes and its mouth are, and how large."""
        e = self.eyes
        near = np.abs(self.pos[:, 0]) < 0.006
        y = e[1] - MOUTH * self.k
        z = self.pos[near & (np.abs(self.pos[:, 1] - y) < 0.006), 2].max()
        nice = lambda v: [round(float(x), 5) for x in v]
        return {"eyes": nice([WIDE_EYES * self.k, e[1], e[2]]), "lips_at": nice([0.0235 * self.k, y, z]), "big": round(float(big * 1.12 * self.k), 3)}

    def paint(self, d):
        skin = d.get("skin", {})
        base = rgb(skin.get("colour", "#c08a68"))
        blush = rgb(skin["cheeks"]) if "cheeks" in skin else np.clip(base * np.array([1.08, 0.80, 0.76]), 0, 1)
        e, k = self.eyes, self.k

        def face(piece, P, N, Q, c):
            if piece.stuff == "skin" and piece.pos.shape == self.pos.shape:
                x, y, z = P.T
                c = mix(c, blush, 0.55 * np.exp(-(((np.abs(x) - 0.106 * k) / (0.010 * k)) ** 2 + ((y - e[1] + 0.012) / (0.018 * k)) ** 2)) * soft(z, 0.05, 0.02))        # her ears
            return c
        face.details = lambda piece, P, c: c
        return face
