"""Takes triangles away until a wished number is left, always the one that changes the form least.
Faces carry the number of their island (a part of the picture); the lines between islands stay clean lines, so one picture fits all sizes."""
import heapq
import numpy as np


def _best(q, a, b, len2, w):
    """The place that fits all flats collected in q best, held a little by the middle of the edge."""
    k = 0.002 * w + 1e-12
    mx, my, mz = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2
    xx, xy, xz, xd, yy, yz, yd, zz, zd, dd = q
    A, B, C, D, E, F = xx + k, xy, xz, yy + k, yz, zz + k
    x, y, z = k * mx - xd, k * my - yd, k * mz - zd
    c0, c1, c2 = D * F - E * E, C * E - B * F, B * E - C * D
    det = A * c0 + B * c1 + C * c2
    if abs(det) > 1e-30:
        px = (c0 * x + c1 * y + c2 * z) / det
        py = (c1 * x + (A * F - C * C) * y + (B * C - A * E) * z) / det
        pz = (c2 * x + (B * C - A * E) * y + (A * D - B * B) * z) / det
        if (px - mx) ** 2 + (py - my) ** 2 + (pz - mz) ** 2 < len2:
            return (px, py, pz)
    return (mx, my, mz)


def _cost(q, p):
    x, y, z = p
    xx, xy, xz, xd, yy, yz, yd, zz, zd, dd = q
    return x * (xx * x + 2 * (xy * y + xz * z + xd)) + y * (yy * y + 2 * (yz * z + yd)) + z * (zz * z + 2 * zd) + dd


def thin(pos, tri, chart, weight, want, seam=1.0, rim=6.0, round_=0.004, fold=0.15):
    """weight: how much the form counts at each point. seam, rim: how firmly island lines and open rims stay.
    round_: how much long edges cost, keeps triangles well shaped. Returns new pos, tri, chart."""
    P = [tuple(p) for p in pos.tolist()]
    T = [list(t) for t in tri.tolist()]
    C = chart.tolist()
    n = len(P)
    a, b, c = pos[tri[:, 0]], pos[tri[:, 1]], pos[tri[:, 2]]
    N = np.cross(b - a, c - a)
    L = np.maximum(np.linalg.norm(N, axis=1), 1e-14)
    N /= L[:, None]
    area = L / 2
    fw = weight[tri].mean(1)

    def flats(nn, d, w):
        x, y, z = nn.T
        return np.stack([x * x, x * y, x * z, x * d, y * y, y * z, y * d, z * z, z * d, d * d], 1) * w[:, None]
    Q = np.zeros((n, 10))
    k = flats(N, -(N * a).sum(1), area * fw)
    for i in range(3):
        np.add.at(Q, tri[:, i], k)
    e = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]])
    f = np.tile(np.arange(len(tri)), 3)
    key = np.sort(e, 1)
    key = key[:, 0].astype(np.int64) * n + key[:, 1]
    o = np.argsort(key, kind="stable")
    ks, first, cnt = np.unique(key[o], return_index=True, return_counts=True)
    f1 = f[o[first]]
    f2 = np.where(cnt > 1, f[o[np.minimum(first + 1, len(o) - 1)]], -1)
    lone = cnt == 1
    line = ~lone & (chart[f1] != chart[f2])
    for m, strong in ((lone, rim), (line, seam)):
        i = np.nonzero(m)[0]
        u, v = ks[i] // n, ks[i] % n
        d = pos[v] - pos[u]
        for ff in ((f1[i],) if m is lone else (f1[i], f2[i])):
            w = np.cross(d, N[ff])
            l = np.maximum(np.linalg.norm(w, axis=1), 1e-12)
            w /= l[:, None]
            kk = flats(w, -(w * pos[u]).sum(1), l * l * strong * fw[ff])
            np.add.at(Q, u, kk)
            np.add.at(Q, v, kk)
    W = np.zeros(n)
    for i in range(3):
        np.add.at(W, tri[:, i], area * fw / 3)
    Q = [tuple(q) for q in Q.tolist()]
    W = W.tolist()
    F = [set() for _ in range(n)]                 # faces round every point
    for i, t in enumerate(T):
        for x in t:
            F[x].add(i)
    open_ = [False] * n
    for x in np.unique(np.concatenate([ks[lone] // n, ks[lone] % n])).tolist():
        open_[x] = True
    stamp = [0] * n
    heap = []

    def around(u):
        s = set()
        for i in F[u]:
            s.update(T[i])
        s.discard(u)
        return s

    def ends(u):
        s = {C[i] for i in F[u]}
        if open_[u]:
            s.add(-1)
        return s

    def offer(u, v):
        A, B = P[u], P[v]
        cu, cv = ends(u), ends(v)
        shared = F[u] & F[v]
        if not shared:
            return
        if len(cu) > 1 and len(cv) > 1:
            border = len(shared) == 1 or len({C[i] for i in shared}) > 1
            if not border or not (cu <= cv or cv <= cu):
                return
        q = tuple(x + y for x, y in zip(Q[u], Q[v]))
        l2 = (A[0] - B[0]) ** 2 + (A[1] - B[1]) ** 2 + (A[2] - B[2]) ** 2
        w = W[u] + W[v]
        if len(cu) > 2 and len(cv) > 2:
            return
        if len(cu) > 2 or (len(cu) > 1 and len(cv) == 1):
            p = A
        elif len(cv) > 2 or (len(cv) > 1 and len(cu) == 1):
            p = B
        else:
            p = _best(q, A, B, l2, w)
        heapq.heappush(heap, (max(_cost(q, p), 0.0) + round_ * round_ * l2 * w, u, v, stamp[u], stamp[v], p))

    for u, v in zip((ks // n).tolist(), (ks % n).tolist()):
        offer(u, v)
    left = len(T)
    while left > want and heap:
        cost, u, v, su, sv, p = heapq.heappop(heap)
        if stamp[u] != su or stamp[v] != sv or not F[u] or not F[v]:
            continue
        shared = F[u] & F[v]
        nu, nv = around(u), around(v)
        if len(nu & nv) != len(shared) or len(shared) == 0 or len(nu | nv) < 5:
            continue
        bad = False
        for x, y in ((u, v), (v, u)):
            for i in F[x]:
                if i in shared:
                    continue
                t = T[i]
                j = t.index(x)
                q, r = P[t[(j + 1) % 3]], P[t[(j + 2) % 3]]
                o_ = P[x]
                ax, ay, az, bx, by, bz = q[0] - o_[0], q[1] - o_[1], q[2] - o_[2], r[0] - o_[0], r[1] - o_[1], r[2] - o_[2]
                m1 = (ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx)
                ax, ay, az, bx, by, bz = q[0] - p[0], q[1] - p[1], q[2] - p[2], r[0] - p[0], r[1] - p[1], r[2] - p[2]
                m2 = (ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx)
                l1, l2 = m1[0] ** 2 + m1[1] ** 2 + m1[2] ** 2, m2[0] ** 2 + m2[1] ** 2 + m2[2] ** 2
                g = m1[0] * m2[0] + m1[1] * m2[1] + m1[2] * m2[2]
                cx = r[0] - q[0], r[1] - q[1], r[2] - q[2]
                longest = max(ax * ax + ay * ay + az * az, bx * bx + by * by + bz * bz, cx[0] ** 2 + cx[1] ** 2 + cx[2] ** 2)
                if g <= fold * (l1 * l2) ** 0.5 or l2 < 0.004 * longest * longest:
                    bad = True
                    break
            if bad:
                break
        if bad:
            continue
        for i in shared:
            for x in T[i]:
                F[x].discard(i)
            T[i] = None
        left -= len(shared)
        for i in F[v]:
            t = T[i]
            t[t.index(v)] = u
            F[u].add(i)
        F[v] = set()
        P[u] = p
        Q[u] = tuple(x + y for x, y in zip(Q[u], Q[v]))
        W[u] += W[v]
        open_[u] = open_[u] or open_[v]
        stamp[u] += 1
        stamp[v] += 1
        for x in around(u):
            offer(u, x)
    keep = [i for i, t in enumerate(T) if t is not None]
    t = np.array([T[i] for i in keep])
    keep = np.array(keep)
    # two triangles back to back are a fin without any thickness
    _, l, c = np.unique(np.sort(t, 1), axis=0, return_inverse=True, return_counts=True)
    once = c[l.reshape(-1)] == 1
    t, keep = t[once], keep[once]
    used, inv = np.unique(t, return_inverse=True)
    return np.array(P)[used], inv.reshape(-1, 3), np.array(C)[keep]
