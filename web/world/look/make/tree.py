"""Street trees: a trunk that forks, and twigs full of leaves on cards. python3 make/tree.py paints the four twigs into made/leaves.png."""
import math, random, numpy as np
from mesh import *
def twigs(n=1024, big=2):
    from PIL import Image, ImageDraw, ImageFilter
    N = n * big; im = Image.new("RGBA", (N, N), (92, 104, 44, 0)); r = random.Random(8); h = N // 2
    for q in range(4):
        tile = Image.new("RGBA", (h, h), (92, 104, 44, 0)); d = ImageDraw.Draw(tile); x0, y0 = h * .5, h * .97; stems = []
        def grow(x, y, a, l, w, depth):
            pts = [(x, y)]
            for i in range(6): a += r.uniform(-.16, .16); x += math.sin(a) * l / 6; y -= math.cos(a) * l / 6; pts.append((x, y))
            d.line(pts, fill=(84, 66, 46, 255), width=int(w), joint="curve"); stems.append((pts, a, depth))
            if depth < 2:
                for i in (2, 3, 4, 5, 6): grow(*pts[i], a + (1 if i % 2 else -1) * r.uniform(.5, 1.0), l * r.uniform(.42, .58), max(w * .55, 3), depth + 1)
        grow(x0, y0, r.uniform(-.1, .1), h * .60, 12, 0); leaves = [(p, a, s) for pts, a, s in stems for p in pts[1:] for _ in range(1 if s == 0 else 2)]; r.shuffle(leaves)
        for k, (p, a, s) in enumerate(leaves):
            a += r.uniform(-1.3, 1.3); L = h * r.uniform(.085, .125); W = L * r.uniform(.40, .52); lay = k / len(leaves); g = r.random(); base = np.array([(74, 92, 34), (96, 112, 40), (124, 126, 44), (150, 134, 48), (66, 84, 36)][int(g * 5)], float) * (.62 + .50 * lay); u = np.array([math.sin(a), -math.cos(a)]); v = np.array([-u[1], u[0]]); o = np.array(p); left, right = [], []
            for i in range(9): t = i / 8; w = W * .5 * math.sin(math.pi * t ** .75) ** .85; m = o + u * L * t + v * math.sin(t * 2.5) * L * .06; left.append(tuple(m + v * w)); right.append(tuple(m - v * w))
            mid = [tuple(o + u * L * i / 8 + v * math.sin(i / 8 * 2.5) * L * .06) for i in range(9)]; d.polygon(left + mid[::-1], fill=(*[int(c) for c in np.clip(base * 1.10, 0, 255)], 255)); d.polygon(right + mid[::-1], fill=(*[int(c) for c in np.clip(base * .86, 0, 255)], 255)); d.line(mid, fill=(*[int(c) for c in np.clip(base * 1.35, 0, 255)], 255), width=2)
        im.paste(tile, ((q % 2) * h, (q // 2) * h))
    im = im.resize((n, n), Image.LANCZOS); a = np.asarray(im).astype(float); al = a[..., 3:] / 255; blur = np.asarray(im.convert("RGB").filter(ImageFilter.GaussianBlur(5))).astype(float); a[..., :3] = a[..., :3] * al + np.maximum(blur, (70, 82, 32)) * (1 - al); Image.fromarray(a.clip(0, 255).astype("u1")).save("made/leaves.png")
def tree(t, x, y, z, high, seed):
    r = random.Random(seed); ends = []; bark = (.86, .82, .76); up = np.array([0, 1., 0])
    def limb(p, d, l, rad, depth):
        n = 3 if depth == 0 else 2; q = np.array(p, float)
        for i in range(n):
            e = q + d * l / n; t.tube("wall", q, e, rad * (1 - .35 * i / n), bark, 9, 7 if depth == 0 else 5 if depth == 1 else 3, rad * (1 - .35 * (i + 1) / n)); q = e; d = d + np.array([r.uniform(-.14, .14), .06, r.uniform(-.14, .14)]); d /= np.linalg.norm(d)
            if depth and i == 0: ends.append((q.copy(), d.copy(), depth))
        ends.append((q.copy(), d.copy(), depth))
        if depth < 2:
            m = r.randint(4, 5) if depth == 0 else 3; off = r.random() * 6.28
            for i in range(m):
                a = off + i * math.tau / m + r.uniform(-.3, .3); s = r.uniform(.55, .95) if depth == 0 else r.uniform(.5, .9); side = np.cross(d, up if abs(d[1]) < .9 else (1, 0, 0)); side /= np.linalg.norm(side); o = np.cross(side, d); k = d * math.cos(s) + (side * math.cos(a) + o * math.sin(a)) * math.sin(s); limb(q, k / np.linalg.norm(k), l * (.62 if depth == 0 else .58) * r.uniform(.85, 1.15), rad * .55, depth + 1)
    limb((x, y, z), np.array([r.uniform(-.04, .04), 1, r.uniform(-.04, .04)]) , high * .40, .125, 0); mid = np.mean([e[0] for e in ends if e[2] == 2], 0) - (0, high * .05, 0); far = max(np.linalg.norm(e[0] - mid) for e in ends) + .3; tone = r.uniform(.80, 1.0); warm = r.random(); pr = t.probe(tuple(mid + up * high * .1))
    for p, d, depth in ends:
        if depth == 0: continue
        for k in range(5 if depth == 2 else 3):
            v = np.array([r.gauss(0, 1), r.gauss(.25, .7), r.gauss(0, 1)]) + d * 1.4; v /= np.linalg.norm(v); s = np.cross(v, [r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1)]); s /= np.linalg.norm(s); L = r.uniform(.95, 1.45) * high / 6; o = p - v * L * .25; W = L * .5; c = [o - s * W, o + s * W, o + s * W + v * L, o - s * W + v * L]; q = r.randrange(4); u0, v0 = (q % 2) * .5 + .004, (q // 2) * .5 + .004; u1, v1 = u0 + .492, v0 + .492
            nn = np.array([(w - mid) / far + up * .35 for w in c]); nn /= np.linalg.norm(nn, axis=1)[:, None]; deep = [min(1, (np.linalg.norm(w - mid) / far) ** 1.5 * .75 + .25 * max(0, (w - mid)[1] / far + .4)) for w in c]; col = mix((.92, 1.0, .82), (1.15, 1.0, .70), warm * .7 + r.uniform(0, .3)); col = mul(col, tone)
            t.face("leaf", c, col, uv=[(u0, v1), (u1, v1), (u1, v0), (u0, v0)], light=(pr, [(0, 0), (0, 0), (1, 1), (1, 1)]), n=nn, grade=[(*col, max(.12, g)) for g in deep])
if __name__ == "__main__": twigs()
