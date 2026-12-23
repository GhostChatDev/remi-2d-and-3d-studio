"""python3 stagepaint.py <out folder> [ground back wood cloth]   The boat shed at the end of the day, painted by code with the same strokes as the people."""
import sys

import numpy as np
from PIL import Image

import strokes
from ppl_paint import rgb

smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def mix(a, b, t):
    return a + (b - a) * (t[..., None] if np.ndim(t) else t)


def save(path, c, t=None, quality=92):
    a = c if t is None else np.concatenate([c, t[..., None]], -1)
    Image.fromarray(np.round(np.clip(a, 0, 1) * 255).astype(np.uint8)).save(path, quality=quality, method=4)


def tiled(ref, angle, scale, layers, seed, chart=None):
    """Painted with a border around it, so that the picture goes on at its edges."""
    h, w = ref.shape[:2]
    m = 96
    pad = lambda a: np.pad(a, ((m, m), (m, m)) + ((0, 0),) * (a.ndim - 2), mode="wrap")
    ch = np.ones((h, w), int) if chart is None else chart
    c, t = strokes.lay(pad(ref), pad(ch), scale, pad(np.broadcast_to(angle, (h, w))), layers, seed)
    f = np.clip(np.arange(m) / m, 0, 1)
    out = []
    for a in (c, t):
        b = a[m:-m, m:-m].copy()
        k = f.reshape((-1,) + (1,) * (a.ndim - 1))
        b[:m] = b[:m] * k + a[m + h:m + h + m, m:-m][:m] * (1 - k) if a[m + h:m + h + m].shape[0] == m else b[:m]
        k2 = f.reshape((1, -1) + (1,) * (a.ndim - 2))
        side = a[m:-m, m + w:m + w + m]
        b[:, :m] = b[:, :m] * k2 + side * (1 - k2)
        out.append(b)
    return out


def ground(to, size=2048, metres=5.0):
    """Old planks that run away from us, worn pale in the middle, dark in the joints, with a few nails, stains and salt."""
    r = np.random.default_rng(3)
    y, x = np.mgrid[0:size, 0:size] / size
    n = 18
    k = np.floor(x * n).astype(int)
    f = x * n - k
    base = np.array([rgb("8f7a62"), rgb("7f6d5b"), rgb("9b8468"), rgb("76685c"), rgb("88705a")])
    tone = base[r.integers(0, 5, n)] * r.uniform(0.82, 1.14, (n, 1))
    ends = r.uniform(0, 1, (n, 2))
    ends[:, 1] = (ends[:, 0] + r.uniform(0.38, 0.62, n)) % 1
    c = tone[k]
    second = ((y - ends[k, 0]) % 1) < ((ends[k, 1] - ends[k, 0]) % 1)
    c = c * np.where(second, 1.0, r.uniform(0.80, 1.18, n)[k])[..., None]
    grain = strokes.noise2(size, size, 14, 5, (1, 22)) * 0.6 + strokes.noise2(size, size, 6, 6, (1, 30)) * 0.4
    c = c * (1 + 0.16 * grain[..., None])
    wide = strokes.noise2(size, size, 340, 8)
    wide = (wide + np.roll(wide, size // 2, 0) + np.roll(wide, size // 2, 1)) / 1.7
    c = mix(c, rgb("c2a98a") * np.ones(3), 0.42 * smooth(0.0, 0.8, wide) * (0.6 + 0.4 * grain))
    c = mix(c, rgb("54524f") * np.ones(3), 0.45 * smooth(0.1, 0.8, -wide))
    joint = np.minimum(f, 1 - f)
    c = mix(c, rgb("2a2024"), 0.92 * smooth(0.040, 0.012, joint))
    c = mix(c, rgb("d8bf98"), 0.45 * np.exp(-((f - 0.075) / 0.022) ** 2))
    c = mix(c, rgb("4a3a34"), 0.45 * np.exp(-((f - 0.93) / 0.03) ** 2))
    for q in range(2):
        d = np.abs((y - ends[k, q] + 0.5) % 1 - 0.5)
        c = mix(c, rgb("2a2024"), 0.9 * smooth(0.0032, 0.0012, d))
        for side in (0.2, 0.8):
            for off in (-0.012, 0.012):
                e = np.hypot((f - side) / n, (y - ends[k, q] - off + 0.5) % 1 - 0.5)
                c = mix(c, rgb("241c20"), 0.95 * smooth(0.0030, 0.0016, e))
                c = mix(c, rgb("6e4a34"), 0.35 * smooth(0.012, 0.003, np.hypot((f - side) / n, ((y - ends[k, q] - off + 0.5) % 1 - 0.5) * 0.4)))
    ang = np.full((size, size), np.pi / 2)
    s = size / metres
    out, t = tiled(np.clip(c, 0, 1), ang, s, [(0.42, 0.050, 1.3, 0.75, 0.05, 0), (0.24, 0.026, 1.3, 0.75, 0.05, 0.02), (0.10, 0.012, 1.3, 0.8, 0.03, 0.05), (0.05, 0.008, 1.2, 0.8, 0.02, 0.10)], 4, k + 1 + n * second)
    save(to + "/ground.webp", out * 0.85 + np.clip(c, 0, 1) * 0.15, t)


def wood(to, w=512, h=1024):
    """A timber: along v 2 m, around it u four sides of 0.3 m."""
    y, x = np.mgrid[0:h, 0:w] / [[[h]], [[w]]]
    k = np.floor(x * 4).astype(int)
    f = x * 4 - k
    g = strokes.noise2(h, w, 9, 2, (1, 24)) * 0.6 + strokes.noise2(h, w, 22, 3, (1, 16)) * 0.6
    c = np.array([rgb("6b5a4c"), rgb("5f5148"), rgb("75624f"), rgb("63564d")])[k] * (1 + 0.24 * g[..., None])
    c = mix(c, rgb("b69a78"), 0.6 * smooth(0.10, 0.02, np.minimum(f, 1 - f)) * smooth(-0.4, 0.5, g))
    c = mix(c, rgb("2c2428"), 0.8 * smooth(0.55, 0.9, strokes.noise2(h, w, 16, 9, (0.6, 20))))
    out, t = tiled(np.clip(c, 0, 1), np.full((h, w), np.pi / 2), 500.0, [(0.20, 0.030, 1.3, 0.8, 0.06, 0), (0.09, 0.014, 1.3, 0.8, 0.04, 0.03), (0.04, 0.007, 1.2, 0.8, 0.03, 0.07)], 8, k + 1)
    save(to + "/wood.webp", out, t)


def back(to, w=2048, h=1024):
    """Behind the gate: evening haze over a harbour. 26 m wide, 13 m high, the water line at 1.35 m."""
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    X, Y = (x / w - 0.5) * 26, (1 - y / h) * 13 - 1.0
    r = np.random.default_rng(5)
    sun = np.array([1.1, 2.7])
    d = np.hypot((X - sun[0]) / 1.5, Y - sun[1])
    c = mix(np.ones((h, w, 3)) * rgb("5d7f8c"), rgb("9db4ae"), smooth(9, 3.0, Y))
    c = mix(c, rgb("f0c79a"), 0.92 * smooth(5.2, 0.6, d))
    c = mix(c, rgb("ffe9c4"), 0.95 * smooth(1.7, 0.25, d))
    # clouds: long, lying, lit from below
    n = strokes.noise2(h, w, 120, 11, (3.4, 0.8)) + 0.5 * strokes.noise2(h, w, 50, 12, (3.2, 0.8))
    m = smooth(0.15, 0.9, n) * smooth(2.6, 4.2, Y)
    c = mix(c, mix(np.ones((h, w, 3)) * rgb("7a8c96"), rgb("eeb793"), smooth(6.5, 1.0, d)), 0.65 * m)
    # hills
    for base, high, col, size, seed in ((2.05, 0.75, "93a7a6", 260, 21), (1.75, 0.55, "7b969b", 170, 22)):
        ridge = base + high * strokes.noise2(1, w, size, seed)[0][None]
        c = mix(c, mix(np.ones((h, w, 3)) * rgb(col), rgb("e9bd95"), 0.72 * smooth(5.0, 0.5, d)), smooth(-0.02, 0.05, ridge - Y) * 0.9)
    # water: strokes of light that get longer toward us
    water = smooth(1.36, 1.33, Y)
    rip = strokes.noise2(h, w, 13, 31, (5.5, 0.55)) + 0.6 * strokes.noise2(h, w, 30, 32, (5.0, 0.5))
    wc = mix(np.ones((h, w, 3)) * rgb("5f8790"), rgb("3e6570"), smooth(1.3, -0.6, Y))
    lane = np.exp(-((X - sun[0]) / (0.5 + 0.55 * np.clip(1.4 - Y, 0, 3))) ** 2)
    wc = mix(wc, rgb("ffdfae"), np.clip(lane * smooth(-0.5, 0.35, rip) * 1.1, 0, 1))
    wc = mix(wc, rgb("9cb9b4"), 0.35 * smooth(0.3, 0.9, rip))
    c = mix(c, wc, water)

    # ships and masts, drawn as large dark shapes in the haze
    def shape(inside, col, far):
        nonlocal c
        glow = 0.60 * smooth(3.4, 0.3, d)
        c = mix(c, mix(np.ones((h, w, 3)) * rgb(col), rgb("d79f78"), glow), np.clip(inside, 0, 1) * far)
    soft = 0.03
    for cx, long, high, masts, col, far in ((-5.6, 5.4, 1.0, (-1.7, 0.4, 1.9), "3f5d69", 0.95), (6.7, 4.4, 0.9, (-1.2, 1.0), "47636c", 0.92), (-1.35, 1.7, 0.34, (0.0,), "587880", 0.80)):
        u = (X - cx) / (long / 2)
        deck = 1.45 + high * (0.55 + 0.45 * u ** 2 + 0.25 * np.clip(u, 0, 1) ** 3)
        hull = smooth(soft, -soft, Y - deck) * smooth(-soft, soft, Y - 1.26 - 0.10 * (1 - np.abs(u))) * smooth(soft, -soft, np.abs(X - cx) - long / 2 * (0.80 + 0.20 * np.clip((Y - 1.3) / high, 0, 1)))
        shape(hull, col, far)
        shape(hull * np.exp(-((Y - deck + 0.10 * high) / 0.035) ** 2), "8fa39c", 0.8)
        for k, m0 in enumerate(masts):
            top = 1.45 + high * 0.6 + long * (1.02 - 0.12 * abs(k - 1))
            bar = lambda x0, y0, x1, y1, t0, t1: _bar(X, Y, x0, y0, x1, y1, t0, t1)
            shape(bar(cx + m0, 1.5, cx + m0 + 0.06, top, 0.055 * high + 0.02, 0.025), col, far)
            for f, half in ((0.55, 0.85), (0.80, 0.60)):
                yy = 1.5 + (top - 1.5) * f
                shape(bar(cx + m0 - half * high, yy - 0.05, cx + m0 + half * high, yy + 0.08, 0.028, 0.02), col, far)
                sail = smooth(0.02, -0.02, np.abs(X - cx - m0) - half * high * 0.92) * smooth(0.0, 0.05, yy - Y) * smooth(0.05, 0.0, yy - Y - 0.20 * high - 0.10 * high * np.sin((X - cx) * 5 + k) ** 2)
                shape(sail, "8a9a94" if k % 2 else "a59f8f", far * 0.95)
            for tx in (-1.35, 1.35):
                shape(bar(cx + m0, top - 0.1, cx + m0 + tx * high, 1.5 + high * 0.6, 0.010, 0.010), col, far * 0.6)
    # a jetty with people, small and simple
    pier = smooth(0.02, -0.02, np.abs(Y - 1.30) - 0.055) * smooth(0.02, -0.02, np.abs(X - 3.9) - 2.3)
    shape(pier, "38525d", 0.95)
    for px in np.arange(1.8, 6.2, 0.62):
        shape(_bar(X, Y, px, 1.3, px + r.normal(0, 0.02), 0.72, 0.045, 0.045), "334c58", 0.92)
    for k in range(7):
        px, s = 2.0 + 0.55 * k + r.uniform(-0.2, 0.2), r.uniform(0.86, 1.08)
        shape(np.maximum(_bar(X, Y, px, 1.34, px + 0.01, 1.34 + 0.46 * s, 0.055, 0.075), _bar(X, Y, px + 0.02, 1.34 + 0.60 * s, px + 0.02, 1.34 + 0.63 * s, 0.045, 0.045)), "35505c", 0.9)
    haze = smooth(2.6, 1.2, Y) * smooth(0.6, 1.3, Y)
    c = mix(c, rgb("d9b899"), 0.30 * haze)
    ang = np.where(Y < 1.34, 0.0, 0.10 + 0.5 * n)
    out, t = strokes.lay(np.clip(c, 0, 1).astype(np.float32), np.ones((h, w), int), w / 26, ang, [(1.10, 0.30, 1.3, 0.8, 0.03, 0), (0.60, 0.16, 1.3, 0.8, 0.03, 0.012), (0.30, 0.08, 1.4, 0.8, 0.025, 0.03), (0.14, 0.045, 1.5, 0.85, 0.02, 0.05)], 6)
    save(to + "/back.webp", out * 0.9 + np.clip(c, 0, 1) * 0.1)


def _bar(X, Y, x0, y0, x1, y1, r0, r1):
    a, b = np.array([x0, y0]), np.array([x1, y1])
    ab = b - a
    t = np.clip(((X - a[0]) * ab[0] + (Y - a[1]) * ab[1]) / (ab @ ab), 0, 1)
    return smooth(0.018, -0.018, np.hypot(X - a[0] - ab[0] * t, Y - a[1] - ab[1] * t) - (r0 + (r1 - r0) * t))


def cloth(to, w=1024, h=1024):
    """An old sail that hangs in folds: 4 x 4 m, warm where the light comes through."""
    y, x = np.mgrid[0:h, 0:w].astype(np.float32) / [[[h]], [[w]]]
    ph = x * 34 + 2.2 * np.sin(x * 7) + 1.4 * y * np.sin(x * 11 + 1)
    f = np.sin(ph) * (0.45 + 0.55 * y) + 0.4 * strokes.noise2(h, w, 90, 41, (0.6, 3))
    c = mix(np.ones((h, w, 3)) * rgb("a98f70"), rgb("d8b98c"), smooth(-0.1, 1.0, f))
    c = mix(c, rgb("5a4e52"), 0.8 * smooth(0.0, -1.0, f))
    seam = np.abs((x * 5) % 1 - 0.5) * 2
    c = mix(c, rgb("66564c"), 0.6 * smooth(0.985, 1.0, seam))
    for k, (px, py, s) in enumerate(((0.3, 0.55, 0.07), (0.72, 0.3, 0.09))):
        c = mix(c, rgb("8a6a4c"), 0.85 * smooth(s, s - 0.006, np.maximum(np.abs(x - px), np.abs(y - py) * 0.8)))
    out, t = strokes.lay(np.clip(c, 0, 1).astype(np.float32), np.ones((h, w), int), w / 4.0, np.full((h, w), np.pi / 2), [(0.55, 0.10, 1.3, 0.8, 0.04, 0), (0.28, 0.05, 1.3, 0.8, 0.03, 0.02), (0.12, 0.025, 1.3, 0.8, 0.02, 0.05)], 12)
    save(to + "/cloth.webp", out, t)


def brush(to, size=512):
    """Eight prints of a dry brush, one under the other: r = cover, g = furrows."""
    chance = np.random.default_rng(4)
    p, r = strokes.brushes(chance, 8)
    h = size // 8
    out = np.zeros((size, size, 3))
    for k in range(8):
        a = Image.fromarray((p[k].T * 255).astype(np.uint8)).resize((size - 8, h - 4), Image.BICUBIC)
        b = Image.fromarray(((r[k].T * 0.5 + 0.5) * 255).clip(0, 255).astype(np.uint8)).resize((size - 8, h - 4), Image.BICUBIC)
        out[k * h + 2:k * h + h - 2, 4:-4, 0] = np.asarray(a) / 255
        out[k * h + 2:k * h + h - 2, 4:-4, 1] = np.asarray(b) / 255
    save(to + "/brush.webp", out)


if __name__ == "__main__":
    for name in sys.argv[2:] or ["ground", "back", "wood", "cloth", "brush"]:
        globals()[name](sys.argv[1])
        print(name, flush=True)
