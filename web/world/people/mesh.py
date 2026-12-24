"""Work on triangles: make them fewer, carry values over, smooth normals, soft shade, pack pictures, paint into pictures.

Blender (as a Python module) is used only as a tool here: to make triangles fewer and to look up nearest places.
"""
import math
import numpy as np
import bpy
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree


class Part:
    """One piece of a person: points, triangles, a uv for every corner, bone weights and face shapes for every point."""

    def __init__(self, name, pos, tri, uv, weight, shapes=None, normal=None, zone=None):
        self.name = name
        self.pos = np.asarray(pos, float)
        self.tri = np.asarray(tri, int)
        self.uv = np.asarray(uv, float)            # (T, 3, 2), v from the top
        self.weight = weight                        # (V, bones)
        self.shapes = shapes or {}
        self.zone = np.zeros(len(self.tri), int) if zone is None else np.asarray(zone, int)
        self.normal = smooth(self.pos, self.tri) if normal is None else normal
        self.shape_normal = {}

    def keep(self, mask):
        """Only these triangles, and only the points they use."""
        t = self.tri[mask]
        used = np.unique(t)
        new = np.full(len(self.pos), -1)
        new[used] = np.arange(len(used))
        p = Part(self.name, self.pos[used], new[t], self.uv[mask], self.weight[used], {k: v[used] for k, v in self.shapes.items()}, self.normal[used], self.zone[mask])
        return p


def pieces(p):
    """For every triangle the number of the loose piece it belongs to; points at one place count as one."""
    _, same = np.unique(np.round(p.pos * 20000).astype(int), axis=0, return_inverse=True)
    t = same.reshape(-1)[p.tri]
    low = np.arange(t.max() + 1)
    while True:
        new = low.copy()
        np.minimum.at(new, t.reshape(-1), np.repeat(low[t].min(1), 3))
        new = new[new]
        if (new == low).all():
            return low[t[:, 0]]
        low = new


def join(name, parts):
    pos, tri, uv, w, n, z, at = [], [], [], [], [], [], 0
    keys = sorted({k for p in parts for k in p.shapes})
    sh = {k: [] for k in keys}
    for p in parts:
        pos.append(p.pos), tri.append(p.tri + at), uv.append(p.uv), w.append(p.weight), n.append(p.normal), z.append(p.zone)
        for k in keys:
            sh[k].append(p.shapes.get(k, np.zeros_like(p.pos)))
        at += len(p.pos)
    return Part(name, np.vstack(pos), np.vstack(tri), np.concatenate(uv), np.vstack(w), {k: np.vstack(v) for k, v in sh.items()}, np.vstack(n), np.concatenate(z))


def flat_size(uv):
    """Twice the area of each triangle on the picture."""
    a, b = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
    return np.abs(a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0])


def smooth(pos, tri):
    """One soft normal per place in space, weighted by the angle of each triangle there."""
    key = np.round(pos * 20000).astype(np.int64)
    _, same = np.unique(key, axis=0, return_inverse=True)
    same = same.reshape(-1)
    a, b, c = pos[tri[:, 0]], pos[tri[:, 1]], pos[tri[:, 2]]
    face = np.cross(b - a, c - a)
    face /= np.maximum(np.linalg.norm(face, axis=1, keepdims=True), 1e-12)
    out = np.zeros((same.max() + 1, 3))
    for i, (p, q, r) in enumerate(((a, b, c), (b, c, a), (c, a, b))):
        u, v = q - p, r - p
        cs = (u * v).sum(1) / np.maximum(np.linalg.norm(u, axis=1) * np.linalg.norm(v, axis=1), 1e-12)
        np.add.at(out, same[tri[:, i]], face * np.arccos(np.clip(cs, -1, 1))[:, None])
    out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)
    return out[same]


def tree(pos, tri):
    return BVHTree.FromPolygons([tuple(p) for p in pos], [tuple(t) for t in tri.tolist()], all_triangles=True)


def bary(p, a, b, c):
    u, v, w = b - a, c - a, p - a
    d00, d01, d11, d20, d21 = (u * u).sum(-1), (u * v).sum(-1), (v * v).sum(-1), (w * u).sum(-1), (w * v).sum(-1)
    d = d00 * d11 - d01 * d01
    d = np.where(np.abs(d) < 1e-18, 1e-18, d)
    y = (d11 * d20 - d01 * d21) / d
    z = (d00 * d21 - d01 * d20) / d
    k = np.clip(np.stack([1 - y - z, y, z], -1), 0, 1)
    return k / k.sum(-1, keepdims=True)


def fewer(p, share, spare=None, pull=1.0):
    """Fewer triangles. spare: one number per point, 1 = thin out first, 0 = leave alone.
    pull: how much spare counts against the form. At 1 the form hardly counts and small things (ears, fingers) go first.
    Weights, normals and face shapes are looked up again on the full piece, so nothing is lost in between."""
    if share >= 0.999:
        return p
    me = bpy.data.meshes.new("p")
    me.from_pydata([tuple(x) for x in p.pos], [], p.tri.tolist())
    uv = me.uv_layers.new(name="uv")
    uv.data.foreach_set("uv", p.uv.reshape(-1).astype(np.float32))
    zone = me.attributes.new("zone", "INT", "FACE")
    zone.data.foreach_set("value", p.zone.astype(np.int32))
    ob = bpy.data.objects.new("p", me)
    bpy.context.scene.collection.objects.link(ob)
    # points that lie at one place are welded first, else seams would tear
    bm = bmesh.new()
    bm.from_mesh(me)
    dl = bm.verts.layers.deform.verify()
    if spare is not None:
        ob.vertex_groups.new(name="spare")
        bm.verts.ensure_lookup_table()
        for i, v in enumerate(bm.verts):
            v[dl][0] = float(spare[i])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bm.to_mesh(me)
    bm.free()
    m = ob.modifiers.new("d", "DECIMATE")
    m.ratio = share
    m.use_collapse_triangulate = True
    if spare is not None:
        m.vertex_group = "spare"
        m.vertex_group_factor = pull
    dg = bpy.context.evaluated_depsgraph_get()
    e = ob.evaluated_get(dg)
    r = e.to_mesh()
    r.calc_loop_triangles()
    n = len(r.vertices)
    pos = np.empty(n * 3, np.float32)
    r.vertices.foreach_get("co", pos)
    pos = pos.reshape(-1, 3).astype(float)
    tri = np.array([t.vertices[:] for t in r.loop_triangles], int)
    loops = np.array([t.loops[:] for t in r.loop_triangles], int)
    luv = np.empty(len(r.loops) * 2, np.float32)
    r.uv_layers[0].data.foreach_get("uv", luv)
    nuv = luv.reshape(-1, 2)[loops].astype(float)
    pz = np.empty(len(r.polygons), np.int32)
    r.attributes["zone"].data.foreach_get("value", pz)
    zone = pz[np.array([t.polygon_index for t in r.loop_triangles], int)]
    e.to_mesh_clear()
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return carry(p, Part(p.name, pos, tri, nuv, np.zeros((n, p.weight.shape[1])), zone=zone))


def carry(old, new):
    """Weights, normals and face shapes for new points, from the nearest place on the old piece."""
    t = tree(old.pos, old.tri)
    hit = np.array([t.find_nearest(Vector(q))[2] for q in new.pos], int)
    c = old.tri[hit]
    k = bary(new.pos, old.pos[c[:, 0]], old.pos[c[:, 1]], old.pos[c[:, 2]])[..., None]
    mix = lambda v: (v[c] * k).sum(1)
    new.weight = mix(old.weight)
    n = mix(old.normal)
    new.normal = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    new.shapes = {s: mix(d) for s, d in old.shapes.items()}
    return new


def shade(parts, rays=40, far=0.45, seed=3):
    """Soft shade for every point of every piece: how much open sky it sees between its neighbours. 1 = all."""
    t = tree(np.vstack([p.pos for p in parts]), np.vstack([p.tri + o for p, o in zip(parts, np.cumsum([0] + [len(q.pos) for q in parts[:-1]]))]))
    g = np.random.default_rng(seed)
    u = (np.arange(rays) + 0.5) / rays
    ph = np.arange(rays) * 2.399963
    lay = np.stack([np.sqrt(u) * np.cos(ph), np.sqrt(u) * np.sin(ph), np.sqrt(1 - u)], 1)
    out = []
    for p in parts:
        a = np.ones(len(p.pos))
        for i, (q, n) in enumerate(zip(p.pos, p.normal)):
            s = np.array([0, 1.0, 0]) if abs(n[1]) < 0.9 else np.array([1.0, 0, 0])
            x = np.cross(s, n)
            x /= max(np.linalg.norm(x), 1e-9)
            y = np.cross(n, x)
            d = lay @ np.stack([x, y, n])
            o = Vector(q + n * 0.0015)
            b = 0.0
            for r in d:
                h = t.ray_cast(o, Vector(r), far)
                if h[0] is not None:
                    b += 1.0 - 0.6 * h[3] / far
            a[i] = 1.0 - b / rays
        out.append(np.clip(a, 0, 1))
    return out


# --- packing ---------------------------------------------------------------------------------------------------------

def islands(uv):
    """Which triangles hang together on the picture. Returns one number per triangle."""
    key = np.round(uv.reshape(-1, 2) * 8192).astype(np.int64)
    _, ids = np.unique(key, axis=0, return_inverse=True)
    ids = ids.reshape(-1, 3)
    up = np.arange(ids.max() + 1)

    def root(i):
        while up[i] != i:
            up[i] = up[up[i]]
            i = up[i]
        return i
    for a, b, c in ids:
        r = root(a)
        up[root(b)] = r
        up[root(c)] = r
    r = np.array([root(i) for i in ids[:, 0]])
    return np.unique(r, return_inverse=True)[1].reshape(-1)


def pack(pieces, side, gap=3):
    """pieces: list of (pos corners (T,3,3), uv (T,3,2), wish). Every island gets room by its true size on the body times wish.
    Returns new uv lists in 0..1. Islands are never turned, so bumps keep their direction."""
    boxes = []
    for i, (p, uv, wish) in enumerate(pieces):
        isl = islands(uv)
        for k in range(isl.max() + 1):
            m = np.nonzero(isl == k)[0]
            q = uv[m]
            lo, hi = q.reshape(-1, 2).min(0), q.reshape(-1, 2).max(0)
            real = np.linalg.norm(np.cross(p[m, 1] - p[m, 0], p[m, 2] - p[m, 0]), axis=1).sum() / 2
            flat = flat_size(q).sum() / 2
            w = wish[m].mean() if isinstance(wish, np.ndarray) else wish
            boxes.append([i, m, lo, hi - lo, math.sqrt(max(real, 1e-8) / max(flat, 1e-10)) * w])

    def attempt(scale):
        rects = []
        for b in boxes:
            wh = np.ceil(b[3] * b[4] * scale).astype(int) + 2 * gap
            rects.append((max(int(wh[0]), 2 * gap + 2), max(int(wh[1]), 2 * gap + 2)))
        order = sorted(range(len(rects)), key=lambda j: -max(rects[j]) * 4 - min(rects[j]))
        free = [(0, 0, side, side)]
        put = {}
        for j in order:
            w, h = rects[j]
            best = None
            for (x, y, fw, fh) in free:
                if w <= fw and h <= fh:
                    s = (min(fw - w, fh - h), max(fw - w, fh - h), x, y)
                    if best is None or s < best:
                        best = s
            if best is None:
                return None
            x, y = best[2], best[3]
            put[j] = (x, y, w, h)
            nf = []
            for (fx, fy, fw, fh) in free:
                if x >= fx + fw or x + w <= fx or y >= fy + fh or y + h <= fy:
                    nf.append((fx, fy, fw, fh))
                    continue
                if x > fx: nf.append((fx, fy, x - fx, fh))
                if x + w < fx + fw: nf.append((x + w, fy, fx + fw - x - w, fh))
                if y > fy: nf.append((fx, fy, fw, y - fy))
                if y + h < fy + fh: nf.append((fx, y + h, fw, fy + fh - y - h))
            free = [r for a, r in enumerate(nf) if not any(a != b and r[0] >= s[0] and r[1] >= s[1] and r[0] + r[2] <= s[0] + s[2] and r[1] + r[3] <= s[1] + s[3] and (r != s or a > b) for b, s in enumerate(nf))]
        return put
    lo, hi = 1.0, 8000.0
    for _ in range(22):
        mid = (lo + hi) / 2
        if attempt(mid) is None: hi = mid
        else: lo = mid
    put = attempt(lo)
    out = [np.zeros_like(uv) for _, uv, _ in pieces]
    for j, (x, y, w, h) in put.items():
        i, m, o, wh, k = boxes[j]
        s = np.array([(w - 2 * gap) , (h - 2 * gap)]) / np.maximum(wh, 1e-9)
        out[i][m] = ((pieces[i][1][m] - o) * s + np.array([x + gap, y + gap])) / side
    return out, lo


def lay(uv, side):
    """Paints triangle numbers into a square picture. Returns (triangle or -1, three shares) for every dot."""
    who = np.full((side, side), -1, np.int32)
    k = np.zeros((side, side, 3), np.float32)
    q = uv * side - 0.5
    for i, (a, b, c) in enumerate(q):
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int)
        x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 1
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, side), min(y1, side)
        d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(d) < 1e-9 or x1 <= x0 or y1 <= y0:
            continue
        X, Y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
        v = ((X - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (Y - a[1])) / d
        w = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / d
        u = 1 - v - w
        m = (u >= -0.002) & (v >= -0.002) & (w >= -0.002)
        yy, xx = Y[m], X[m]
        who[yy, xx] = i
        k[yy, xx] = np.stack([u[m], v[m], w[m]], 1)
    return who, k


def spread(img, mask, steps=10):
    """Lets colours run over the edge of the islands, so that small versions of the picture show no seams."""
    img = img.astype(np.float32).copy()
    have = mask.copy()
    for _ in range(steps):
        s = np.zeros_like(img)
        n = np.zeros(have.shape, np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            h = np.roll(have, (dy, dx), (0, 1))
            s += np.roll(img, (dy, dx), (0, 1)) * h[..., None]
            n += h
        new = ~have & (n > 0)
        img[new] = s[new] / n[new][:, None]
        have |= new
    if (~have).any() and have.any():
        img[~have] = img[have].mean(0)
    return img


def look_up(img, uv, wrap=False):
    """Colour of a picture at many places, mixed from the four nearest dots. img is float (h, w, c)."""
    h, w = img.shape[:2]
    x, y = uv[..., 0] * w - 0.5, uv[..., 1] * h - 0.5
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = (x - x0)[..., None].astype(np.float32), (y - y0)[..., None].astype(np.float32)
    if wrap:
        f = lambda a, b: img[b % h, a % w]
    else:
        f = lambda a, b: img[np.clip(b, 0, h - 1), np.clip(a, 0, w - 1)]
    return (f(x0, y0) * (1 - fx) + f(x0 + 1, y0) * fx) * (1 - fy) + (f(x0, y0 + 1) * (1 - fx) + f(x0 + 1, y0 + 1) * fx) * fy


def tangents(pos, uv, normal):
    """For every triangle: which way the picture's u and v run on the body."""
    e1, e2 = pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0]
    d1, d2 = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
    r = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    r = np.where(np.abs(r) < 1e-14, 1e-14, r)[:, None]
    t = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / r
    b = (e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) / r
    return t / np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-12), b / np.maximum(np.linalg.norm(b, axis=1, keepdims=True), 1e-12)
