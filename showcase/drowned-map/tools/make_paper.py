#!/usr/bin/env python3
"""Paints the paper of the menus and signs: sheets with torn edges, slips for buttons, the ring of a pencil round the chosen one.
python3 make_paper.py  ->  ../ui/*.webp     The same numbers give the same pictures. Needs numpy, scipy and pillow; no picture from outside."""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ui")
LEAD = (43, 42, 48)
HEART = (228, 122, 34)
K = 3                                # painted so many times larger, then made small


def clouds(w, h, soft, rng):
    n = gaussian_filter(rng.standard_normal((h, w)), soft, mode="wrap")
    return n / (np.abs(n).max() + 1e-9)


def edge(w, h, inset, rough, rng):
    """A torn outline: a rectangle that a hand tore, not scissors."""
    pts = []
    sides = [((inset, inset), (w - inset, inset)), ((w - inset, inset), (w - inset, h - inset)), ((w - inset, h - inset), (inset, h - inset)), ((inset, h - inset), (inset, inset))]
    for a, b in sides:
        n = int(math.dist(a, b) / 5)
        walk = gaussian_filter(rng.standard_normal(n), 2.2, mode="nearest") * rough + gaussian_filter(rng.standard_normal(n), 14, mode="nearest") * rough * 2.4
        walk *= np.clip(np.minimum(np.arange(n), np.arange(n)[::-1]) / 5.0, 0, 1)
        nx, ny = (b[1] - a[1]) / math.dist(a, b), -(b[0] - a[0]) / math.dist(a, b)
        pts += [(a[0] + (b[0] - a[0]) * i / n + nx * walk[i], a[1] + (b[1] - a[1]) * i / n + ny * walk[i]) for i in range(n)]
    return pts


def sheet(w, h, tone, inset=12, rough=3.0, shadow=0.42, seed=1, frame=False, grain=1.0):
    rng = np.random.default_rng(seed)
    W, H = w * K, h * K
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(edge(W, H, inset * K, rough * K * 0.6, rng), fill=255)
    m = np.asarray(mask, float) / 255
    paper = np.ones((H, W, 3)) * np.array(tone, float)
    paper *= (1 + 0.040 * clouds(W, H, 70, rng) + 0.022 * clouds(W, H, 16, rng) + 0.018 * grain * clouds(W, H, 1.6, rng))[..., None]
    fibres = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(fibres)
    for _ in range(int(W * H / 9000)):
        x, y, a, r = rng.uniform(0, W), rng.uniform(0, H), rng.uniform(0, math.tau), rng.uniform(10, 34)
        d.line([(x, y), (x + math.cos(a) * r, y + math.sin(a) * r), (x + math.cos(a + 0.5) * r * 1.8, y + math.sin(a + 0.5) * r * 1.8)], fill=int(rng.uniform(30, 90)), width=2)
    paper *= (1 - 0.10 * np.asarray(fibres.filter(ImageFilter.GaussianBlur(1.2)), float) / 255)[..., None]
    inner = gaussian_filter(m, 13 * K / 3)
    paper *= (0.80 + 0.20 * np.clip((inner - 0.5) * 2.2, 0, 1))[..., None]                 # darker towards the torn edge
    lit = gaussian_filter(m, 1.6 * K / 3)
    rim = np.clip(np.roll(lit, (2, 2), (0, 1)) - np.roll(lit, (-2, -2), (0, 1)), -1, 1)
    paper = np.clip(paper - 60 * np.clip(rim, 0, 1)[..., None] + 46 * np.clip(-rim, 0, 1)[..., None], 0, 255)
    if frame:
        line = Image.new("L", (W, H), 0)
        _hand(ImageDraw.Draw(line), [(inset + 13) * K, (inset + 13) * K, W - (inset + 13) * K, H - (inset + 13) * K], rng, 1.15 * K, 150)
        a = np.asarray(line, float)[..., None] / 255 * 0.62
        paper = paper * (1 - a) + np.array(LEAD) * a
    dark = gaussian_filter(np.roll(m, (4 * K, 2 * K), (0, 1)), 3.4 * K) * shadow
    alpha = m + (1 - m) * dark
    rgb = (paper * m[..., None] + np.array([22, 16, 20]) * ((1 - m) * dark)[..., None]) / np.maximum(alpha, 1e-6)[..., None]
    out = np.dstack([np.clip(rgb, 0, 255), alpha * 255]).astype(np.uint8)
    return Image.fromarray(out, "RGBA").resize((w, h), Image.LANCZOS)


def _hand(d, box, rng, wide, much, passes=1):
    """A rectangle as somebody draws it who draws crooked: each side a line of its own that goes a little too far."""
    x0, y0, x1, y1 = box
    for _ in range(passes):
        for a, b in [((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))]:
            n = max(int(math.dist(a, b) / 6), 8)
            sway = gaussian_filter(rng.standard_normal(n), 9, mode="nearest") * wide * 4.2
            dx, dy = (b[0] - a[0]) / math.dist(a, b), (b[1] - a[1]) / math.dist(a, b)
            over = rng.uniform(1, 4) * wide
            pts = [(a[0] - dx * over + (b[0] - a[0] + 2 * dx * over) * i / (n - 1) - dy * sway[i], a[1] - dy * over + (b[1] - a[1] + 2 * dy * over) * i / (n - 1) + dx * sway[i]) for i in range(n)]
            for p, q in zip(pts, pts[1:]):
                d.line([p, q], fill=int(much * rng.uniform(0.75, 1.0)), width=max(1, int(wide * rng.uniform(0.8, 1.25))))


def ring(w, h, seed):
    """What lies round the chosen button: twice round with the orange pencil."""
    rng = np.random.default_rng(seed)
    W, H = w * K, h * K
    out = np.zeros((H, W, 4))
    for colour, wide, inset, much in [(LEAD, 2.6, 9, 150), (HEART, 3.4, 11, 255), (HEART, 2.0, 7, 200)]:
        line = Image.new("L", (W, H), 0)
        _hand(ImageDraw.Draw(line), [inset * K, inset * K, W - inset * K, H - inset * K], rng, wide * K / 1.6, much)
        grain = 0.80 + 0.20 * clouds(W, H, 1.3, rng)
        a = np.asarray(line, float) / 255 * grain
        out[..., :3] = out[..., :3] * (1 - a[..., None]) + np.array(colour) * a[..., None]
        out[..., 3] = out[..., 3] + a * (1 - out[..., 3])
    rgb = out[..., :3] / np.maximum(out[..., 3], 1e-6)[..., None]
    img = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.clip(out[..., 3], 0, 1) * 255]).astype(np.uint8), "RGBA")
    return img.resize((w, h), Image.LANCZOS)


def main():
    os.makedirs(OUT, exist_ok=True)
    made = {
        "sheet": sheet(480, 320, (236, 221, 178), seed=3, frame=True, rough=4.0),
        "slip": sheet(260, 96, (243, 231, 196), inset=7, rough=2.2, shadow=0.30, seed=5),
        "card": sheet(220, 160, (228, 209, 162), inset=6, rough=1.8, shadow=0.22, seed=7),
        "key": sheet(96, 96, (249, 241, 214), inset=9, rough=1.4, shadow=0.5, seed=9, frame=False),
        "board": sheet(420, 200, (240, 226, 186), inset=10, rough=3.6, shadow=0.45, seed=11),
        "ring": ring(260, 96, 13),
    }
    for name, img in made.items():
        path = os.path.join(OUT, name + ".webp")
        img.save(path, quality=92, method=6)
        print(name, img.size, os.path.getsize(path))


if __name__ == "__main__":
    main()
