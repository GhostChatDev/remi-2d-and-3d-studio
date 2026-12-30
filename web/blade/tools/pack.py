#!/usr/bin/env python3
"""Packs the frames of bake.gd into a hero of Ice Blade: hero.webp and hero.json. Needs Pillow and numpy.

  python3 pack.py <frames folder> <out folder> --name Kesra [--sheet sheet.png]

--sheet writes a picture to look at: every clip in a row, all feet on one line, on grey and as black shapes.
"""
import argparse
import json
import statistics
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

SMALLER = 3                      # bake.gd draws the hero three times as large as the sheet keeps her
HEIGHT = 150                     # the hero's height in the sheet, sole to crown
WIDE = 2048
ORDER = "idle run jump apex fall land dash wall slash1 slash2 slash3 air up great shoot hurt ko win".split()
# Clips off the ground or in full run keep one shared floor, so that a lifted foot stays lifted.
AIRBORNE = {"run", "jump", "apex", "fall", "wall", "air"}


def shrink(im, ox, oy):
    """A third as large, the feet point staying on a whole pixel. The viewport gives premultiplied colour."""
    shift_x, shift_y = int(-ox % SMALLER), int(-oy % SMALLER)
    wide = (im.width + shift_x + SMALLER - 1) // SMALLER * SMALLER
    high = (im.height + shift_y + SMALLER - 1) // SMALLER * SMALLER
    big = Image.new("RGBA", (wide, high))
    big.paste(im, (shift_x, shift_y))
    a = np.asarray(big).astype(np.float32)
    a = a.reshape(high // SMALLER, SMALLER, wide // SMALLER, SMALLER, 4).mean((1, 3))
    alpha = a[..., 3:4]
    colour = np.where(alpha > 0, np.clip(a[..., :3] * 255.0 / np.maximum(alpha, 1), 0, 255), 0)
    alpha = np.where(alpha < 6, 0, alpha)
    small = Image.fromarray(np.concatenate([colour, alpha], 2).round().astype(np.uint8), "RGBA")
    box = small.getbbox()
    return small.crop(box), (ox + shift_x) / SMALLER - box[0], (oy + shift_y) / SMALLER - box[1]


def read(frames):
    clips, pictures = {}, {}
    for clip in ORDER:
        meta = frames / f"{clip}.json"
        if not meta.exists():
            raise SystemExit(f"{meta} is missing: bake every clip first")
        clips[clip] = []
        for i, m in enumerate(json.loads(meta.read_text())):
            im = Image.open(frames / f"{clip}_{i}.png").convert("RGBA")
            small, ox, oy = shrink(im, m["ox"], m["oy"])
            clips[clip].append({"w": small.width, "h": small.height, "ox": round(ox, 1), "oy": round(oy, 1),
                                "hand": [round(v / SMALLER, 1) for v in m["hand"]], "dir": round(m["dir"], 1)})
            pictures[clip, i] = small
    return clips, pictures


def stand_on_one_line(clips):
    """Grounded frames stand with their lowest pixel on the floor; the others share the shift of standing still."""
    shared = statistics.median(f["h"] - 1 - f["oy"] for f in clips["idle"])
    for clip, frames in clips.items():
        for f in frames:
            down = shared if clip in AIRBORNE else f["h"] - 1 - f["oy"]
            f["oy"] = round(f["oy"] + down, 1)
            f["hand"][1] = round(f["hand"][1] - down, 1)


def atlas_of(clips, pictures):
    x = y = row = 0
    for (clip, i), im in sorted(pictures.items(), key=lambda t: -t[1].height):
        if x + im.width + 2 > WIDE:
            x, y, row = 0, y + row, 0
        clips[clip][i].update(x=x + 1, y=y + 1)
        x += im.width + 2
        row = max(row, im.height + 2)
    atlas = Image.new("RGBA", (WIDE, y + row))
    for (clip, i), im in pictures.items():
        atlas.paste(im, (clips[clip][i]["x"], clips[clip][i]["y"]))
    return atlas


def look(clips, pictures, out, black):
    cell_w, cell_h = 210, 200
    most = max(len(f) for f in clips.values())
    sheet = Image.new("RGB", (60 + cell_w * most, cell_h * len(clips)), (128, 128, 128))
    d = ImageDraw.Draw(sheet)
    for row, (clip, frames) in enumerate(clips.items()):
        floor = row * cell_h + cell_h - 14
        d.line([(60, floor), (sheet.width, floor)], fill=(90, 90, 90))
        d.text((8, row * cell_h + cell_h // 2), clip, fill=(0, 0, 0))
        for i, f in enumerate(frames):
            middle = 60 + i * cell_w + cell_w // 2
            im = pictures[clip, i]
            where = (round(middle - f["ox"]), round(floor - f["oy"]))
            sheet.paste((0, 0, 0) if black else im, (*where, where[0] + im.width, where[1] + im.height), im)
    sheet.save(out)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("frames", type=Path)
    p.add_argument("out", type=Path)
    p.add_argument("--name", required=True, help="what the page calls the hero")
    p.add_argument("--sheet", type=Path, help="write pictures to look at: this one and <name>-shape.png")
    a = p.parse_args()
    clips, pictures = read(a.frames)
    stand_on_one_line(clips)
    atlas = atlas_of(clips, pictures)
    a.out.mkdir(parents=True, exist_ok=True)
    atlas.save(a.out / "hero.webp", "WEBP", quality=86, alpha_quality=92, method=4)
    keys = ("x", "y", "w", "h", "ox", "oy", "hand", "dir")
    data = {"name": a.name, "height": HEIGHT, "clips": {c: [{k: f[k] for k in keys} for f in v] for c, v in clips.items()}}
    (a.out / "hero.json").write_text(json.dumps(data, separators=(",", ":")) + "\n")
    if a.sheet:
        look(clips, pictures, a.sheet, False)
        look(clips, pictures, a.sheet.with_name(a.sheet.stem + "-shape.png"), True)
    print(len(pictures), "frames, atlas", atlas.size, (a.out / "hero.webp").stat().st_size, "bytes")


if __name__ == "__main__":
    main()
