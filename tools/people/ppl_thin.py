"""Takes points out of a net and leaves the rest where they are, so skin weights, pictures and face shapes stay true.

    faces, corner_uv = thin(poses, faces, corner_uv, want=9000, care=per point, keep=points)
`poses`: the same points in several shapes [k, n, 3]; a point goes only if it is missed in none of them (open and closed hand, open and shut eye).
"""
import heapq
import os

import numpy as np

import ppl_data


def thin(poses, faces, uv, want, care=None, keep=()):
    poses = np.asarray(poses, float)
    many, n = poses.shape[0], poses.shape[1]
    care = np.ones(n) if care is None else care
    faces = [list(f) for f in faces]
    uv = [list(f) for f in uv]
    alive = [True] * len(faces)
    around = [set() for _ in range(n)]
    f = np.asarray(faces)
    quad = np.zeros((n, many, 4, 4))
    for k in range(many):                                # planes of the faces, weighed by their size
        p = poses[k]
        c = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
        size = np.linalg.norm(c, axis=1)
        m = c / np.maximum(size, 1e-15)[:, None]
        plane = np.concatenate([m, -(m * p[f[:, 0]]).sum(1, keepdims=True)], 1)
        q = plane[:, :, None] * plane[:, None, :] * size[:, None, None]
        for i in range(3):
            np.add.at(quad[:, k], f[:, i], q)
    for i, face in enumerate(faces):
        for v in face:
            around[v].add(i)
    names = [set() for _ in range(n)]                    # picture places of a point: two at a seam
    for face, w in zip(faces, uv):
        for v, t in zip(face, w):
            names[v].add(t)
    edge_uses = {}
    for face in faces:
        for a, b in ((0, 1), (1, 2), (2, 0)):
            e = (min(face[a], face[b]), max(face[a], face[b]))
            edge_uses[e] = edge_uses.get(e, 0) + 1
    fixed = np.zeros(n, bool)
    fixed[list(keep)] = True
    for (a, b), c in edge_uses.items():
        if c != 2:                                       # an open edge keeps its shape
            fixed[a] = fixed[b] = True
    ones = np.ones((many, n, 4))
    ones[:, :, :3] = poses
    version = [0] * n

    def cost(u, v):
        q = quad[u] + quad[v]
        x = ones[:, v]
        off = np.einsum("ki,kij,kj->k", x, q, x).max()
        way = ((poses[:, u] - poses[:, v]) ** 2).sum(1).max()
        return (max(off, 0.0) + 2e-4 * way * way) * care[u]

    def near(v):
        out = set()
        for i in around[v]:
            out.update(faces[i])
        out.discard(v)
        return out

    heap = []

    def push(u):
        if fixed[u] or not around[u]:
            return
        for v in near(u):
            if len(names[u]) > 1 and len(names[v]) < 2:  # a point of a seam goes along the seam only
                continue
            heapq.heappush(heap, (cost(u, v), u, v, version[u], version[v]))
    for u in range(n):
        push(u)
    left = len(faces)
    while left > want and heap:
        c, u, v, vu, vv = heapq.heappop(heap)
        if version[u] != vu or version[v] != vv or not around[u]:
            continue
        both = around[u] & around[v]
        if len(both) != 2 or len(near(u) & near(v)) != 2:
            continue
        way = {}
        for i in both:
            way[uv[i][faces[i].index(u)]] = uv[i][faces[i].index(v)]
        rest = around[u] - both
        if any(uv[i][faces[i].index(u)] not in way for i in rest):
            continue
        ok = True
        for i in rest:                                   # no face may turn over, in any of the poses
            a = [faces[i][k] for k in range(3)]
            b = [v if x == u else x for x in a]
            pa, pb = poses[:, a], poses[:, b]
            na = np.cross(pa[:, 1] - pa[:, 0], pa[:, 2] - pa[:, 0])
            nb = np.cross(pb[:, 1] - pb[:, 0], pb[:, 2] - pb[:, 0])
            la, lb = np.sqrt((na * na).sum(1)), np.sqrt((nb * nb).sum(1))
            if ((na * nb).sum(1) < 0.35 * la * lb).any() or (lb < 1e-9).any():
                ok = False
                break
        if not ok:
            continue
        for i in both:
            alive[i] = False
            for x in faces[i]:
                around[x].discard(i)
        left -= len(both)
        for i in rest:
            k = faces[i].index(u)
            uv[i][k] = way[uv[i][k]]
            faces[i][k] = v
            around[v].add(i)
        around[u] = set()
        quad[v] += quad[u]
        version[v] += 1
        for x in near(v):
            version[x] += 1
        push(v)
        for x in near(v):
            push(x)
    some = [i for i in range(len(faces)) if alive[i]]
    return np.array([faces[i] for i in some]), np.array([uv[i] for i in some])


def common(name, want, make):
    """A thin net that everybody shares, made once: `make()` -> poses, faces, corner uv, care."""
    keep = os.path.join(ppl_data.home(), "%s_%d.npz" % (name, want))
    if os.path.exists(keep):
        z = np.load(keep)
        return z["tris"], z["uv"]
    poses, faces, uv, care = make()
    tris, corner = thin(poses, faces, uv, want, care)
    np.savez(keep, tris=tris, uv=corner)
    return tris, corner
