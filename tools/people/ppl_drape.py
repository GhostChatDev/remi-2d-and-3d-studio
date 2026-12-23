"""Cloth that has really hung on the body: a net of points and threads falls onto the skin once, when the person is made, and stays as it fell.
So folds stand where cloth pulls, nothing is wound or torn, and every hem is one clean line. In the game it is only a skinned mesh.

    x = fall(p, tris, skin, normal, rest=..., pin=..., off=...)
"""
import numpy as np

from ppl_body import normals

unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def finer(p, tris, times=1):
    """Every triangle into four."""
    for _ in range(times):
        e = np.sort(np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]]), 1)
        u, back = np.unique(e, axis=0, return_inverse=True)
        back = back.reshape(-1)
        m = len(tris)
        ab, bc, ca = (len(p) + back[k * m:(k + 1) * m] for k in range(3))
        a, b, c = tris.T
        p = np.concatenate([p, (p[u[:, 0]] + p[u[:, 1]]) / 2])
        tris = np.concatenate([np.stack(t, 1) for t in ((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca))])
    return p, tris


def edges(tris):
    e = np.sort(np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]]), 1)
    return np.unique(e, axis=0)


def across(tris):
    """Pairs of points on both sides of an edge: they keep the cloth from folding like paper."""
    e = np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]])
    far = np.concatenate([tris[:, 2], tris[:, 0], tris[:, 1]])
    key = np.sort(e, 1)
    order = np.lexsort((key[:, 1], key[:, 0]))
    key, far = key[order], far[order]
    same = (key[1:] == key[:-1]).all(1)
    return np.stack([far[:-1][same], far[1:][same]], 1)


def nearest(q, points, k, cell=0.09, margin=0.05):
    """The k nearest of `points` for each q. Looks box by box; only who finds too little nearby asks everybody."""
    out = np.empty((len(q), k), int)
    box = np.floor(q / cell).astype(np.int64)
    code = (box[:, 0] + 500) * 1000000 + (box[:, 1] + 500) * 1000 + box[:, 2] + 500
    order = np.argsort(code, kind="stable")
    cuts = np.flatnonzero(np.diff(code[order])) + 1
    rank = np.argsort(points[:, 1], kind="stable")       # a slice of height first: cheap
    high = points[rank, 1]
    for some in np.split(order, cuts):
        a = q[some]
        wide = margin
        while True:
            lo, hi = a.min(0) - wide, a.max(0) + wide
            i = rank[np.searchsorted(high, lo[1]):np.searchsorted(high, hi[1])] if wide < 9 else rank
            if wide < 9:
                c = points[i]
                i = i[(c[:, 0] > lo[0]) & (c[:, 0] < hi[0]) & (c[:, 2] > lo[2]) & (c[:, 2] < hi[2])]
            if len(i) > k:
                far = ((a[:, None] - points[i][None]) ** 2).sum(2) if len(a) * len(i) < 4000000 else (a ** 2).sum(1)[:, None] - 2 * a @ points[i].T + (points[i] ** 2).sum(1)[None]
                best = np.argpartition(far, k, axis=1)[:, :k]
                if wide >= 9 or np.take_along_axis(far, best, 1).max() <= wide * wide:
                    out[some] = i[best]
                    break
            wide = wide * 2 if wide < 0.4 else 9
    return out


def borrow(q, points, weight, k=6):
    """Skin weights for points near the skin: those of the nearest places."""
    i = nearest(q, points, k)
    d = np.linalg.norm(points[i] - q[:, None], axis=2)
    s = 1.0 / (d + 0.004) ** 2
    s /= s.sum(1, keepdims=True)
    return np.einsum("nk,nkb->nb", s, weight[i])


def even(v, tris, rounds=2, much=0.5, hold=None):
    e = edges(tris)
    a, b = np.concatenate([e, e[:, ::-1]]).T
    count = np.maximum(np.bincount(a, minlength=len(v)), 1)[:, None]
    for _ in range(rounds):
        m = np.stack([np.bincount(a, v[b, k], len(v)) for k in range(v.shape[1])], 1) / count
        n = v * (1 - much) + m * much
        v = n if hold is None else np.where(hold[:, None], v, n)
    return v


def fall(p, tris, skin, normal, rest=None, pin=None, off=0.004, steps=150, rounds=10, bend=0.10, weight=9.8, grip=0.55, extra=None, seed=3, wave=0.002):
    """p: where the cloth starts; rest(p, e) -> the length of each thread; pin: points that do not move; off: distance to the skin, one or per point;
    extra(x) -> x: what else must hold after each round."""
    import hashlib, os
    import ppl_data
    e, f = edges(tris), across(tris)
    long = np.linalg.norm(p[e[:, 1]] - p[e[:, 0]], axis=1) if rest is None else rest(p, e)
    code = hashlib.sha1(b"".join(np.ascontiguousarray(np.round(np.asarray(v, float), 5)).tobytes() for v in (p, tris, long, 0 if pin is None else pin, off, np.array([steps, rounds, bend, weight, grip, seed, wave]))) + (b"" if extra is None else np.round(extra(p.copy() - 0.05), 5).tobytes())).hexdigest()[:16]
    keep = os.path.join(ppl_data.home(), "fall_%s.npy" % code)      # cloth that has fallen before stays where it is
    if os.path.exists(keep):
        return np.load(keep)
    side = 0.16
    some = ((skin > p.min(0) - [side, 0.6, side]) & (skin < p.max(0) + side)).all(1)
    skin, normal = skin[some], normal[some]
    x = p.copy()
    chance = np.random.default_rng(seed)
    longf = np.linalg.norm(p[f[:, 1]] - p[f[:, 0]], axis=1) * (1.0 if rest is None else 1.02)
    n = len(p)
    pin = np.zeros(n, bool) if pin is None else pin
    share = np.where(pin, 0.0, 1.0)
    count = np.maximum(np.bincount(np.concatenate([e[:, 0], e[:, 1]]), minlength=n), 1)[:, None]
    countf = np.maximum(np.bincount(np.concatenate([f[:, 0], f[:, 1]]), minlength=n), 1)[:, None]
    off = np.broadcast_to(off, n)
    x = x + chance.normal(0, wave, x.shape) * share[:, None]
    was = x.copy()
    sq = np.zeros((n, 1), int)

    def pull(x, e, long, count, much):
        d = x[e[:, 1]] - x[e[:, 0]]
        l = np.maximum(np.linalg.norm(d, axis=1), 1e-9)
        m = d * (0.5 * much * (l - long) / l)[:, None]
        s = share[e].sum(1)
        m *= np.where(s > 0, 2.0 / np.maximum(s, 1e-9), 0)[:, None]
        out = np.stack([np.bincount(e[:, 0], m[:, k] * share[e[:, 0]], n) - np.bincount(e[:, 1], m[:, k] * share[e[:, 1]], n) for k in range(3)], 1)
        return x + out / count * 1.6
    near = nearest(x, skin, 10)
    for s in range(steps):
        if s and s % 12 == 0:
            near = nearest(x, skin, 10)
        v = (x - was) * 0.965
        was = x
        x = x + (v + np.array([0, -weight, 0]) / 3600.0) * share[:, None]
        for r in range(rounds):
            x = pull(x, e, long, count, 1.0)
            if bend:
                x = pull(x, f, longf, countf, bend)
            if extra is not None and r % 3 == 2:
                x = extra(x)
        # the skin: the mean plane of the three nearest places
        d = x[:, None] - skin[near]
        far = (d ** 2).sum(2)
        best = np.argpartition(far, 3, axis=1)[:, :3]
        i = np.take_along_axis(near, best, 1)
        w = 1.0 / (np.take_along_axis(far, best, 1) + 1e-6)
        w /= w.sum(1, keepdims=True)
        nn = unit(np.einsum("nk,nkc->nc", w, normal[i]))
        gap = np.einsum("nk,nkc,nc->n", w, x[:, None] - skin[i], nn) - off
        hit = (gap < 0) & ~pin
        x = x - nn * np.where(hit, gap, 0)[:, None]
        was = np.where(hit[:, None], was + (x - was) * grip + nn * (np.einsum("nc,nc->n", x - was, nn) * (1 - grip))[:, None], was)
        if extra is not None:
            x = extra(x)
        low = x[:, 1] < 0.004
        x[low, 1] = 0.004
    np.save(keep, x)
    return x


def dense(body, times=1):
    """The skin as many points with their normals and weights: rest pose, metres."""
    if not hasattr(body, "_dense"):
        used, back = np.unique(body.base_tris, return_inverse=True)
        t = back.reshape(-1, 3)
        p = np.concatenate([body.rest, body.weight], 1)[used]
        q, tt = finer(p, t, times)
        n = normals(q[:, :3], tt)
        body._dense = (q[:, :3], n, q[:, 3:])
    return body._dense
