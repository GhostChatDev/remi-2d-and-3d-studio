#!/usr/bin/env python3
"""The people of the arcade look for the page: python3 web/remi/tools/heroes.py <look> <kind> <sheet without ending> <bones.json>
Out of a sheet of tools/pictures/arcade/sheet.py it makes web/remi/heroes/<look>.<kind>.png and .json. The page fetches one when somebody plays this hero in this
kind of game. The colours that somebody may choose (zones in choices.json) become numbers of tones, as godot/paint.gdshader reads them: green 254, blue 1, red
10 and 6 more for each tone. <look>.ramps.json has the tones as he is.
"posed" in the JSON says how the bones of the drawn body lay in each picture: godot/moves.gd looks there for the picture that is nearest to a pose made by hand.
The sheet must have the dance "cheer" (choices.json, moves): write the bones down with body=remi/heroes/body.gd in the game that tools/build.js lays out. Needs Pillow and numpy; the colours come from tools/pictures/arcade/cast.py."""
import json
import pathlib
import sys

import numpy as np
from PIL import Image

HERE = pathlib.Path(__file__).resolve()
STUDIO, OUT = HERE.parents[3], HERE.parents[1] / "heroes"
sys.path.insert(0, str(STUDIO / "tools/pictures/arcade"))
MOST = 40                                                    # tones that paint.gdshader knows


def zones(look):
    hero = json.loads((HERE.parents[1] / "choices.json").read_text(encoding="utf-8"))["heroes"][look]
    return [name for zone in hero["zones"] for name in zone[1]]


def ramps(look):
    """The tones of the parts that take another colour: {"coat": ["#05060d", ...]}, at most forty in all."""
    import cast
    own = {**cast.BASE, **{k: v for k, v in cast.CAST[look]()[1].items() if k != "gain"}}
    out = {name: own[name] for name in zones(look)}
    assert sum(len(r) for r in out.values()) <= MOST, f"{look}: more than {MOST} tones"
    return out


def numbered(picture, own):
    """The same picture with numbers instead of the colours in `own`; everything else keeps its colour."""
    im = np.array(picture.convert("RGBA"))
    key = im[..., 0].astype(np.uint32) << 16 | im[..., 1].astype(np.uint32) << 8 | im[..., 2]
    n = 0
    for ramp in own.values():
        for colour in ramp:
            on = (key == int(colour[1:], 16)) & (im[..., 3] > 0)
            im[on, :3] = (10 + 6 * n, 254, 1)
            n += 1
    return Image.fromarray(im)


PARTS = ("hand", "hand_l", "head", "neck", "hip", "foot_r", "foot_l")       # the same order as in godot/moves.gd


def posed(sheet, book):
    """For each picture of the sheet, by clip and phase, where these parts of the drawn body were: flat, x and y in px of the game."""
    drawn, out = book["sheet"], {}
    for clip, phases in sheet["clips"].items():
        for phase, pictures in phases.items():
            when = drawn["times"][clip][phase]
            rows = [drawn["points"][clip][phase][when.index(t)] for t in sheet["times"][clip][phase]]
            assert len(rows) == len(pictures)
            out.setdefault(clip, {})[phase] = [[v for part in PARTS for v in row.get(part, [0, 0])] for row in rows]
    return out


def main(look, kind, sheet, bones):
    OUT.mkdir(exist_ok=True)
    own = ramps(look)
    im = numbered(Image.open(sheet + ".png"), own)
    colours = im.getcolors(1 << 20)
    assert colours and len(colours) <= 256, f"{look}: {len(colours or [])} colours"
    # a palette of its own, exactly these colours: a tone that is off by one is another number
    table = [c for _, c in sorted(colours, key=lambda c: -c[0])]
    flat = np.array(im)
    where = {c: i for i, c in enumerate(table)}
    packed = flat[..., 0].astype(np.uint32) << 24 | flat[..., 1].astype(np.uint32) << 16 | flat[..., 2].astype(np.uint32) << 8 | flat[..., 3]
    values, back = np.unique(packed, return_inverse=True)
    index = np.array([where[(int(v >> 24), int(v >> 16 & 255), int(v >> 8 & 255), int(v & 255))] for v in values], np.uint8)[back].reshape(flat.shape[:2])
    out = Image.fromarray(index, "P")
    out.putpalette([v for c in table for v in c[:3]])
    out.save(OUT / f"{look}.{kind}.png", optimize=True, transparency=bytes(c[3] for c in table))
    about = json.loads(pathlib.Path(sheet + ".json").read_text(encoding="utf-8"))
    assert "cheer" in about["clips"], "he cannot dance: see above"
    about["posed"] = posed(about, json.loads(pathlib.Path(bones).read_text(encoding="utf-8")))
    (OUT / f"{look}.{kind}.json").write_text(json.dumps(about, separators=(",", ":")) + "\n", encoding="utf-8")
    (OUT / f"{look}.ramps.json").write_text(json.dumps(own) + "\n", encoding="utf-8")
    print(f"HEROES: {look}.{kind}, {out.width} x {out.height}, {(OUT / f'{look}.{kind}.png').stat().st_size // 1024} KB, {len(table)} colours")


if __name__ == "__main__":
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    main(*sys.argv[1:])
