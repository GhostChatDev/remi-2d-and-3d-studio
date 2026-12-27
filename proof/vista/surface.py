"""Surfaces out of numbers: colour, roughness, metal, height and the normals that follow from it. Every one of them goes on over its own edge without a seam."""
import sys, os, numpy as np
from PIL import Image
N = 512; y, x = np.mgrid[0:N, 0:N] / N
def smooth(a, lo, hi): t = np.clip((a - lo) / (hi - lo), 0, 1); return t * t * (3 - 2 * t)
def lattice(fx, fy, seed, px=None, py=None):
    """Noise on a lattice that closes: fx times fy cells."""
    r = np.random.default_rng(seed).random((fy, fx)); u, v = (x if px is None else px) * fx, (y if py is None else py) * fy; i, j = np.floor(u).astype(int), np.floor(v).astype(int); a, b = u - i, v - j; a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b); g = lambda q, p: r[q % fy, p % fx]
    return (g(j, i) * (1 - a) + g(j, i + 1) * a) * (1 - b) + (g(j + 1, i) * (1 - a) + g(j + 1, i + 1) * a) * b
def clouds(fx, fy, seed, octaves=6, px=None, py=None):
    out = sum(lattice(fx * 2 ** o, fy * 2 ** o, seed + o, px, py) * 0.5 ** o for o in range(octaves)); return out / sum(0.5 ** o for o in range(octaves))
def cells(n, seed):
    """Distance to the nearest and to the second of n * n points, one in each cell; and which one it was."""
    r = np.random.default_rng(seed); at = r.random((n, n, 2)) * 0.86 + 0.07; u, v = x * n, y * n; i, j = np.floor(u).astype(int), np.floor(v).astype(int); one, two, who = np.full((N, N), 9.0), np.full((N, N), 9.0), np.zeros((N, N))
    for dj in (-1, 0, 1):
        for di in (-1, 0, 1):
            q, p = (j + dj) % n, (i + di) % n; d = np.hypot(i + di + at[q, p, 0] - u, j + dj + at[q, p, 1] - v); near = d < one; two = np.where(near, one, np.minimum(two, d)); who = np.where(near, q * n + p, who); one = np.where(near, d, one)
    return one, two, who
def ramp(t, *colours):
    c = np.array([[int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)] for h in colours]); t = np.clip(t, 0, 1) * (len(c) - 1); i = np.minimum(t.astype(int), len(c) - 2); f = (t - i)[..., None]; return c[i] * (1 - f) + c[i + 1] * f
def scratches(n, seed, long=0.35):
    r = np.random.default_rng(seed); out = np.zeros((N, N))
    for _ in range(n):
        a = r.normal(0.3, 0.5); ox, oy = r.random(2); dx, dy = (x - ox + 0.5) % 1 - 0.5, (y - oy + 0.5) % 1 - 0.5; along, off = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a) + 0.03 * dx * dx; out = np.maximum(out, np.exp(-(off * N / 1.1) ** 2) * smooth(long * r.random() - np.abs(along), 0, 0.03) * r.uniform(0.4, 1))
    return out
def save(name, colour, rough, metal, high, bump):
    gx, gy = (np.roll(high, -1, 1) - np.roll(high, 1, 1)) * N / 2 * bump, (np.roll(high, -1, 0) - np.roll(high, 1, 0)) * N / 2 * bump; n = np.stack([-gx, gy, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    hollow = smooth(high - clouds(6, 6, 5, 2) * 0.0, *np.quantile(high, [0.02, 0.45])); out = sys.argv[1]
    for tail, a in (('colour', colour), ('normal', n * 0.5 + 0.5), ('orm', np.stack([0.45 + 0.55 * hollow, rough, np.broadcast_to(metal, rough.shape)], -1))): Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).save(f'{out}/{name}_{tail}.png')
def stone():
    wx, wy = x + 0.05 * (clouds(4, 4, 3) - 0.5), y + 0.05 * (clouds(4, 4, 9) - 0.5); rows = 6; j = np.floor(wy * rows); shift = (j % 2) * 0.5; u = wx * 3 + shift; i = np.floor(u) % 3; a, b = u - np.floor(u), wy * rows - j; gap = np.minimum(np.minimum(a, 1 - a) * 2.0, np.minimum(b, 1 - b)); face = smooth(gap, 0.02, 0.12); tone = np.random.default_rng(4).random((9, 9))[(j % rows).astype(int), i.astype(int)]
    grain = clouds(12, 12, 20); moss = smooth(clouds(5, 5, 31) + 0.35 * (1 - face), 0.56, 0.70); high = face * (0.7 + 0.18 * tone) + grain * 0.22 + moss * 0.06; c = ramp(0.25 * tone + 0.6 * grain + 0.1, '#2e3036', '#5a5c5e', '#8a877e', '#b3ac9c') * (0.5 + 0.5 * face)[..., None]
    save('stone', c * (1 - moss[..., None]) + ramp(grain, '#1e2a12', '#4a5c22', '#7f8c3a') * moss[..., None], 0.72 + 0.22 * grain + 0.06 * moss, 0.0, high, 0.045)
def bark():
    bend = x + 0.06 * np.sin(2 * np.pi * (y + clouds(3, 2, 7))); rib = np.abs(2 * clouds(9, 2, 11, 5, bend, y) - 1); crack = smooth(rib, 0.02, 0.22); grain = clouds(40, 6, 15, 3); high = crack * 0.8 + grain * 0.25; moss = smooth(clouds(4, 3, 44), 0.55, 0.72) * 0.7
    c = ramp(high * 0.8, '#1a120e', '#46332a', '#7a5f4c', '#a48a72'); save('bark', c * (1 - moss[..., None]) + ramp(grain, '#26300f', '#5f6d28') * moss[..., None], 0.80 + 0.16 * grain, 0.0, high, 0.06)
def ground():
    one, two, who = cells(44, 2); leaf = smooth(two - one, 0.03, 0.30); base = clouds(6, 6, 50); tone = np.random.default_rng(3).random(44 * 44)[who.astype(int)]; high = base * 0.7 + leaf * 0.25 * tone; worn = smooth(clouds(3, 3, 61) + 0.10 * (leaf - 0.5), 0.47, 0.60)
    c = ramp(0.55 * tone + 0.45 * base, '#1f2a10', '#3f5420', '#6d7a30', '#9c8f45') * (0.6 + 0.4 * leaf)[..., None]; c = c * (1 - worn[..., None]) + ramp(clouds(30, 30, 70, 4), '#33241a', '#5c4532', '#86694d') * worn[..., None]
    save('ground', c, 0.93 - 0.25 * worn * smooth(base, 0.55, 0.35), 0.0, high, 0.05)
def metal():
    s = scratches(70, 8); wear = smooth(clouds(4, 4, 80), 0.52, 0.66); pit = clouds(60, 60, 85, 3); high = 0.5 - 0.10 * s - 0.35 * wear * pit + 0.02 * pit; c = ramp(0.6 + 0.3 * s + 0.1 * pit, '#5b6068', '#9aa1a8', '#dfe3e6'); rust = ramp(pit, '#3a170c', '#7d3a18', '#b8652c')
    save('metal', c * (1 - wear[..., None]) + rust * wear[..., None], 0.24 + 0.16 * clouds(8, 8, 90) + 0.22 * s + 0.5 * wear, 1.0 - wear * 0.95, high, 0.05)
def leaves():
    r = np.random.default_rng(12); im = np.zeros((N, N, 4)); X, Y = x * 2 - 1, 1 - y * 2
    for k in range(150):
        a, d = r.random() * 6.283, r.random() ** 0.55 * 0.78; cx, cy = np.cos(a) * d, np.sin(a) * d; t = a + r.normal(0, 0.7); u, v = (X - cx) * np.cos(t) + (Y - cy) * np.sin(t), -(X - cx) * np.sin(t) + (Y - cy) * np.cos(t); L = r.uniform(0.11, 0.19); w = L * 0.42 * np.sqrt(np.clip(1 - (u / L) ** 2, 0, 1)) * (1 - 0.45 * u / L); on = np.abs(v) < w
        c = ramp(np.clip(0.5 + 0.35 * v / (w + 1e-6) + r.normal(0, 0.22), 0, 1), '#22380f', '#4d701c', '#8fa534', '#cfc85c') * np.where(np.abs(v) < 0.007, 1.25, 1.0)[..., None]; im[on] = np.dstack([c, np.ones((N, N))])[on]
    Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8)).save(sys.argv[1] + '/leaves.png')
def blade():
    r = np.random.default_rng(9); im = np.zeros((N, N, 4)); X, Y = x * 2 - 1, 1 - y
    for k in range(34):
        h = r.uniform(0.45, 0.98); o, lean = r.uniform(-0.62, 0.62), r.normal(0, 0.32); t = Y / h; w = 0.030 * r.uniform(0.7, 1.4) * np.sqrt(np.clip(1 - t, 0, 1)); d = X - o - lean * t * t; on = (np.abs(d) < w) & (t < 1); c = ramp(np.clip(t * 0.85 + r.normal(0, 0.10) + 0.12 * np.sign(d), 0, 1), '#131f08', '#35501a', '#73902f', '#c2c763'); im[on] = np.dstack([c, np.ones((N, N))])[on]
    Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8)).save(sys.argv[1] + '/blade.png')
def tower():
    f = 16; u, v = x * f, y * f; a, b = u % 1, v % 1; pane = (smooth(a, 0.14, 0.20) * smooth(1 - a, 0.14, 0.20) * smooth(b, 0.22, 0.28) * smooth(1 - b, 0.12, 0.18)); t = np.random.default_rng(6).random((f, f))[np.floor(v).astype(int) % f, np.floor(u).astype(int) % f]; dirt = clouds(5, 5, 99)
    c = ramp(dirt, '#6d6a68', '#9c958c', '#c2b8a8') * (1 - pane[..., None]) + ramp(t, '#18232e', '#2f4658', '#5a7c90') * pane[..., None]; lit = pane * (t > 0.88); save('tower', c, 0.85 * (1 - pane) + pane * (0.08 + 0.10 * dirt), pane * 0.6, 1 - pane * 0.8 + dirt * 0.06, 0.02); Image.fromarray((np.dstack([lit, lit * 0.78, lit * 0.45]) * 255).astype(np.uint8)).save(sys.argv[1] + '/tower_light.png')
def ripple():
    h = sum(np.sin(2 * np.pi * (a * x + b * y) + p) / (a * a + b * b) ** 0.55 for a, b, p in np.random.default_rng(5).integers([-9, -9, 0], [10, 10, 7], (40, 3)) if a or b); h = h / np.abs(h).max() * 0.5 + 0.2 * clouds(8, 8, 120); gx, gy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * N / 2 * 0.12, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * N / 2 * 0.12; n = np.stack([-gx, gy, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(sys.argv[1] + '/ripple.png')
if __name__ == '__main__':
    for f in (stone, bark, ground, metal, leaves, blade, tower, ripple): f()
