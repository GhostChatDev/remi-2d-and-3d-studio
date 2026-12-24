"""Takes the noise out of made/raw_<time>.npy, piece by piece so that nothing runs over an edge, and writes made/baked_<time>.png."""
import sys, numpy as np
from PIL import Image
name, when = sys.argv[1:3]; a = np.load(f"made/raw_{when}.npy").astype("f4"); spots = np.load(f"made/{name}_spots.npy"); r = 2
k = [(i, j, np.exp(-(i * i + j * j) / 3.0)) for i in range(-r, r + 1) for j in range(-r, r + 1)]
for x, y, w, h in spots:
    if w * h < 12: b = a[y:y + h, x:x + w]; b[:] = b * .4 + b.mean((0, 1)) * .6; a[y - 1:y + h + 1, x - 1:x + w + 1] = np.pad(b, ((1, 1), (1, 1), (0, 0)), "edge"); continue
    b = a[y:y + h, x:x + w].copy()
    for turn in range(2):
        p = np.pad(b, ((r, r), (r, r), (0, 0)), "edge"); ok = p.sum(-1) > 1e-6; l = np.log(p.sum(-1) + .02); s = np.zeros_like(b); n = np.zeros((h, w))
        for i, j, g in k:
            q = slice(r + i, r + i + h), slice(r + j, r + j + w); v = g * np.exp(-((l[q] - l[r:r + h, r:r + w]) / .45) ** 2) * ok[q]; s += p[q] * v[..., None]; n += v
        b = np.where((n > 1e-6)[..., None], s / np.maximum(n, 1e-6)[..., None], b)
    a[y - 1:y + h + 1, x - 1:x + w + 1] = np.pad(b, ((1, 1), (1, 1), (0, 0)), "edge")
rng = np.random.default_rng(1); c = np.sqrt(np.clip(a / 4, 0, 1)) * 255 + rng.random(a.shape[:2])[..., None] - .5; Image.fromarray(np.clip(c, 0, 255).round().astype("u1")).save(f"made/baked_{when}.png")
open(f"made/baked_{when}.png.import", "w").write(f'[remap]\nimporter="texture"\ntype="CompressedTexture2D"\n[deps]\nsource_file="res://made/baked_{when}.png"\n[params]\ncompress/mode=2\ncompress/high_quality=true\nmipmaps/generate=false\n') if not __import__("os").path.exists(f"made/baked_{when}.png.import") else None
