"""Makes our skies from CC0 ones of polyhaven.com: the glare round the sun is held back, coloured, and gets a true disc. Writes made/sky_<time>.hdr (1024 x 512).
   Where the sun stands in the game: 360 * u - sky_turn, counted from -Z to +X."""
import math, numpy as np
def read(p):
    f = open(p, "rb")
    while f.readline().strip(): pass
    h = f.readline().split(); H, W = int(h[1]), int(h[3]); d = f.read(); p = 0; out = np.zeros((H, W, 4), "u1")
    for y in range(H):
        p += 4
        for c in range(4):
            row = bytearray()
            while len(row) < W:
                k = d[p]; p += 1
                if k > 128: row += bytes([d[p]]) * (k - 128); p += 1
                else: row += d[p:p + k]; p += k
            out[y, :, c] = np.frombuffer(bytes(row), "u1")
    return out[..., :3] * np.exp2(out[..., 3:].astype(float) - 136)
def write(p, a):
    m = np.maximum(a.max(-1), 1e-9); f, e = np.frexp(m); q = np.zeros((*m.shape, 4), "u1"); q[..., :3] = np.clip(a / m[..., None] * f[..., None] * 256, 0, 255); q[..., 3] = np.clip(e + 128, 0, 255); q[m < 1e-8] = 0; H, W = m.shape
    with open(p, "wb") as o:
        o.write(b"#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y %d +X %d\n" % (H, W))
        for y in range(H):
            o.write(bytes([2, 2, W >> 8, W & 255]))
            for c in range(4):
                r = q[y, :, c].tobytes(); o.write(b"".join(bytes([min(128, W - i)]) + r[i:i + 128] for i in range(0, W, 128)))
def field(H, W, u, el):      # how far each point of the sky is from one direction, in degrees
    v, x = np.mgrid[0:H, 0:W]; a = (x + .5) / W * math.tau; e = (.5 - (v + .5) / H) * math.pi; b = u * math.tau; f = math.radians(el)
    return np.degrees(np.arccos(np.clip(np.sin(e) * math.sin(f) + np.cos(e) * math.cos(f) * np.cos(a - b), -1, 1))), np.degrees(e)
def hold(a, k): l = a @ [.3, .59, .11]; return a * ((k * (1 - np.exp(-l / k))) / np.maximum(l, 1e-6))[..., None]
def sunset():
    a = read("raw/skies/belfast_sunset_puresky.hdr"); H, W = a.shape[:2]; u = .667; far, el = field(H, W, u, 5.2); l = a @ [.3, .59, .11]
    a = hold(a, 1.15); near = np.exp(-(far / 26) ** 1.3)[..., None]; low = np.exp(-np.abs(el - 1) / 9)[..., None]; warm = np.array([1.35, .72, .30]); a = a * (1 + (warm - 1) * np.clip(near * .9 + low * .35, 0, 1)); a = a * np.array([1.0, .92, 1.02]); a += np.exp(-(far / 5.0) ** 1.2)[..., None] * np.array([1.6, .72, .20])
    disc = np.clip((1.05 - far) / .35, 0, 1)[..., None]; write("made/sky_sunset.hdr", a * (1 - disc) + disc * np.array([26, 15, 6.0]))
def night():      # the same clouds, turned away from the sun, as the lamps of the city light them from below
    a = read("raw/skies/belfast_sunset_puresky.hdr"); H, W = a.shape[:2]; far, el = field(H, W, .3, 0); a = hold(a, 1.0); l = (a @ [.3, .59, .11])[..., None]; c = l * np.array([.60, .78, 1.25]) * .030 + np.maximum(l - .42, 0) * np.array([.05, .045, .05]); c += np.exp(-np.abs(el) / 14)[..., None] * np.array([.050, .034, .026]) * (.4 + l); write("made/sky_night.hdr", c)
def day(): write("made/sky_day.hdr", read("raw/skies/kloofendal_48d_partly_cloudy_puresky.hdr").clip(0, 400))
if __name__ == "__main__": sunset(); night(); day()
