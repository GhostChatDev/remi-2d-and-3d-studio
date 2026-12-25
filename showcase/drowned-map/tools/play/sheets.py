#!/usr/bin/env python3
"""Lays the pictures of pictures.gd out for the first page:  sheets.py <folder with them> <folder for the page>"""
import glob
import sys

from PIL import Image

ACROSS, BOX = 7, (30, 16, 470, 432)          # what of each picture is kept: his feet stay at (200, 384) of it

src, to = sys.argv[1:3]
for part in ("walk", "stand"):
    files = sorted(glob.glob("%s/%s_*.png" % (src, part)))
    w, h = BOX[2] - BOX[0], BOX[3] - BOX[1]
    sheet = Image.new("RGBA", (w * ACROSS, h * -(-len(files) // ACROSS)))
    for i, f in enumerate(files):
        sheet.paste(Image.open(f).convert("RGBA").crop(BOX), (i % ACROSS * w, i // ACROSS * h))
    sheet.save("%s/%s.webp" % (to, part), quality=82, method=6)
    print(part, len(files), sheet.size)
Image.open(src + "/landing.png").convert("RGB").save(to + "/landing.webp", quality=80, method=6)
Image.open(sys.argv[3]).convert("RGBA").resize((1000, 450), Image.LANCZOS).save(to + "/name.webp", quality=84, method=6)
