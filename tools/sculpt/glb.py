"""Writes a body as .glb, on the bones and with the moves of another one: every piece must know its weights for those bones."""
import io, json, struct
import numpy as np

KIND = {"f4": 5126, "u4": 5125, "u2": 5123, "u1": 5121}
WIDE = {1: "SCALAR", 2: "VEC2", 3: "VEC3", 4: "VEC4", 16: "MAT4"}


def read(path):
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    return json.loads(raw[20:20 + n]), raw[28 + n:]


class Glb:
    def __init__(self):
        self.bin, self.at = [], 0
        self.j = {"asset": {"version": "2.0", "generator": "Remi Studio, tools/sculpt"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "materials": [], "accessors": [], "bufferViews": []}

    def view(self, data):
        data += b"\0" * (-len(data) % 4)
        self.j["bufferViews"].append({"buffer": 0, "byteOffset": self.at, "byteLength": len(data)})
        self.bin.append(data)
        self.at += len(data)
        return len(self.j["bufferViews"]) - 1

    def put(self, a, box=False):
        a = np.ascontiguousarray(a)
        k = 1 if a.ndim == 1 else a.shape[1]
        out = {"bufferView": self.view(a.tobytes()), "componentType": KIND[a.dtype.str[1:]], "count": len(a), "type": WIDE[k]}
        if box:
            out["min"], out["max"] = [float(x) for x in np.atleast_1d(a.min(0))], [float(x) for x in np.atleast_1d(a.max(0))]
        self.j["accessors"].append(out)
        return len(self.j["accessors"]) - 1

    def picture(self, image, name, quality=93):
        made = io.BytesIO()
        image.save(made, "JPEG", quality=quality, subsampling=0)
        self.j.setdefault("images", []).append({"bufferView": self.view(made.getvalue()), "mimeType": "image/jpeg", "name": name})
        self.j.setdefault("textures", []).append({"source": len(self.j["images"]) - 1})
        return len(self.j["textures"]) - 1

    def bones_of(self, path, name):
        """Bones and moves of that file. Gives the names of the bones in their order."""
        j, raw = read(path)

        def take(i):
            a, v = j["accessors"][i], j["bufferViews"][j["accessors"][i]["bufferView"]]
            t = {v_: k for k, v_ in KIND.items()}[a["componentType"]]
            k = {v_: k for k, v_ in WIDE.items()}[a["type"]]
            return np.frombuffer(raw, "<" + t, a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape((a["count"], k) if k > 1 else a["count"])
        skin = j["skins"][0]
        new = {old: i for i, old in enumerate(skin["joints"])}
        for old in skin["joints"]:
            self.j["nodes"].append({k: v for k, v in j["nodes"][old].items() if k in ("name", "translation", "rotation", "scale")} | ({"children": [new[c] for c in j["nodes"][old]["children"] if c in new]} if j["nodes"][old].get("children") else {}))
        inside = {c for n in self.j["nodes"] for c in n.get("children", [])}
        self.j["skins"] = [{"joints": list(range(len(new))), "inverseBindMatrices": self.put(take(skin["inverseBindMatrices"]).astype("<f4"))}]
        self.top = {"name": name, "children": [i for i in range(len(new)) if i not in inside]}
        self.j["animations"], had = [], {}

        def once(i, box):
            if i not in had:
                had[i] = self.put(take(i).astype("<f4"), box)
            return had[i]
        for a in j["animations"]:
            self.j["animations"].append({"name": a["name"], "samplers": [{"input": once(s["input"], True), "output": once(s["output"], False), "interpolation": s.get("interpolation", "LINEAR")} for s in a["samplers"]],
                "channels": [{"sampler": c["sampler"], "target": {"node": new[c["target"]["node"]], "path": c["target"]["path"]}} for c in a["channels"] if c["target"]["node"] in new]})
        return [n["name"] for n in self.j["nodes"]]

    def mesh(self, name, parts):
        """parts: [material number, {"p", "n", "t", "uv", "tri", "joints", "weights", "c"}]; what is missing is left out."""
        self.j["meshes"].append({"name": name, "primitives": []})
        for material, m in parts:
            is_ = {"POSITION": self.put(m["p"].astype("<f4"), True), "NORMAL": self.put(m["n"].astype("<f4"))}
            if "t" in m:
                is_["TANGENT"] = self.put(m["t"].astype("<f4"))
            if "uv" in m:
                is_["TEXCOORD_0"] = self.put(m["uv"].astype("<f4"))
            if "joints" in m:
                is_["JOINTS_0"], is_["WEIGHTS_0"] = self.put(m["joints"].astype("<u2")), self.put(m["weights"].astype("<f4"))
            self.j["meshes"][-1]["primitives"].append({"attributes": is_, "indices": self.put(m["tri"].astype("<u4").ravel()), "material": material})
        node = {"name": name, "mesh": len(self.j["meshes"]) - 1}
        if "skins" in self.j:
            node["skin"] = 0
        self.j["nodes"].append(node)
        return len(self.j["nodes"]) - 1

    def save(self, path, nodes):
        if "skins" in self.j:
            self.top["children"] = nodes + self.top["children"]
            self.j["nodes"].append(self.top)
            nodes = [len(self.j["nodes"]) - 1]
        self.j["scenes"][0]["nodes"] = nodes
        self.j["buffers"] = [{"byteLength": self.at}]
        text = json.dumps(self.j, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        data = b"".join(self.bin)
        with open(path, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(data)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(data), b"BIN\0") + data)
