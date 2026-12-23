"""Puts all surfaces of the street into two stacks of pictures, so that all walls are drawn at once.
   made/surf_d.png: colour. made/surf_n.png: red and green = relief, blue = roughness, alpha = dark joints."""
import os, numpy as np
from PIL import Image
S = 1024
# name, how grey it is made (1 = grey, so that the colour comes from the mesh), brightness aimed at (None = leave)
LAYERS = [("church_bricks_02", .30, None), ("brick_wall_09", .35, .50), ("brick_wall_10", .25, None), ("brick_wall_11", .2, .34), ("concrete_wall_008", .85, .62),
          ("painted_plaster_wall", 1, .74), ("green_metal_rust", 1, .72), ("painted_metal_shutter", .5, .5), ("weathered_planks", .2, None), ("bark_brown_02", .2, None),
          ("asphalt_04", .9, .30), ("asphalt_02", .7, .26), ("concrete_pavement", .5, .50), ("large_sandstone_blocks_01", .5, .42), ("cloth", 0, None), ("dirt", 0, None)]
def spread(n, beta, seed, sx=1, sy=1, lo=0):
    r = np.random.default_rng(seed); f = np.fft.rfft2(r.standard_normal((n, n))); y = np.fft.fftfreq(n)[:, None] * n * sy; x = np.fft.rfftfreq(n)[None] * n * sx
    k = np.hypot(x, y); k[0, 0] = 1; f *= k ** -beta * (k > lo); f[0, 0] = 0; a = np.fft.irfft2(f, (n, n)); return (a - a.mean()) / a.std()
def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def relief(h, k): return (np.roll(h, 1, 1) - np.roll(h, -1, 1)) * k, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
def own(name):
    if name == "cloth":
        y, x = np.mgrid[0:S, 0:S]; weave = np.sin(x * np.pi / 4) * .5 + np.sin(y * np.pi / 4) * .5; big = spread(S, 1.7, 5); c = .80 + weave * .035 + big * .03; dx, dy = relief(weave * .25 + big * .25, .5)
        return np.dstack([c] * 3), np.dstack([dx * .5 + .5, dy * .5 + .5, np.full((S, S), .93), np.ones((S, S))])
    big = step(-1.4, 1.4, spread(S, 1.9, 11)); streak = step(-.2, 2.2, spread(S, 1.3, 12, 1, 9)); spots = step(.3, 1.9, spread(S, 1.1, 13, lo=8)); fine = np.clip(spread(S, .5, 14) * .16 + .5, 0, 1)
    return np.dstack([big, streak, spots]), np.dstack([fine, step(-1, 1, spread(S, 1.5, 15, lo=3)), big, np.ones((S, S))])
def photo(name, grey, aim):
    p = f"raw/surfaces/{name}_"; d = np.asarray(Image.open(p + "d.jpg").convert("RGB").resize((S, S), Image.LANCZOS)) / 255.; n = np.asarray(Image.open(p + "n.jpg").convert("RGB").resize((S, S), Image.LANCZOS)) / 255.; r = np.asarray(Image.open(p + "r.jpg").convert("RGB").resize((S, S), Image.LANCZOS)) / 255.
    l = d @ [.3, .59, .11]; d = d * (1 - grey) + l[..., None] * grey
    if aim: d = d * aim / d.mean()
    return np.clip(d, 0, 1), np.dstack([n[..., 0], n[..., 1], r[..., 1], r[..., 0]])
if __name__ == "__main__":
    os.makedirs("made", exist_ok=True); D = np.zeros((S * len(LAYERS), S, 3), np.uint8); N = np.zeros((S * len(LAYERS), S, 4), np.uint8)
    for i, (name, grey, aim) in enumerate(LAYERS):
        d, n = own(name) if name in ("cloth", "dirt") else photo(name, grey, aim); D[i * S:(i + 1) * S] = d * 255; N[i * S:(i + 1) * S] = n * 255; print(i, name, d.mean((0, 1)).round(2))
    Image.fromarray(D).save("made/surf_d.png", compress_level=1); Image.fromarray(N).save("made/surf_n.png", compress_level=1)
    for n in ("surf_d", "surf_n"):
        open(f"made/{n}.png.import", "w").write(f'[remap]\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n[deps]\nsource_file="res://made/{n}.png"\n[params]\ncompress/mode=2\ncompress/high_quality={"true" if n == "surf_n" else "false"}\nmipmaps/generate=true\nslices/horizontal=1\nslices/vertical={len(LAYERS)}\n')
