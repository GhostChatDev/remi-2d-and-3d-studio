"""The painted sky of a place, as three gray pictures one under the other:  light on the clouds, how thick the clouds are, the strokes of the brush.
No colour is in it: the game puts in the colours of the hour (kit/world/wld_sky.gdshader), so one sky serves morning, noon, evening and night. Its left end goes on at its right one.

    sky(rng, ["towers", "bars", "veil"], sun=0.3)  -> [3 * high, wide], numbers 0 to 1       KINDS: what a place text may ask for
"""
import math

import numpy as np

import wld_brush as b
import wld_stroke

W, H = 2048, 640
KINDS = {"towers": "great heaped clouds that stand on the horizon", "heaps": "small round clouds in a loose row", "bars": "long flat clouds, torn above, straight below",
         "veil": "thin clouds high up, drawn out by the wind", "bank": "a low far bank of cloud along the horizon", "cover": "a low, heavy, closed sky"}


def _heap(p, rng, cx, base, half, tall, sun, wide, high):
    """One great cloud: a few large lobes, on their lit side smaller ones, and a calm, flat, shaded foot."""
    side = 1.0 if sun * wide < cx else -1.0                 # 1: the sun stands on its left
    lobes = []
    n = int(rng.integers(6, 9))
    crest = rng.uniform(-0.35, 0.35)
    for i in range(n):
        u = -1 + 2 * (i + 0.5) / n + rng.normal(0, 0.07)
        top = tall * max(0.16, math.exp(-((u - crest) * 1.55) ** 2)) * rng.uniform(0.78, 1.08)
        lobes.append((u, top, half * rng.uniform(0.22, 0.36) * (0.62 + 0.5 * top / tall)))
    for u, top, r in sorted(lobes, key=lambda q: -q[1]):
        steps = max(1, int(top / (r * 0.62)))
        for s in range(steps, -1, -1):                       # down from its head to the foot
            v = min(1.0, s / max(steps, 1))
            y = base - v * max(top - r * 0.8, 0) - r * 0.35
            x = cx + u * half + rng.normal(0, r * 0.18)
            k = (base - y) / max(tall, 1)
            p.put(x, y, r * rng.uniform(0.92, 1.12), 0.26 * k - 0.20 - 0.16 * u * side, 0.96, rng.uniform(0.80, 0.96), 1.35)
            for _ in range(int(rng.integers(4, 8))):         # the small ones sit where the light comes from, and along the rim
                a = rng.uniform(-math.pi * 0.98, -math.pi * 0.10) if side > 0 else rng.uniform(-math.pi * 0.90, -math.pi * 0.02)
                q = r * rng.uniform(0.20, 0.46)
                d = r * rng.uniform(0.62, 0.98)
                warm = -math.cos(a) * side
                p.put(x + math.cos(a) * d, y + math.sin(a) * d * 0.86, q, 0.24 * k - 0.10 + 0.16 * warm, 0.92, rng.uniform(0.72, 0.95), 1.5)
    for _ in range(int(half / 9)):                           # the foot: flat, in the shade, wider than the rest
        u = rng.uniform(-1.12, 1.12)
        p.put(cx + u * half, base - tall * 0.05 * rng.random() - 3, half * rng.uniform(0.09, 0.20), -0.34 - 0.10 * u * side, 0.62, 0.34, 0.7)


def _cloud_lists(kinds, rng):
    """(middle 0..1, foot 0..1 of the height, half as wide in px, how tall in px), the far ones first."""
    out = []
    if "bank" in kinds:
        out.append([(rng.random(), 1.0, rng.uniform(170, 330), rng.uniform(40, 95)) for _ in range(7)])
    if "towers" in kinds:
        at = rng.uniform(0.0, 0.12)
        out.append([(at + 0.17, 0.99, 330, 215), (at + 0.70, 0.99, 380, 180), (at + 0.93, 1.0, 220, 110)])
        out.append([(at + 0.28, 1.04, 235, 400), (at + 0.11, 1.05, 170, 150), (at + 0.79, 1.05, 190, 210), (at + 0.52, 1.05, 160, 60)])
    if "heaps" in kinds:
        out.append([((i + rng.uniform(0.2, 0.8)) / 6, rng.uniform(0.60, 0.92), rng.uniform(80, 170), rng.uniform(46, 92)) for i in range(6)])
    return out


def sky(rng, kinds=("towers", "veil"), sun=0.3, wide=W, high=H):
    x, y = b.grid((high, wide))
    n = lambda cell, octaves=4, stretch=(1, 1), keep=0.5: b.noise((high, wide), cell, rng, octaves, stretch, keep, True)
    light, cover = np.full((high, wide), 0.45, np.float32), np.zeros((high, wide), np.float32)

    def lay(t, a):
        nonlocal light, cover
        light = light + (t - light) * a / np.maximum(a + cover * (1 - a), 1e-4)
        cover = a + cover * (1 - a)

    far = np.abs((x / wide - sun + 0.5) % 1.0 - 0.5)           # how far from the sun, sideways
    if "veil" in kinds or "cover" in kinds:
        v = n(430, 6, (4.6, 1), 0.62)
        v = b.warped(v, 0, 60 * np.sin(x / wide * 2 * math.pi) + 26 * np.sin(x / wide * 6 * math.pi), True)
        lo, up = np.percentile(v, (56, 98))
        a = b.smooth(v, lo, up) * b.smooth(high * 0.93 - y, 0, 230) * 0.74
        lay(np.clip(0.94 - far * 0.9 - (v - lo) * 0.7, 0, 1), a)
    if "cover" in kinds:                                        # rolls of cloud, larger above, lit through the gaps
        v = b.warped(n(300, 6, (2.6, 1), 0.58), n(200) * 90, n(200) * 60, True)
        gy, gx = np.gradient(b.blur(v, 5, True))
        lay(np.clip(0.44 + gy * 34 - gx * 10 + (v - 0.5) * -0.5, 0, 1), np.clip(0.80 + 0.35 * (v - 0.35), 0, 1) * b.smooth(high * 1.15 - y, 0, high * 0.6))
    for i, bank in enumerate(_cloud_lists(kinds, rng)):
        p = b.Puffs((high, wide), rng, (-0.74, -0.58), loop=True)
        for cx, foot, half, tall in bank:
            _heap(p, rng, (cx % 1.0) * wide, foot * high, half, tall, sun, wide, high)
        e = n(46) - 0.5
        f = n(150) - 0.5
        t, a = (b.warped(v, e * 24 + f * 46, np.roll(e, 400, 1) * 18 + np.roll(f, 300, 1) * 26, True) for v in (p.t, p.a))
        # the whole heap has a bright and a dark side too: large shapes first, or it looks like a bowl of popcorn
        gy, gx = np.gradient(b.blur(a, 30, True))
        way = np.clip(((x / wide - sun + 0.5) % 1.0 - 0.5) * 9, -1, 1)                  # the light comes from where the sun is
        mass = 0.36 + 34 * (gx * way * 0.85 + gy * 0.72) - 0.30 * b.smooth(y / high, 0.62, 1.0)
        folds = b.smooth(np.clip(b.blur(t, 2.0, True), 0, 1), 0.22, 0.80)
        t = 0.52 * folds + 0.62 * np.clip(mass, 0, 1) - 0.10 + (n(130, 3) - 0.5) * 0.18
        lay(np.clip(t, 0, 1), a * (0.72 if i == 0 and len(kinds) > 1 else 0.96))
    if "bars" in kinds:
        k, l = np.zeros((high, wide), np.float32), np.zeros((high, wide), np.float32)
        rag, curl = n(150, 5, (5, 1), 0.6), n(90, 5, (2.4, 1), 0.62) - 0.5
        for i in range(9):
            cx, cy = (i * 0.381966 + rng.uniform(0, 0.05)) % 1.0, 0.30 + 0.60 * ((i * 0.6180 + 0.13) % 1.0)
            half, thick = rng.uniform(0.06, 0.15) * (1.25 - 0.5 * cy), rng.uniform(0.018, 0.045) * (1.35 - 0.8 * cy)
            u = ((x / wide - cx + 0.5) % 1.0 - 0.5) / half + curl * 0.5
            v = (y / high - cy) / thick + curl * 1.6
            m = b.smooth(np.clip(1 - u * u, 0, 1) ** 0.8 * (rag * 1.6 - 0.10) - np.where(v > 0, v * 1.7, -v * 0.60), -0.10, 0.45)
            rim = np.clip(0.20 + 0.75 * b.smooth(v, -0.5, 0.5) * b.smooth(0.42 - far, 0, 0.4) + 0.22 * b.smooth(-v, 0.6, 1.8), 0, 1)
            k, l = np.maximum(k, m), np.where(m > k * 0.5, l + (rim - l) * np.clip(m, 0, 1), l)
        lay(l, k * 0.84)
    tone = np.clip(0.5 + (n(520, 4, (2.6, 1)) - 0.5) * 0.7, 0, 1)
    pic = np.dstack([light, cover, tone])
    flow = wld_stroke.flow_of(light * cover + cover * 0.4, 7, 0.0, True)
    out = wld_stroke.brushed(pic, flow, rng, (28, 15, 8, 5, 3), 0.86, 0.018, 0.05, None, 0.026, loop=True)
    # calm sky: only the tone differs from stroke to stroke, and more than the eye would guess, for the game shows it softly
    calm = wld_stroke.brushed(tone[..., None], np.float32(0.0) + (n(400, 3) - 0.5) * 1.6, rng, (24, 12), 0.8, 0.075, 0.16, None, 0.02, loop=True)[..., 0]
    out[..., 2] = calm
    return np.concatenate([out[..., 0], out[..., 1], out[..., 2]], 0)


def coloured(three, hour, sun=(0.3, 0.75), size=None):
    """The sky of an hour, to look at: the same sums as in wld_sky.gdshader. sun: its place, 0..1."""
    high = three.shape[0] // 3
    light, cover, tone = three[:high], three[high:2 * high], three[2 * high:]
    x, y = b.grid(light.shape)
    x, y = x / light.shape[1], y / high
    c = {k: b.hexa(hour[k]) for k in ("sky", "middle", "low", "glow", "cloud", "cloud_shade", "haze")}
    t = np.clip(y + (tone - 0.5) * 0.16, 0, 1)
    rgb = b.mix(b.mix(np.broadcast_to(c["sky"], light.shape + (3,)), c["middle"], b.smooth(t, 0.10, 0.72)), c["low"], b.smooth(t, 0.55, 1.0))
    d = np.hypot((x - sun[0]) * light.shape[1] / high, (y - sun[1]) * 1.25)
    glow = 0.80 * np.exp(-(d / 0.10) ** 2) + 0.42 * np.exp(-(d / 0.42) ** 2) + 0.16 * np.exp(-(d / 0.9) ** 2)
    rgb = 1 - (1 - rgb) * (1 - np.clip(glow * (0.92 + 0.3 * (tone - 0.5)), 0, 1)[..., None] * c["glow"])
    l = np.clip(light + 0.16 * np.exp(-(d / 0.5) ** 2) - 0.04, 0, 1)
    l = l + (np.maximum(l, 0.46) - l) * (1 - b.smooth(cover, 0.45, 0.95))      # thin cloud is never in the shade
    middle = (c["cloud"] + c["cloud_shade"]) * 0.5 * np.array([1.08, 0.97, 0.99], np.float32)
    cl = b.mix(b.mix(np.broadcast_to(c["cloud_shade"], rgb.shape), middle, b.smooth(l, 0.14, 0.48)), c["cloud"], b.smooth(l, 0.42, 0.80))
    cl = b.mix(cl, c["low"], b.smooth(y, 0.55, 1.05) * 0.55)
    return np.clip(b.mix(rgb, cl, cover * 0.96), 0, 1)
