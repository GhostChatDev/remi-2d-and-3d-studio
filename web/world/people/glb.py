"""Writes one .glb file (glTF 2.0): bones, pieces with weights and face shapes, pictures, moves. numpy only."""
import io
import json
import struct
import numpy as np
from PIL import Image


class Glb:
    def __init__(self):
        self.j = {"asset": {"version": "2.0", "generator": "make_people"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [],
                  "accessors": [], "bufferViews": [], "buffers": [], "materials": [], "textures": [], "images": [], "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}], "skins": [], "animations": []}
        self.b = bytearray()

    def view(self, raw, target=None):
        while len(self.b) % 4:
            self.b.append(0)
        v = {"buffer": 0, "byteOffset": len(self.b), "byteLength": len(raw)}
        if target:
            v["target"] = target
        self.b += raw
        self.j["bufferViews"].append(v)
        return len(self.j["bufferViews"]) - 1

    def values(self, a, kind, target=None, ends=False, normalized=False):
        code = {"f4": 5126, "u2": 5123, "u4": 5125, "u1": 5121}[a.dtype.str[1:]]
        d = {"bufferView": self.view(a.tobytes(), target), "componentType": code, "count": len(a), "type": kind}
        if normalized:
            d["normalized"] = True
        if ends:
            d["min"] = np.atleast_1d(a.min(0)).tolist()
            d["max"] = np.atleast_1d(a.max(0)).tolist()
        self.j["accessors"].append(d)
        return len(self.j["accessors"]) - 1

    def picture(self, img, name, jpg=0):
        f = io.BytesIO()
        if jpg:
            img.convert("RGB").save(f, "JPEG", quality=jpg)
        else:
            img.save(f, "PNG", optimize=True)
        self.j["images"].append({"bufferView": self.view(f.getvalue()), "mimeType": "image/jpeg" if jpg else "image/png", "name": name})
        self.j["textures"].append({"sampler": 0, "source": len(self.j["images"]) - 1, "name": name})
        return len(self.j["textures"]) - 1

    def material(self, d):
        self.j["materials"].append(d)
        return len(self.j["materials"]) - 1

    def node(self, d):
        self.j["nodes"].append(d)
        return len(self.j["nodes"]) - 1

    def surface(self, pos, normal, uv, color, weight, tri, material, shapes=None):
        """One draw call. weight: (V, bones) full table; the four strongest bones of each point are kept."""
        top = np.argsort(-weight, 1)[:, :4]
        w = np.take_along_axis(weight, top, 1)
        w = np.where(w < 0.01, 0, w)
        w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
        q = np.round(w * 65535).astype(int)
        q[:, 0] += 65535 - q.sum(1)
        top = np.where(q > 0, top, 0)
        A = 34962
        p = {"attributes": {
            "POSITION": self.values(pos.astype("<f4"), "VEC3", A, True), "NORMAL": self.values(normal.astype("<f4"), "VEC3", A), "TEXCOORD_0": self.values(uv.astype("<f4"), "VEC2", A),
            "COLOR_0": self.values(np.round(np.clip(color, 0, 1) * 65535).astype("<u2"), "VEC4", A, normalized=True),
            "JOINTS_0": self.values(top.astype("<u2"), "VEC4", A), "WEIGHTS_0": self.values(q.astype("<u2"), "VEC4", A, normalized=True)},
            "indices": self.values(tri.reshape(-1).astype("<u2" if len(pos) < 65535 else "<u4"), "SCALAR", 34963), "material": material}
        if shapes:
            p["targets"] = [{"POSITION": self.values(d.astype("<f4"), "VEC3", A, True), "NORMAL": self.values(n.astype("<f4"), "VEC3", A)} for d, n in shapes]
        return p

    def mesh(self, name, surfaces, shape_names=None):
        m = {"name": name, "primitives": surfaces}
        if shape_names:
            m["weights"] = [0.0] * len(shape_names)
            m["extras"] = {"targetNames": shape_names}
        self.j["meshes"].append(m)
        return len(self.j["meshes"]) - 1

    def move(self, name, times, tracks):
        """tracks: list of (node, "rotation" or "translation", values (len(times), 3 or 4))."""
        a = {"name": name, "samplers": [], "channels": []}
        t = self.values(np.asarray(times, "<f4"), "SCALAR", None, True)
        for node, path, v in tracks:
            v = np.asarray(v, "<f4")
            still = np.abs(v - v[0]).max() < 1e-5
            if still:
                if not hasattr(self, "_t0") or self._t0[0] != name:
                    self._t0 = (name, self.values(np.asarray(times[:1], "<f4"), "SCALAR", None, True))
                inp, v = self._t0[1], v[:1]
            else:
                inp = t
            a["samplers"].append({"input": inp, "output": self.values(v, "VEC4" if path == "rotation" else "VEC3"), "interpolation": "LINEAR"})
            a["channels"].append({"sampler": len(a["samplers"]) - 1, "target": {"node": node, "path": path}})
        self.j["animations"].append(a)

    def save(self, path):
        while len(self.b) % 4:
            self.b.append(0)
        self.j["buffers"] = [{"byteLength": len(self.b)}]
        d = {k: v for k, v in self.j.items() if v or k == "scene"}
        t = json.dumps(d, separators=(",", ":")).encode()
        t += b" " * (-len(t) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(t) + 8 + len(self.b)))
            f.write(struct.pack("<I4s", len(t), b"JSON") + t)
            f.write(struct.pack("<I4s", len(self.b), b"BIN\0") + bytes(self.b))
