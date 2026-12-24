#!/usr/bin/env python3
"""Paints the name of the game in our own letters, the icon and the first picture while it loads.
python3 make_title.py  ->  ../ui/title.webp, icon.png, splash.png        Needs numpy, scipy and pillow; the letters are ../ui/remi_hand.ttf, drawn by tools/make_letters.py."""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter, map_coordinates

HERE = os.path.dirname(os.path.abspath(__file__))
UI = os.path.join(HERE, "..", "ui")
K = 2
LEAD = np.array([38, 30, 40], float)


def noise(h, w, soft, seed):
    n = gaussian_filter(np.random.default_rng(seed).standard_normal((h, w)), soft, mode="wrap")
    return n / np.abs(n).max()


def words(w, h, lines):
    """Each letter by itself, a little turned and out of line, as a hand sets them."""
    m = Image.new("L", (w, h), 0)
    rng = np.random.default_rng(7)
    for text, size, y, gap in lines:
        font = ImageFont.truetype(os.path.join(UI, "remi_hand.ttf"), size)
        wide = sum(font.getlength(c) + gap for c in text) - gap
        x = (w - wide) / 2
        for c in text:
            if c != " ":
                g = Image.new("L", (size * 2, size * 2), 0)
                ImageDraw.Draw(g).text((size * 0.5, size * 0.3), c, font=font, fill=255)
                g = g.rotate(rng.uniform(-4.0, 4.0), resample=Image.BICUBIC, center=(size * 0.8, size))
                m.paste(255, (int(x - size * 0.5), int(y - size * 0.3 + rng.uniform(-1, 1) * size * 0.028)), g)
            x += font.getlength(c) + gap
    return m


def fat(m, r):
    return m.filter(ImageFilter.GaussianBlur(r * 0.55)).point(lambda v: 255 if v > 40 else int(v * 6.3))


def painted(m, top, low, seed, h, w):
    """Letters like wood that was painted: light from above left, strokes across, a dark foot."""
    a = np.asarray(m, float) / 255
    y = np.linspace(0, 1, h)[:, None, None]
    c = np.array(top, float) * (1 - y) + np.array(low, float) * y
    strokes = map_coordinates(noise(h, w, 3, seed), [np.mgrid[0:h, 0:w][0] * 1.0 + np.mgrid[0:h, 0:w][1] * 0.35, np.mgrid[0:h, 0:w][1] * 0.08], order=1, mode="wrap")
    c = c * (1 + 0.16 * strokes[..., None] + 0.10 * noise(h, w, 22, seed + 1)[..., None])
    soft = gaussian_filter(a, 5)
    gy, gx = np.gradient(soft)
    lit = np.clip((-gx * 0.6 - gy) * 16, -1, 1)[..., None]
    c = c + np.where(lit > 0, (255 - c) * lit * 0.55, c * lit * 0.55)
    return np.clip(c, 0, 255), a


def over(dst, c, a):
    a = a[..., None] if a.ndim == 2 else a
    out = a + dst[..., 3:] * (1 - a)
    rgb = (c * a + dst[..., :3] * dst[..., 3:] * (1 - a)) / np.maximum(out, 1e-6)
    return np.concatenate([rgb, out], axis=2)


def pencil(w, h, x0, y0, x1, y1, thick):
    """Old Cedar lies under the name: six sides, rubber, tin, point."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    a = math.atan2(y1 - y0, x1 - x0)
    n = (-math.sin(a), math.cos(a))
    at = lambda u, v: (x0 + (x1 - x0) * u + n[0] * v * thick, y0 + (y1 - y0) * u + n[1] * v * thick)
    d.polygon([at(-0.008, -0.62), at(0.90, -0.62), at(1.012, 0), at(0.90, 0.62), at(-0.008, 0.62)], fill=(38, 30, 40, 255))
    for v0, v1, tone in [(-0.5, -0.2, (247, 178, 92)), (-0.2, 0.18, (232, 136, 46)), (0.18, 0.5, (176, 86, 30))]:
        d.polygon([at(0.075, v0), at(0.90, v0), at(0.90, v1), at(0.075, v1)], fill=tone)
    d.polygon([at(0.0, -0.5), at(0.042, -0.5), at(0.042, 0.5), at(0.0, 0.5)], fill=(229, 150, 142))
    d.polygon([at(0.042, -0.5), at(0.075, -0.5), at(0.075, 0.5), at(0.042, 0.5)], fill=(176, 186, 184))
    for u in (0.050, 0.060, 0.069):
        d.line([at(u, -0.5), at(u, 0.5)], fill=(120, 130, 130), width=3)
    d.polygon([at(0.90, -0.5), at(0.975, -0.12), at(0.975, 0.12), at(0.90, 0.5)], fill=(240, 212, 162))
    d.polygon([at(0.970, -0.15), at(1.0, 0), at(0.970, 0.15)], fill=(43, 42, 48))
    p = np.asarray(img, float)
    p[..., :3] *= (1 + 0.10 * noise(h, w, 4, 5) + 0.08 * noise(h, w, 30, 6))[..., None]
    p[..., 3] /= 255
    return np.clip(p, 0, 255) * [1, 1, 1, 1]


def title():
    w, h = 1400 * K, 620 * K
    big = words(w, h, [("REMI", 330 * K, 6 * K, 26 * K)])
    big = fat(big, 7 * K)
    small = words(w, h, [("and the Drowned Map", 116 * K, 416 * K, 5 * K)])
    pic = np.zeros((h, w, 4))
    shade = gaussian_filter(np.asarray(fat(Image.fromarray(np.maximum(np.asarray(big), np.asarray(small))), 26 * K), float) / 255, 14 * K)
    pic = over(pic, LEAD * 0.7, np.clip(shade * 0.55, 0, 1))
    pic = over(pic, LEAD, np.asarray(fat(big, 15 * K), float) / 255)
    c, a = painted(big, (255, 206, 116), (214, 92, 34), 3, h, w)
    pic = over(pic, c, a)
    p = pencil(w, h, 190 * K, 392 * K, 1235 * K, 372 * K, 34 * K)
    pic = over(pic, p[..., :3], p[..., 3])
    pic = over(pic, LEAD, np.asarray(fat(small, 9 * K), float) / 255)
    c, a = painted(small, (255, 246, 220), (236, 206, 150), 9, h, w)
    pic = over(pic, c, a)
    pic[..., 3] *= 255
    out = Image.fromarray(np.clip(pic, 0, 255).astype(np.uint8), "RGBA").resize((1400, 620), Image.LANCZOS)
    out.save(os.path.join(UI, "title.webp"), quality=90)
    return out


def icon_and_splash(name):
    face = Image.open(os.path.join(HERE, "..", "faces", "remi_glad.webp")).convert("RGBA")
    s = 512
    y, x = np.mgrid[0:s, 0:s] / s
    r = np.hypot(x - 0.52, y - 0.46)
    sky = np.array([255, 190, 104]) * (1 - np.clip(r * 1.5, 0, 1))[..., None] + np.array([70, 54, 104]) * np.clip(r * 1.5, 0, 1)[..., None]
    sky *= (1 + 0.06 * noise(s, s, 18, 4) + 0.03 * noise(s, s, 3, 8))[..., None]
    m = Image.new("L", (s * 2, s * 2), 0)
    ImageDraw.Draw(m).rounded_rectangle([12, 12, s * 2 - 12, s * 2 - 12], 210, fill=255)
    m = m.resize((s, s), Image.LANCZOS)
    i = Image.fromarray(np.clip(sky, 0, 255).astype(np.uint8)).convert("RGBA")
    f = face.resize((int(s * 0.98),) * 2, Image.LANCZOS)
    i.alpha_composite(f, (6, 34))
    i.putalpha(m)
    i.resize((256, 256), Image.LANCZOS).save(os.path.join(UI, "icon.png"))
    w, h = 960, 540
    y, x = np.mgrid[0:h, 0:w]
    r = np.hypot((x - w / 2) / w, (y - h * 0.46) / h)
    dark = np.array([84, 62, 98]) * (1 - np.clip(r * 1.4, 0, 1))[..., None] + np.array([30, 24, 38]) * np.clip(r * 1.4, 0, 1)[..., None]
    dark *= (1 + 0.05 * noise(h, w, 26, 2))[..., None]
    b = Image.fromarray(np.clip(dark, 0, 255).astype(np.uint8)).convert("RGBA")
    n = name.resize((620, int(620 * name.height / name.width)), Image.LANCZOS)
    b.alpha_composite(n, ((w - n.width) // 2, 118))
    b.convert("RGB").quantize(200, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).save(os.path.join(UI, "splash.png"))


if __name__ == "__main__":
    icon_and_splash(title())
