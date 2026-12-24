"""Paints a whole place from its text and writes its folder: the pictures (webp, each with its light as a gray one beside it) and place.json. What place.json says: proof/arcade/CONTRACT.md.

    make("art/meadow/place.txt", only=None, say=print)  -> {"bytes", "memory", "told"}        only: "sky", "things", a layer ... paints just that anew, the rest stays
"""
import json
import os

import numpy as np
from PIL import Image

import wld_ground
import wld_land
import wld_read
import wld_sky
import wld_things
import wld_stroke

SIDE = 2048
IMPORT = '[remap]\n\nimporter="image"\ntype="Image"\n\n[deps]\n\nsource_file="%s"\n\n[params]\n\n'          # as a picture, not as a texture: the kit makes the texture itself, whole or half as large


def _write(folder, name, pic, paint_q=91, light_q=86):
    """pic [y, x, 5] -> name.webp and name_light.webp. -> bytes in the files"""
    size = 0
    a = (np.clip(pic, 0, 1) * 255 + 0.5).astype(np.uint8)
    whole = pic[..., 4].min() > 0.995
    im = Image.fromarray(a[..., :3]) if whole else Image.fromarray(a[..., [0, 1, 2, 4]], "RGBA")
    for file, img, q in ((name + ".webp", im, paint_q), (name + "_light.webp", Image.fromarray(a[..., 3]), light_q)):
        size += _save(folder, file, img, q)
    return size


def _save(folder, file, img, q):
    path = os.path.join(folder, file)
    img.save(path, "WEBP", quality=q, method=6, alpha_quality=92, exact=False)
    if not os.path.exists(path + ".import"):
        with open(path + ".import", "w", encoding="utf-8") as f:
            f.write(IMPORT.split("[deps]")[0])
    return os.path.getsize(path)


def shelves(sizes, side=SIDE, gap=4):
    """Puts boxes (wide, high) on as few pages as it can, tall ones first. -> [(page, x, y)], [height of each page]"""
    order = sorted(range(len(sizes)), key=lambda i: -sizes[i][1])
    rows, at, tops = [], [None] * len(sizes), []                # rows: [page, y, high, x]
    for i in order:
        w, h = sizes[i]
        best = None
        for r in rows:
            if h <= r[2] and r[3] + w + gap <= side and (best is None or r[2] < best[2]):
                best = r
        if best is None:
            page = next((p for p, t in enumerate(tops) if t + h + gap <= side), None)
            if page is None:
                tops.append(0)
                page = len(tops) - 1
            best = [page, tops[page], h, 0]
            tops[page] += h + gap
            rows.append(best)
        at[i] = (best[0], best[3], best[1])
        best[3] += w + gap
    return at, tops


def make(path, only=None, say=print):
    text = wld_read.read(path)
    folder = text.folder
    file = os.path.join(folder, "place.json")
    out = {}
    if only and os.path.exists(file):
        with open(file, encoding="utf-8") as f:
            out = json.load(f)
    wants = wld_read.level_wants(folder)
    kinds = text.ground.split()
    for kind, line in wants["wears"].items():
        if kind not in kinds:
            text.told.append('level.txt, line %d, lets the ground wear "%s", place.txt did not name it: I painted it too. Write  ground: %s' % (line, kind, " ".join(kinds + [kind])))
            kinds.append(kind)
    rng = lambda what, own=0: np.random.default_rng([text.seed] + [ord(c) for c in what] + ([int(float(own))] if float(own) else []))      # each part has its own luck: a change in one leaves the others as they are
    size = 0
    out.update({"format": 1, "made": "painted by tools/pictures/place.py", "name": text.name, "says": text.says, "view": [1920, 1080], "hour": text.hour, "weather": text.weather, "wind": text.wind, "veil": text.veil,
                "light": {"from": [-0.62 if text.light == "left" else 0.62, -0.66], "side": text.light, "sun": text.sun}})
    if not only or only == "sky":
        say("sky")
        three = wld_sky.sky(rng("sky"), text.sky.split(), text.sun)
        size += _save(folder, "sky.webp", Image.fromarray((three * 255 + 0.5).astype(np.uint8)), 93)
        out["sky"] = {"file": "sky.webp", "size": [three.shape[1], three.shape[0] // 3], "scale": 1.12, "y": -120, "drift": 3.0}
    layers = {l["id"]: l for l in out.get("layers", [])}
    want = []
    for name, words in text.layers:
        base = dict(wld_read.LAYERS[name], **{k: words[k] for k in wld_read.LAYERS[name] if k in words})
        if not only or only == name or name not in layers:
            say("layer " + name)
            pic, more = wld_land.strip(name, rng(name, words.get("seed", 0)), words)
            size += _write(folder, name, pic)
            layers[name] = {"files": [name + ".webp"], "size": [pic.shape[1], pic.shape[0]], "glows": [], **more}
        high = layers[name]["size"][1]
        layers[name].update({"id": name, "depth": base["depth"], "y": round(base["foot"] - high * base["scale"]), "scale": base["scale"], "haze": base["haze"], "loop": True, "wind": {"reeds": 1.0, "near": 0.8, "woods": 0.12, "shore": 0.10}.get(name, 0.0)})
        want.append(layers[name])
    out["layers"] = want
    lay = {l["id"]: l for l in want}
    if "shore" in lay or text.water:
        out["water"] = {"y": round(text.water or lay["shore"]["y"] + lay["shore"]["size"][1] * lay["shore"]["scale"] - 16), "after": "shore" if "shore" in lay else want[0]["id"]}
    if not only or only == "ground":
        say("ground")
        flowers = tuple(f for f in text.flowers.split() if f != "none")
        strips = [wld_ground.edge(k, rng("edge " + k), text.earth, flowers, text.stone) for k in kinds]
        size += _write(folder, "ground", np.concatenate(strips, 0))
        size += _write(folder, "earth", wld_ground.depth(text.earth, rng("earth")))
        out["ground"] = {"file": "ground.webp", "strips": kinds, "wide": wld_ground.W, "high": wld_ground.HIGH, "line": wld_ground.LINE, "fill": "earth.webp", "deep": wld_ground.DEEP}
        say("ends of the ground")
        parts = wld_ground.ends(kinds, strips, text.earth, rng, text.stone)
        names = list(parts)
        at, tops = shelves([parts[n].shape[1::-1] for n in names])
        page = np.zeros((max(tops), SIDE, 5), np.float32)
        for n, (_, x, y) in zip(names, at):
            h, w = parts[n].shape[:2]
            page[y:y + h, x:x + w] = parts[n]
        size += _write(folder, "ends", page)
        out["ground"]["ends"] = {"file": "ends.webp", "out": wld_ground.OUT, "parts": {n: [int(x), int(y), int(parts[n].shape[1]), int(parts[n].shape[0])] for n, (_, x, y) in zip(names, at)}}
        if text.grass != "none":
            row = wld_things.tufts(rng("tufts"), text.grass, flowers=flowers)
            size += _write(folder, "grass", wld_stroke.finish(np.concatenate(row, 1), rng("tuft"), (5, 3, 2), 0.03))
            out["grass"] = {"file": "grass.webp", "count": len(row), "size": [row[0].shape[1], row[0].shape[0]], "foot": 138}
        else:
            out.pop("grass", None)
    if (not only or only in ("things", "thing")) and text.things:
        got = {}
        for name, (kind, words) in text.things.items():
            say("thing " + name)
            got[name] = wld_things.paint(kind, words, rng("thing " + name, words.get("seed", 0)))
            if kind in wld_things.TWICE and wants["things"].get(name, 0) > 1:                       # the level sets it down more than once: a second one of its kind, so that no eye finds it again
                say("thing %s, a second one" % name)
                got[name + "~2"] = wld_things.paint(kind, words, rng("thing %s two" % name, words.get("seed", 0)))
            for side in got[name].cut:
                text.told.append('the thing "%s" is cut off %s: make it a little less wide or less high, or give another seed.' % (name, side))
        names = list(got)
        at, tops = shelves([got[n].pic.shape[1::-1] for n in names])
        pages = [np.zeros((t, SIDE, 5), np.float32) for t in tops]
        out["props"] = []
        for n, (page, x, y) in zip(names, at):
            t = got[n]
            h, w = t.pic.shape[:2]
            pages[page][y:y + h, x:x + w] = t.pic
            one = {"id": n, "kind": text.things[n.split("~")[0]][0], "file": "things_%d.webp" % page, "box": [int(x), int(y), int(w), int(h)], "foot": t.foot, "sway": t.sway}
            one.update({k: getattr(t, k) for k in ("glows", "lamps", "smoke", "low", "posts") if getattr(t, k)})
            out["props"].append(one)
        for i, page in enumerate(pages):
            size += _write(folder, "things_%d" % i, page)
        for f in os.listdir(folder):
            if f.startswith("things_") and int("".join(c for c in f if c.isdigit()) or 0) >= len(pages):
                os.remove(os.path.join(folder, f))
    out["told"] = text.told
    out["memory_mb"] = memory(folder)
    with open(file, "w", encoding="utf-8") as f:
        json.dump(out, f, indent=1, ensure_ascii=False)
    return {"bytes": sum(os.path.getsize(os.path.join(folder, f)) for f in os.listdir(folder) if f.endswith(".webp")), "memory": out["memory_mb"], "told": text.told, "place": out}


def memory(folder):
    """MB of all its pictures in the memory of the graphics card: 4 bytes a px for paint, 1 for light and sky, no smaller copies."""
    total = 0
    for f in os.listdir(folder):
        if f.endswith(".webp"):
            with Image.open(os.path.join(folder, f)) as im:
                gray_ = f.endswith("_light.webp") or f == "sky.webp"
                total += im.size[0] * im.size[1] * (1 if gray_ else 4)
    return round(total / 1048576, 1)
