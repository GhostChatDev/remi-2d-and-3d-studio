"""Paints the pictures of a person: skin with eyes and teeth, clothes, hair. Each into one atlas of its own."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import mesh

GREY = np.array([0.299, 0.587, 0.114], np.float32)


def hexa(c):
    return np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255


def load(path, size=0):
    im = Image.open(path)
    im = im.convert("RGBA") if im.mode in ("RGBA", "LA", "P") else im.convert("RGB")
    if size and im.size[0] != size:
        im = im.resize((size, size), Image.LANCZOS)
    a = np.asarray(im, np.float32) / 255
    return a if a.shape[2] == 4 else np.dstack([a, np.ones(a.shape[:2], np.float32)])


def blur(a, r):
    """Soft copy of a one channel picture (0..1)."""
    im = Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(r)), np.float32) / 255


def noise(shape, cell, seed):
    """Smooth random spots, 0..1, about cell dots wide."""
    g = np.random.default_rng(seed)
    h, w = shape
    im = Image.fromarray((g.random((max(2, int(h / cell)) + 1, max(2, int(w / cell)) + 1)) * 255).astype(np.uint8))
    return np.asarray(im.resize((w, h), Image.BICUBIC), np.float32) / 255


def bumps(height, k):
    """Tilts from a height picture: returns the x and y part of the normal (x to the right, y up on the picture)."""
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 0.5 * k
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 0.5 * k
    return np.stack([-dx, dy], -1)


def half(a):
    h, w = a.shape[:2]
    return a.reshape(h // 2, 2, w // 2, 2, -1).mean((1, 3))


def to_normal(xy):
    z = np.sqrt(np.clip(1 - (xy ** 2).sum(-1), 0.05, 1))
    n = np.dstack([xy, z])
    return n / np.linalg.norm(n, axis=2, keepdims=True)


def picture(a):
    return Image.fromarray(np.round(np.clip(a, 0, 1) * 255).astype(np.uint8))


def teeth_picture(n=12, w=768, h=512):
    """Two rows of teeth, one of n teeth in the upper half, one below. Calm ivory, pink gums, thin dark gaps."""
    yy, xx = np.mgrid[0:h, 0:w]
    t = (xx + 0.5) / w * n
    i = t.astype(int)
    t = (t - i - 0.5) * 2                                       # -1 to 1 over one tooth
    v = (yy + 0.5) / h
    low = v >= 0.5
    d = np.where(low, 1 - v, v) / 0.5                           # 0 = in the gum, 1 = the biting edge
    root = 0.26 + 0.07 * (np.abs(t) ** 2.2) * 1.0               # the gum comes down between two teeth
    edge = 0.985 - 0.05 * np.abs(t) ** 4 - 0.02 * (i % 2)
    side = 0.93 - 0.07 * np.clip((0.45 - d) / 0.2, 0, 1) - 0.05 * np.clip((d - 0.9) / 0.1, 0, 1) ** 2
    s = lambda x, k: np.clip(x * k + 0.5, 0, 1)
    tooth = s(d - root, 28) * s(edge - d, 45) * s(side - np.abs(t), 14)
    round_ = 1 - 0.22 * np.abs(t) ** 3
    back = 1 - 0.50 * np.clip((np.abs(i - n / 2 + 0.5) - 2.0) / 3.5, 0, 1)   # further back in the mouth it is darker
    ivory = np.array([0.80, 0.745, 0.64], np.float32) * (0.86 + 0.16 * np.clip((d - 0.3) / 0.4, 0, 1))[..., None] * round_[..., None]
    gum = np.array([0.52, 0.24, 0.22], np.float32) * (0.75 + 0.25 * np.abs(t))[..., None]
    gap = np.array([0.16, 0.07, 0.06], np.float32)
    under = np.where((d < root)[..., None], gum, gap)
    return ((ivory * tooth[..., None] + under * (1 - tooth[..., None])) * back[..., None]).astype(np.float32)


def eye(c, uv, color):
    """An eye in a calm colour of our own. Of the picture only the light and dark is taken."""
    l = c @ GREY
    mid = np.array([[0.7075, 0.295], [0.2905, 0.7075]], np.float32)
    d = uv[:, None] - mid[None]
    who = np.linalg.norm(d, axis=2).argmin(1)
    d = d[np.arange(len(uv)), who]
    t = np.linalg.norm(d, axis=1) / 0.115                       # 0 = middle, 1 = edge of the iris
    step = lambda a, b, x: np.clip((x - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a), 0, 1))
    iris = 1 - step(0.93, 1.06, t)
    m = (t > 0.45) & (t < 0.85)
    med = np.median(l[m]) if m.any() else 0.3
    own = hexa(color) * np.clip(0.36 + 0.44 * l / med, 0.25, 1.4)[:, None]
    own = own * (1 + 0.30 * np.clip(1 - np.abs(t - 0.52) / 0.18, 0, 1))[:, None]     # a lighter ring round the pupil
    own = own * (1 - 0.72 * step(0.74, 1.0, t))[:, None]                             # a dark outer ring
    own = own * (0.05 + 0.95 * step(0.30, 0.40, t))[:, None]
    white = (c * 0.55 + l[:, None] * 0.45) * np.array([0.82, 0.775, 0.735], np.float32)
    out = white * (1 - iris[:, None]) + own * iris[:, None]
    lid = step(0.25, 1.15, -d[:, 1] / 0.115)                                         # the upper lid throws a soft shade
    return np.clip(out * (1 - 0.50 * lid)[:, None], 0, 1)


class Photo:
    """A photographed surface (colour, bumps, roughness) that repeats, laid on a body from three sides."""
    kept = {}

    def __init__(self, folder, name):
        g = lambda k: load(os.path.join(folder, "%s_%s.png" % (name, k)))[..., :3] if os.path.exists(os.path.join(folder, "%s_%s.png" % (name, k))) else None
        self.d, self.n, self.r = g("d"), g("n"), g("r")

    @classmethod
    def get(cls, folder, name):
        if name not in cls.kept:
            cls.kept[name] = cls(folder, name)
        return cls.kept[name]

    def lay(self, img, pos, nrm, per):
        """per = metres one repeat covers."""
        k = np.abs(nrm) ** 6
        k = (k / k.sum(1, keepdims=True)).astype(np.float32)
        out = 0
        for ax, (u, v) in enumerate(((2, 1), (0, 2), (0, 1))):
            m = np.stack([pos[:, u], -pos[:, v]], 1) / per
            out = out + mesh.look_up(img, m, True) * k[:, ax:ax + 1]
        return out


# --- skin -----------------------------------------------------------------------------------------------------------

def poly(size, points, soft):
    """A soft mask from corners given in uv of the open body's skin picture."""
    im = Image.new("L", (size, size))
    ImageDraw.Draw(im).polygon([(u * size, v * size) for u, v in points], fill=255)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(soft * size)), np.float32) / 255


def both(points, mid=0.517):
    return points + [(u, 2 * mid - v) for u, v in reversed(points)]


BEARD = [(0.915, 0.375)] + [(0.850, 0.392), (0.868, 0.402), (0.886, 0.435), (0.892, 0.470), (0.884, 0.500), (0.8835, 0.517), (0.884, 0.534), (0.892, 0.564), (0.886, 0.599), (0.868, 0.632), (0.850, 0.642)] + [(0.915, 0.659), (0.945, 0.600), (0.957, 0.517), (0.945, 0.434)]
LIPS = [(0.9065, 0.487), (0.898, 0.503), (0.8965, 0.517), (0.898, 0.531), (0.9065, 0.547), (0.917, 0.533), (0.921, 0.517), (0.917, 0.501)]
SCALP = both([(0.638, 0.517), (0.630, 0.300), (0.665, 0.250), (0.720, 0.218), (0.770, 0.200), (0.820, 0.185), (0.895, 0.170), (0.895, 0.310), (0.862, 0.340), (0.835, 0.348), (0.815, 0.372), (0.812, 0.400), (0.775, 0.415), (0.765, 0.440), (0.757, 0.480), (0.757, 0.517)])
NOSE = [(0.845, 0.500), (0.845, 0.534), (0.876, 0.545), (0.880, 0.517), (0.876, 0.489)]
CHEEK = [(0.852, 0.425), (0.850, 0.475), (0.872, 0.488), (0.888, 0.455), (0.878, 0.420)]


def skin_sources(look, folder, hair_color, roots=None):
    """Colour, bumps and roughness of the whole skin in the uv of the open body."""
    p = [os.path.join(folder, f) for f in os.listdir(folder) if f.lower().endswith((".png", ".jpg")) and "nrm" not in f.lower() and "spec" not in f.lower()]
    src = load(sorted(p, key=lambda f: "diffuse" not in f.lower())[0], 2048)[..., :3]
    n = 2048
    lum = src @ GREY
    base = np.median(lum[int(.44 * n):int(.60 * n), int(.84 * n):int(.93 * n)])
    # light and tone: the wished mean colour of the face, the picture's own changes around it
    want = hexa(look["tone"])
    mean = np.median(src[int(.42 * n):int(.62 * n), int(.80 * n):int(.95 * n)].reshape(-1, 3), 0)
    col = src * (want / mean) ** look.get("tone_share", 0.85)
    if "spots" in look:                         # freckles and red spots of the photograph, calmer; most of them stay on nose and cheeks
        wide = np.dstack([blur(np.clip(col[..., i], 0, 1), 16) for i in range(3)])
        there = np.clip(poly(n, both([(0.835, 0.41), (0.835, 0.517), (0.884, 0.517), (0.888, 0.44)]), 0.018), 0, 1)[..., None]
        fine_ = (col - wide) * (look["spots"] * (0.35 + 0.65 * there))
        l_ = (fine_ @ GREY)[..., None]
        col = wide + fine_ * 0.35 + l_ * np.array([0.55, 0.68, 0.80], np.float32)
    # fine structure for the bumps: small spots and lines of the photograph
    h1 = lum - blur(lum, 3)
    h2 = blur(lum, 2) - blur(lum, 12)
    height = h1 * 1.0 + h2 * 1.6
    g = np.random.default_rng(look.get("seed", 1))
    grain = g.random((n, n)).astype(np.float32)
    grain = blur(grain, 1.0) - 0.5
    height = height / max(base, 0.2) * 0.62 + grain * 0.05
    scalp = poly(n, SCALP, 0.006) * 0.55 + poly(n, SCALP, 0.016) * 0.45
    if roots is not None:                       # where this person's own hair ends
        scalp = roots
    else:
        fine_ = blur(g.random((n, n)).astype(np.float32), 0.8)
        scalp = np.clip(scalp + (np.clip(fine_ * 6 - 2.5, 0, 1) - 0.5) * 1.1 * np.clip(scalp * (1 - scalp) * 4, 0, 1), 0, 1)
    lips = poly(n, LIPS, 0.0025)
    # red comes and goes in a living face
    red = poly(n, NOSE, 0.008) * 0.5 + poly(n, CHEEK, 0.013) + poly(n, [(u, 1.034 - v) for u, v in CHEEK], 0.013)
    red = np.clip(red, 0, 1) * look.get("blush", 0.35)
    col = col * (1 - red[..., None] * np.array([-0.04, 0.17, 0.15], np.float32))
    lc = hexa(look["lips"])
    lipl = (lum / np.maximum(blur(lum, 14), 0.05))[..., None]
    k = (lips * look.get("lip_share", 0.55))[..., None]
    col = col * (1 - k) + lc * np.clip(lipl, 0.75, 1.2) * k
    if look.get("stubble", 0) > 0:
        m = (poly(n, BEARD, 0.009) * 0.5 + poly(n, BEARD, 0.020) * 0.5) * (1 - np.clip(lips * 1.4, 0, 1))
        dots = np.zeros((n, n), np.float32)
        q = g.random((60000, 2)) * [0.13, 0.32] + [0.845, 0.357]
        q = (q * n).astype(int)
        ln = g.integers(1, 4, len(q))
        dr = 0.35 + (q[:, 1] / n - 0.517) * 2.5
        for s in range(4):
            x = np.clip(q[:, 0] + s, 0, n - 1)
            y = np.clip(np.round(q[:, 1] + dr * s).astype(int), 0, n - 1)
            ok = s < ln
            dots[y[ok], x[ok]] = 1
        patch = 0.75 + 0.5 * noise((n, n), 60, 5)
        dots = np.clip(blur(dots, 0.5) * 1.1, 0, 1) * m * patch
        s = look["stubble"]
        hc = hexa(hair_color)
        under = np.clip(m * 0.55 * s * patch, 0, 1)[..., None]
        col = col * (1 - under) + (col * 0.45 + hc * 0.40) * under
        col = col * (1 - (dots * 0.40 * min(s * 1.3, 1))[..., None]) + hc * 0.8 * (dots * 0.40 * min(s * 1.3, 1))[..., None]
        height += dots * 0.05 * s
    sc = hexa(hair_color) * 0.92 + col * 0.08
    k = (np.clip(scalp * look.get("scalp", 0.92), 0, 1))[..., None]
    if look.get("shaved"):
        spots = g.random((n, n)).astype(np.float32)
        k = k * (0.55 + 0.45 * np.clip(blur(spots, 1.0) * 4 - 1.5, 0, 1))[..., None]
    fine = np.clip(1 + (lum - blur(lum, 4)) * 1.0, 0.7, 1.3)[..., None]
    col = col * (1 - k) + sc * fine * k
    xy = np.clip(bumps(height, look.get("bump", 3.6)), -0.55, 0.55)
    spec = np.clip(h1 * 2.2 / max(base, 0.2), -0.12, 0.12)
    rough = 0.56 - 0.12 * poly(n, NOSE, 0.012) - 0.05 * poly(n, [(0.775, 0.45), (0.775, 0.584), (0.815, 0.56), (0.815, 0.474)], 0.012) - spec
    rough = rough * (1 - lips) + 0.36 * lips
    rough = rough * (1 - scalp) + 0.75 * scalp
    return np.clip(col, 0, 1), xy, np.clip(rough, 0.2, 1)


# --- one atlas from many pieces ---------------------------------------------------------------------------------------

class Atlas:
    """Finds, for every dot of a new picture, the place on the body and the place on the old picture."""

    def __init__(self, parts, wishes, side, over=2):
        self.parts = parts
        self.side = side
        c = [(p.pos[p.tri], p.uv, w) for p, w in zip(parts, wishes)]
        new, self.density = mesh.pack(c, side)
        self.new = new
        for p, u in zip(parts, new):
            p.new_uv = u
        self.S = S = side * over
        who, k = mesh.lay(np.concatenate(new), S)
        self.mask = who >= 0
        self.who = who[self.mask]
        self.k = k[self.mask]
        n = [len(p.tri) for p in parts]
        self.start = np.cumsum([0] + n)
        self.part = np.searchsorted(self.start, self.who, side="right") - 1
        self.pos = self.mix(np.concatenate([p.pos[p.tri] for p in parts]))
        nn = self.mix(np.concatenate([p.normal[p.tri] for p in parts]))
        self.nrm = nn / np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
        self.old = self.mix(np.concatenate([p.uv for p in parts]))
        self.zone = np.concatenate([p.zone for p in parts])[self.who]
        T, B = mesh.tangents(np.concatenate([p.pos[p.tri] for p in parts]), np.concatenate(new), None)
        self.T, self.B = T[self.who], B[self.who]          # B runs down on the picture

    def mix(self, v):
        t = v[self.who]
        return (t * self.k[..., None]).sum(1)

    def blank(self, c, fill=0.0):
        return np.full((len(self.who), c), fill, np.float32)

    def whole(self, v, steps=8):
        """Dots back into a square picture at the wished size, with colours run over the edges."""
        S = self.S
        img = np.zeros((S, S, v.shape[1]), np.float32)
        img[self.mask] = v
        m = self.mask.astype(np.float32)[..., None]
        while img.shape[0] > self.side:
            img, m = half(img * m), half(m)
            img = img / np.maximum(m, 1e-6)
            m = (m > 0.01).astype(np.float32)
        return mesh.spread(img, m[..., 0] > 0, steps)


def fitting_size(img, density_ratio):
    """A smaller copy of an old picture when the new one shows it smaller, so that nothing flickers."""
    k = 1
    while density_ratio > 1.9:
        img = half(img)
        density_ratio /= 2
        k *= 2
    return img


def shrink(atlas, part_i, img):
    """How many old dots fall on one new dot for this piece, and the picture made fit for it."""
    p = atlas.parts[part_i]
    a = mesh.flat_size(p.uv).sum()
    b = mesh.flat_size(p.new_uv).sum()
    r = np.sqrt(a / max(b, 1e-12)) * img.shape[0] / atlas.S
    return fitting_size(img, r)
