"""Cuts the shell into islands (front and back of head, trunk, each arm, each leg, and the soles) and says how much the form counts where."""
import numpy as np
import bpy
import bmesh
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from near import TOP, UNDER, LEGS, SHOES
import shell

HEAD, TRUNK, ARM_L, ARM_R, LEG_L, LEG_R, SOLE_L, SOLE_R, RIM = 0, 2, 4, 6, 8, 10, 12, 13, 14     # +1 = the back of it; RIM = the frame of glasses


def fewer(pos, tri, want):
    """First rough thinning of the very fine shell; Blender does this quickly."""
    me = bpy.data.meshes.new("s")
    me.vertices.add(len(pos))
    me.vertices.foreach_set("co", pos.astype(np.float32).ravel())
    me.loops.add(3 * len(tri))
    me.loops.foreach_set("vertex_index", tri.astype(np.int32).ravel())
    me.polygons.add(len(tri))
    me.polygons.foreach_set("loop_start", np.arange(0, 3 * len(tri), 3, dtype=np.int32))
    me.update(calc_edges=True)
    ob = bpy.data.objects.new("s", me)
    bpy.context.scene.collection.objects.link(ob)
    m = ob.modifiers.new("d", "DECIMATE")
    m.ratio = min(1.0, want / len(tri))
    m.use_collapse_triangulate = True
    e = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    r = e.to_mesh()
    p = np.empty(3 * len(r.vertices), np.float32)
    r.vertices.foreach_get("co", p)
    r.calc_loop_triangles()
    t = np.empty(3 * len(r.loop_triangles), np.int32)
    r.loop_triangles.foreach_get("vertices", t)
    e.to_mesh_clear()
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return p.reshape(-1, 3).astype(float), t.reshape(-1, 3)


def one_piece(pos, tri):
    """Without crumbs that hang on by a single point."""
    ok = large(tri)
    used, inv = np.unique(tri[ok], return_inverse=True)
    return pos[used], inv.reshape(-1, 3)


def large(tri):
    """Which triangles belong to a large piece. Pieces that only touch along an edge of a third one are not joined."""
    e = np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), 1)
    _, i, n = np.unique(e[:, 0].astype(np.int64) * (tri.max() + 1) + e[:, 1], return_inverse=True, return_counts=True)
    f = np.tile(np.arange(len(tri)), 3)[np.argsort(i.reshape(-1), kind="stable")]
    s = np.cumsum(n) - n
    a, b = f[s[n == 2]], f[s[n == 2] + 1]
    _, l = connected_components(coo_matrix((np.ones(len(a)), (a, b)), (len(tri),) * 2), False)
    return np.bincount(l)[l] > 0.02 * len(tri)


def tidy_cut(tri, gone):
    """What is cut away is one large piece with a smooth rim: no single holes, no single scraps."""
    a, b = sides(tri)
    x = gone.astype(float)
    n = np.maximum(np.bincount(a, minlength=len(tri)) + np.bincount(b, minlength=len(tri)), 1)
    for _ in range(12):
        x = (x + (np.bincount(a, x[b], len(tri)) + np.bincount(b, x[a], len(tri))) / n) / 2
    gone = x > 0.5
    s = gone[a] == gone[b]
    _, l = connected_components(coo_matrix((np.ones(s.sum()), (a[s], b[s])), (len(tri),) * 2), False)
    small = np.bincount(l)[l] < 0.02 * len(tri)
    return gone ^ small


def vote(f, rounds, *v):
    """Every point takes over the mean of its neighbours, some times."""
    d = np.maximum(np.asarray(f.sum(1)).ravel(), 1)[:, None]
    for _ in range(rounds):
        v = [(x + f @ x / d) / 2 for x in v]
    return v


def charts(pos, tri, weight, kind, names, coat):
    m = shell.links(tri, len(pos))
    col = lambda *n: sum(weight[:, names.index(x)] for x in n if x in names)
    groups = np.stack([col("head", "neck_01"), np.zeros(len(pos)),
                       col("upperarm_l", "lowerarm_l", "hand_l"), col("upperarm_r", "lowerarm_r", "hand_r"),
                       col("thigh_l", "calf_l", "foot_l", "ball_l"), col("thigh_r", "calf_r", "foot_r", "ball_r")], 1)
    groups[:, 1] = weight.sum(1) - groups.sum(1)              # all other bones, those of a coat's skirt too, are the trunk
    if (kind == LEGS).any():                                  # a jacket or coat belongs to the trunk, all the way down
        j = (kind == TOP) | (kind == UNDER)
        groups[j, 1] += groups[j, 4] + groups[j, 5]
        groups[j, 4:] = 0
    n = shell.normals(pos, tri)
    groups, = vote(m, 6, groups)
    n, = vote(m, 24, n)
    g = groups.argmax(1)
    back = n[:, 2] < np.where(g == 0, -0.12, 0.0) * np.linalg.norm(n, axis=1)
    c = np.array([HEAD, TRUNK, ARM_L, ARM_R, LEG_L, LEG_R])[g] + back
    flat = shell.normals(pos, tri)
    sole = (flat[:, 1] < -0.8) & (pos[:, 1] < 0.022)
    c[sole] = np.where(pos[sole, 0] > 0, SOLE_L, SOLE_R)
    f = np.array([c[t][np.bincount(np.unique(c[t], return_inverse=True)[1]).argmax()] for t in tri])
    return tidy(tri, f, 0.35, 12)


def sides(tri):
    """Pairs of triangles that share an edge."""
    e = np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), 1)
    k = e[:, 0].astype(np.int64) * (tri.max() + 1) + e[:, 1]
    o = np.argsort(k, kind="stable")
    s = np.nonzero(k[o][1:] == k[o][:-1])[0]
    f = np.tile(np.arange(len(tri)), 3)[o]
    return f[s], f[s + 1]


def tidy(tri, f, share, rounds):
    """No teeth along the lines between islands, and no islets: they go to the neighbour they touch most."""
    a, b = sides(tri)
    n = len(tri)
    for _ in range(rounds):
        v = np.zeros((n, 14))
        np.add.at(v, (a, f[b]), 1)
        np.add.at(v, (b, f[a]), 1)
        v[np.arange(n), f] += 1.0
        f = np.where(v.max(1) >= 2, v.argmax(1), f)
    for _ in range(6):
        s = f[a] == f[b]
        _, l = connected_components(coo_matrix((np.ones(s.sum()), (a[s], b[s])), (n, n)), False)
        size = np.bincount(l)
        largest = np.zeros(14, int)
        for i in range(14):
            if (f == i).any():
                largest[i] = np.bincount(l[f == i]).argmax()
        small = (l != largest[f]) & (size[l] < share * size[largest[f]])
        if not small.any():
            break
        v = np.zeros((l.max() + 1, 14))
        k = small[a] & ~small[b]
        np.add.at(v, (l[a][k], f[b][k]), 1)
        k = small[b] & ~small[a]
        np.add.at(v, (l[b][k], f[a][k]), 1)
        to = np.where(v.max(1) > 0, v.argmax(1), -1)[l]
        f = np.where(small & (to >= 0), to, f)
    return f


def tidy_body(pos, tri, f):
    """The finished body: loose crumbs go, islets join their neighbours."""
    ok = large(tri)
    used, inv = np.unique(tri[ok], return_inverse=True)
    tri = inv.reshape(-1, 3)
    return pos[used], tri, tidy(tri, f[ok], 0.35, 0)


def importance(pos, weight, kind, names, at, under, size):
    """How much the form counts at every point, for one size ("middle", "low", "far")."""
    W = lambda n: weight[:, names.index(n)]
    w = np.ones(len(pos))
    head = np.clip(W("head") + 0.6 * W("neck_01"), 0, 1)
    eye = at["eyes"]
    face = np.exp(-((pos[:, 0] / 0.055) ** 2 + ((pos[:, 1] - eye[1] + 0.03) / 0.075) ** 2 + (np.minimum(pos[:, 2] - eye[2], 0) / 0.045) ** 2))
    a, b = {"middle": (3.5, 16.0), "low": (5.0, 14.0), "far": (9.0, 4.0)}[size]
    w += head * a + face * b
    bend = 0
    for u, v in (("upperarm", "lowerarm"), ("thigh", "calf"), ("clavicle", "upperarm"), ("lowerarm", "hand"), ("calf", "foot")):
        for s in ("_l", "_r"):
            bend = np.maximum(bend, 4 * W(u + s) * W(v + s))
    w += bend * {"middle": 1.5, "low": 1.5, "far": 1.0}[size]
    hand = W("hand_l") + W("hand_r")
    w += hand * {"middle": 3.0, "low": 2.0, "far": 0.5}[size]
    if size == "far":
        w[pos[:, 1] < 0.12] *= 2.5
    else:
        w[pos[:, 1] < 0.03] *= 0.5
    w[under] *= 0.02
    return w
