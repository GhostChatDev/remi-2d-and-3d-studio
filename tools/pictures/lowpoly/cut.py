#!/usr/bin/env python3
"""A 3D body becomes a low-poly one: few large flat faces, each of one colour, with the same bones and moves. Needs numpy, scipy and Pillow.
    python3 lowpoly.py bodies/tilda.glb bodies/tilda_low.glb [faces=1500] [colours=28] [head=1.0]
Edges are taken away where they are missed least (the smallest error to the old planes, more where two colours meet), so the outline stays. Each new face
gets the colour that covers most of its place on the old skin. The eyes, brows and mouth of a face with a picture of its own stay drawn on it."""
import heapq, io, json, struct, sys
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

TYPES = {5120: 'i1', 5121: 'u1', 5122: 'i2', 5123: 'u2', 5125: 'u4', 5126: 'f4'}
SIZES = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


def open_glb(path):
    raw = open(path, 'rb').read(); n = struct.unpack('<I', raw[12:16])[0]
    return json.loads(raw[20:20 + n]), raw[28 + n:]


def read(doc, data, i):
    a = doc['accessors'][i]; v = doc['bufferViews'][a['bufferView']]; k = SIZES[a['type']]; t = np.dtype(TYPES[a['componentType']]).newbyteorder('<')
    at = v.get('byteOffset', 0) + a.get('byteOffset', 0); step = v.get('byteStride') or t.itemsize * k
    out = np.ndarray((a['count'], k), t, data, at, (step, t.itemsize)).copy()
    return out / np.iinfo(t).max if a.get('normalized') else out


def lab(c):
    c = np.clip(np.asarray(c, float), 0, 1); c = np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
    m = np.cbrt(c @ np.array([[.4122214708, .2119034982, .0883024619], [.5363325363, .6806995451, .2817188376], [.0514459929, .1073969566, .6299787005]]))
    return m @ np.array([[.2104542553, 1.9779984951, .0259040371], [.7936177850, -2.4285922050, .7827717662], [-.0040720468, .4505937099, -.8086757660]])


def fewer(p, tri, tone, most, hold):
    """Takes edges away until `most` triangles are left. p: points, tone: a colour (Lab) for each point, hold: how dear a point is. Gives points, triangles, and the old point each came from."""
    p = p.copy(); n = len(p); tri = [list(t) for t in tri]; at = [set() for _ in range(n)]
    for i, t in enumerate(tri):
        for v in t: at[v].add(i)
    q = np.zeros((n, 4, 4)); a, b, c = (p[[t[k] for t in tri]] for k in range(3)); nrm = np.cross(b - a, c - a); area = np.linalg.norm(nrm, axis=1); nrm /= np.maximum(area, 1e-12)[:, None]
    plane = np.c_[nrm, -(nrm * a).sum(1)]; qs = plane[:, :, None] * plane[:, None, :] * area[:, None, None]
    for k in range(3): np.add.at(q, [t[k] for t in tri], qs)
    ends = {}                                                   # an edge with one triangle is a rim: a wall stands on it, so that hems and collars stay
    for i, t in enumerate(tri):
        for k in range(3): e = (min(t[k], t[k - 1]), max(t[k], t[k - 1])); ends[e] = i if e not in ends else -1
    for (u, v), i in ends.items():
        if i < 0: continue
        d = p[v] - p[u]; w = np.cross(d, nrm[i]); l = np.linalg.norm(w)
        if l > 1e-12: w = np.append(w / l, -(w / l) @ p[u]); q[u] += np.outer(w, w) * (d @ d) * 3; q[v] += np.outer(w, w) * (d @ d) * 3
    of = list(range(n)); age = [0] * n; alive = [True] * len(tri); left = len(tri); heap = []; mean = np.sqrt(np.median(area)) or 1.0

    def cost(u, v):
        m = q[u] + q[v]; best = None; A = m[:3, :3]
        spots = [(p[u] + p[v]) / 2, p[u], p[v]]
        if abs(np.linalg.det(A)) > 1e-14:
            x = np.linalg.solve(A, -m[:3, 3])
            if np.linalg.norm(x - spots[0]) < 1.2 * np.linalg.norm(p[u] - p[v]): spots.insert(0, x)
        for x in spots:
            h = np.append(x, 1.0); e = h @ m @ h
            if best is None or e < best[0] - 1e-15: best = (e, x)
        d = p[u] - p[v]; dd = d @ d
        return (max(best[0], 0) + dd * (.02 * mean * mean + 2.2 * float(((tone[u] - tone[v]) ** 2).sum()) * mean)) * (hold[u] + hold[v]) / 2, best[1]

    def push(u, v):
        e, x = cost(u, v); heapq.heappush(heap, (e, u, v, age[u], age[v], tuple(x)))
    for u, v in ends: push(u, v)
    while left > most and heap:
        e, u, v, au, av, x = heapq.heappop(heap)
        if age[u] != au or age[v] != av or of[u] < 0 or of[v] < 0: continue
        x = np.array(x); both = at[u] & at[v]; bad = False
        for w in (u, v):                                       # no face may turn over or become a splinter
            for i in at[w] - both:
                t = tri[i]; o = [p[k] for k in t]; s = [x if k == w else p[k] for k in t]; n0 = np.cross(o[1] - o[0], o[2] - o[0]); n1 = np.cross(s[1] - s[0], s[2] - s[0]); l = np.linalg.norm(n0) * np.linalg.norm(n1)
                if l < 1e-18 or n0 @ n1 < .25 * l: bad = True; break
            if bad: break
        if bad: continue
        near = {k for i in at[u] | at[v] for k in tri[i]} - {u, v}
        if len({k for i in at[u] for k in tri[i]} & {k for i in at[v] for k in tri[i]} - {u, v}) > 2: continue
        if ((p[v] - x) ** 2).sum() < ((p[u] - x) ** 2).sum(): of[u] = of[v]; tone[u] = tone[v]
        p[u] = x; q[u] += q[v]; hold[u] = max(hold[u], hold[v]); of[v] = -1; age[u] += 1
        for i in both: alive[i] = False; left -= 1; [at[k].discard(i) for k in tri[i]]
        for i in list(at[v]): tri[i] = [u if k == v else k for k in tri[i]]; at[u].add(i)
        at[v] = set()
        for k in near: push(min(u, k), max(u, k))
    keep = [t for t, a in zip(tri, alive) if a]; used = sorted({v for t in keep for v in t}); to = {v: i for i, v in enumerate(used)}
    return p[used], np.array([[to[v] for v in t] for t in keep]), np.array([of[v] for v in used])


def seen(p, tri, px=420):
    """Which triangles anybody can see from outside, from above and below too: the shirt under a coat only pokes through later."""
    a, b, c = p[tri[:, 0]], p[tri[:, 1]], p[tri[:, 2]]; size = np.ptp(p, 0).max(); step = size / px; long = np.sqrt(np.maximum.reduce([((x - y) ** 2).sum(1) for x, y in ((a, b), (b, c), (c, a))])); many = np.clip(np.ceil(long / step * 1.2).astype(int), 1, 24); ids, pts = [], []
    for k in np.unique(many):
        i = np.where(many == k)[0]; u, v = [x.ravel() for x in np.meshgrid((np.arange(k) + .5) / k, (np.arange(k) + .5) / k)]; f = u + v > 1; u, v = np.where(f, 1 - u, u), np.where(f, 1 - v, v)
        pts.append((a[i, None] * (1 - u - v)[None, :, None] + b[i, None] * u[None, :, None] + c[i, None] * v[None, :, None]).reshape(-1, 3)); ids.append(np.repeat(i, len(u)))
    pts, ids = np.concatenate(pts), np.concatenate(ids); hit = np.zeros(len(tri)); g = np.pi * (3 - 5 ** .5)
    for k in range(44):
        y = 1 - 2 * (k + .5) / 44; r = np.sqrt(1 - y * y); d = np.array([r * np.cos(g * k), y, r * np.sin(g * k)]); x = np.cross(d, [0, 1, 0] if abs(y) < .9 else [1, 0, 0]); x /= np.linalg.norm(x); z = np.cross(d, x)
        q = np.c_[pts @ x, pts @ z]; q = ((q - q.min(0)) / step).astype(int); cell = q[:, 0] * 2000 + q[:, 1]; deep = pts @ d; order = np.lexsort((-deep, cell)); first = np.r_[True, np.diff(cell[order]) != 0]; near = np.zeros(cell.max() + 1); near[cell[order][first]] = deep[order][first]
        ok = deep > near[cell] - step * 1.6; hit += np.bincount(ids[ok], minlength=len(tri)) >= np.maximum(np.bincount(ids, minlength=len(tri)) * .2, 1)
    return hit > 0


def dots(p, tri, uv, px, step=600):
    """The old skin as a cloud of coloured dots in space: any new face can ask it what was drawn there."""
    a, b, c = p[tri[:, 0]], p[tri[:, 1]], p[tri[:, 2]]; d = np.ptp(p, 0).max() / step; long = np.sqrt(np.maximum.reduce([((x - y) ** 2).sum(1) for x, y in ((a, b), (b, c), (c, a))])); many = np.clip(np.ceil(long / d).astype(int), 1, 80); at, col = [], []; h, w = px.shape[:2]
    for k in np.unique(many):
        i = np.where(many == k)[0]; u, v = [x.ravel() for x in np.meshgrid((np.arange(k) + .5) / k, (np.arange(k) + .5) / k)]; f = u + v <= 1; u, v = u[f], v[f]
        if not len(u): u = v = np.array([1 / 3])
        mix = np.stack([1 - u - v, u, v]); at.append(np.einsum('kn,ikd->ind', mix, p[tri[i]]).reshape(-1, 3)); q = np.einsum('kn,ikd->ind', mix, uv[tri[i]]).reshape(-1, 2) % 1; col.append(px[np.minimum((q[:, 1] * h).astype(int), h - 1), np.minimum((q[:, 0] * w).astype(int), w - 1)])
    return np.concatenate(at), np.concatenate(col)


def groups(rgb, weight, many):
    """The colours of all faces, brought down to `many`: clean fields instead of a hundred nearly equal ones."""
    c = lab(rgb); pick = [int(np.argmax(weight))]; far = ((c - c[pick[0]]) ** 2).sum(1)
    while len(pick) < min(many, len(c)): k = int(np.argmax(far * np.sqrt(weight))); pick.append(k); far = np.minimum(far, ((c - c[k]) ** 2).sum(1))
    mid = c[pick]
    for _ in range(12):
        near = ((c[:, None] - mid[None]) ** 2).sum(2).argmin(1)
        for k in range(len(mid)):
            m = near == k
            if m.any(): mid[k] = np.average(c[m], axis=0, weights=weight[m])
    return near


def main(old, new, faces=1500, colours=28, head=1.0, hair=''):
    doc, data = open_glb(old); parts = []
    for mesh in doc['meshes']:
        for pr in mesh['primitives']:
            at = pr['attributes']; mat = doc['materials'][pr['material']] if 'material' in pr else {}; pbr = mat.get('pbrMetallicRoughness', {})
            o = dict(p=read(doc, data, at['POSITION']).astype(float), t=read(doc, data, pr['indices']).reshape(-1, 3).astype(int), pr=pr, tint=np.array(pbr.get('baseColorFactor', [1, 1, 1, 1])[:3]))
            o['uv'] = read(doc, data, at['TEXCOORD_0']).astype(float) if 'TEXCOORD_0' in at else None; o['c'] = read(doc, data, at['COLOR_0'])[:, :3].astype(float) if 'COLOR_0' in at else None
            o['j'] = read(doc, data, at['JOINTS_0']) if 'JOINTS_0' in at else None; o['w'] = read(doc, data, at['WEIGHTS_0']).astype(float) if 'WEIGHTS_0' in at else None
            im = None
            if 'baseColorTexture' in pbr and o['uv'] is not None:
                v = doc['bufferViews'][doc['images'][doc['textures'][pbr['baseColorTexture']['index']]['source']]['bufferView']]; im = Image.open(io.BytesIO(data[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']])).convert('RGB')
            o['im'] = im; o['px'] = np.asarray(im, float) / 255 if im else None; parts.append(o)
    if hair:                                                    # what hangs on the head alone goes to the sculptor (sculpt.py), whole
        names = [doc['nodes'][j].get('name') for j in doc['skins'][0]['joints']]; h = names.index('head'); big = max(parts, key=lambda o: len(o['t']))
        on = (big['w'] * (big['j'] == h)).sum(1); m = on[big['t']].min(1) > .5; q = big['t'][m]; uv = big['uv'][q].mean(1) % 1; H, W = big['px'].shape[:2]
        np.savez(hair, p=big['p'], t=q, c=big['px'][np.minimum((uv[:, 1] * H).astype(int), H - 1), np.minimum((uv[:, 0] * W).astype(int), W - 1)]); big['t'] = big['t'][~m]; print('%d triangles of hair for the sculptor' % len(q))
    # Only what is seen, all pieces together. And where the eyes are, if the file says it (bones with that name).
    al = np.concatenate([o['p'] for o in parts]); n0 = np.cumsum([0] + [len(o['p']) for o in parts]); vis = seen(al, np.concatenate([o['t'] + k for o, k in zip(parts, n0)])); k = 0
    for o in parts:                                             # a face of its own stays whole: through thin hair one would look into an empty head
        m = vis[k:k + len(o['t'])]; k += len(o['t']); own = o['im'] is not None and len(o['t']) < len(vis) * .25 and len(parts) > 1; o['own'] = own; o['vis'] = m if own else m[m]; o['t'] = o['t'] if own else o['t'][m]
    print('%d of %d triangles are seen from outside' % (vis.sum(), len(vis))); eyes = []
    for sk in doc.get('skins', [])[:1]:
        inv = read(doc, data, sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1)
        eyes = [np.linalg.inv(inv[i])[:3, 3] for i, j in enumerate(sk['joints']) if doc['nodes'][j].get('name', '').lower().startswith(('eye_', 'eye.', 'lefteye', 'righteye'))]
    total = sum(len(o['t']) for o in parts); wide = np.linalg.norm(eyes[0] - eyes[1]) if len(eyes) == 2 else 0
    for o in parts:
        p, t = o['p'], o['t']; mid = p[t].mean(1); s = [(.34, .33, .33), (.7, .15, .15), (.15, .7, .15), (.15, .15, .7)]

        def colour(tri, uv, n=s):
            if o['px'] is not None:
                h, w = o['px'].shape[:2]; at = np.stack([(uv[tri] * np.array(k)[None, :, None]).sum(1) for k in n], 1) % 1.0; return o['px'][np.minimum((at[..., 1] * h).astype(int), h - 1), np.minimum((at[..., 0] * w).astype(int), w - 1)].mean(1)
            return o['c'][tri].mean(1) ** (1 / 2.2) if o['c'] is not None else np.repeat((o['tint'] ** (1 / 2.2))[None], len(tri), 0)
        o['col'] = colour(t, o['uv']); key, one, back = np.unique(np.round(p / 1e-5).astype(np.int64), axis=0, return_index=True, return_inverse=True); back = back.reshape(-1); wt = back[t]; good = (wt[:, 0] != wt[:, 1]) & (wt[:, 1] != wt[:, 2]) & (wt[:, 0] != wt[:, 2]); wt = wt[good]
        tone = np.zeros((len(one), 3)); cnt = np.zeros(len(one)); L = lab(o['col'][good])
        for k in range(3): np.add.at(tone, wt[:, k], L); np.add.at(cnt, wt[:, k], 1)
        tone /= np.maximum(cnt, 1)[:, None]; own = o['own']                                           # a small piece with a picture of its own: the face
        share = max(int(faces * len(t) / total * (2.2 if own else 1)), 24); hold = np.ones(len(one)) * (head if own else 1)
        if own and wide:                                         # the lids and the mouth keep their shape
            for e, r, k in ((eyes[0], .55, 30), (eyes[1], .55, 30), ((eyes[0] + eyes[1]) / 2 - [0, wide * 1.15, 0], .5, 8)): hold = np.maximum(hold, 1 + k * (np.linalg.norm(p[one] - e, axis=1) < r * wide))
        if own and wide:                                         # one half is cut and mirrored, as a sculptor works: both sides are the same
            x0 = (eyes[0][0] + eyes[1][0]) / 2; P = p[one].copy(); side = P[wt][:, :, 0].mean(1) > x0; half = wt[side]; near = np.abs(P[:, 0] - x0) < wide * .03; P[near, 0] = x0
            a, b, c = (P[half[:, k]] for k in range(3)); half = half[np.linalg.norm(np.cross(b - a, c - a), axis=1) > 1e-12]; used, inv = np.unique(half, return_inverse=True); half = inv.reshape(-1, 3); Q = P[used]; ed = np.sort(np.concatenate([half[:, [0, 1]], half[:, [1, 2]], half[:, [2, 0]]]), axis=1); eu, en = np.unique(ed, axis=0, return_counts=True); cut = np.unique(eu[en == 1]); cut = cut[np.abs(Q[cut, 0] - x0) < wide * .3]; Q[cut, 0] = x0      # the seam lies in the middle, without a slit
            hh = hold[used] * np.where(Q[:, 0] == x0, 3, 1)
            np_, nt, frm = fewer(Q, half, tone[used].copy(), share // 2, hh); frm = used[frm]; mid0 = np.abs(np_[:, 0] - x0) < wide * .045; np_[mid0, 0] = x0; n1 = len(np_); other = np_.copy(); other[:, 0] = 2 * x0 - other[:, 0]
            to = np.where(mid0, np.arange(n1), np.arange(n1) + n1); nt = np.concatenate([nt, to[nt][:, ::-1]]); np_ = np.concatenate([np_, other]); frm = np.concatenate([frm, cKDTree(p[one]).query(other)[1]])
        else: np_, nt, frm = fewer(p[one], wt, tone.copy(), share, hold)
        o['np'], o['nt'], o['frm'] = np_, nt, one[frm]; o['draw'] = np.linalg.norm(np_[nt].mean(1) - ((eyes[0] + eyes[1]) / 2 - [0, wide * .35, 0]), axis=1) < 1.25 * wide if own and wide else np.ones(len(nt), bool)
        tree = cKDTree(mid); sp = np.concatenate([(np_[nt] * np.array(k)[None, :, None]).sum(1) for k in s]); near = tree.query(sp, k=3)[1]; got = o['col'][near].reshape(len(s), len(nt), 3, 3).transpose(1, 0, 2, 3).reshape(len(nt), -1, 3)
        o['nc'] = np.median(got, axis=1); o['under'] = ~o['vis'][near].reshape(len(s), len(nt), 3).any(2).any(0) if own else np.zeros(len(nt), bool)
        if own: o['dots'] = dots(p, t, o['uv'], o['px'])
        print('%d -> %d faces%s' % (len(t), len(nt), ', a face of its own' if own else ''))
    for o in [o for o in parts if o['own']]:                    # the head under the hair takes the colour of what covers it
        rest = [r for r in parts if not r['own']]; tree = cKDTree(np.concatenate([r['p'][r['t']].mean(1) for r in rest])); cols = np.concatenate([r['col'] for r in rest]); u = o['under']
        if u.any(): o['nc'][u] = np.median(cols[tree.query(o['np'][o['nt'][u]].mean(1), k=9)[1]], axis=1)
    flat = [o for o in parts if not o['own']]; allc = np.concatenate([o['nc'] for o in flat]); area = np.concatenate([np.linalg.norm(np.cross(o['np'][o['nt'][:, 1]] - o['np'][o['nt'][:, 0]], o['np'][o['nt'][:, 2]] - o['np'][o['nt'][:, 0]]), axis=1) for o in flat]) + 1e-9
    g = groups(allc, area, colours); flatc = np.array([np.average(allc[g == g[i]], axis=0, weights=area[g == g[i]]) for i in range(len(g))]); k = 0
    for o in flat: o['nc'] = flatc[k:k + len(o['nt'])]; k += len(o['nt'])
    write(doc, data, parts, new)


def write(doc, data, parts, new):
    out = bytearray(); views, accs = [], []

    def put(x, target=None):
        while len(out) % 4: out.append(0)
        views.append(dict(buffer=0, byteOffset=len(out), byteLength=len(x), **({'target': target} if target else {}))); out.extend(x); return len(views) - 1

    def acc(x, kind, comp, target=None, box=False, norm=False):
        a = dict(bufferView=put(np.ascontiguousarray(x).tobytes(), target), componentType=comp, count=len(x), type=kind)
        if box: a['min'], a['max'] = np.asarray(x).reshape(len(x), -1).min(0).tolist(), np.asarray(x).reshape(len(x), -1).max(0).tolist()
        if norm: a['normalized'] = True
        accs.append(a); return len(accs) - 1

    def old(i): a = doc['accessors'][i]; return acc(read(doc, data, i).astype(TYPES[a['componentType']]), a['type'], a['componentType'], box='min' in a)
    seen = {}

    def moved(i): seen.setdefault(i, None); seen[i] = old(i) if seen[i] is None else seen[i]; return seen[i]
    for an in doc.get('animations', []):
        for sm in an['samplers']: sm['input'], sm['output'] = moved(sm['input']), moved(sm['output'])
    for sk in doc.get('skins', []):
        if 'inverseBindMatrices' in sk: sk['inverseBindMatrices'] = moved(sk['inverseBindMatrices'])
    images, mats = [], []
    for o in parts:
        t = o['nt']; p = o['np'][t].reshape(-1, 3); n = np.cross(o['np'][t[:, 1]] - o['np'][t[:, 0]], o['np'][t[:, 2]] - o['np'][t[:, 0]]); n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]; frm = o['frm'][t].reshape(-1)
        at = dict(POSITION=acc(p.astype('<f4'), 'VEC3', 5126, 34962, True), NORMAL=acc(np.repeat(n, 3, 0).astype('<f4'), 'VEC3', 5126, 34962)); mat = dict(pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=.95), doubleSided=True, name='low')
        if o['own']:                                            # flat fields on the skin, and on them only what is truly drawn there: eyes, brows, mouth
            cell, few = 128, 6; big = np.where(o['draw'] & ~o['under'])[0]; per = 16; rows = -(-len(big) // per); lone = np.setdiff1d(np.arange(len(t)), big); w = cell * per; down = rows * cell; pr = w // few; h = down + -(-len(lone) // pr) * few; sheet = np.zeros((h, w, 3)); uv = np.zeros((len(t), 3, 2))
            corner = np.array([[4, 4], [cell - 6, 4], [4, cell - 6]], float); y, x = np.mgrid[0:cell, 0:cell]; gu, gv = (x.ravel() + .5 - 4) / (cell - 10), (y.ravel() + .5 - 4) / (cell - 10); mix = np.stack([1 - gu - gv, gu, gv]); tree = cKDTree(o['dots'][0])
            for k, f in enumerate(big):
                cy, cx = divmod(k, per); q = mix.T @ o['np'][t[f]]; near = tree.query(q, k=3)[1]; got = o['dots'][1][near].mean(1); far = np.linalg.norm(lab(got) - lab(o['nc'][f]), axis=1); a = np.clip((far - .085) / .05, 0, 1)[:, None]
                sheet[cy * cell:(cy + 1) * cell, cx * cell:(cx + 1) * cell] = (o['nc'][f] * (1 - a) + got * a).reshape(cell, cell, 3); uv[f] = (corner + [cx * cell, cy * cell]) / [w, h]
            for k, f in enumerate(lone): cy, cx = divmod(k, pr); y0 = down + cy * few; sheet[y0:y0 + few, cx * few:(cx + 1) * few] = o['nc'][f]; uv[f] = [(cx * few + few / 2) / w, (y0 + few / 2) / h]
            uv = uv.reshape(-1, 2); bio = io.BytesIO(); Image.fromarray((np.clip(sheet, 0, 1) * 255).astype(np.uint8)).save(bio, 'PNG', optimize=True)
            at['TEXCOORD_0'] = acc(uv.astype('<f4'), 'VEC2', 5126, 34962); images.append(dict(bufferView=put(bio.getvalue()), mimeType='image/png')); mat['pbrMetallicRoughness']['baseColorTexture'] = dict(index=len(images) - 1)
        else:
            c = np.repeat(o['nc'], 3, 0); c = np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4); at['COLOR_0'] = acc(np.c_[c, np.ones(len(c))].astype('<f4'), 'VEC4', 5126, 34962)
        if o['j'] is not None: at['JOINTS_0'] = acc(o['j'][frm].astype('<u2'), 'VEC4', 5123, 34962); at['WEIGHTS_0'] = acc(o['w'][frm].astype('<f4'), 'VEC4', 5126, 34962)
        mats.append(mat); o['pr'].clear(); o['pr'].update(attributes=at, indices=acc(np.arange(len(p), dtype='<u4'), 'SCALAR', 5125, 34963), material=len(mats) - 1)
    doc.update(bufferViews=views, accessors=accs, materials=mats, buffers=[dict(byteLength=len(out))]); doc.pop('images', None); doc.pop('textures', None); doc.pop('samplers', None)
    if images: doc['images'] = images; doc['samplers'] = [dict(magFilter=9729, minFilter=9987)]; doc['textures'] = [dict(source=i, sampler=0) for i in range(len(images))]
    while len(out) % 4: out.append(0)
    doc['buffers'][0]['byteLength'] = len(out); js = json.dumps(doc, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
    open(new, 'wb').write(b'glTF' + struct.pack('<II', 2, 12 + 8 + len(js) + 8 + len(out)) + struct.pack('<I', len(js)) + b'JSON' + js + struct.pack('<I', len(out)) + b'BIN\0' + bytes(out)); print('%s: %d faces, %.0f KB' % (new, sum(len(o['nt']) for o in parts), (len(out) + len(js)) / 1024))


if __name__ == '__main__':
    if len(sys.argv) < 3 or sys.argv[1].startswith('-'): sys.exit(__doc__)
    more = dict(a.split('=', 1) for a in sys.argv[3:]); main(sys.argv[1], sys.argv[2], int(more.get('faces', 1500)), int(more.get('colours', 28)), float(more.get('head', 1.0)), more.get('hair', ''))
