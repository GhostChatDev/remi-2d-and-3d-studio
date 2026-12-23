"""Writes a person as GLB: 27 bones, meshes with several surfaces, face and hand shapes. Small numbers where the eye cannot tell.

    glb = Glb(names, parents, rest);  glb.mesh("face", surfaces, shapes=["blink_l", ...]);  glb.write(path, extras)
A surface: {"name", "p", "n", "uv", "joint" [n, 4], "weight" [n, 4], "color" [n, 4] 0..1, "tris", "light" (fewer triangles), "moves": {shape: (dp, dn)}}
"""
import json
import struct

import numpy as np

HALF = 2.4        # metres that 1.0 means in the file: places are 16 bit, 0.07 mm apart


class Glb:
    def __init__(self, names, parents, rest):
        self.bin = bytearray()
        self.views, self.access, self.meshes = [], [], []
        self.nodes = []
        self.all = []                                    # every surface, to be counted
        for i, n in enumerate(names):
            at = rest[i] - (rest[parents[i]] if parents[i] >= 0 else 0)
            node = {"name": n, "translation": [round(float(x), 6) for x in at]}
            kids = [k for k, q in enumerate(parents) if q == i]
            if kids:
                node["children"] = kids
            self.nodes.append(node)
        inverse = np.tile(np.eye(4) * [HALF, HALF, HALF, 1], (len(names), 1, 1))
        inverse[:, 3, :3] = -np.asarray(rest)            # rows here are the columns of the file
        self.count = len(names)
        self.inverse = self._put(inverse.astype("<f4"), "MAT4")

    def _view(self, raw):
        while len(self.bin) % 4:
            self.bin.append(0)
        self.views.append({"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(raw)})
        self.bin += raw
        return len(self.views) - 1

    def _put(self, a, kind, normalized=False, limits=False, target=0):
        code = {"<f4": 5126, "<i2": 5122, "<u2": 5123, "|u1": 5121, "|i1": 5120, "<u4": 5125}[a.dtype.str]
        rec = {"componentType": code, "count": len(a), "type": kind}
        if normalized:
            rec["normalized"] = True
        if limits:
            rec["min"], rec["max"] = [int(x) for x in a.min(0)], [int(x) for x in a.max(0)]
        width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[kind]
        size = a.dtype.itemsize * width
        raw = a.reshape(len(a), -1)
        stride = 0
        if size % 4 and target == 34962:                 # points must begin at multiples of 4 bytes
            stride = size + 4 - size % 4
            raw = np.concatenate([raw, np.zeros((len(a), (stride - size) // a.dtype.itemsize), a.dtype)], 1)
        rec["bufferView"] = self._view(raw.tobytes())
        if stride:
            self.views[-1]["byteStride"] = stride
        if target:
            self.views[-1]["target"] = target
        self.access.append(rec)
        return len(self.access) - 1

    def _move(self, dp, dn):
        """A shape: only the points it moves."""
        out = {}
        q = np.round(dp / HALF * 32767).astype("<i2")
        m = np.round(np.clip(dn / 2.0, -1, 1) * 127).astype("|i1") if dn is not None else np.zeros((len(dp), 3), "|i1")
        some = np.flatnonzero((np.abs(q).max(1) > 4) | (np.abs(m).max(1) > 6))
        if len(some) == 0:
            some = np.array([0])
        ix = self._view(some.astype("<u2").tobytes())
        for key, a in (("POSITION", q),) + ((("NORMAL", m),) if dn is not None else ()):
            rec = {"componentType": 5122 if key == "POSITION" else 5120, "normalized": True, "count": len(a), "type": "VEC3",
                   "sparse": {"count": len(some), "indices": {"bufferView": ix, "componentType": 5123}, "values": {"bufferView": self._view(a[some].tobytes())}}}
            if key == "POSITION":
                rec["min"], rec["max"] = [int(x) for x in np.minimum(a.min(0), 0)], [int(x) for x in np.maximum(a.max(0), 0)]
            self.access.append(rec)
            out[key] = len(self.access) - 1
        return out

    def mesh(self, name, surfaces, shapes=()):
        prims, few = [], []
        self.all += surfaces
        for s in surfaces:
            n = len(s["p"])
            w = np.asarray(s["weight"], float)
            w = np.round(w / w.sum(1, keepdims=True) * 255).astype(int)
            w[np.arange(n), w.argmax(1)] += 255 - w.sum(1)
            attr = {"POSITION": self._put(np.round(s["p"] / HALF * 32767).astype("<i2"), "VEC3", True, True, 34962),
                    "NORMAL": self._put(np.round(s["n"] * 127).astype("|i1"), "VEC3", True, target=34962),
                    "TEXCOORD_0": self._put(np.round(np.clip(s["uv"], 0, 1) * 65535).astype("<u2"), "VEC2", True, target=34962),
                    "JOINTS_0": self._put(np.asarray(s["joint"]).astype("|u1"), "VEC4", target=34962),
                    "WEIGHTS_0": self._put(w.astype("|u1"), "VEC4", True, target=34962)}
            if s.get("tangent") is not None:
                attr["TANGENT"] = self._put(np.round(np.concatenate([s["tangent"], np.ones((n, 1))], 1) * 127).astype("|i1"), "VEC4", True, target=34962)
            if s.get("color") is not None:
                attr["COLOR_0"] = self._put(np.round(np.clip(s["color"], 0, 1) * 255).astype("|u1"), "VEC4", True, target=34962)
            prim = {"attributes": attr, "indices": self._put(np.asarray(s["tris"]).reshape(-1).astype("<u2"), "SCALAR", target=34963), "material": self._material(s["name"])}
            if shapes:
                zero = np.zeros_like(s["p"])
                prim["targets"] = [self._move(*s.get("moves", {}).get(k, (zero, zero if s["name"] != "hair" else None))) for k in shapes]
            prims.append(prim)
            few.append(dict(prim, indices=self._put(np.asarray(s["light"]).reshape(-1).astype("<u2"), "SCALAR", target=34963)))
        for m in ({"name": name, "primitives": prims}, {"name": name + "_light", "primitives": few}):      # the same points, fewer triangles
            if shapes:
                m["weights"] = [0] * len(shapes)
                m["extras"] = {"targetNames": list(shapes)}
            self.meshes.append(m)

    def _material(self, name):
        if not hasattr(self, "materials"):
            self.materials = []
        for i, m in enumerate(self.materials):
            if m["name"] == name:
                return i
        self.materials.append({"name": name, "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.7}})
        return len(self.materials) - 1

    def write(self, path, name, extras):
        nodes = list(self.nodes)
        kids = [0]
        for i, m in enumerate(self.meshes):
            kids.append(len(nodes))
            nodes.append({"name": m["name"], "mesh": i, "skin": 0})
        nodes.append({"name": name, "children": kids, "extras": extras})
        doc = {"asset": {"version": "2.0", "generator": "tools/people"}, "extensionsUsed": ["KHR_mesh_quantization"],
               "scene": 0, "scenes": [{"nodes": [len(nodes) - 1]}], "nodes": nodes, "meshes": self.meshes, "materials": self.materials,
               "skins": [{"joints": list(range(self.count)), "skeleton": 0, "inverseBindMatrices": self.inverse}],
               "accessors": self.access, "bufferViews": self.views, "buffers": [{"byteLength": len(self.bin)}]}
        text = json.dumps(doc, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        raw = bytes(self.bin) + b"\0" * (-len(self.bin) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(raw)))
            f.write(struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(raw), b"BIN\0") + raw)
