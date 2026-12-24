#!/usr/bin/env python3
"""Paints Odo's sheet of the Great Map, with the ferry road, and the hole somebody has cut into it: straight cuts of shears through crooked pencil lines.
And the four shavings that fell from the shears (PIECES): the middle of the hole stays empty.
python3 make_map.py  ->  ../ui/map_hole.webp, ../ui/map_piece_0.webp to _3, ../ui/map_pieces.json (where each belongs)     The same numbers give the same picture."""
import json
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter

from make_paper import HEART, LEAD, OUT, clouds, sheet

W, H, K = 900, 500, 3
WATER = (72, 112, 128)
ROAD = [(92, 330), (190, 300), (270, 318), (352, 268), (440, 282), (520, 236), (610, 250), (700, 196), (800, 150)]
HOLE = [(398, 330), (412, 214), (478, 178), (566, 186), (640, 164), (668, 262), (612, 318), (540, 306), (470, 352)]
MIDDLE = [(486, 232), (566, 222), (590, 262), (560, 292), (500, 296)]                    # nobody finds this one
PIECES = [[HOLE[0], HOLE[1], MIDDLE[0], MIDDLE[4], HOLE[8]],
          [HOLE[1], HOLE[2], HOLE[3], MIDDLE[1], MIDDLE[0]],
          [HOLE[3], HOLE[4], HOLE[5], MIDDLE[2], MIDDLE[1]],
          [HOLE[5], HOLE[6], HOLE[7], HOLE[8], MIDDLE[4], MIDDLE[3], MIDDLE[2]]]


def curve(points, n=30):
    """A soft line through all points (Catmull-Rom)."""
    p = [points[0]] + points + [points[-1]]
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = (np.array(q, float) for q in p[i - 1:i + 3])
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return out + [points[-1]]


class Hand:
    """Draws as Odo does: slow, a little shaky, with the grain of graphite."""

    def __init__(self, seed):
        self.rng = np.random.default_rng(seed)
        self.lead = {c: Image.new("L", (W * K, H * K), 0) for c in (LEAD, HEART, WATER)}

    def line(self, pts, colour=LEAD, wide=1.7, much=210, sway=1.0):
        d = ImageDraw.Draw(self.lead[colour])
        n = len(pts)
        wx, wy = (gaussian_filter(self.rng.standard_normal(n), 3, mode="nearest") * 2.2 * sway for _ in range(2))
        p = [((x + wx[i]) * K, (y + wy[i]) * K) for i, (x, y) in enumerate(pts)]
        for a, b in zip(p, p[1:]):
            d.line([a, b], fill=int(much * self.rng.uniform(0.72, 1.0)), width=max(1, int(wide * K * self.rng.uniform(0.75, 1.2))))

    def straight(self, a, b, **how):
        n = max(int(math.dist(a, b) / 5), 4)
        self.line([(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n + 1)], sway=0.5, **how)

    def house(self, x, y, s=1.0):
        a, b, r = 13 * s, 14 * s, 13 * s
        for p, q in [((x - a, y), (x - a, y - b)), ((x + a, y), (x + a, y - b)), ((x - a, y), (x + a, y)), ((x - a - 3, y - b), (x, y - b - r)), ((x, y - b - r), (x + a + 3, y - b))]:
            self.straight(p, q)
        self.straight((x - 2, y), (x - 2, y - 7 * s), wide=3)

    def tree(self, x, y, s=1.0):
        self.straight((x, y), (x, y - 14 * s))
        self.line([(x + math.cos(t) * 9 * s, y - 21 * s + math.sin(t) * 9 * s) for t in np.linspace(0, 6.6, 18)])

    def hill(self, x, y, w, h):
        self.line([(x + w * (t - 0.5), y - h * math.sin(math.pi * t)) for t in np.linspace(0, 1, 22)], much=170)
        for i in range(5):
            self.straight((x + w * 0.10 * i, y - h * (0.92 - 0.12 * i)), (x + w * 0.10 * i + 7, y - h * (0.52 - 0.10 * i)), wide=1.0, much=120)

    def ring(self, x, y, r, colour, wide=1.8):
        self.line([(x + math.cos(t) * r, y + math.sin(t) * r) for t in np.linspace(0, 6.9, 14)], colour, wide, 240, 0.3)


def draw(paper):
    h = Hand(4)
    road = curve(ROAD)
    for off, wide in [(-34, 2.2), (34, 2.2), (-26, 1.0), (27, 1.0)]:                       # the river, its two banks
        h.line([(x, y + off + 7 * math.sin(x * 0.03)) for x, y in road], WATER, wide, 200)
    for i in range(70):                                                                    # little waves
        x, y = road[int(h.rng.uniform(0, len(road)))]
        y += h.rng.uniform(-22, 22)
        h.line([(x - 7, y), (x - 3, y - 2.5), (x + 1, y), (x + 5, y - 2.5), (x + 9, y)], WATER, 1.1, 150, 0.2)
    for i in range(0, len(road) - 6, 10):                                                  # the ferry road, in dashes
        h.line(road[i:i + 6], HEART, 2.6, 240, 0.3)
    for i in range(17):                                                                    # its seventeen lamps
        x, y = road[int((i + 0.5) * len(road) / 17)]
        h.ring(x, y - 9, 4.2, HEART, 2.2)
    for x, y, s in [(78, 262, 1.1), (112, 252, 0.9), (142, 258, 1.0), (236, 246, 0.8), (352, 196, 0.9), (700, 292, 1.0), (736, 284, 0.8)]:
        h.house(x, y, s)
    for x, y, s in [(196, 246, 1.0), (300, 226, 1.1), (322, 232, 0.8), (240, 392, 1.0), (268, 400, 1.2), (560, 390, 1.0), (590, 398, 0.8), (770, 262, 1.1), (330, 398, 0.9), (690, 384, 1.1)]:
        h.tree(x, y, s)
    for x, y, w, t in [(214, 150, 130, 46), (300, 160, 110, 34), (560, 118, 150, 40), (650, 126, 110, 30)]:
        h.hill(x, y, w, t)
    for p, q in [((806, 118), (806, 66)), ((826, 118), (826, 66)), ((800, 66), (832, 66)), ((800, 66), (816, 44)), ((816, 44), (832, 66)), ((800, 118), (832, 118))]:     # the tower
        h.straight(p, q)
    font = ImageFont.truetype(os.path.join(OUT, "remi_hand.ttf"), 27 * K)
    d = ImageDraw.Draw(h.lead[LEAD])
    d.text((66 * K, 352 * K), "The Landing", font=font, fill=225)
    d.text((612 * K, 408 * K), "Reedwake", font=ImageFont.truetype(os.path.join(OUT, "remi_hand.ttf"), 40 * K), fill=225)
    out = np.asarray(paper.convert("RGB").resize((W * K, H * K), Image.LANCZOS), float)
    grain = 0.78 + 0.22 * clouds(W * K, H * K, 1.4, h.rng) * 3
    for colour, img in h.lead.items():
        a = np.clip(np.asarray(img.filter(ImageFilter.GaussianBlur(0.8)), float) / 255 * grain * 1.35, 0, 1)[..., None] * 0.95
        out = out * (1 - a) + np.array(colour, float) * a
    return np.clip(out, 0, 255)


def cut(rgb, alpha):
    """Straight cuts: a light edge where the paper is thick, and nothing behind it."""
    hole = Image.new("L", (W * K, H * K), 0)
    ImageDraw.Draw(hole).polygon([(x * K, y * K) for x, y in HOLE], fill=255)
    m = np.asarray(hole, float) / 255
    near = gaussian_filter(m, 1.6 * K)
    lit = np.clip(near * 2.2, 0, 1) * (1 - m)
    rgb = rgb * (1 - 0.75 * lit[..., None]) + np.array([255, 250, 232]) * 0.75 * lit[..., None]
    inside = np.clip(1 - gaussian_filter(np.roll(m, (4 * K, 3 * K), (0, 1)), 3 * K), 0, 1) * m      # the shadow its upper edge throws
    rgb = rgb * (1 - m[..., None]) + np.array([20, 14, 20]) * m[..., None]
    return rgb, alpha * (1 - m) + m * (0.52 + 0.48 * inside)


def piece(rgb, points):
    """One shaving: the same drawing, a light edge of paper around it, a crease through it."""
    pad = 5
    x0, y0 = min(p[0] for p in points) - pad, min(p[1] for p in points) - pad
    x1, y1 = max(p[0] for p in points) + pad, max(p[1] for p in points) + pad
    mask = Image.new("L", (W * K, H * K), 0)
    ImageDraw.Draw(mask).polygon([(x * K, y * K) for x, y in points], fill=255)
    m = gaussian_filter(np.asarray(mask, float) / 255, 0.7 * K)
    m = np.clip((m - 0.5) * 3 + 0.5, 0, 1)
    edge = np.clip(1.0 - gaussian_filter(m, 1.3 * K), 0, 1) * m
    out = rgb * (1 - edge[..., None] * 1.2).clip(0, 1) + np.array([255, 250, 232]) * (edge[..., None] * 1.2).clip(0, 1)
    yy, xx = np.mgrid[0:H * K, 0:W * K] / K
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    fold = np.exp(-((xx - cx) * 0.8 + (yy - cy) * 0.6) ** 2 / 9.0) * m
    out = out * (1 - 0.16 * fold[..., None])
    img = Image.fromarray(np.dstack([np.clip(out, 0, 255), m * 255]).astype(np.uint8), "RGBA").crop((x0 * K, y0 * K, x1 * K, y1 * K))
    return img.resize((x1 - x0, y1 - y0), Image.LANCZOS), [x0, y0, x1 - x0, y1 - y0]


def main():
    paper = sheet(W, H, (238, 222, 178), inset=14, rough=4.4, seed=21, frame=True)
    alpha = np.asarray(paper.getchannel("A").resize((W * K, H * K), Image.LANCZOS), float) / 255
    whole = draw(paper)
    places = []
    for i, points in enumerate(PIECES):
        img, at = piece(whole, points)
        img.save(os.path.join(OUT, "map_piece_%d.webp" % i), quality=90, method=6)
        places.append(at)
    with open(os.path.join(OUT, "map_pieces.json"), "w", encoding="utf-8") as f:
        json.dump({"say": "x, y, width, height of each shaving on the sheet of 900 x 500 (tools/make_map.py)", "at": places, "road": [[round(x), round(y)] for x, y in curve(ROAD)[::15]]}, f)
    rgb, alpha = cut(whole, alpha)
    img = Image.fromarray(np.dstack([rgb, alpha * 255]).astype(np.uint8), "RGBA").resize((W, H), Image.LANCZOS)
    path = os.path.join(OUT, "map_hole.webp")
    img.save(path, quality=90, method=6)
    print(path, img.size, os.path.getsize(path))


if __name__ == "__main__":
    main()
