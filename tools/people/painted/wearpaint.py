"""Cloth, leather, metal and hair on one painted picture. Each kind has its own light, its own shade colour and its own way of the brush."""
import numpy as np

import hero
import strokes
from ppl_paint import noise, rgb
from shapes import smooth, unit, welded
from sheet import SIZE, Sheet, fill


def pack(pieces, size=SIZE, gap=5):
    """A place on the picture for every chart: -> per piece [m, 3, 2] pixels"""
    boxes = []
    for i, one in enumerate(pieces):
        for c in np.unique(one.chart):
            some = one.chart == c
            u = one.uv[some].reshape(-1, 2)
            lo, hi = u.min(0), u.max(0)
            boxes.append((i, c, lo, hi - lo, one.dense * (0.5 if c == 9 or (one.style == "skirt" and c == 1) else 1.0)))
    lo_s, hi_s = 100.0, 4000.0
    best = None
    for _ in range(16):
        s = (lo_s + hi_s) / 2
        got = _shelf(boxes, s, size, gap)
        if got is None:
            hi_s = s
        else:
            lo_s, best = s, got
    out = [np.zeros_like(one.uv) for one in pieces]
    k = 0
    number = [np.zeros(len(one.tris), int) for one in pieces]
    for (i, c, lo, wh, dense), (x, y, turn) in zip(boxes, best):
        some = pieces[i].chart == c
        q = (pieces[i].uv[some] - lo) * lo_s * dense
        if turn:
            q = q[:, :, ::-1]
        out[i][some] = q + [x, y]
        k += 1
        number[i][some] = k
    return out, number, lo_s


def _shelf(boxes, s, size, gap):
    dims = []
    for i, (_, _, _, wh, d) in enumerate(boxes):
        w, h = wh * s * d + gap * 2
        turn = h > w
        dims.append((min(w, h), max(w, h), turn, i))
    if max(d[1] for d in dims) > size:
        return None
    out = [None] * len(boxes)
    x = y = row = 0
    for h, w, turn, i in sorted(dims, key=lambda d: -d[0]):
        if x + w > size:
            x, y, row = 0, y + row, 0
        if y + h > size:
            return None
        out[i] = (x + gap, y + gap, turn)
        x, row = x + w, max(row, h)
    return out


def paint(pieces, aos, folk, size=SIZE):
    """-> colour, touch, slope, uv in pixels per piece"""
    uv, number, scale = pack(pieces, size)
    at = np.cumsum([0] + [len(o.p) for o in pieces])
    p = np.concatenate([o.p for o in pieces])
    tris = np.concatenate([o.tris + a for o, a in zip(pieces, at)])
    corner = np.concatenate(uv)
    sh = Sheet(p, tris, corner, size, fat=1.4)
    n = np.concatenate([o.normals() for o in pieces])
    ao = np.concatenate(aos)
    sharp, wide = [], []
    for o in pieces:
        _, first, back = np.unique(np.round(o.p / 2e-5).astype(np.int64), axis=0, return_index=True, return_inverse=True)
        a, b = hero.curvature(o.p[first], back.reshape(-1)[o.tris], (1, 4))
        sharp.append(a[back.reshape(-1)])
        wide.append(b[back.reshape(-1)])
    sharp, wide = np.concatenate(sharp), np.concatenate(wide)
    field = lambda name, empty=0.0: np.concatenate([np.asarray(o.more[name], float) if name in o.more and np.ndim(o.more[name]) == 1 and len(o.more[name]) == len(o.p) else np.full(len(o.p), empty) for o in pieces])
    F = dict(p=sh.flat(p), n=unit(sh.flat(n)), ao=sh.flat(ao), sharp=sh.flat(sharp), wide=sh.flat(wide), edge=sh.flat(field("edge", 9.0)), low=sh.flat(field("low")), tip=sh.flat(field("tip")), crest=sh.flat(field("crest")),
             run=sh.flat(field("run")), rowt=sh.flat(field("rowt")), inside=sh.flat(field("inside")))
    way = sh.flat(np.concatenate([o.way for o in pieces]))
    owner = np.concatenate([np.full(len(o.tris), i) for i, o in enumerate(pieces)])[sh.f]
    num = np.concatenate(number)
    chart = np.zeros(size * size, np.int32)
    chart[sh.at] = num[sh.f]
    ref, gloss, mm = np.zeros((len(sh.at), 3), np.float32), np.zeros(len(sh.at), np.float32), np.zeros(len(sh.at), np.float32)
    big = np.ones(len(sh.at), np.float32)
    uvm = np.concatenate([o.uv for o in pieces])[sh.f]
    uvm = np.einsum("nk,nkc->nc", sh.b, uvm)
    for i, o in enumerate(pieces):
        some = owner == i
        if not some.any():
            continue
        G = {k: v[some] for k, v in F.items()}
        G["uv"] = uvm[some]
        c, g, m, b = STYLE[o.style](o, G, i)
        ref[some], gloss[some], mm[some], big[some] = c, g, m, b
    img, touch = strokes.lay(sh.picture(ref), chart.reshape(size, -1), sh.picture(sh.dense[sh.f] * big, 100.0), sh.picture(sh.angle(way)),
                             [(0.070, 0.024, 1.4, 0.70, 0.05, 0), (0.040, 0.012, 1.4, 0.72, 0.05, 0.012), (0.020, 0.006, 1.6, 0.80, 0.035, 0.03), (0.010, 0.0035, 1.5, 0.85, 0.02, 0.06)], 5 + len(folk["name"]))
    img = img * 0.80 + sh.picture(ref) * 0.20
    inside = (sh.face >= 0).reshape(size, -1)
    uvs, _ = sh.slopes(sh.picture(mm * 0.001))
    slope = fill(sh.picture(uvs) * inside[..., None], inside)[::2, ::2]
    out = np.concatenate([img, touch[..., None], sh.picture(F["ao"])[..., None], sh.picture(gloss)[..., None]], -1)
    out = np.clip(fill(out * inside[..., None], inside), 0, 1)
    return out[..., :3], out[..., 3:], slope, uv


def body_of(c, G, warm=(1.22, 1.12, 0.96), cool=(0.50, 0.46, 0.66), deep=(0.30, 0.20, 0.30), lift=0.03, up=1.0, down=1.0, cav=1.0, seed=1, dim=1.0):
    """The light that is common to all: above warm and light, below in a colour of its own, furrows deep, edges light."""
    n1, n2 = noise(G["p"], 0.09, seed), noise(G["p"], 0.03, seed + 5)
    v = 0.5 + 0.5 * G["n"][:, 1] + 0.10 * n1
    out = np.tile(c, (len(v), 1)) * (1 + 0.07 * n1 + 0.05 * n2)[:, None]

    def mix(col, much):
        out[:] = out + (col - out) * np.clip(much, 0, 1)[:, None]
    mix(c * np.array(cool) + 0.012, 0.85 * smooth(0.58, 0.06, v) * down)
    mix(np.clip(c * np.array(warm) + lift, 0, 1), 0.75 * smooth(0.50, 0.95, v) * up)
    cv = np.clip(-G["sharp"] / 45, 0, 1) * 0.5 + np.clip(-G["wide"] / 26, 0, 1) * 0.6
    eg = np.clip(G["sharp"] / 60, 0, 1) * 0.5 + np.clip(G["wide"] / 30, 0, 1) * 0.5
    mix(c * np.array(deep), 0.90 * np.clip(cv, 0, 1) * cav)
    mix(np.clip(c * np.array(warm) * 1.15 + lift * 2, 0, 1), 0.60 * np.clip(eg, 0, 1) * smooth(0.12, 0.55, v))
    mix(c * np.array(deep) * 0.8, dim * smooth(0.30, 0.95, 1 - G["ao"]))
    return out, mix, v, n1, n2


def cloth(o, G, i, warm=(1.35, 1.22, 1.0), cool=(0.42, 0.44, 0.68), deep=(0.26, 0.20, 0.34)):
    c = rgb(o.colour)
    out, mix, v, n1, n2 = body_of(c, G, warm, cool, deep, 0.035, seed=i, cav=0.55, dim=0.55)
    f = G["low"]
    mix(np.clip(c * np.array(warm) * 1.12 + 0.05, 0, 1), 0.60 * smooth(5, 13, f) * smooth(0.15, 0.6, v))
    mix(c * np.array(deep) * 1.1, 0.60 * smooth(-0.8, -5.0, f))
    if o.more.get("trim"):
        t = rgb(o.more["trim"])
        band = smooth(0.030, 0.0285, G["edge"]) if o.style != "linen" else 0
        tc, _, _, _, _ = body_of(t, G, (1.15, 1.1, 0.95), (0.55, 0.50, 0.62), (0.40, 0.28, 0.30), 0.03, seed=i + 3)
        out[:] = out + (tc - out) * np.asarray(band)[:, None]
        mix(c * np.array(deep), 0.75 * np.exp(-((G["edge"] - 0.0305) / 0.0022) ** 2))
    return out, 0.10 + 0.0 * v, 0.10 * n2, np.full(len(v), 1.0)


def linen(o, G, i):
    c = rgb(o.colour)
    out, mix, v, n1, n2 = body_of(c, G, (1.06, 1.03, 0.97), (0.66, 0.69, 0.84), (0.46, 0.46, 0.58), 0.01, seed=i, cav=0.6)
    f = G["low"]
    mix(np.array([1.0, 0.97, 0.90]), 0.5 * smooth(2.0, 6.0, f))
    mix(c * [0.55, 0.57, 0.74], 0.6 * smooth(-0.3, -2.2, f))
    mix(c * [0.60, 0.55, 0.60], 0.65 * np.exp(-((G["edge"] - 0.012) / 0.0022) ** 2))       # the seam beside the hem
    mix(c * [0.92, 0.88, 0.80], 0.22 * smooth(0.1, 0.8, n1))
    return out, np.full(len(v), 0.08), 0.08 * n2, np.full(len(v), 1.0)


def leather(o, G, i):
    c = rgb(o.colour)
    out, mix, v, n1, n2 = body_of(c, G, (1.62, 1.42, 1.20), (0.50, 0.40, 0.55), (0.24, 0.16, 0.20), 0.045, seed=i)
    n3 = noise(G["p"], 0.055, i + 30)
    mix(np.clip(c * [1.75, 1.55, 1.35] + 0.06, 0, 1), 0.45 * smooth(0.25, 0.75, n3) * smooth(0.2, 0.7, v))
    band = o.more.get("band")
    if o.more.get("edge") is not None:
        mix(np.clip(c * [1.9, 1.7, 1.5] + 0.08, 0, 1), 0.65 * smooth(0.007, 0.002, G["edge"]))
        mix(c * 0.35, 0.7 * np.exp(-((G["edge"] - 0.012) / 0.0020) ** 2))
    if band:                                             # a line of stitches along both edges
        t = G["uv"][:, 1]
        long = band[1] - band[0]
        x = np.minimum(t, t.max() - t)
        st = np.exp(-((x - 0.021) / 0.0016) ** 2)
        mix(c * 0.30, 0.8 * np.exp(-((x - 0.021) / 0.004) ** 2))
        mix(np.clip(c * 2.6 + 0.18, 0, 1), st * (np.sin(G["uv"][:, 0] * 2 * np.pi / 0.016) > -0.1))
        mix(np.clip(c * [2.0, 1.75, 1.5] + 0.06, 0, 1), 0.55 * np.exp(-((x - 0.011) / 0.004) ** 2) * smooth(0.2, 0.7, v))
        del long
    if G["low"].any():
        mix(c * 0.32, 0.5 * smooth(-0.3, -2.0, G["low"]))
    low = G["p"][:, 1] < 0.034
    if o.more.get("height") is not None and low.any():
        mix(c * 0.28, 0.95 * low * (G["p"][:, 1] < 0.026))
        mix(np.clip(c * 1.8 + 0.1, 0, 1), 0.5 * np.exp(-((G["p"][:, 1] - 0.030) / 0.003) ** 2))
    return out, np.clip(0.42 + 0.20 * n1, 0, 1), 0.18 * n3 + 0.12 * n2, np.full(len(v), 0.85)


def strap(o, G, i):
    c = rgb(o.colour)
    out, mix, v, n1, n2 = body_of(c, G, (1.7, 1.5, 1.25), (0.55, 0.45, 0.60), (0.25, 0.18, 0.22), 0.045, seed=i)
    return out, np.full(len(v), 0.35), 0.10 * n2, np.full(len(v), 0.6)


def metal(o, G, i):
    c = rgb(o.colour)
    n = G["n"]
    m = np.sin(n[:, 1] * 5.0 + n[:, 0] * 2.2 + 1.2 * noise(G["p"], 0.03, i))
    out = c * (0.62 + 0.40 * smooth(-0.6, 0.9, m))[:, None]

    def mix(col, much):
        out[:] = out + (col - out) * np.clip(much, 0, 1)[:, None]
    mix(c * [0.42, 0.28, 0.24], 0.85 * smooth(0.1, -0.7, n[:, 1] + 0.3 * m))
    mix(np.array([1.0, 0.93, 0.70]), 0.85 * smooth(0.55, 0.95, n[:, 1] * 0.7 + 0.5 * m))
    mix(np.array([1.0, 0.95, 0.75]), 0.75 * np.clip(G["sharp"] / 420, 0, 1))
    mix(c * [0.25, 0.16, 0.14], 0.9 * np.clip(-G["sharp"] / 330, 0, 1) + 0.9 * smooth(0.35, 0.95, 1 - G["ao"]))
    return out, np.full(len(m), 0.9), 0 * m, np.full(len(m), 0.32)


def hair(o, G, i):
    c = rgb(o.colour)
    lum = c.mean()
    warm = (1.75, 1.55, 1.30) if lum < 0.25 else (1.32, 1.26, 1.14)
    out, mix, v, n1, n2 = body_of(c, G, warm, (0.42, 0.40, 0.62), (0.22, 0.18, 0.26), 0.05 if lum < 0.25 else 0.04, seed=i, cav=0.8)
    u = G["uv"][:, 0]
    if o.more.get("tip") is not None:                    # strands run along the lock, light sits on its crest
        r = np.random.default_rng(i)
        g = r.uniform(-1, 1, 64)
        x = (u * 520 + 2.0 * np.sin(G["tip"] * 5 + i)) % 63
        j = x.astype(int)
        f = x - j
        line = g[j] * (1 - f) + g[j + 1] * f
        mix(np.clip(c * np.array(warm) * 1.25 + (0.10 if lum < 0.25 else 0.08), 0, 1), 0.62 * smooth(0.45, 1.0, G["crest"]) * smooth(0.12, 0.40, G["tip"]) * smooth(1.0, 0.62, G["tip"]) * smooth(-0.3, 0.5, line + 0.5 * v))
        mix(c * [0.30, 0.24, 0.30], 0.75 * smooth(0.40, 0.0, G["crest"]) + 0.65 * smooth(0.22, 0.0, G["tip"]))
        mix(c * [0.45, 0.38, 0.45], 0.45 * smooth(0.15, 0.7, -line))
        mix(np.clip(c * 1.25 + 0.04, 0, 1), 0.35 * smooth(0.75, 1.0, G["tip"]))
        return out, np.clip(0.42 + 0.25 * G["crest"], 0, 1), 0.55 * line, np.full(len(v), 0.55)
    k = noise(G["p"] * [1, 0.22, 1], 0.0055, i)
    mix(c * [0.45, 0.38, 0.45], 0.7 * smooth(0.0, 0.7, k))
    mix(np.clip(c * np.array(warm), 0, 1), 0.5 * smooth(-0.1, -0.7, k))
    return out, np.full(len(v), 0.15), 1.5 * k, np.full(len(v), 0.5)


def glove(o, G, i):
    c = rgb(o.colour)
    out, mix, v, n1, n2 = body_of(c, G, (1.28, 1.55, 1.20), (0.46, 0.34, 0.85), (0.28, 0.12, 0.30), 0.035, seed=i)
    n3 = noise(G["p"], 0.035, i + 9)
    mix(np.array([0.98, 0.62, 0.50]), 0.70 * smooth(0.80, 0.97, v + 0.06 * n3))
    mix(np.array([0.90, 0.55, 0.42]), 0.30 * smooth(0.45, 0.8, n3) * smooth(0.3, 0.6, v))
    return out, np.full(len(v), 0.8), 0.15 * n2, np.full(len(v), 0.8)


def skirt(o, G, i):
    c, t = rgb(o.colour), rgb(o.more["trim"])
    out, mix, v, n1, n2 = body_of(c, G, (1.22, 1.38, 1.30), (0.50, 0.30, 0.62), (0.30, 0.12, 0.30), 0.03, seed=i, up=0.8)
    f = G["low"]
    mix(np.clip(np.array([1.0, 0.66, 0.30]), 0, 1), 0.60 * smooth(4, 24, f))
    mix(np.array([0.42, 0.10, 0.12]), 0.70 * smooth(-2, -20, f))
    e, run = G["edge"], G["run"]
    # the hem: a light band with teeth of dark red, a thin line above it
    tc = np.tile(t, (len(f), 1)) * (1 + 0.05 * n1)[:, None]
    m2 = lambda col, much: tc.__setitem__(slice(None), tc + (col - tc) * np.clip(much, 0, 1)[:, None])
    m2(np.array([1.0, 0.96, 0.84]), 0.6 * smooth(4, 24, f))
    m2(np.array([0.55, 0.40, 0.48]), 0.75 * smooth(-1, -20, f))
    tri = np.abs((run / 0.066) % 1 - 0.5) * 2
    y = (e - 0.016) / 0.046
    m2(np.array([0.36, 0.09, 0.08]) * (1 + 0.5 * smooth(4, 24, f))[:, None], 0.92 * smooth(-0.04, 0.04, y) * smooth(0.04, -0.04, y - 0.95 * tri))
    band = smooth(0.076, 0.073, e)
    out[:] = out + (tc - out) * band[:, None]
    mix(np.array([0.34, 0.08, 0.08]), 0.85 * np.exp(-((e - 0.0755) / 0.0028) ** 2))
    mix(t * 0.94, 0.85 * np.exp(-((e - 0.098) / 0.0050) ** 2))
    mix(np.array([0.24, 0.07, 0.10]), 0.80 * G["inside"])
    return out, np.full(len(f), 0.08), 0.10 * n2, np.full(len(f), 1.25)


def sash(o, G, i):
    c = rgb(o.colour)
    out, mix, v, n1, n2 = body_of(c, G, (1.12, 1.08, 0.94), (0.60, 0.52, 0.66), (0.38, 0.26, 0.32), 0.02, seed=i)
    if o.more.get("band"):                               # wound around: creases that run along it and meet
        x, y = G["uv"].T
        k = np.sin((y + 0.010 * np.sin(x * 9 + i)) * 2 * np.pi / 0.031 + 0.8 * np.sin(x * 5))
        mix(c * [0.52, 0.40, 0.46], 0.80 * smooth(-0.45, -0.95, k))
        mix(np.clip(c * 1.10 + 0.05, 0, 1), 0.60 * smooth(0.3, 0.9, k))
        return out, np.full(len(v), 0.08), 1.6 * k, np.full(len(v), 0.8)
    if o.more.get("trim"):
        mix(rgb(o.more["trim"]) * 0.9, 0.95 * smooth(0.80, 0.82, G["tip"]) * smooth(0.90, 0.88, G["tip"]))
        k = np.sin(G["uv"][:, 0] * 2 * np.pi / 0.032)
        mix(c * [0.55, 0.42, 0.48], 0.55 * smooth(-0.2, -0.9, k))
        return out, np.full(len(v), 0.08), 1.2 * k, np.full(len(v), 0.8)
    return out, np.full(len(v), 0.08), 0.2 * n2, np.full(len(v), 0.7)


def fur(o, G, i):
    c = rgb(o.colour)
    out, mix, v, n1, n2 = body_of(c, G, (1.14, 1.08, 0.95), (0.55, 0.48, 0.56), (0.36, 0.25, 0.26), 0.02, seed=i)
    k = noise(G["p"] * [1, 0.35, 1], 0.008, i)
    mix(c * [0.50, 0.40, 0.40], 0.6 * smooth(0.1, 0.7, k))
    mix(np.clip(c * 1.15 + 0.05, 0, 1), 0.6 * smooth(-0.1, -0.7, k))
    return out, np.full(len(v), 0.05), 1.5 * k, np.full(len(v), 0.45)


def wrap(o, G, i):
    c = rgb(o.colour)
    out, mix, v, n1, n2 = body_of(c, G, (1.35, 1.25, 1.05), (0.50, 0.42, 0.58), (0.28, 0.18, 0.22), 0.03, seed=i)
    x, y = G["uv"].T
    k = np.sin((y * 1.0 + x * 0.42) * 2 * np.pi / 0.017)
    mix(c * 0.36, 0.85 * smooth(-0.35, -0.95, k))
    mix(np.clip(c * 1.35 + 0.06, 0, 1), 0.55 * smooth(0.2, 0.9, k))
    return out, np.full(len(v), 0.12), 1.0 * k, np.full(len(v), 0.45)


STYLE = {"cloth": cloth, "linen": linen, "leather": leather, "strap": strap, "metal": metal, "hair": hair, "glove": glove, "skirt": skirt, "sash": sash, "fur": fur, "wrap": wrap}
