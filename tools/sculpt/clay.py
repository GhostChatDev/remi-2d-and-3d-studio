"""Clay: shapes as formulas. A shape is a function of points (n, 3) in metres that says how far each is from the surface, minus: inside.
x is to the front, y up, z to the side. Everything here takes and gives numpy arrays."""
import numpy as np

V = lambda *a: np.array(a, np.float32)


def ball(p, at, r):
    """r: one number, or three for an egg."""
    q = p - V(*at)
    if np.isscalar(r):
        return np.linalg.norm(q, axis=-1) - r
    r = V(*r)
    k = np.linalg.norm(q / r, axis=-1)
    return k * (k - 1.0) / np.maximum(np.linalg.norm(q / (r * r), axis=-1), 1e-6)


def bone(p, a, b, ra, rb=None):
    """A limb from a to b, thick ra there and rb here."""
    a, b = V(*a), V(*b)
    ab = b - a
    t = np.clip((p - a) @ ab / (ab @ ab), 0, 1)
    return np.linalg.norm(p - a - t[..., None] * ab, axis=-1) - (ra + ((ra if rb is None else rb) - ra) * t)


def way(p, points, thick):
    """A limb through several points."""
    out = None
    for i in range(len(points) - 1):
        d = bone(p, points[i], points[i + 1], thick[i], thick[i + 1])
        out = d if out is None else melt(out, d, min(thick) * 0.5)
    return out


def box(p, at, half, r=0.0):
    q = np.abs(p - V(*at)) - (V(*half) - r)
    return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r


def melt(a, b, k):
    """Both, with a soft seam of k metres."""
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def carve(a, b, k=0.002):
    """a without b."""
    return -melt(-a, b, k)


def keep(a, b, k=0.002):
    """Only where both are."""
    return -melt(-a, -b, k)


def soft(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(p, size, seed=0):
    """Soft clouds between -1 and 1; size: metres (or whatever p is) from one to the next."""
    q = p / size + seed * 17.31
    i = np.floor(q).astype(np.int64)
    f = (q - i).astype(np.float32)
    f = f * f * (3 - 2 * f)
    out = 0.0
    for corner in range(1 << p.shape[-1]):
        w, h = 1.0, seed * 7919
        for d in range(p.shape[-1]):
            bit = corner >> d & 1
            w = w * (f[..., d] if bit else 1 - f[..., d])
            h = h * 31 + (i[..., d] + bit) * (374761393, 668265263, 2147483647)[d]
        h = (h ^ h >> 13) * 1274126177 & 0xFFFFFFFF
        h = h ^ h >> 16
        out = out + w * ((h & 0xFFFF) / 32767.5 - 1)
    return np.asarray(out, np.float32)


def clouds(p, size, seed=0, often=3):
    return sum(noise(p, size / 2 ** k, seed + k) / 2 ** k for k in range(often)) / 1.75


def tone(text):
    """'#e8b48c' as light, not as written: linear."""
    c = np.array([int(text[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4).astype(np.float32)
