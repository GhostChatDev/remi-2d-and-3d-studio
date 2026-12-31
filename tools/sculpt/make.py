"""Block-out, sculpt, retopology, texture: a person of people/ as a model with pictures, bones and moves.
  python3 tools/sculpt/make.py tova out=art/tova.glb                 about a minute; needs numpy, scipy and Pillow
  ... size=1024            dots of its pictures (2048 if not said)        steps=shots/tova        writes <steps>_1_block.glb, _2_clay, _3_net too, to look at
  ... only=face,eye        these pieces alone, for trying
A thing without bones: `guns:spark` is the thing `spark` of things/guns.py."""
import importlib, os, sys, time
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "people"), os.path.join(HERE, "things")]
from glb import Glb
from sheet import bake, net, norm

EDGE = 6
SHINE = {"skin": "skin", "eye": "eye", "hair": "hair", "cloth": "gear", "metal": "gear", "glow": "glow"}
person = everyone = None


def begin(who, only):
    global person, everyone
    who, _, one_of = who.partition(":")
    person = importlib.import_module(who)
    everyone = [p for p in (person.pieces(one_of) if one_of else person.pieces()) if not only or p.name in only]
    for p in everyone:                       # where it is, and how large
        g = np.stack(np.meshgrid(np.linspace(0, 1, 25), np.linspace(0.0, 1.0, 17)), 0)
        at = p.surface(g[0], g[1])[0]
        p.low, p.high = at.reshape(-1, 3).min(0), at.reshape(-1, 3).max(0)
        p.wide = float(np.linalg.norm(np.diff(at, axis=1), axis=2).sum(1).max())
        p.tall = float(np.median(np.linalg.norm(np.diff(at, axis=0), axis=2).sum(0)))
    if any(p.mirror for p in everyone):      # what is mirrored shades both sides alike
        for p in list(everyone):
            if p.mirror and p.clay is not None:
                everyone.append(type("Twin", (), {"clay": staticmethod(lambda q, c=p.clay: c(q * np.array([1, 1, -1], np.float32))), "low": np.array([p.low[0], p.low[1], -p.high[2]]), "high": np.array([p.high[0], p.high[1], -p.low[2]]), "twin": True})())


def own():
    return [p for p in everyone if not hasattr(p, "twin")]


def pack(sizes, size):
    """Rows of rectangles, the tallest first. None if they do not fit."""
    x = y = row = 0
    out = {}
    for i in sorted(range(len(sizes)), key=lambda k: -sizes[k][1]):
        w, h = sizes[i][0] + 2 * EDGE, sizes[i][1] + 2 * EDGE
        if x + w > size:
            x, y, row = 0, y + row, 0
        if w > size or y + h > size:
            return None
        out[i] = (x, y)
        x, row = x + w, max(row, h)
    return [out[i] for i in range(len(sizes))]


def one(job):
    i, w, h = job
    return i, bake(own()[i], w, h, EDGE, everyone)


def to_srgb(c):
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.maximum(c, 1e-6) ** (1 / 2.4) - 0.055)


def joined(piece, m, place, wh, size, names, twin):
    """One piece of the net as it stands in the file: its layout, its weights, and the other side if it is mirrored."""
    n = len(m["p"])
    out = {"p": m["p"].copy(), "n": m["n"].copy(), "tri": m["tri"].copy()}
    if place is not None:
        out["uv"] = np.stack([(place[0] + EDGE + m["u"] * wh[0]) / size, (place[1] + EDGE + m["v"] * wh[1]) / size], 1)
        out["t"] = np.concatenate([m["t"], np.full((n, 1), -m["flip"], np.float32)], 1)
    w = piece.bones(m["p"], m["u"], m["v"]) if names else {}
    all_ = np.zeros((n, len(names)), np.float32)
    for bone, much in w.items():
        if twin and bone.endswith("_n"):
            bone = bone[:-2] + "_f"
        all_[:, names.index(bone)] += np.clip(much, 0, 1)
    if names:
        best = np.argsort(-all_, 1)[:, :4]
        much = np.take_along_axis(all_, best, 1)
        out["joints"], out["weights"] = np.where(much > 0, best, 0), much / much.sum(1, keepdims=True)
    if twin:
        for k in ("p", "n", "t"):
            if k in out:
                out[k][:, 2] *= -1
        if "t" in out:
            out["t"][:, 3] *= -1
        out["tri"] = out["tri"][:, ::-1]
    return out


def together(parts):
    out, first = {}, 0
    for m in parts:
        for k, v in m.items():
            out.setdefault(k, []).append(v + first if k == "tri" else v)
        first += len(m["p"])
    return {k: np.concatenate(v) for k, v in out.items()}


def main():
    said = dict(a.split("=", 1) for a in sys.argv[2:])
    who, size = sys.argv[1], int(said.get("size", 2048))
    only = set(said["only"].split(",")) if "only" in said else None
    clock = time.time()
    begin(who, only)
    mine = own()
    low, high = 200.0, 9000.0                                            # dots a metre: as many as fit
    for _ in range(18):
        mid = (low + high) / 2
        sizes = [(max(int(p.wide * p.dense * mid), 8), max(int(p.tall * p.dense * mid), 8)) for p in mine]
        spots = pack(sizes, size)
        low, high = (mid, high) if spots else (low, mid)
    sizes = [(max(int(p.wide * p.dense * low), 8), max(int(p.tall * p.dense * low), 8)) for p in mine]
    spots = pack(sizes, size)
    colour, relief, stuff = (np.full((size, size, 3), f, np.float32) for f in ((0.2, 0.2, 0.2), (0.5, 0.5, 1.0), (1.0, 0.8, 0.0)))
    nets = [net(p, *p.net) for p in mine]
    jobs = sorted(((i, *s) for i, s in enumerate(sizes)), key=lambda j: -j[1] * j[2])
    with ProcessPoolExecutor(int(said.get("jobs", os.cpu_count() or 2)), initializer=begin, initargs=(who, only)) as pool:
        for i, b in pool.map(one, jobs):
            (x, y), (w, h) = spots[i], sizes[i]
            m, p = nets[i], mine[i]
            here = np.s_[y:y + h + 2 * EDGE, x:x + w + 2 * EDGE]
            # the light net's own normal and direction, dot by dot, as the engine will have them: the relief is what is missing to the true one
            rows, cols = p.net[1] + 1, p.net[0] + 1
            grid = lambda a: a[:rows * cols].reshape(rows, cols, 3)
            uu, vv = m["u"][:rows * cols].reshape(rows, cols)[0], m["v"][:rows * cols].reshape(rows, cols)[:, 0]
            u1, v1 = (np.arange(-EDGE, w + EDGE) + 0.5) / w, (np.arange(-EDGE, h + EDGE) + 0.5) / h
            def spread(a):
                cu, cv = np.clip(u1, 0, 1), np.clip(v1, 0, 1)
                iu, iv = np.clip(np.searchsorted(uu, cu) - 1, 0, cols - 2), np.clip(np.searchsorted(vv, cv) - 1, 0, rows - 2)
                fu, fv = ((cu - uu[iu]) / (uu[iu + 1] - uu[iu]))[None, :, None], ((cv - vv[iv]) / (vv[iv + 1] - vv[iv]))[:, None, None]
                g = grid(a)
                return (g[iv][:, iu] * (1 - fu) + g[iv][:, iu + 1] * fu) * (1 - fv) + (g[iv + 1][:, iu] * (1 - fu) + g[iv + 1][:, iu + 1] * fu) * fv
            n, t = norm(spread(m["n"])), spread(m["t"])
            t = norm(t - n * (t * n).sum(-1, keepdims=True))
            s = np.cross(n, t) * -m["flip"]
            f = b["fine"]
            r = np.stack([(f * t).sum(-1), (f * s).sum(-1), np.maximum((f * n).sum(-1), 0.12)], -1)
            colour[here], relief[here] = b["colour"], norm(r) * 0.5 + 0.5
            stuff[here] = np.stack([b["ao"], b["rough"], b["metal"]], -1)
    byte = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8))
    out = said.get("out", who.split(":")[-1] + ".glb")
    root = os.path.join(HERE, "..", "..")
    tris = sum(len(m["tri"]) * (2 if p.mirror else 1) for m, p in zip(nets, mine))

    def write(path, nets, picture, flat=False):
        g = Glb()
        names = g.bones_of(os.path.join(root, person.BONES), person.NAME) if person.BONES else []
        parts = {}
        for i, (p, m) in enumerate(zip(mine, nets)):
            for twin in (False, True)[:1 + p.mirror]:
                parts.setdefault(SHINE[p.stuff] if picture else "clay", []).append(joined(p, m, spots[i] if picture else None, sizes[i], size, names, twin))
        if picture:
            c, r, o = g.picture(byte(to_srgb(colour)), "colour"), g.picture(byte(relief), "relief", 95), g.picture(byte(stuff), "stuff", 92)
        todo = []
        for name, some in parts.items():
            if picture:
                g.j["materials"].append({"name": name, "pbrMetallicRoughness": {"baseColorTexture": {"index": c}, "metallicRoughnessTexture": {"index": o}}, "normalTexture": {"index": r}, "occlusionTexture": {"index": o}} | ({"doubleSided": True} if name == "hair" else {}) | ({"emissiveTexture": {"index": c}, "emissiveFactor": [1, 1, 1]} if name == "glow" else {}))
            else:
                g.j["materials"].append({"name": "clay", "pbrMetallicRoughness": {"baseColorFactor": [0.42, 0.40, 0.38, 1], "metallicFactor": 0, "roughnessFactor": 0.62}})
            todo.append((len(g.j["materials"]) - 1, together(some)))
        g.save(path, [g.mesh("body", todo)])

    write(out, nets, True)
    if "steps" in said:
        os.makedirs(os.path.dirname(said["steps"]) or ".", exist_ok=True)
        blocks = []
        for p in mine:
            m = net(p, 4, max(2, min(4, p.net[1] // 6)), True)
            t = m["tri"]
            a = m["p"][t]
            n = norm(np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]))
            blocks.append({"p": a.reshape(-1, 3), "n": np.repeat(n, 3, 0), "u": np.repeat(0.5, len(t) * 3), "v": np.repeat(0.5, len(t) * 3), "tri": np.arange(len(t) * 3).reshape(-1, 3), "flip": m["flip"], "t": np.repeat(n, 3, 0)})
        write(said["steps"] + "_1_block.glb", blocks, False)
        keep_ = colour.copy(), stuff.copy()
        colour[:] = np.array([0.42, 0.40, 0.38]) * (0.45 + 0.55 * stuff[..., :1])
        stuff[..., 1], stuff[..., 2] = 0.62, 0
        write(said["steps"] + "_2_clay.glb", nets, True)
        flat_relief = relief.copy()
        relief[:] = (0.5, 0.5, 1)
        colour[:] = (0.62, 0.60, 0.57)
        for i, (p, m) in enumerate(zip(mine, nets)):                    # the lines of the net, painted on
            (x, y), (w, h) = spots[i], sizes[i]
            rows, cols = p.net[1] + 1, p.net[0] + 1
            for a in m["u"][:cols]:
                k = int(x + EDGE + a * w)
                colour[y:y + h + 2 * EDGE, max(k - 1, x):k + 1] = 0.02
            for a in m["v"][:rows * cols:cols]:
                k = int(y + EDGE + a * h)
                colour[max(k - 1, y):k + 1, x:x + w + 2 * EDGE] = 0.02
        write(said["steps"] + "_3_net.glb", nets, True)
        colour[:], stuff[:], relief[:] = *keep_, flat_relief
    if "pictures" in said:
        for name, a in (("colour", to_srgb(colour)), ("relief", relief), ("stuff", stuff)):
            byte(a).save("%s_%s.png" % (said["pictures"], name))
    print("%s: %d triangles in %d pieces, %d squares, pictures %d (%.1f dots a mm), %.1f MB, %.0f s" % (person.NAME, tris, len(mine), sum(m["quads"] * (2 if p.mirror else 1) for m, p in zip(nets, mine)), size, low / 1000, os.path.getsize(out) / 1e6, time.time() - clock))


if __name__ == "__main__":
    main()
