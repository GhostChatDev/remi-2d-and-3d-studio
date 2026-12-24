"""What makes ready hair look grown: short roots painted on the scalp, fine cards of our own over every hairline,
strand groups with light and dark, a parting, and a lower edge that is not cut with a ruler."""
import numpy as np
from scipy.spatial import cKDTree
from mathutils import Vector
import mesh
import paint
from mesh import Part


def strand_picture(seed=5, w=256, h=256, over=3):
    """Four tufts side by side, roots at the top. Drawn by code: light and dark in the colour, thin ends in the alpha."""
    g = np.random.default_rng(seed)
    W, H = w * over, h * over
    lum, al = np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)
    y = np.arange(H)
    for t in range(4):
        x0, wide = t * W / 4, W / 4
        for s in range(30):
            a = g.random() * 0.86 + 0.07
            b = 0.5 + (a - 0.5) * g.uniform(0.35, 1.05) + g.normal() * 0.05
            end = g.uniform(0.55, 1.0) if s > 5 else 1.0
            k = y / (H * end)
            x = x0 + wide * np.clip(a + (b - a) * k ** 1.3 + 0.02 * np.sin(k * 5 + s), 0.03, 0.97)
            born = g.uniform(0, 0.30)                              # not all of them start on one line
            thick = over * g.uniform(0.9, 1.7) * np.clip(1.15 - k, 0, 1) ** 0.6
            light = g.uniform(0.6, 1.35)
            for d in range(-3 * over, 3 * over + 1):
                xi = np.clip(np.round(x).astype(int) + d, 0, W - 1)
                f = np.clip(thick - np.abs(xi - x), 0, 1) * (k < 1) * np.clip((k - born) * 9, 0, 1)
                on = f > al[y, xi]
                al[y[on], xi[on]] = f[on]
                lum[y[on], xi[on]] = light
    box = lambda q: q.reshape(h, over, w, over).mean((1, 3))
    a = box(al)
    l = box(lum * al) / np.maximum(a, 1e-3)
    l = np.where(a > 0.02, l, 0.9) * 0.4
    return np.dstack([l, l, l, np.clip(a * 1.25, 0, 1)]).astype(np.float32)


class Line:
    """The hairline of one head: which places of the scalp the hair really covers, and how far every other place is from there."""

    def __init__(self, src, body, hair, alpha, eye, room=0.022):
        self.eye = eye
        base = src.base
        ok = (base.group == "body") & (base.f < 13380).all(1)
        uv = base.corners()[ok]
        f = base.f[ok]
        head = (uv[..., 0].mean(1) > 0.62) & (uv[..., 1].mean(1) < 0.86) & (uv[..., 1].mean(1) > 0.16)
        self.f, self.uv, self.body = f[head], uv[head], body
        self.N = N = 1024
        self.who, self.k = mesh.lay(self.uv, N)
        m = self.who >= 0
        self.m = m
        self.pos = (body[self.f[self.who[m]]] * self.k[m][..., None]).sum(1)
        nn = mesh.smooth(body, self.f)
        self.nrm = (nn[self.f[self.who[m]]] * self.k[m][..., None]).sum(1)
        self.nrm /= np.maximum(np.linalg.norm(self.nrm, axis=1, keepdims=True), 1e-9)
        may = paint.blur(paint.poly(N, paint.SCALP, 0.001), N * room) > 0.10
        yy, xx = np.nonzero(m)
        u, v = (xx + 0.5) / N, (yy + 0.5) / N
        ear = np.min([np.hypot((u - 0.842) / 0.030, (v - v0) / 0.030) for v0 in (0.375, 0.659)], 0)
        self.may = may[m] & (ear > 1)
        self.ear = ear
        self.tree = mesh.tree(body, self.f)
        self.hair = mesh.tree(hair.pos, hair.tri)
        self.hp, self.alpha = hair, alpha
        pick = np.nonzero(self.may)[0]
        pick = pick[(xx[pick] % 4 == 0) & (yy[pick] % 4 == 0)]
        hit = np.array([self.shell(self.pos[i], self.nrm[i]) for i in pick])
        on = hit > 0
        self.S = self.pos[pick[on]]
        self.kd = cKDTree(self.S)
        self.d = np.full(len(self.pos), 1.0)
        self.d[self.may] = self.kd.query(self.pos[self.may])[0]

    def shell(self, p, n, far=0.055):
        """Height of the outermost full hair over a place, 0 = bare."""
        o, last, best = Vector(p - n * 0.001), 0.0, 0.0
        for _ in range(6):
            h = self.hair.ray_cast(o, Vector(n), far - last)
            if h[0] is None:
                break
            last += h[3] + 1e-4
            t = self.hp.tri[h[2]]
            c = self.hp.pos[t]
            q = np.array(h[0])
            k = mesh.bary(q[None], c[:1], c[1:2], c[2:3])[0]
            uv = (self.hp.uv[h[2]] * k[:, None]).sum(0)
            a = self.alpha[min(int(np.clip(uv[1], 0, 0.9999) * self.alpha.shape[0]), self.alpha.shape[0] - 1), min(int(np.clip(uv[0], 0, 0.9999) * self.alpha.shape[1]), self.alpha.shape[1] - 1)]
            if a > 0.45:
                best = last
            o = Vector(np.array(h[0]) + n * 1e-4)
        return best

    def roots(self, n, fade=0.013, seed=1):
        """Soft mask of painted roots in the skin picture (n x n): full under the hair, thinning out beyond it."""
        g = np.random.default_rng(seed)
        q = 1 - np.clip((self.d - 0.003) / fade, 0, 1)
        img = np.zeros((self.N, self.N), np.float32)
        img[self.m] = q * np.clip(self.ear * 1.6 - 1.5, 0, 1)
        img = paint.blur(img, 1.5)
        full = np.asarray(paint.Image.fromarray((img * 255).astype(np.uint8)).resize((n, n), paint.Image.BICUBIC), np.float32) / 255
        dots = paint.blur(g.random((n, n)).astype(np.float32), 0.9)
        dots = np.clip((dots - 0.5) * 5 + 0.5, 0, 1)
        return np.clip(full ** 1.8 * (1 + (dots - 0.5) * 0.7 * (1 - full)), 0, 1)

    def cards(self, name, weights, spread=0.0062, long=0.022, wide=0.0085, seed=3, back=0.35, down_tip=0.010):
        """Fine tufts over the hairline. At forehead and temple they start on the bare side and lie back into the hair;
        at the neck and before the ears they start in the hair and thin out below it."""
        g = np.random.default_rng(seed)
        cand = np.nonzero(self.may & (self.d > 0.004) & (self.d < 0.0075))[0]
        g.shuffle(cand)
        put, tree_pts = [], np.zeros((0, 3))
        for i in cand:
            if len(put) and (np.linalg.norm(tree_pts - self.pos[i], axis=1) < spread).any():
                continue
            put.append(i)
            tree_pts = self.pos[put]
        pos, tri, uv, nor = [], [], [], []
        mid = self.S.mean(0)
        for i in put:
            p, n = self.pos[i], self.nrm[i]
            near = self.S[self.kd.query_ball_point(p, 0.016)]
            if len(near) < 3:
                continue
            t = near.mean(0) - p
            if np.linalg.norm(t) < 0.0062:                       # a small hole in the hair, no hairline
                continue
            t = t - n * (t @ n)
            if np.linalg.norm(t) < 1e-5:
                continue
            t /= np.linalg.norm(t)                               # into the hair
            low = t[1] if p[1] < self.eye[1] + 0.045 or n[2] < 0.1 else 0.0                                           # 1: the hair ends downwards here
            L = long * g.uniform(0.75, 1.25)
            if low > 0.45:
                d = -t * 0.55 + np.array([0, -0.75, -0.15 * np.sign(0.02 - p[2] + mid[2])])
                start = p + t * (L - down_tip * g.uniform(0.5, 1.4))
            else:
                d = t * 0.8 + np.array([0, 0.10, -back])
                start = p - t * 0.001
            d = d - n * (d @ n)
            d /= max(np.linalg.norm(d), 1e-6)
            a = g.normal() * 0.33
            d = d * np.cos(a) + np.cross(n, d) * np.sin(a)
            rows = []
            for s in np.linspace(0, 1, 4):
                q = start + d * L * s
                h = self.tree.find_nearest(Vector(q))
                if h[0] is None:
                    break
                f, fn = np.array(h[0]), np.array(h[1])
                e = self.shell(f, fn)
                bare = 0.0006 + 0.0028 * (s if low > 0.45 else s * 0.6)
                rows.append((f, fn, max(e + 0.0012 if e else 0.0, bare)))
            if len(rows) < 4:
                continue
            high = np.array([r[2] for r in rows])
            high[1:-1] = (high[:-2] + high[1:-1] * 2 + high[2:]) / 4
            if low <= 0.45:
                high[0] = 0.0004
            v = int(g.integers(4))
            o = len(pos)
            for s, (f, fn, _), hh in zip(np.linspace(0, 1, 4), rows, high):
                x = np.cross(d, fn)
                x /= max(np.linalg.norm(x), 1e-6)
                for side in (-1, 1):
                    pos.append(f + fn * hh + x * side * wide / 2)
                    out = fn + 0.35 * x * side
                    nor.append(out / np.linalg.norm(out))
            cu = lambda side, s: ((v + 0.5 + side * 0.48) / 4, 0.004 + 0.992 * s)
            for r in range(3):
                s0, s1 = r / 3, (r + 1) / 3
                A, B, C, D = o + r * 2, o + r * 2 + 1, o + r * 2 + 3, o + r * 2 + 2
                tri += [(A, B, C), (A, C, D)]
                uv += [(cu(-1, s0), cu(1, s0), cu(1, s1)), (cu(-1, s0), cu(1, s1), cu(-1, s1))]
        pos = np.array(pos)
        w = weights(pos)
        return Part(name, pos, np.array(tri), np.array(uv), w, normal=np.array(nor))


def _wave(x, seed):
    """Smooth noise on a line, 0..1, one step per unit."""
    g = np.random.default_rng(seed).random(4096).astype(np.float32)
    i = np.floor(x).astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    return g[i % 4096] * (1 - f) + g[(i + 1) % 4096] * f


def groups(pos, eye, spec):
    """Light and dark of strand groups. They run away from an axis: the crown for hair that falls, the knot for hair that is
    combed back. Returns a factor for the colour and one for the alpha, for every dot."""
    a = np.asarray(spec.get("at", [0, 0.09, -0.07]), float) + eye
    d = np.asarray(spec.get("axis", [0, 1, 0]), float)
    d = d / np.linalg.norm(d)
    x = np.cross([0, 0, 1.0], d) if abs(d[2]) < 0.9 else np.cross([0, 1.0, 0], d)
    x /= np.linalg.norm(x)
    y = np.cross(d, x)
    q = pos - a
    t = np.arctan2(q @ x, q @ y)
    along = q @ d
    t = t + 0.03 * np.sin(along * 40 + t * 5)
    k = (t + np.pi) / (2 * np.pi)
    s = 0.45 * _wave(k * 34, 1) + 0.35 * _wave(k * 110 + along * 6, 2) + 0.20 * _wave(k * 330, 3)
    light = 1 + spec.get("much", 0.5) * (s - 0.5) * 2.4
    light = light * (1 - 0.30 * np.clip((_wave(k * 60 + along * 3, 7) - 0.72) * 6, 0, 1))       # dark gaps between the groups
    alpha = np.ones(len(pos))
    if spec.get("broken"):
        b = ((t + np.pi) / (2 * np.pi) * 72).astype(int) % 72
        lo = np.full(72, 9.0)
        np.minimum.at(lo, b, pos[:, 1])
        lo = np.minimum(lo, np.minimum(np.roll(lo, 1), np.roll(lo, -1)))
        cut = spec["broken"] * (0.75 * _wave(k * 90, 5) ** 1.6 + 0.45 * _wave(k * 260, 6))
        up = pos[:, 1] - lo[b]
        alpha = np.clip((up - cut) / 0.004 + 0.5 + 9 * (lo[b] > eye[1] - 0.02), 0, 1)     # not where it frames the forehead
    if spec.get("part") is not None:
        px = spec["part"] + 0.0015 * np.sin(pos[:, 2] * 190)
        near = np.exp(-((pos[:, 0] - px) / 0.0022) ** 2) * (pos[:, 1] > eye[1] + 0.075)
        light = light * (1 - 0.6 * near)
    return light.astype(np.float32), alpha.astype(np.float32)
