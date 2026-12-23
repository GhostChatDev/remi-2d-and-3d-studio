"""Clothes: takes the ready pieces, cuts them to what is worn, adds our own parts (zip, hood, long coat, knitted cap)
and paints them with real leather, denim, wool and cotton. Folds go from the best garment to all the others."""
import os
import numpy as np
import mesh                               # brings bpy, which mathutils needs
import paint
from mathutils import Vector

# What a cloth is made of. photo: name of a photographed surface, per: metres of one repeat, grain: how much of the photo's
# light and dark is seen, bump: strength of its bumps, rough: roughness, kind: which fine pattern the shader adds close up
# (0 leather, 0.5 woven, 1 knitted), fuzz: soft light at the edge.
STUFF = {
    "leather": {"photo": "brown_leather", "per": 0.62, "grain": 1.0, "bump": 0.85, "rough": 0.45, "kind": 0.0, "fuzz": 0.0, "wear": 0.38},
    "denim": {"photo": "denim_fabric", "per": 0.55, "grain": 0.75, "bump": 0.45, "rough": 0.86, "kind": 0.5, "fuzz": 0.15, "wear": 0.12},
    "wool": {"photo": "fabric_pattern_07", "per": 0.16, "grain": 0.0, "bump": 0.22, "rough": 0.95, "kind": 0.5, "fuzz": 0.45, "speckle": 0.05},
    "suit": {"photo": "fabric_pattern_07", "per": 0.22, "grain": 0.0, "bump": 0.12, "rough": 0.80, "kind": 0.5, "fuzz": 0.25, "speckle": 0.05},
    "cotton": {"photo": "fabric_pattern_07", "per": 0.22, "grain": 0.0, "bump": 0.12, "rough": 0.90, "kind": 0.5, "fuzz": 0.2, "speckle": 0.03},
    "fleece": {"photo": "fabric_pattern_07", "per": 0.40, "grain": 0.0, "bump": 0.10, "rough": 0.97, "kind": 0.5, "fuzz": 0.4, "speckle": 0.03},
    "knit": {"photo": "", "per": 0.3, "grain": 0.0, "bump": 0.0, "rough": 0.96, "kind": 1.0, "fuzz": 0.7, "speckle": 0.08},
    "smooth": {"photo": "", "per": 0.3, "grain": 0.0, "bump": 0.0, "rough": 0.60, "kind": 0.0, "fuzz": 0.0},
    "metal": {"photo": "", "per": 0.3, "grain": 0.0, "bump": 0.0, "rough": 0.34, "kind": 0.0, "fuzz": 0.0, "metal": 1.0},
}


def zones(fit, table):
    """Zone number per triangle: an island of the old picture belongs to the first zone whose box holds its middle."""
    uv = fit.obj.corners()
    isl = mesh.islands(uv)
    z = np.full(len(uv), len(table) - 1)
    for k in range(isl.max() + 1):
        m = isl == k
        q = uv[m].reshape(-1, 2)
        c = (q.min(0) + q.max(0)) / 2
        for i, t in enumerate(table):
            if "boxes" not in t or any(a <= c[0] <= x and b <= c[1] <= y for a, b, x, y in t["boxes"]):
                z[m] = i
                break
    return z


class Donor:
    """The garment with the best folds, put on the same body; others ask it how the cloth is creased near a place."""

    def __init__(self, fit, body, normal_path):
        self.pos = fit.place(body) * 0.1
        self.tri = fit.obj.f
        self.uv = fit.obj.corners()
        self.n = paint.half(paint.load(normal_path, 2048))[..., :2] * 2 - 1
        self.T, self.B = mesh.tangents(self.pos[self.tri], self.uv, None)
        self.tree = mesh.tree(self.pos, self.tri)
        lo = self.pos[:, 1].min()
        self.lo = lo

    def ask(self, pos):
        """Push of the normal, as a direction on the body, for every place."""
        hit = np.zeros(len(pos), int)
        far = np.zeros(len(pos), np.float32)
        for i, p in enumerate(pos):
            h = self.tree.find_nearest(Vector(p))
            hit[i], far[i] = h[2], h[3]
        c = self.pos[self.tri[hit]]
        k = mesh.bary(pos, c[:, 0], c[:, 1], c[:, 2])
        uv = (self.uv[hit] * k[..., None]).sum(1)
        n = mesh.look_up(self.n, uv)
        d = self.T[hit] * n[:, :1] - self.B[hit] * n[:, 1:2]
        return d * np.clip(1.5 - far / 0.06, 0, 1)[:, None]


def _zip(sp, c, b, r, pos, old, atlas, m):
    """Dark tape with a row of brass teeth. The old uv is in shares of the length."""
    u = old[:, 0] / max(old[:, 0].max(), 1e-6)
    y = pos[:, 1]
    tooth = (np.sin(y * 2 * np.pi / 0.0055) > -0.25) & (u > 0.18) & (u < 0.75)
    c = np.where(tooth[:, None], c, np.array([0.07, 0.055, 0.045]))
    b[:, 1] += np.cos(y * 2 * np.pi / 0.0055) * 0.5 * tooth
    return c, b, np.where(tooth, 0.35, 0.9), tooth.astype(np.float32) * 0.9


def _ribs(sp, c, b, r, pos, old, atlas, m):
    """Upright ribs of knitting, counted round the head, with small stitches."""
    a = np.arctan2(pos[:, 0], pos[:, 2] - pos[:, 2].mean())
    n = round(2 * np.pi * 0.09 / sp.get("rib", 0.008))
    s = np.sin(a * n)
    st_ = np.sin(pos[:, 1] * 2 * np.pi / 0.0045 + np.sign(np.cos(a * n)) * 1.5)
    c = c * (0.80 + 0.26 * (s * 0.5 + 0.5) + 0.06 * st_)[:, None]
    # tilt across the rib, in the atlas' own directions
    side = np.stack([np.cos(a), 0 * a, -np.sin(a)], 1) * (-np.cos(a * n) * 0.55)[:, None]
    b[:, 0] += (side * atlas.T[m]).sum(1)
    b[:, 1] -= (side * atlas.B[m]).sum(1)
    return c, b, r, None


def _knit(sp, c, b, r, pos, old, atlas, m):
    """Cables and stitches of a thick sweater, on the flat of the cloth."""
    g = sp.get("rib", 0.011)
    q = atlas_metres(atlas, m)
    s = np.sin(q[:, 0] * 2 * np.pi / g)
    v = np.sin(q[:, 1] * 2 * np.pi / (g * 0.62) + np.abs(s) * 2.2)
    wide = 0.5 + 0.5 * np.sign(np.sin(q[:, 0] * 2 * np.pi / (g * 9)))
    c = c * (0.82 + 0.16 * np.abs(s) + 0.08 * v)[:, None]
    b[:, 0] += np.cos(q[:, 0] * 2 * np.pi / g) * (0.30 + 0.22 * wide)
    b[:, 1] += np.cos(q[:, 1] * 2 * np.pi / (g * 0.62) + np.abs(s) * 2.2) * 0.16
    return c, b, r, None


def atlas_metres(atlas, m):
    yy, xx = np.nonzero(atlas.mask)
    k = atlas.side / atlas.S / atlas.density
    return np.stack([xx[m] * k, -yy[m] * k], 1).astype(np.float32)


def _panels(sp, c, b, r, pos, old, atlas, m):
    """Six panels of a cap with double seams, and a band at the edge."""
    a = np.arctan2(pos[:, 0] - sp["mid"][0], pos[:, 2] - sp["mid"][1])
    far = np.hypot(pos[:, 0] - sp["mid"][0], pos[:, 2] - sp["mid"][1])
    d = np.abs((a / (np.pi / 3) + 0.5) % 1 - 0.5) * (np.pi / 3) * far
    seam = np.exp(-(d / 0.0012) ** 2)
    stitch = np.exp(-((d - 0.0045) / 0.0008) ** 2) * (np.sin(pos[:, 1] * 2 * np.pi / 0.004) > 0)
    return c * (1 - 0.45 * seam + 0.25 * stitch)[:, None], b, r, None


def _rows(sp, c, b, r, pos, old, atlas, m):
    """Rows of stitches along the peak."""
    v = old[:, 1] % 1.0
    s = np.exp(-(((v * 14) % 1 - 0.5) / 0.10) ** 2)
    return c * (1 - 0.22 * s)[:, None], b, r, None


def _hem(sp, c, b, r, pos, old, atlas, m):
    """A double line of stitches near the border of a sewn on piece."""
    u, v = old[:, 0] / old[:, 0].max(), old[:, 1] / old[:, 1].max()
    d = np.minimum(np.minimum(u, 1 - u) * old[:, 0].max() / old[:, 1].max(), np.minimum(v, 1 - v))
    s = np.exp(-((d - 0.10) / 0.012) ** 2) + np.exp(-((d - 0.02) / 0.03) ** 2) * 1.2
    return c * (1 - 0.35 * np.clip(s, 0, 1))[:, None], b, r, None


def _pin(sp, c, b, r, pos, old, atlas, m):
    """Thin light stripes of a suit cloth."""
    q = atlas_metres(atlas, m)
    s = np.exp(-(((q[:, 0] / 0.014) % 1 - 0.5) / 0.045) ** 2)
    return c * (1 + 0.55 * s)[:, None], b, r, None


def _herring(sp, c, b, r, pos, old, atlas, m):
    """Tweed: small slanted lines that change their way, two threads."""
    q = atlas_metres(atlas, m)
    w = 0.012
    way = np.sign(np.sin(q[:, 0] * np.pi / w))
    s = np.sin((q[:, 1] + way * q[:, 0]) * 2 * np.pi / 0.0065)
    f = paint.noise((atlas.S, atlas.S), 3, 9)[atlas.mask][m]
    return c * (0.86 + 0.20 * (s > 0) + 0.12 * (f - 0.5))[:, None], b, r, None


def _check(sp, c, b, r, pos, old, atlas, m):
    """A woven check for shirts: broad soft bands crossing, in a second colour."""
    q = atlas_metres(atlas, m)
    k = sp.get("cell", 0.042)
    a, d = (np.sin(q[:, 0] * 2 * np.pi / k) > 0.15) * 0.5, (np.sin(q[:, 1] * 2 * np.pi / k) > 0.15) * 0.5
    t = (a + d)[:, None]
    thin = (np.abs(((q / k * 1.0) % 1) - 0.62) < 0.03).any(1)
    c = c * (1 - t) + paint.hexa(sp["second"]) * t
    c = np.where(thin[:, None], c * 0.5 + paint.hexa(sp.get("third", "c8b890")) * 0.5, c)
    return c, b, r, None


PATTERN = {"zip": _zip, "ribs": _ribs, "knit": _knit, "panels": _panels, "rows": _rows, "hem": _hem, "pin": _pin, "herring": _herring, "check": _check}


def paint_clothes(atlas, jobs, donor, photos):
    """jobs: one per piece: {"pictures": {"diffuse","normal","ao"}, "paint": [one per zone]}."""
    n = len(atlas.who)
    col, xy = atlas.blank(3, 0.5), atlas.blank(2)
    rough, metal, shade = atlas.blank(1, 0.9), atlas.blank(1), atlas.blank(1, 1.0)
    fold = None
    need = np.zeros(n, bool)
    for i, job in enumerate(jobs):
        for z, sp in enumerate(job["paint"]):
            if sp and sp.get("folds", 0) > 0:
                need |= (atlas.part == i) & (atlas.zone == z)
    if need.any() and donor:
        # creases are wide: every second dot in both directions is asked, the others take the neighbour's answer
        yy, xx = np.nonzero(atlas.mask)
        grid = np.full((atlas.S // 2 + 1, atlas.S // 2 + 1), -1)
        cell = (yy // 2, xx // 2)
        first = np.nonzero(need)[0]
        grid[cell[0][first], cell[1][first]] = first
        ask = grid[grid >= 0]
        got = donor.ask(atlas.pos[ask])
        num = np.full(grid.shape, 0)
        num[grid >= 0] = np.arange(len(ask))
        fold = np.zeros((n, 3), np.float32)
        fold[need] = got[num[cell[0][need], cell[1][need]]]
    for i, job in enumerate(jobs):
        pics = {k: paint.shrink(atlas, i, paint.load(v, 2048)) for k, v in job.get("pictures", {}).items() if v and os.path.exists(v)}
        for z, sp in enumerate(job["paint"]):
            m = (atlas.part == i) & (atlas.zone == z)
            if sp is None or not m.any():
                continue
            st = dict(STUFF[sp.get("stuff", "cotton")], **sp)
            pos, nrm, old = atlas.pos[m], atlas.nrm[m], atlas.old[m]
            c = np.tile(paint.hexa(sp.get("color", "808080")), (m.sum(), 1))
            r = np.full(m.sum(), st["rough"], np.float32)
            b = np.zeros((m.sum(), 2), np.float32)
            if "diffuse" in pics:
                d = mesh.look_up(pics["diffuse"], old)[:, :3]
                if sp.get("keep"):                              # the old picture's own colours, tinted
                    c = d * paint.hexa(sp.get("tint", "ffffff")) * sp.get("light", 1.0)
                    if sp.get("grey"):
                        l = (d @ paint.GREY)[:, None] * sp.get("light", 1.0)
                        c = c * (1 - sp["grey"]) + l * paint.hexa(sp.get("tint", "ffffff")) * sp["grey"]
                else:
                    l = d @ paint.GREY
                    l = l / max(np.median(l), 0.02)
                    c = c * np.clip(1 + (l - 1) * sp.get("old", 0.7), 0.35, 1.9)[:, None]
            if "normal" in pics:
                b += (mesh.look_up(pics["normal"], old)[:, :2] * 2 - 1) * sp.get("own", 1.0)
            if "ao" in pics:
                shade[m, 0] = 1 - (1 - mesh.look_up(pics["ao"], old)[:, 0]) * sp.get("ao", 0.35)
            if fold is not None and sp.get("folds", 0) > 0:
                f = fold[m] * sp["folds"]
                b[:, 0] += (f * atlas.T[m]).sum(1)
                b[:, 1] -= (f * atlas.B[m]).sum(1)
            if st["photo"]:
                ph = paint.Photo.get(photos, st["photo"])
                if ph.d is not None and st["grain"] > 0:
                    l = ph.lay(ph.d, pos, nrm, st["per"]) @ paint.GREY
                    l = l / float((ph.d @ paint.GREY).mean())
                    c = c * np.clip(1 + (l - 1) * st["grain"], 0.3, 2.2)[:, None]
                if ph.r is not None:
                    q = ph.lay(ph.r, pos, nrm, st["per"])[:, 0]
                    r = r + (q - float(ph.r.mean())) * 0.6
                q = ph.lay(ph.n, pos, nrm, st["per"])[:, :2] * 2 - 1
                b += q * st["bump"]
            spots = paint.noise((atlas.S, atlas.S), 2.5, 3 + i)[atlas.mask][m] - 0.5
            c = c * (1 + spots * 2 * st.get("speckle", 0))[:, None]
            if st.get("wear"):
                # old leather and denim are lighter where the cloth is creased and rubbed
                big = np.sin(pos[:, 0] * 31 + 2 * np.sin(pos[:, 1] * 17)) * np.sin(pos[:, 1] * 23 + pos[:, 2] * 19) * 0.5 + 0.5
                up = np.clip(np.abs(b).sum(1) * 0.9 - 0.18, 0, 1) * (0.35 + 0.65 * big)
                c = c * (1 + up[:, None] * st["wear"] * 1.6) + up[:, None] * st["wear"] * 0.05
                r = r - up * 0.05
            if sp.get("pattern"):
                c, b, r, mt = PATTERN[sp["pattern"]](sp, c, b, r, pos, old, atlas, m)
                if mt is not None:
                    metal[m, 0] = mt
            c = c * (1 - 0.35 * (1 - shade[m]))
            col[m], xy[m], rough[m, 0], metal[m, 0] = c, b, np.clip(r, 0.12, 1), np.maximum(metal[m, 0], st.get("metal", 0) if not sp.get("pattern") else 0)
    ln = np.linalg.norm(xy, axis=1, keepdims=True)
    xy = xy * np.minimum(1, 0.85 / np.maximum(ln, 1e-6))
    return atlas.whole(col), atlas.whole(xy), atlas.whole(np.hstack([shade, rough, metal]))
