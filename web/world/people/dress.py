"""Clothes: takes the ready pieces, cuts them to what is worn, adds our own parts (zip, hood, long coat, knitted cap)
and paints them with real leather, denim, wool and cotton. Folds go from the best garment to all the others."""
import os
import numpy as np
from scipy.spatial import cKDTree
import mesh                               # brings bpy, which mathutils needs
import paint
from mathutils import Vector

# What a cloth is made of. photo: name of a photographed surface, per: metres of one repeat, grain: how much of the photo's
# light and dark is seen, bump: strength of its bumps, rough: roughness, kind: which fine pattern the shader adds close up
# (0 leather, 0.5 woven, 1 knitted), fuzz: soft light at the edge.
STUFF = {
    "leather": {"photo": "brown_leather", "per": 0.62, "grain": 1.0, "bump": 0.45, "rough": 0.45, "kind": 0.0, "fuzz": 0.0, "wear": 0.38, "polish": 0.09},
    "denim": {"photo": "denim_fabric", "per": 0.55, "grain": 0.75, "bump": 0.45, "rough": 0.86, "kind": 0.5, "fuzz": 0.15, "wear": 0.12},
    "wool": {"photo": "fabric_pattern_07", "per": 0.16, "grain": 0.0, "bump": 0.12, "rough": 0.95, "kind": 0.5, "fuzz": 0.45, "speckle": 0.05},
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


def _sneaker(sp, c, b, r, pos, old, atlas, m):
    """A plain sneaker of our own, painted by place: rubber sole, toe cap, laces, one straight seam. No signs of any maker."""
    c, r = c.copy(), r.copy()
    sole, lace = paint.hexa(sp.get("sole", "b8b2a4")), paint.hexa(sp.get("lace", "cfcabd"))
    inner = paint.hexa(sp.get("inner", "3a3836"))
    for side in (1, -1):
        k = np.sign(pos[:, 0]) == side
        if not k.any():
            continue
        p = pos[k]
        lo, hi = p.min(0), p.max(0)
        z = (p[:, 2] - lo[2]) / (hi[2] - lo[2])                  # heel 0, toes 1
        x = (p[:, 0] - (lo[0] + hi[0]) / 2) / (hi[0] - lo[0])
        y = p[:, 1] - lo[1]
        edge = 0.026 + 0.006 * np.clip((0.25 - z) / 0.25, 0, 1)
        q = c[k]
        line = lambda d, w: np.exp(-(d / w) ** 2)
        seam = line(z - 0.70 - 0.10 * np.abs(x), 0.006) + line(z - 0.24, 0.006) + line(y - 0.075 + 0.05 * z, 0.0016) * (z < 0.6) * (z > 0.24)
        q = q * (1 - 0.45 * np.clip(seam, 0, 1))[:, None]
        top = (np.abs(x) < 0.17) & (z > 0.42) & (z < 0.72) & (y > edge + 0.018)
        rung = np.sin((z - 0.42) * 2 * np.pi * 21 + np.sign(x) * 0.5) > 0.15
        q = np.where((top & rung)[:, None], lace, np.where(top[:, None], q * 0.55, q))
        q = np.where((y < edge)[:, None], sole * (0.92 + 0.08 * np.sin(p[:, 2] * 900) * (y > 0.006))[:, None], q)
        q = q * (1 - 0.55 * line(y - edge, 0.0016))[:, None]
        q = np.where(((atlas.nrm[m][k][:, 1] < -0.6) & (y > edge + 0.01))[:, None], inner, q)
        c[k] = q
        r[k] = np.where(y < edge, 0.75, 0.55)
    return c, b, r, None


def no_brand(d, n, box):
    """The photographed jeans carry a leather patch and bent brown stitches like a known maker's. Every brown dot goes:
    it takes the colour of the blue cloth round it, and the bumps there are laid flat."""
    red = np.clip((d[..., 0] - d[..., 2] * 0.92) * 14, 0, 1) * (d[..., 3] if d.shape[2] > 3 else 1)
    red = np.clip(paint.blur(red, 3.0) * 4, 0, 1)
    h, w = red.shape
    there = np.zeros_like(red)                                  # only on the jeans, other clothes share the picture
    there[int(max(box[1], 0) * h):int(box[3] * h) + 1, int(max(box[0], 0) * w):int(box[2] * w) + 1] = 1
    red = red * there
    keep = 1 - red
    solid = np.clip(d[..., 2] * 12 - 1, 0, 1) * keep
    s = np.maximum(paint.blur(solid, 14), 0.004)
    fill = np.dstack([paint.blur(d[..., i] * solid, 14) / s for i in range(3)])
    out = d.copy()
    g = np.random.default_rng(3).random(red.shape).astype(np.float32)
    grain = 1 + (paint.blur(g, 1.0) - 0.5)[..., None] * 0.9
    out[..., :3] = d[..., :3] * keep[..., None] + np.clip(fill * grain, 0, 1) * red[..., None]
    if n is not None and n.shape[:2] == red.shape:
        n = n.copy()
        n[..., :2] = n[..., :2] * keep[..., None] + 0.5 * red[..., None]
    return out, n


def creases(p, J):
    """Height in metres of the folds a worn jacket has: slanted ones round the elbow, stacked ones above the cuff, some that
    pull from the armpit over the chest. Never even rings. J: places of shoulder, elbow, wrist of both sides."""
    wob = lambda a, b, c: np.sin(p[:, 0] * a + 1.3) * np.sin(p[:, 1] * b + 0.4) * np.sin(p[:, 2] * c + 2.1)
    h = np.zeros(len(p))
    rough_ = wob(41, 33, 45) + 0.25 * wob(83, 71, 61)
    for side, (S, E, W) in J.items():
        up, low = E - S, W - E
        lu, ll = np.linalg.norm(up), np.linalg.norm(low)
        up, low = up / lu, low / ll
        near = (p[:, 0] * side > 0)
        a = (p - E) @ low
        along = np.where(a > 0, a, (p - E) @ up)
        ax = np.where((a > 0)[:, None], low, up)
        off = (p - E) - ax * along[:, None]
        far = np.linalg.norm(off, axis=1)
        on = near & (far < 0.13) & (along > -lu - 0.02)
        off = off / np.maximum(far, 1e-6)[:, None]
        front = off[:, 2]                                      # 1 = the inside of the elbow, -1 = the point of it
        out_ = off @ np.cross(up, [0, 0, 1.0])
        for k, (at, lean, wide, high) in enumerate(((-0.115, 0.030, 0.013, 0.0024), (-0.070, -0.026, 0.010, 0.0030), (-0.030, 0.022, 0.009, 0.0038), (0.006, -0.012, 0.008, 0.0040),
                                                    (0.040, 0.026, 0.009, 0.0034), (0.078, -0.030, 0.011, 0.0026), (0.125, 0.034, 0.014, 0.0020))):
            d = along - at - lean * out_ - 0.012 * rough_
            gate = np.clip(0.30 + 0.70 * front + 0.5 * np.sin(k * 2.4 + out_ * 2.5), 0, 1)
            h += on * high * gate * np.exp(-np.abs(d / (wide * 1.35)) ** 1.8)
        for k, (at, lean, wide, high) in enumerate(((0.052, 0.016, 0.0075, 0.0026), (0.080, -0.020, 0.0085, 0.0024), (0.112, 0.022, 0.010, 0.0016))):
            d = (ll - along) - at - lean * front - 0.010 * rough_
            gate = np.clip(0.35 + 0.8 * np.sin(k * 2.1 + out_ * 2.2 + front * 1.4), 0, 1)
            h += on * high * gate * np.exp(-np.abs(d / (wide * 1.35)) ** 1.8)
        pit = S + np.array([-side * 0.035, -0.085, 0])         # pulls that start in the armpit
        q = p - pit
        r = np.linalg.norm(q, axis=1)
        turn = np.arctan2(q[:, 1], q[:, 0] * -side)
        h += near * 0.0032 * np.clip(np.sin(turn * 5 + 0.8 * rough_ + np.sign(p[:, 2]) * 0.7), 0, 1) ** 2 * np.exp(-(r / 0.11) ** 2) * np.clip(r / 0.075, 0, 1) ** 2
    # the trunk: a few long soft ones that lean, deeper low down where the hem gathers
    trunk = np.exp(-(p[:, 0] / 0.22) ** 6)
    h += trunk * 0.0022 * np.clip(np.sin(p[:, 0] * 26 + p[:, 1] * 19 * np.sign(p[:, 0]) + 1.6 * rough_), 0, 1) ** 2
    return h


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


PATTERN = {"zip": _zip, "ribs": _ribs, "knit": _knit, "panels": _panels, "rows": _rows, "hem": _hem, "pin": _pin, "herring": _herring, "check": _check, "sneaker": _sneaker}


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
        pics = {k: paint.load(v, 2048) for k, v in job.get("pictures", {}).items() if v and os.path.exists(v)}
        for z, sp in enumerate(job["paint"]):
            m = (atlas.part == i) & (atlas.zone == z)
            if sp and sp.get("stuff") == "denim" and sp.get("keep") and m.any():
                pics["diffuse"], pics["normal"] = no_brand(pics["diffuse"], pics.get("normal"), [*atlas.old[m].min(0), *atlas.old[m].max(0)])
        pics = {k: paint.shrink(atlas, i, v) for k, v in pics.items() if v is not None}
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
            high = None
            if sp.get("creases") and job.get("arms"):
                e = 0.0015
                f = lambda q: creases(q, job["arms"])
                high = f(pos)
                T, B = atlas.T[m], atlas.B[m]
                k = sp["creases"]
                tilt = lambda D: np.clip((f(pos + D * e) - high) / e * k, -0.7, 0.7)
                b[:, 0] -= tilt(T)
                b[:, 1] += tilt(B)
                c = c * np.clip(0.93 + high * 55 * k, 0.8, 1.12)[:, None]
            if st["photo"]:
                ph = paint.Photo.get(photos, st["photo"])
                if ph.d is not None and st["grain"] > 0:
                    l = ph.lay(ph.d, pos, nrm, st["per"]) @ paint.GREY
                    l = l / float((ph.d @ paint.GREY).mean())
                    c = c * np.clip(1 + (l - 1) * st["grain"], 0.3, 2.2)[:, None]
                if ph.r is not None:
                    q = ph.lay(ph.r, pos, nrm, st["per"])[:, 1]     # red = shade, green = roughness, blue = metal
                    r = r + (q - float(ph.r[..., 1].mean())) * 0.6
                q = ph.lay(ph.n, pos, nrm, st["per"])[:, :2] * 2 - 1
                b += q * st["bump"]
            spots = paint.noise((atlas.S, atlas.S), 2.5, 3 + i)[atlas.mask][m] - 0.5
            c = c * (1 + spots * 2 * st.get("speckle", 0))[:, None]
            if st.get("wear"):
                # old leather and denim are lighter and smoother where they are rubbed: at edges, on the ridge of a fold, at the elbows
                big = np.sin(pos[:, 0] * 31 + 2 * np.sin(pos[:, 1] * 17)) * np.sin(pos[:, 1] * 23 + pos[:, 2] * 19) * 0.5 + 0.5
                up = np.clip(np.abs(b).sum(1) * 0.9 - 0.18, 0, 1) * (0.35 + 0.65 * big) * (0.45 if high is not None else 1.0)
                if high is not None:
                    up = np.maximum(up, np.clip(high * 330 - 0.55, 0, 0.5) * big)
                rim = np.zeros(m.sum(), np.float32)
                if job.get("rubbed") is not None and len(job["rubbed"]):
                    d = cKDTree(job["rubbed"]).query(pos, distance_upper_bound=0.03)[0]
                    rim = np.exp(-(np.minimum(d, 0.03) / 0.0065) ** 2) * (0.35 + 0.65 * paint.noise((atlas.S, atlas.S), 9, 21)[atlas.mask][m]) * np.clip(big * 1.6, 0.35, 1)
                w = np.clip(up + rim * sp.get("rim", 0.9), 0, 1)
                c = c * (1 + w[:, None] * st["wear"] * 1.6) + w[:, None] * st["wear"] * np.array([0.055, 0.042, 0.032])
                r = r - w * st.get("polish", 0.05)
            if sp.get("pattern"):
                c, b, r, mt = PATTERN[sp["pattern"]](sp, c, b, r, pos, old, atlas, m)
                if mt is not None:
                    metal[m, 0] = mt
            c = c * (1 - 0.35 * (1 - shade[m]))
            col[m], xy[m], rough[m, 0], metal[m, 0] = c, b, np.clip(r, 0.12, 1), np.maximum(metal[m, 0], st.get("metal", 0) if not sp.get("pattern") else 0)
    ln = np.linalg.norm(xy, axis=1, keepdims=True)
    xy = xy * np.minimum(1, 0.85 / np.maximum(ln, 1e-6))
    return atlas.whole(col), atlas.whole(xy), atlas.whole(np.hstack([shade, rough, metal]))
