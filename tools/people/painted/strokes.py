"""Paint laid on in strokes, by code: big ones first, then smaller ones where the picture is still wrong.

    colour, touch = lay(ref, chart, scale, angle, layers, seed)
ref [h, w, 3] what is to be seen; chart [h, w] number of the island a pixel belongs to (0: none); scale: pixels for one metre there (number or [h, w]);
angle [h, w] the way of the brush in radians; layers: list of (long, wide in metres, how dense, how covering, how much the colour strays, only where wrong by)
touch: a number 0..1 for every stroke with the furrows of its bristles: the light is broken by it.
"""
import numpy as np

TABLE_L, TABLE_W = 96, 40


def brushes(chance, many=14):
    """Prints of a brush: [many, along, across] cover, and the furrows in the paint."""
    u = np.linspace(0, 1, TABLE_L)[:, None]
    v = np.linspace(-1, 1, TABLE_W)[None]
    out, ridge = [], []

    def line(points, amp=1.0):
        k = chance.random(points + 3)
        x = (v[0] + 1) / 2 * points
        i = x.astype(int)
        f = x - i
        f = f * f * (3 - 2 * f)
        return (k[i] * (1 - f) + k[i + 1] * f) * amp
    for _ in range(many):
        body = line(9) * 0.5 + line(17) * 0.3 + line(5) * 0.2
        side = 1 - 0.10 * np.sin(u * chance.uniform(2, 5) + chance.uniform(0, 6)) - 0.10 * chance.random()
        edge = np.clip((side - np.abs(v)) / 0.16, 0, 1)
        start = 0.03 + 0.10 * line(6)[None]
        end = 0.99 - 0.34 * (body[None] ** 1.5) - 0.12 * np.abs(v) ** 2
        a = edge * np.clip((u - start) / 0.04, 0, 1) * np.clip((end - u) / 0.10, 0, 1)
        dry = np.clip((body[None] - 0.30) / 0.2 + (1 - u) * 2.2, 0.30, 1)       # the paint runs out along the way
        out.append(a * dry)
        ridge.append(np.broadcast_to(body[None] - body.mean(), a.shape) * 1.6)
    return np.array(out, np.float32), np.array(ridge, np.float32)


def lay(ref, chart, scale, angle, layers, seed=1, under=None):
    chance = np.random.default_rng(seed)
    h, w = chart.shape
    print_, ridge = brushes(chance)
    c = (ref if under is None else under).astype(np.float32).copy()
    t = np.full((h, w), 0.5, np.float32)
    scale = np.broadcast_to(np.asarray(scale, np.float32), (h, w))
    angle = np.broadcast_to(np.asarray(angle, np.float32), (h, w))
    ys, xs = np.nonzero(chart)
    if len(ys) == 0:
        return c, t
    for number, (long, wide, dense, cover, stray, wrong) in enumerate(layers):
        light = 1.0 if number < 2 else 0.25                       # the light is broken by the big strokes, small ones only draw
        k = scale[ys, xs]
        k = np.maximum(k, 1e-3)
        share = dense / np.maximum(long * wide * k * k, 6.0)      # strokes for one pixel
        pick = np.flatnonzero(chance.random(len(ys)) < share)
        if wrong > 0:
            d = np.abs(c[ys[pick], xs[pick]] - ref[ys[pick], xs[pick]]).max(-1)
            pick = pick[d > wrong * chance.uniform(0.5, 1.5, len(pick))]
        chance.shuffle(pick)
        y, x, k = ys[pick], xs[pick], k[pick]
        n = len(pick)
        L = np.maximum(long * k * chance.uniform(0.6, 1.3, n), 4.0)
        W = np.maximum(wide * k * chance.uniform(0.65, 1.3, n), 1.8)
        a = angle[y, x] + chance.normal(0, 0.28, n) + np.pi * (chance.random(n) < 0.5)
        col = ref[y, x] * (1 + chance.normal(0, stray, (n, 1))) + chance.normal(0, stray * 0.35, (n, 3)) * ref[y, x].mean(-1, keepdims=True)
        val = np.clip(chance.normal(0.5, 0.19, n), 0.04, 0.96)
        kind = chance.integers(0, len(print_), n)
        ca, sa = np.cos(a), np.sin(a)
        rx, ry = (np.abs(ca) * L + np.abs(sa) * W) / 2 + 1, (np.abs(sa) * L + np.abs(ca) * W) / 2 + 1
        for i in range(n):
            x0, x1 = max(int(x[i] - rx[i]), 0), min(int(x[i] + rx[i]) + 2, w)
            y0, y1 = max(int(y[i] - ry[i]), 0), min(int(y[i] + ry[i]) + 2, h)
            dx = np.arange(x0, x1, dtype=np.float32) - x[i]
            dy = (np.arange(y0, y1, dtype=np.float32) - y[i])[:, None]
            u = ((dx * ca[i] + dy * sa[i]) / L[i] + 0.5) * TABLE_L
            v = ((-dx * sa[i] + dy * ca[i]) / W[i] + 0.5) * TABLE_W
            ok = (u >= 0) & (u < TABLE_L) & (v >= 0) & (v < TABLE_W) & (chart[y0:y1, x0:x1] == chart[y[i], x[i]])
            if not ok.any():
                continue
            iu, iv = u[ok].astype(np.intp), v[ok].astype(np.intp)
            m = print_[kind[i]][iu, iv] * cover
            r = ridge[kind[i]][iu, iv]
            part = c[y0:y1, x0:x1]
            part[ok] += (col[i] * (1 + 0.10 * r[:, None]) - part[ok]) * m[:, None]
            part = t[y0:y1, x0:x1]
            part[ok] += (np.clip(val[i] + 0.30 * r, 0, 1) - part[ok]) * m * light
    return np.clip(c, 0, 1), np.clip(t, 0, 1)


def noise2(h, w, size, seed=0, stretch=(1, 1)):
    """Soft noise of a picture, -1..1."""
    r = np.random.default_rng(seed)
    gy, gx = int(h / size / stretch[1]) + 3, int(w / size / stretch[0]) + 3
    g = r.uniform(-1, 1, (gy, gx)).astype(np.float32)
    y = np.arange(h) / size / stretch[1]
    x = np.arange(w) / size / stretch[0]
    i, j = y.astype(int), x.astype(int)
    f, k = (y - i)[:, None], (x - j)[None]
    f, k = f * f * (3 - 2 * f), k * k * (3 - 2 * k)
    a = g[i][:, j] * (1 - k) + g[i][:, j + 1] * k
    b = g[i + 1][:, j] * (1 - k) + g[i + 1][:, j + 1] * k
    return a * (1 - f) + b * f
