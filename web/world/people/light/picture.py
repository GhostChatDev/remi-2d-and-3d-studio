"""Lays the islands of the middle body flat into one square picture and asks the dust for every dot of it: colour, tilt, roughness, shade.
The low and the far body use the same picture: each of their points looks up its place on the middle one."""
import numpy as np
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from near import unit, HAIR, TOP, LEGS, SHOES, HAT
import parts
from scipy import ndimage
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

ROOM = {parts.HEAD: 2.9, parts.HEAD + 1: 1.15, parts.TRUNK: 1.2, parts.TRUNK + 1: 0.9, parts.ARM_L + 1: 0.9, parts.ARM_R + 1: 0.9,
        parts.LEG_L: 0.8, parts.LEG_R: 0.8, parts.LEG_L + 1: 0.7, parts.LEG_R + 1: 0.7, parts.SOLE_L: 0.35, parts.SOLE_R: 0.35}


def unfold(pos, tri, chart):
    """A place in the picture for every corner, (T, 3, 2), v from the top."""
    me = bpy.data.meshes.new("u")
    me.from_pydata(pos.tolist(), [], tri.tolist())
    ob = bpy.data.objects.new("u", me)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    for o in bpy.context.view_layer.objects:
        o.select_set(o == ob)
    of = {}
    for i, t in enumerate(tri.tolist()):
        for k in range(3):
            of.setdefault(tuple(sorted((t[k], t[(k + 1) % 3]))), []).append(chart[i])
    for e in me.edges:
        c = of[tuple(sorted(e.vertices))]
        e.use_seam = bool(len(c) == 2 and c[0] != c[1])
    me.uv_layers.new(name="uv")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.unwrap(method="MINIMUM_STRETCH", iterations=30, margin=0.0)
    bpy.ops.object.mode_set(mode="OBJECT")
    uv = np.empty(6 * len(tri), np.float32)
    me.uv_layers[0].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 3, 2)
    real = np.linalg.norm(np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]]), axis=1)
    d1, d2 = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
    signed = d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]
    flat = np.abs(signed)
    a, b = parts.sides(tri)
    ok = chart[a] == chart[b]
    _, l = connected_components(coo_matrix((np.ones(ok.sum()), (a[ok], b[ok])), (len(tri),) * 2), False)
    for i in range(l.max() + 1):                              # every island as large as it is on the body, times its wish
        m = l == i
        k = np.sqrt(real[m].sum() / max(flat[m].sum(), 1e-12))
        r = signed[m] * k * k / np.maximum(real[m], 1e-12)
        r *= np.sign(np.nansum(r * real[m]) or 1.0)
        if not np.isfinite(uv[m]).all() or real[m][(r < 0.15) | (r > 6)].sum() > 0.2 * real[m].sum():
            c = pos[tri[m]]                                   # could not be unfolded: seen straight from its own side
            n = unit(np.cross(c[:, 1] - c[:, 0], c[:, 2] - c[:, 0]).sum(0))
            x = unit(np.cross([0, 1, 0] if abs(n[1]) < 0.9 else [1, 0, 0], n))
            uv[m], k = np.stack([c @ x, c @ np.cross(n, x)], -1), 1.0
            print("  island %d seen straight (%d triangles)" % (chart[m][0], m.sum()), flush=True)
        uv[m] *= k * ROOM.get(int(chart[m][0]), 1.0)
    me.uv_layers[0].data.foreach_set("uv", uv.ravel())
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, rotate_method="CARDINAL", scale=True, margin_method="FRACTION", margin=0.006, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    me.uv_layers[0].data.foreach_get("uv", uv.reshape(-1))
    out = np.empty(6 * len(tri), np.float32)
    me.uv_layers[0].data.foreach_get("uv", out)
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    out = out.reshape(-1, 3, 2).astype(float)
    out[..., 1] = 1 - out[..., 1]
    return out


def free(uv, side):
    """The middle of the largest empty spot of the picture (row, column) and how many dots it reaches."""
    away = ndimage.distance_transform_cdt(np.pad(lay(uv, side)[0] < 0, 1))[1:-1, 1:-1]
    i = np.unravel_index(away.argmax(), away.shape)
    return np.array(i), int(min(away[i], 9))


def bary(p, a, b, c):
    u, v, w = b - a, c - a, p - a
    d00, d01, d11, d20, d21 = (u * u).sum(-1), (u * v).sum(-1), (v * v).sum(-1), (w * u).sum(-1), (w * v).sum(-1)
    d = np.maximum(d00 * d11 - d01 * d01, 1e-18)
    y, z = (d11 * d20 - d01 * d21) / d, (d00 * d21 - d01 * d20) / d
    k = np.clip(np.stack([1 - y - z, y, z], -1), 0, 1)
    return k / k.sum(-1, keepdims=True)


def same_place(pos, tri, chart, pos2, tri2, chart2, uv2):
    """uv for another body from the unfolded one, island by island."""
    out = np.zeros((len(tri), 3, 2))
    for c in np.unique(chart):
        m = np.nonzero(chart == c)[0]
        if c == parts.RIM:
            out[m] = uv2[chart2 == c][0]
            continue
        n = np.nonzero(chart2 == c)[0]
        if len(n) == 0:
            continue
        t = BVHTree.FromPolygons(pos2.tolist(), tri2[n].tolist(), all_triangles=True)
        v = np.unique(tri[m])
        hit = n[[t.find_nearest(Vector(p))[2] for p in pos[v]]]
        q = pos2[tri2[hit]]
        k = bary(pos[v], q[:, 0], q[:, 1], q[:, 2])
        uv = np.zeros((len(pos), 2))
        uv[v] = (uv2[hit] * k[..., None]).sum(1)
        out[m] = uv[tri[m]]
    return out


def lay(uv, side):
    """Which triangle lies on every dot of the picture, and its three shares there."""
    who = np.full((side, side), -1, np.int32)
    k = np.zeros((side, side, 3), np.float32)
    for i, (a, b, c) in enumerate(uv * side - 0.5):
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int).clip(0, side - 1)
        x1, y1 = (np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 1).clip(1, side)
        d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(d) < 1e-9:
            continue
        X, Y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
        v = ((X - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (Y - a[1])) / d
        w = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / d
        m = (v >= -0.003) & (w >= -0.003) & (v + w <= 1.003)
        who[Y[m], X[m]] = i
        k[Y[m], X[m]] = np.stack([1 - v[m] - w[m], v[m], w[m]], 1)
    return who, k


def grow(img, have, steps):
    """Colours run over the edge of the islands, and far away from them everything is a soft mean, so small versions show no seams."""
    img, have = img.astype(np.float32).copy(), have.copy()
    for _ in range(steps):
        s, n = np.zeros_like(img), np.zeros(have.shape, np.float32)
        for d in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            h = np.roll(have, d, (0, 1))
            s += np.roll(img, d, (0, 1)) * h[..., None]
            n += h
        new = ~have & (n > 0)
        img[new] = s[new] / n[new][:, None]
        have |= new
    if (~have).any():
        img[~have] = img[have].mean(0)
    return img


def half(img, w):
    f = lambda a: (a[::2, ::2] + a[1::2, ::2] + a[::2, 1::2] + a[1::2, 1::2])
    s = f(w)
    return f(img * w[..., None]) / np.maximum(s, 1e-6)[..., None], s / 4


def frames(pos, tri, uv, normal):
    """Corner points of the finished body: one for every pair of place and picture place, with the direction the picture runs there."""
    t = tri.reshape(-1)
    u = np.round(uv.reshape(-1, 2) * 65536).astype(np.int64)
    _, first, inv = np.unique(np.column_stack([t, u]), axis=0, return_index=True, return_inverse=True)
    inv = inv.reshape(-1, 3)
    p, n, q = pos[t[first]], normal[t[first]], uv.reshape(-1, 2)[first]
    e1, e2 = pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]]
    d1, d2 = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
    r = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    s = np.where(r < 0, -1.0, 1.0)[:, None]
    T = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) * s
    B = (e2 * d1[:, :1] - e1 * d2[:, :1]) * s               # runs down on the picture
    tt, bb = np.zeros_like(p), np.zeros_like(p)
    for i in range(3):
        np.add.at(tt, inv[:, i], T)
        np.add.at(bb, inv[:, i], B)
    tt = unit(tt - n * (tt * n).sum(1, keepdims=True))
    none = (tt * tt).sum(1) < 0.5                             # no size in the picture (the frame of glasses): any direction along the skin
    tt[none] = unit(np.cross(n[none], np.where(np.abs(n[none][:, 1:2]) < 0.9, [[0.0, 1, 0]], [[1.0, 0, 0]])))
    w = np.where((np.cross(n, tt) * -bb).sum(1) < 0, -1.0, 1.0)
    return {"at": t[first], "pos": p, "normal": n, "uv": q, "tangent": np.column_stack([tt, w]), "tri": inv}


def tilt(fr, who, k, want):
    """The wished directions, written as seen from the body's own soft surface: the picture of bumps for this body.
    Done with the same three directions as in the engine, which are not square to each other where a large triangle bends far."""
    m = who >= 0
    t = fr["tri"][who[m]]
    mix = lambda v: unit((v[t] * k[m][..., None]).sum(1))
    along = fr["tangent"][:, :3]
    B = np.stack([mix(along), mix(np.cross(fr["normal"], along) * fr["tangent"][:, 3:]), mix(fr["normal"])], 2)
    bad = np.abs(np.linalg.det(B)) < 0.05
    B[bad] = np.eye(3)
    v = np.linalg.solve(B, want[m][..., None])[..., 0]
    v[bad] = (0, 0, 1)
    v = unit(v)
    v[:, 2] = np.maximum(v[:, 2], 0.2)
    out = np.zeros(want.shape, np.float32)
    out[..., 2] = 1
    out[m] = unit(v)
    return out
