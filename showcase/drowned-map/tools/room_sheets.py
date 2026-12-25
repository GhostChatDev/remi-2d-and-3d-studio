#!/usr/bin/env python3
"""Each room of a larger place gets its own page of things: only what stands in it, so that a room needs 14 to 20 MB of picture memory less.
  python3 room_sheets.py            for all rooms of the places in SHARED. Again after each change of its place.txt or of a level.txt
It writes <room>/things.webp, <room>/things_light.webp and <room>/place.json; all other pictures stay where they are and are shared."""
import json
import pathlib
import sys
from collections import Counter

from PIL import Image

PLACES = pathlib.Path(__file__).resolve().parent.parent / "places"
SHARED = ["lantern_meadow", "ferry_road", "paper_wood", "paper_tower"]          # places with rooms of their own; one name behind the command makes only that one
WIDE = 2048
GAP = 4


def used(props, level):
    """The same choice as WldBook.version: a thing that stands there twice takes turns with its second painting."""
    known = {p["id"]: p for p in props}
    counts = Counter(w for line in level.splitlines() if line and line[0] != "#" for w in line.replace(":", " ").split()[1:3] if w in known)
    out = {w for w in counts} | {w + "~2" for w, n in counts.items() if n > 1 and w + "~2" in known}
    return [p for p in props if p["id"] in out]


def pack(props, wide):
    """Tallest first, each as high up as it goes, on the outline of what lies there already."""
    line, at = [0] * (wide // 4), {}
    for p in sorted(props, key=lambda p: (-p["box"][3], -p["box"][2])):
        w, h = -(-(p["box"][2] + GAP) // 4), p["box"][3] + GAP
        if w > len(line):
            return at, None
        y, x = min((max(line[x:x + w]), x) for x in range(len(line) - w + 1))
        at[p["id"]] = (x * 4, y)
        line[x:x + w] = [y + h] * w
    return at, (wide, (max(line) + 3) // 4 * 4)


def smallest(props):
    tries = [pack(props, wide) for wide in range(512, WIDE + 1, 64)]
    return min((t for t in tries if t[1] and t[1][1] <= WIDE), key=lambda t: t[1][0] * t[1][1])


def main(HOME):
    place = json.loads((HOME / "place.json").read_text())
    pages = {}
    for room, sky in place["sky"]["rooms"].items():
        props = used(place["props"], (HOME / room / "level.txt").read_text())
        at, size = smallest(props)
        paint, light = Image.new("RGBA", size), Image.new("L", size)
        for p in props:
            x, y, w, h = p["box"]
            for page, end, mode in ((paint, "", "RGBA"), (light, "_light", "L")):
                name = p["file"].replace(".webp", end + ".webp")
                pages.setdefault(name, Image.open(HOME / name).convert(mode))
                page.paste(pages[name].crop((x, y, x + w, y + h)), at[p["id"]])
            p["was"] = [*at[p["id"]], w, h]
        paint.save(HOME / room / "things.webp", quality=90, method=6, exact=False)
        light.save(HOME / room / "things_light.webp", quality=88, method=6)
        for page in ("things", "things_light"):
            note = HOME / room / f"{page}.webp.import"
            if not note.exists():                    # read as a plain picture, not as a texture: then it is on the card only once
                note.write_text('[remap]\n\nimporter="image"\ntype="Image"\n')
        own = json.loads(json.dumps(place))
        own["props"] = [{**{k: v for k, v in p.items() if k != "was"}, "file": "things.webp", "box": p["was"]} for p in props]
        own["sky"] = {**{k: v for k, v in place["sky"].items() if k != "rooms"}, "file": "../" + place["sky"]["file"], "evening": "../" + sky}
        for layer in own["layers"]:
            layer["files"] = ["../" + f for f in layer["files"]]
        g = own["ground"]
        g["file"], g["fill"], g["ends"]["file"] = "../" + g["file"], "../" + g["fill"], "../" + g["ends"]["file"]
        for word in ("grass", "hangs"):
            own[word]["file"] = "../" + own[word]["file"]
        own["made"] = "tools/room_sheets.py from ../place.json"
        (HOME / room / "place.json").write_text(json.dumps(own, separators=(",", ":"), ensure_ascii=False) + "\n")
        print(f"{room}: {len(props)} things, page {size[0]}x{size[1]}, {size[0] * size[1] * 5 / 1e6:.1f} MB on the card, {(HOME / room / 'things.webp').stat().st_size / 1e3:.0f} KB")


for one in sys.argv[1:] or SHARED:
    main(PLACES / one)
