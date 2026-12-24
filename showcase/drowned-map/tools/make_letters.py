#!/usr/bin/env python3
"""Paints the letters of letters.txt with a round brush and writes them as a font: python3 make_letters.py  ->  ../ui/remi_hand.ttf
Our own lettering: no other font is read. Needs numpy, shapely and fonttools."""
import math
import os
import random

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from shapely.geometry import Polygon, Point
from shapely.ops import unary_union

HERE = os.path.dirname(os.path.abspath(__file__))
EM = 1000
CAP = 700            # units of a capital
BRUSH = 0.062        # half its breadth, in capitals
GAP = 0.115          # between two letters
NAMES = {".": "period", ",": "comma", ":": "colon", ";": "semicolon", "!": "exclam", "?": "question", "'": "quotesingle", '"': "quotedbl", "-": "hyphen", "+": "plus", "=": "equal",
         "/": "slash", "(": "parenleft", ")": "parenright", "%": "percent", "&": "ampersand", "*": "asterisk", "<": "less", ">": "greater"}


def strokes(line):
    out = [[]]
    for word in line.split()[1:]:
        if word == "/" and len(out[-1]) % 2 == 0 and out[-1]:
            out.append([])
        else:
            out[-1].append(float(word))
    return [[(s[i], s[i + 1]) for i in range(0, len(s), 2)] for s in out]


def smooth(p):
    """A soft line through the points; a point that is there twice is a corner."""
    parts, now = [], [p[0]]
    for a in p[1:]:
        if a == now[-1]:
            parts.append(now)
            now = [a]
        else:
            now.append(a)
    parts.append(now)
    out = []
    for q in parts:
        if len(q) < 2:
            continue
        q = [(2 * q[0][0] - q[1][0], 2 * q[0][1] - q[1][1])] + q + [(2 * q[-1][0] - q[-2][0], 2 * q[-1][1] - q[-2][1])]
        for i in range(1, len(q) - 2):
            a, b, c, d = q[i - 1:i + 3]
            n = max(3, int(math.dist(b, c) / 0.035))
            for k in range(n + (i == len(q) - 3)):
                t = k / n
                out.append(tuple(0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    return out


def painted(p, dice):
    """The brush is set down, pressed and lifted: thinner at the end, fuller where it goes down."""
    line = smooth(p)
    long = sum(math.dist(a, b) for a, b in zip(line, line[1:]))
    dots, gone = [], 0.0
    for i, at in enumerate(line):
        if i:
            gone += math.dist(line[i - 1], at)
        u = gone / long if long else 0.0
        b = line[min(i + 1, len(line) - 1)]
        a = line[max(i - 1, 0)]
        down = (a[1] - b[1]) / (math.dist(a, b) or 1.0)
        r = BRUSH * (0.94 + 0.17 * down) * (1.0 if long < 0.1 else 0.86 + 0.30 * math.sin(math.pi * min(u * 1.25 + 0.1, 1.0)) - 0.22 * max(u - 0.72, 0) / 0.28)
        dots.append((at[0], at[1], r * (1.25 if long < 0.1 else 1.0) * dice.uniform(0.975, 1.025)))
    shapes = [Point(x, y).buffer(r, 7) for x, y, r in dots]
    for (x0, y0, r0), (x1, y1, r1) in zip(dots, dots[1:]):
        d = math.dist((x0, y0), (x1, y1))
        if d > 1e-6:
            nx, ny = (y0 - y1) / d, (x1 - x0) / d
            shapes.append(Polygon([(x0 + nx * r0, y0 + ny * r0), (x1 + nx * r1, y1 + ny * r1), (x1 - nx * r1, y1 - ny * r1), (x0 - nx * r0, y0 - ny * r0)]))
    return unary_union([s if s.is_valid else s.buffer(0) for s in shapes])


def glyph(shape, shift):
    pen = TTGlyphPen(None)
    if shape is not None:
        shape = shape.simplify(0.0022)
        for one in getattr(shape, "geoms", [shape]):
            for ring, way in [(one.exterior, False)] + [(r, True) for r in one.interiors]:
                pts = [(round((x + shift) * CAP), round(y * CAP)) for x, y in ring.coords[:-1]]
                if ring.is_ccw != way:
                    pts.reverse()
                pen.moveTo(pts[0])
                for q in pts[1:]:
                    pen.lineTo(q)
                pen.closePath()
    return pen.glyph()


def main():
    glyphs, wide, cmap = {".notdef": glyph(None, 0), "space": glyph(None, 0)}, {".notdef": (400, 0), "space": (int(0.34 * CAP), 0)}, {32: "space", 160: "space"}
    for line in open(os.path.join(HERE, "letters.txt"), encoding="utf-8"):
        if line.startswith("#") or not line.strip():
            continue
        letter = line[0]
        dice = random.Random(ord(letter) * 7)
        shape = unary_union([painted(s, dice) for s in strokes(line)])
        x0, _, x1, _ = shape.bounds
        name = NAMES.get(letter, letter if letter.isalpha() else "n" + letter)
        glyphs[name] = glyph(shape, GAP * 0.5 - x0)
        wide[name] = (round((x1 - x0 + GAP) * CAP), round(GAP * 0.5 * CAP))
        cmap[ord(letter)] = name
    cmap[0x2019] = "quotesingle"
    f = FontBuilder(EM, isTTF=True)
    f.setupGlyphOrder(list(glyphs))
    f.setupCharacterMap(cmap)
    f.setupGlyf(glyphs)
    f.setupHorizontalMetrics(wide)
    f.setupHorizontalHeader(ascent=int(CAP * 1.22), descent=-int(CAP * 0.40))
    f.setupNameTable({"familyName": "Remi Hand", "styleName": "Regular"})
    f.setupOS2(sTypoAscender=int(CAP * 1.22), sTypoDescender=-int(CAP * 0.40), usWinAscent=int(CAP * 1.25), usWinDescent=int(CAP * 0.45))
    f.setupPost()
    f.font["head"].created = f.font["head"].modified = 3818000000      # the same file each time
    out = os.path.join(HERE, "..", "ui", "remi_hand.ttf")
    f.save(out)
    print(os.path.normpath(out), os.path.getsize(out), "bytes,", len(glyphs), "letters")


if __name__ == "__main__":
    main()
