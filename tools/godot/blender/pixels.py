# Paints triangles as pixels by our own arithmetic: no graphics card, the same bytes everywhere. Seen from the side, light from above on the left, five tones of
# each colour, a dark line round it and between its parts, as the heroes of the starts are painted (kit/draw).
import colorsys

import numpy as np

FINE = 5                                 # so many rays across one pixel
LIGHT = np.array([-0.45, -0.50, 0.74]) / np.linalg.norm([-0.45, -0.50, 0.74])
STEPS = (0.16, 0.42, 0.80, 0.95)         # how light a place is, from one tone to the next


def ramp(colour):
    """Five tones: the dark ones go to blue, the light ones to yellow, as paint does in the sun."""
    r, g, b = (c / 255 for c in bytes.fromhex(colour.lstrip("#")))
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    out = []
    for dark, more, turn in ((0.34, 1.15, 0.055), (0.62, 1.10, 0.030), (1.0, 1.0, 0.0), (1.22, 0.80, -0.020), (1.42, 0.45, -0.035)):
        to = 0.68 if turn > 0 else 0.14
        away = ((to - h + 0.5) % 1.0) - 0.5
        hue = (h + max(min(away, abs(turn)), -abs(turn))) % 1.0
        value = v * dark if dark <= 1 else 1 - (1 - v) * (1 - (dark - 1) * 1.3)
        out.append([round(255 * c) for c in colorsys.hsv_to_rgb(hue, min(s * more, 1.0), min(max(value, 0.05), 1.0))])
    return np.array(out, dtype=np.uint8)


def rays(spots, normals, which, wide, high, left, low, px):
    """The nearest triangle under each ray: its colour, light and depth."""
    w, h = wide * FINE, high * FINE
    depth, colour, light = np.full((h, w), np.inf), np.full((h, w), -1), np.zeros((h, w))
    p = np.empty((len(spots), 3, 3))
    p[..., 0], p[..., 1], p[..., 2] = (spots[..., 0] * px - left) * FINE, (low + high - spots[..., 2] * px) * FINE, spots[..., 1] * px
    for t, n, c in zip(p, normals, which):
        (x0, y0), (x1, y1) = np.floor(t[:, :2].min(0)).astype(int), np.ceil(t[:, :2].max(0)).astype(int) + 1
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, w), min(y1, h)
        a, b, d = t[:, :2]
        area = (b[0] - a[0]) * (d[1] - a[1]) - (d[0] - a[0]) * (b[1] - a[1])
        if x0 >= x1 or y0 >= y1 or abs(area) < 1e-9:
            continue
        x, y = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
        v = ((x - a[0]) * (d[1] - a[1]) - (d[0] - a[0]) * (y - a[1])) / area
        u = ((b[0] - a[0]) * (y - a[1]) - (x - a[0]) * (b[1] - a[1])) / area
        inside = (v >= -1e-6) & (u >= -1e-6) & (u + v <= 1 + 1e-6)
        z = t[0, 2] + v * (t[1, 2] - t[0, 2]) + u * (t[2, 2] - t[0, 2])
        part = (slice(y0, y1), slice(x0, x1))
        near = inside & (z < depth[part])
        if near.any():
            normal = n[0] + v[..., None] * (n[1] - n[0]) + u[..., None] * (n[2] - n[0])
            normal /= np.maximum(np.linalg.norm(normal, axis=-1, keepdims=True), 1e-9)
            depth[part][near], colour[part][near], light[part][near] = z[near], c, (normal @ LIGHT)[near] * 0.5 + 0.5
    return depth, colour, light


def paint(depth, colour, light, ramps, glow, step):
    h, w = depth.shape[0] // FINE, depth.shape[1] // FINE
    blocks = lambda a: a.reshape(h, FINE, w, FINE).swapaxes(1, 2).reshape(h, w, -1)
    depth, colour, light = blocks(depth), blocks(colour), blocks(light)
    full = (colour >= 0).sum(-1) * 2 >= FINE * FINE
    votes = np.stack([(colour == c).sum(-1) for c in range(len(ramps))], -1)
    who = np.where(full, votes.argmax(-1), -1)
    mine = colour == who[..., None]
    some = np.maximum(mine.sum(-1), 1)
    shade = np.where(mine, light, 0).sum(-1) / some
    far = np.where(full, np.where(mine, np.where(np.isfinite(depth), depth, 0), 0).sum(-1) / some, np.inf)
    held = np.where(mine & np.isfinite(depth), depth, np.nan)
    with np.errstate(all="ignore"):
        lean = np.where(full, np.nan_to_num(np.nanmax(np.where(mine, held, -np.inf), -1) - np.nanmin(np.where(mine, held, np.inf), -1), posinf=0, neginf=0), 0)      # how much deeper one pixel gets by itself: a roof seen from the side is no edge
    out = np.zeros((h, w, 4), dtype=np.uint8)
    tone = np.digitize(shade, STEPS)
    for y, x in zip(*np.nonzero(full)):
        c = who[y, x]
        t = 3 + int(tone[y, x] > 3) if glow[c] else int(tone[y, x])
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):       # a line on whatever lies behind the edge of something nearer
            a, b = y + dy, x + dx
            if not glow[c] and 0 <= a < h and 0 <= b < w and full[a, b] and far[y, x] - far[a, b] - 1.6 * max(lean[y, x], lean[a, b]) > step:
                t = 0
        out[y, x] = (*ramps[c][t], 255)
    ring = np.zeros_like(full)
    ring[1:], ring[:-1] = ring[1:] | full[:-1], ring[:-1] | full[1:]
    ring[:, 1:], ring[:, :-1] = ring[:, 1:] | full[:, :-1], ring[:, :-1] | full[:, 1:]
    for y, x in zip(*np.nonzero(ring & ~full)):                 # the line round it: the dark tone of what it touches, darker still
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            a, b = y + dy, x + dx
            if 0 <= a < h and 0 <= b < w and full[a, b]:
                out[y, x] = (*(ramps[who[a, b]][0] * 0.55).astype(np.uint8), 255)
                break
    return out


def sheet(cells, colours, glow, px):
    """All cells of one size in rows, feet at the same place in each. Returns the picture (bottom row first, 0..1) and where things are."""
    every = np.concatenate([c[0].reshape(-1, 3) for c in cells]) * px
    left, low = int(np.floor(every[:, 0].min())) - 2, int(np.floor(every[:, 2].min())) - 2
    wide, high = int(np.ceil(every[:, 0].max())) + 2 - left, int(np.ceil(every[:, 2].max())) + 2 - low
    if wide * high > 512 * 512:
        raise ValueError(f"one picture of it would be {wide} x {high} px: a smaller px, please")
    across = max(min(len(cells), 1024 // wide), 1)
    down = -(-len(cells) // across)
    ramps = [ramp(c) for c in colours]
    out = np.zeros((down * high, across * wide, 4), dtype=np.uint8)
    for i, (spots, normals, which) in enumerate(cells):
        y, x = i // across * high, i % across * wide
        out[y:y + high, x:x + wide] = paint(*rays(spots, normals, which, wide, high, left, low, px), ramps, glow, 2.5)
    return out, {"cell": [wide, high], "feet": [-left, high + low], "across": across}
