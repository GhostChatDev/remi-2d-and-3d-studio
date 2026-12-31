"""What a piece is made of: small shapes for the relief, and colour, rough, metal. Colours are linear (clay.tone). Edges wear, hollows keep dirt."""
import numpy as np
from clay import clouds, noise, soft, tone

mix = lambda a, b, t: a + (b - a) * np.asarray(t, np.float32)[..., None]
full = lambda c, at: np.broadcast_to(c, at.u.shape + (3,)).astype(np.float32)


def worn(at, much=1.0):
    return np.clip((soft(0.35, 1.7, at.out) * 0.8 + soft(70, 230, at.bend)) * (0.55 + 0.7 * soft(-0.2, 0.5, noise(at.p, 0.012, 3))) * much, 0, 1)


def deep(at):
    return np.clip(soft(0.2, 1.6, -at.out) * 0.7 + (1 - at.open) * 0.9, 0, 1)


def seam(at, y, side=1):
    """Stitches along a line: y is the way from it in metres. Gives the thread, 0 to 1."""
    step = at.round / max(round(at.round / 0.0085), 1)
    return np.exp(-(y / 0.0010) ** 2) * soft(0.30, 0.42, 1 - np.abs(((at.x / step) % 1) - 0.5) * 2 * 0.92 * side)


def leather_fine(at, rough=1.0):
    q = at.xy
    grain = -np.abs(noise(q, 0.0035, 1)) * 0.00028 + clouds(q, 0.016, 5) * 0.0004
    crease = -np.exp(-(noise(at.p, 0.028, 8) / 0.05) ** 2) * 0.00016 * soft(-0.1, 0.5, noise(at.p, 0.05, 9))
    return (grain + crease) * rough


def leather(at, base, shine=0.0, light=2.2):
    c = full(tone(base), at) * (1 + 0.32 * clouds(at.p, 0.06, 11))[..., None]
    w = worn(at)
    c = mix(c, c * light + 0.02, w * 0.75)
    c = mix(c, c * 0.32, deep(at) * 0.75)
    return c, np.clip(0.52 - shine + 0.16 * w + 0.12 * clouds(at.p, 0.03, 4) + 0.14 * deep(at), 0.2, 0.95), 0.0


def cloth_fine(at, size=0.0017):
    q = at.xy / size
    return (np.sin(q[..., 0] * np.pi) * np.sin(q[..., 1] * np.pi)) * 0.00010 + clouds(at.p, 0.03, 6) * 0.0005


def cloth(at, base, second=None, fade=0.30):
    c = full(tone(base), at) * (1 + fade * clouds(at.p, 0.08, 21))[..., None]
    if second is not None:
        c = mix(c, tone(second), soft(0.0, 0.8, clouds(at.p, 0.11, 25)) * 0.5)
    c = mix(c, c * 1.55 + 0.012, worn(at) * 0.45)
    c = mix(c, c * 0.38, deep(at) * 0.65)
    return c, 0.86 - 0.08 * worn(at), 0.0


def metal(at, base, rough=0.28, dirt="#2a2018"):
    scratch = soft(0.72, 0.9, noise(at.xy * np.array([1, 0.08]), 0.0016, 31)) * soft(0.0, 0.6, noise(at.p, 0.03, 33))
    c = full(tone(base), at) * (1 + 0.16 * clouds(at.p, 0.05, 41))[..., None]
    d = np.clip(deep(at) * 1.1 + 0.22 * soft(0.35, 0.8, clouds(at.p, 0.030, 44)), 0, 1)
    c = mix(c, tone(dirt), d * 0.72)
    c = mix(c, c * 1.25 + 0.05, np.clip(worn(at) + scratch * 0.5, 0, 1) * 0.6)
    return c, np.clip(rough + 0.10 * clouds(at.p, 0.02, 47) + 0.34 * d - 0.08 * worn(at) + 0.08 * scratch, 0.12, 0.9), 1.0 - 0.75 * d


def hammered(at):
    return clouds(at.p, 0.026, 51, 2) * 0.00035 - soft(0.75, 0.95, noise(at.p, 0.011, 55)) * 0.0004


def both(a, b, t):
    """Two stuffs on one piece: t 0 the first, 1 the second."""
    t = np.asarray(t, np.float32)
    return mix(a[0], b[0], t), a[1] * (1 - t) + b[1] * t, a[2] * (1 - t) + b[2] * t
