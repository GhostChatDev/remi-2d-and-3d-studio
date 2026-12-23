"""Our own pieces, made by rule on top of any body: a zip, a long coat skirt, a hood, a pocket, laces, a cap, a knitted cap, glass."""
import numpy as np
import mesh
from mathutils import Vector
from mesh import Part


def _weigh(pos, weights, body, skin_end=13380):
    """Bone weights from the nearest skin."""
    t = np.zeros((len(pos), weights.shape[1]))
    for i in range(0, len(pos), 256):
        d = ((pos[i:i + 256, None] - body[None, :skin_end:3]) ** 2).sum(-1)
        n = np.argsort(d, 1)[:, :6]
        k = 1 / (np.take_along_axis(d, n, 1) + 1e-6)
        t[i:i + 256] = (weights[:skin_end:3][n] * (k / k.sum(1, keepdims=True))[..., None]).sum(1)
    return t


def _grid(rows, round_=False):
    """A net of points (rows, columns, 3) as triangles with a flat uv in metres."""
    r = np.asarray(rows, float)
    h, w = r.shape[:2]
    pos = r.reshape(-1, 3)
    along = np.zeros((h, w))
    across = np.zeros((h, w))
    across[:, 1:] = np.cumsum(np.linalg.norm(np.diff(r, axis=1), axis=2).mean(0))[None]
    along[1:] = np.cumsum(np.linalg.norm(np.diff(r, axis=0), axis=2).mean(1))[:, None]
    size = max(across.max(), along.max(), 1e-6) * 1.02
    uv = np.stack([across, along], -1).reshape(-1, 2) / size
    tri = []
    for i in range(h - 1):
        for j in range(w - 1):
            a, b, c, d = i * w + j, i * w + j + 1, (i + 1) * w + j + 1, (i + 1) * w + j
            tri += [(a, d, c), (a, c, b)]
    tri = np.array(tri)
    return pos, tri, uv[tri]


def _tube(path, radius, sides=6):
    path = np.asarray(path, float)
    rows = []
    for i, p in enumerate(path):
        d = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
        d /= np.linalg.norm(d)
        x = np.cross(d, [0.3, 0.1, 1.0])
        x /= np.linalg.norm(x)
        y = np.cross(d, x)
        rows.append([p + radius * (np.cos(a) * x + np.sin(a) * y) for a in np.linspace(0, 2 * np.pi, sides + 1)])
    return rows


def _outward(pos, tri, middle):
    """Turns triangles so that they look away from a middle line."""
    a, b, c = pos[tri[:, 0]], pos[tri[:, 1]], pos[tri[:, 2]]
    n = np.cross(b - a, c - a)
    return ((a + b + c) / 3 - middle)[:, [0, 2]], n[:, [0, 2]]


def covered(p, others, out=0.045, inside=0.022, rings=1):
    """Which points of a piece lie under the other pieces: something is just outside of them, or they stick out by a little.
    The border of a covered region counts as open, so nothing is cut that could be seen at a collar or a cuff."""
    if not others:
        return np.zeros(len(p.pos), bool)
    t = mesh.tree(np.vstack([q.pos for q in others]), np.vstack([q.tri + o for q, o in zip(others, np.cumsum([0] + [len(q.pos) for q in others[:-1]]))]))
    hid = np.zeros(len(p.pos), bool)
    for i, (a, n) in enumerate(zip(p.pos, p.normal)):
        if t.ray_cast(Vector(a - n * 0.001), Vector(n), out)[0] is not None or t.ray_cast(Vector(a), Vector(-n), inside)[0] is not None:
            hid[i] = True
    _, same = np.unique(np.round(p.pos * 20000).astype(int), axis=0, return_inverse=True)
    same = same.reshape(-1)
    for _ in range(rings):
        open_ = np.zeros(same.max() + 1, bool)
        open_[same[p.tri[~hid[p.tri].all(1)].reshape(-1)]] = True
        hid &= ~open_[same]
    return hid


def tuck(p, others, reach=0.030, gap=0.005):
    """Presses a piece worn under another one inside of it, so that the two never cut through each other."""
    t = mesh.tree(np.vstack([q.pos for q in others]), np.vstack([q.tri + o for q, o in zip(others, np.cumsum([0] + [len(q.pos) for q in others[:-1]]))]))
    push = np.zeros(len(p.pos))
    for i, (a, n) in enumerate(zip(p.pos, p.normal)):
        h = t.ray_cast(Vector(a + n * gap), Vector(-n), reach)
        if h[0] is not None:
            push[i] = h[3]
    _, same = np.unique(np.round(p.pos * 20000).astype(int), axis=0, return_inverse=True)
    same = same.reshape(-1)
    e = same[np.concatenate([p.tri[:, [0, 1]], p.tri[:, [1, 2]], p.tri[:, [2, 0]]])]
    v = np.zeros(same.max() + 1)
    np.maximum.at(v, same, push)
    first = v.copy()
    for _ in range(4):                       # the neighbours follow, so that the edge stays a soft line
        s, c = np.zeros_like(v), np.zeros_like(v)
        for x, y in (e.T, e.T[::-1]):
            np.add.at(s, x, v[y])
            np.add.at(c, x, 1)
        v = np.maximum(first, 0.75 * s / np.maximum(c, 1))
    p.pos = p.pos - p.normal * v[same][:, None]
    return p


# --- pieces that change a garment -----------------------------------------------------------------------------------------

def coat(p, fit, names, ex, body, bones):
    """Makes a jacket a long coat: the hem is carried down in rings that widen a little and follow the thighs."""
    z = names.index(ex.get("zone", "jacket"))
    down, flare = ex.get("down", 0.42), ex.get("flare", 0.10)
    # the turned-in hem goes first, so that the skirt grows from the outer cloth
    ym = p.pos[np.unique(p.tri[p.zone == z])]
    ym = ym[np.abs(ym[:, 0]) < 0.30][:, 1].min() + ex.get("trim", 0.045)
    tr = p.pos[p.tri]
    p = p.keep(~((p.zone == z) & (tr[:, :, 1].min(1) < ym) & (np.abs(tr[:, :, 0]).max(1) < 0.30)))
    key = np.round(p.pos * 5000).astype(int)
    _, first, same = np.unique(key, axis=0, return_index=True, return_inverse=True)
    same = same.reshape(-1)
    pos = p.pos[first]
    mine = p.tri[p.zone == z]
    t = same[mine]
    edges = {}
    for a, b, c in t:
        for e in ((a, b), (b, c), (c, a)):
            edges[e] = 1
    border = [e for e in edges if (e[1], e[0]) not in edges]
    body_part = np.abs(pos[np.unique(t)][:, 0]) < 0.30
    hem = pos[np.unique(t)][body_part][:, 1].min()
    low = []
    for a, b in border:
        d = pos[b] - pos[a]
        m = (pos[a] + pos[b]) / 2
        if m[1] < hem + ex.get("search", 0.05) and abs(d[1]) < 0.75 * np.hypot(d[0], d[2]) and abs(m[0]) < 0.30:
            low.append((a, b))
    if not low:
        return p
    # vents and front edges leave the ring open: every loose end is joined to the nearest loose beginning
    ends = [b for b in {e[1] for e in low} - {e[0] for e in low}]
    starts = [a for a in {e[0] for e in low} - {e[1] for e in low}]
    while ends and starts:
        far = np.array([[np.linalg.norm((pos[e] - pos[s]) * [1, 0.3, 1]) for s in starts] for e in ends])
        i, j = np.unravel_index(far.argmin(), far.shape)
        if far[i, j] > 0.35:
            break
        low.append((ends.pop(i), starts.pop(j)))
    pts = sorted({i for e in low for i in e})
    num = {q: i for i, q in enumerate(pts)}
    top = pos[pts]
    mid = np.array([0.0, 0.0, (top[:, 2].min() + top[:, 2].max()) / 2 - 0.005])
    rows = ex.get("rows", 7)
    rings = []
    for r in range(rows + 1):
        k = r / rows
        q = top.copy()
        out = (q - mid) * [1, 0, 1]
        out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-6)
        q[:, 1] = top[:, 1] * (1 - k) + (hem - down) * k
        ang = np.arctan2(out[:, 0], out[:, 2])
        wave = 0.010 * np.sin(ang * 7 + 0.7) * k + 0.006 * np.sin(ang * 13) * k      # the cloth falls in soft waves
        q += out * (flare * down * k + wave)[:, None]
        rings.append(q)
    n0 = len(p.pos)
    new = np.vstack(rings)
    tri, uv = [], []
    ang = np.arctan2(top[:, 0], top[:, 2] - mid[2])
    for a, b in low:
        i, j = num[a], num[b]
        u0, u1 = ang[i], ang[j]
        if abs(u1 - u0) > np.pi:
            u1 += 2 * np.pi * np.sign(u0 - u1)
        for r in range(rows):
            o, w = r * len(pts), (r + 1) * len(pts)
            for q, s in (((j + o, i + o, i + w), ((u1, r), (u0, r), (u0, r + 1))), ((j + o, i + w, j + w), ((u1, r), (u0, r + 1), (u1, r + 1)))):
                tri.append(q)
                uv.append([(2.0 + x * 0.16, y / rows * down) for x, y in s])
    I = bones.id
    k = np.repeat(np.linspace(0, 1, rows + 1), len(pts))
    w0 = np.zeros((len(p.pos), p.weight.shape[1]))
    base = np.zeros((len(pts), p.weight.shape[1]))
    for i, q in enumerate(pts):
        base[i] = p.weight[first[q]]
    w = np.tile(base, (rows + 1, 1))
    leg = np.zeros_like(w)
    share = 1 / (1 + np.exp(-new[:, 0] / 0.045))
    leg[:, I["thigh_l"]] = share
    leg[:, I["thigh_r"]] = 1 - share
    pel = np.zeros_like(w)
    pel[:, I["pelvis"]] = 1
    s = np.clip(k * 1.6, 0, 1)
    s = s * s * (3 - 2 * s)
    goal = leg * 0.78 + pel * 0.22
    w = w * (1 - s)[:, None] + goal * s[:, None]
    q = Part(p.name, np.vstack([p.pos, new]), np.vstack([p.tri, np.array(tri) + n0]), np.concatenate([p.uv, np.array(uv)]), np.vstack([p.weight, w]), zone=np.concatenate([p.zone, np.full(len(tri), z)]))
    if "pants" in names:                     # the thighs are under the skirt for good: a stride must not push them through it
        q = q.keep(~((q.zone == names.index("pants")) & (q.pos[q.tri][:, :, 1].min(1) > hem - down + ex.get("legs", 0.17))))
    return q


CHANGE = {"coat": coat}


# --- pieces of their own ---------------------------------------------------------------------------------------------------

def _front_edge(p, z, side, step=0.022):
    """The way of a jacket's open front edge, from the hem up. The two front panels are separate islands of the old picture."""
    isl = mesh.islands(p.uv)
    best, most = None, 0
    for k in np.unique(isl[p.zone == z]):
        q = p.pos[np.unique(p.tri[(isl == k) & (p.zone == z)])]
        tall = np.ptp(q[:, 1])
        if q[:, 0].mean() * side > 0.03 and q[:, 2].mean() > 0.02 and np.abs(q[:, 0]).max() < 0.30 and tall > most and tall > 0.35:
            best, most = q, tall
    if best is None:
        return np.zeros((0, 3))
    q = best[best[:, 2] > 0.02]
    lo = q[:, 1].min()
    out = []
    for y in np.arange(lo + 0.004, lo + 0.75, step):
        m = q[np.abs(q[:, 1] - y) < step * 0.9]
        if len(m) == 0:
            break
        out.append(m[np.argmin(m[:, 0] * side)])
    return np.array(out)


def zipper(ex, body, weights, bones, cloth, src):
    """Two rows of brass teeth on dark tape, along the open front of a jacket, and a slider on one of them."""
    out = []
    j = cloth[ex.get("piece", 0)]
    z = ex.get("zone", 2)
    for side in (1, -1):
        way = _front_edge(j, z, side)
        way = way[way[:, 1] < bones.at[bones.id["neck_01"], 1] * 0.1 - ex.get("stop", 0.20)]
        for _ in range(2):
            way[1:-1] = (way[:-2] + way[1:-1] * 2 + way[2:]) / 4
        rows = []
        for p in way:
            rows.append([p + [-side * 0.010, 0, 0.0005], p + [-side * 0.003, 0, 0.0045], p + [side * 0.004, 0, 0.004]] if side > 0 else [p + [side * -0.004 * -1, 0, 0.004], p + [0.003, 0, 0.0045], p + [0.010, 0, 0.0005]])
        pos, tri, uv = _grid(rows)
        n = np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]])
        if n[:, 2].mean() < 0:
            tri = tri[:, ::-1]
            uv = uv[:, ::-1]
        # u runs 0..1 over the width, v in metres
        w = _weigh(pos, weights, body)
        q = Part("zip", pos, tri, uv, w)
        out.append((q, {"pictures": {}, "paint": [{"stuff": "metal", "color": ex.get("color", "7a6238"), "pattern": "zip", "room": 2.6}]}))
    return out


def _head(body, src, bones):
    f = src.base.f[(src.base.group == "body") & (src.base.f < 13380).all(1)]
    top = body[f].mean(1)[:, 1] > bones.at[bones.id["neck_01"], 1] * 0.1
    return mesh.tree(body, f[top])


def _cap_net(ex, body, src, bones, off, low_front, low_back, rows, cols, start=0.0):
    """A net over the skull: rays from the middle of the head, down to a slanted line round it."""
    t = _head(body, src, bones)
    eye = (bones.at[bones.id["eye_l"]] + bones.at[bones.id["eye_r"]]) / 2 * 0.1
    head = bones.at[bones.id["head"]] * 0.1
    crown = body[:13380][body[:13380, 1] > eye[1]]
    mid = np.array([0, eye[1] + 0.035, (crown[:, 2].min() + crown[:, 2].max()) / 2])
    net = []
    for i in range(rows):
        k = i / (rows - 1)
        row = []
        for j in range(cols + 1):
            a = 2 * np.pi * j / cols + start
            front = 0.5 + 0.5 * np.cos(a)
            low = eye[1] + low_front * front + low_back * (1 - front)
            # from straight up to the direction that meets the edge line
            e = np.arctan2(low - mid[1], 0.095)
            up = np.pi / 2 * (1 - k) + e * k
            d = np.array([np.sin(a) * np.cos(up), np.sin(up), np.cos(a) * np.cos(up)])
            h = t.ray_cast(Vector(mid + d * 0.3), Vector(-d), 0.3)
            q = np.array(h[0]) if h[0] is not None else mid + d * 0.1
            row.append((q, d))
        net.append(row)
    pos = np.array([[q for q, _ in r] for r in net])
    d = np.array([[x for _, x in r] for r in net])
    r = ((pos - mid) * d).sum(-1)
    for _ in range(3):                       # ears and hollows must not show through
        s = r.copy()
        s[1:-1] = (r[:-2] + 2 * r[1:-1] + r[2:]) / 4
        s[:, 1:-1] = (s[:, :-2] + 2 * s[:, 1:-1] + s[:, 2:]) / 4
        r = np.maximum(s, r - 0.004)
        r[:, -1] = r[:, 0] = (r[:, 0] + r[:, -1]) / 2
        r[0] = r[0].mean()
    k = np.linspace(0, 1, rows)[:, None]
    return mid, d, r + off(k, np.arange(cols + 1) / cols * 2 * np.pi + start), eye


def _on_head(pos, tri, uv, name, bones, n):
    w = np.zeros((len(pos), n))
    w[:, bones.id["head"]] = 1
    return Part(name, pos, tri, uv, w)


def knit_cap(ex, body, weights, bones, cloth, src):
    """A knitted cap with a turned up edge."""
    def off(k, a):
        round_ = np.clip(k * 3, 0, 1)            # at the pole every ray is the same place
        slack = 0.012 + 0.018 * np.clip(1 - k * 1.5, 0, 1) ** 2 * (1 - 0.4 * np.cos(a)[None] * round_) + 0.004 * np.sin(a * 5 + 1)[None] * (1 - k) * round_
        return slack
    mid, d, r, eye = _cap_net(ex, body, src, bones, off, ex.get("front", 0.050), ex.get("back", -0.005), 11, 26)
    pos = mid + d * r[..., None]
    rows = [p for p in pos]
    # the turned edge: out, up over the cap and in again
    b = pos[-1]
    out = d[-1] * [1, 0, 1]
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    up = np.array([0, 1.0, 0])
    rows[-1] = b
    fold = [b + out * 0.007 - up * 0.002, b + out * 0.012 + up * 0.012, b + out * 0.012 + up * 0.034, b + out * 0.007 + up * 0.043, b + out * -0.004 + up * 0.043]
    q, t, uv = _grid(rows)
    q2, t2, uv2 = _grid(fold)
    P = _on_head(np.vstack([q, q2]), np.vstack([_face_out(q, t, mid), _face_out(q2, t2, mid) + len(q)]), np.concatenate([_same(q, t, uv, mid), _same(q2, t2, uv2, mid) + [0, 1.2]]), "cap", bones, weights.shape[1])
    P.zone[len(t):] = 1
    c = ex.get("color", "5a2a26")
    return [(P, {"pictures": {}, "paint": [{"stuff": "knit", "color": c, "pattern": "ribs", "rib": 0.0075}, {"stuff": "knit", "color": c, "pattern": "ribs", "rib": 0.010}]})]


def _flip(pos, tri, mid):
    a, b, c = pos[tri[:, 0]], pos[tri[:, 1]], pos[tri[:, 2]]
    return (np.cross(b - a, c - a) * ((a + b + c) / 3 - mid)).sum(1) < 0


def _face_out(pos, tri, mid):
    t = tri.copy()
    m = _flip(pos, tri, mid)
    if m.mean() > 0.5:
        t = t[:, ::-1]
    return t


def _same(pos, tri, uv, mid):
    return uv[:, ::-1] if _flip(pos, tri, mid).mean() > 0.5 else uv


def peak_cap(ex, body, weights, bones, cloth, src):
    """A cap with a peak, six panels, no words on it."""
    def off(k, a):
        front = np.clip(np.cos(a), 0, 1)[None] * np.clip(k * 3, 0, 1)
        return 0.007 + 0.020 * front * np.exp(-((k - 0.62) / 0.28) ** 2) + 0.005 * (1 - k)
    lf = ex.get("front", 0.046)
    mid, d, r, eye = _cap_net(ex, body, src, bones, off, lf, ex.get("back", -0.004), 10, 24, np.pi)
    pos = mid + d * r[..., None]
    q, t, uv = _grid(pos)
    P = _on_head(q, _face_out(q, t, mid), _same(q, t, uv, mid), "cap", bones, weights.shape[1])
    # the peak: from the front edge forward, bent down at the sides
    n = 24
    rim = pos[-1]
    f = [i for i in range(n + 1) if np.cos(2 * np.pi * i / n + np.pi) > 0.42]
    edge = rim[f]
    edge = edge[np.argsort(edge[:, 0])]
    w = np.linspace(-1, 1, 11)
    x = np.interp(w, np.linspace(-1, 1, len(edge)), np.arange(len(edge)))
    e = np.stack([np.interp(x, np.arange(len(edge)), edge[:, i]) for i in range(3)], 1)
    rows = []
    for k in np.linspace(0, 1, 5):
        reach = ex.get("peak", 0.072) * np.sqrt(np.clip(1 - (np.abs(w) ** 2.6), 0, 1)) * k
        s = e.copy()
        s[:, 2] += reach
        s[:, 1] += -0.016 * k - 0.016 * w ** 2 * k + 0.004 * np.sin(k * np.pi)
        s[:, 0] *= 1 + 0.03 * k
        rows.append(s)
    up_ = np.array(rows)
    q1, t1, u1 = _grid(up_)
    a = np.cross(q1[t1[:, 1]] - q1[t1[:, 0]], q1[t1[:, 2]] - q1[t1[:, 0]])
    if a[:, 1].mean() < 0:
        t1, u1 = t1[:, ::-1], u1[:, ::-1]
    q2 = q1 - [0, 0.004, 0]
    peak = _on_head(np.vstack([q1, q2]), np.vstack([t1, t1[:, ::-1] + len(q1)]), np.concatenate([u1 + [2.5, 0], u1[:, ::-1] + [5.0, 0]]), "cap", bones, weights.shape[1])
    c = ex.get("color", "2c3a4a")
    P = mesh.join("cap", [P, peak])
    P.zone = np.array([0] * len(t) + [1] * (len(t1) * 2))
    return [(P, {"pictures": {}, "paint": [{"stuff": "cotton", "color": c, "pattern": "panels", "mid": [float(mid[0]), float(mid[2])]}, {"stuff": "cotton", "color": ex.get("peak_color", c), "pattern": "rows"}]})]


def hood(ex, body, weights, bones, cloth, src):
    """A hood lying on the back: a thick roll round the neck that hangs down behind, and two laces in front."""
    neck = bones.at[bones.id["neck_01"]] * 0.1
    under = mesh.tree(np.vstack([c.pos for c in cloth]), np.vstack([c.tri + o for c, o in zip(cloth, np.cumsum([0] + [len(c.pos) for c in cloth[:-1]]))]))
    c = ex.get("color", "56605a")
    n, m = 30, 14
    rows = []
    for i in range(n + 1):
        a = 2 * np.pi * i / n                      # 0 = front
        back = (0.5 - 0.5 * np.cos(a)) ** 1.3
        out = np.array([np.sin(a), 0, np.cos(a)])
        inner = neck + out * [0.075, 0, 0.070] + [0, -0.030 + 0.062 * back, 0.012 - 0.018 * back]
        wide, high = 0.026 + 0.034 * back, 0.030 + 0.105 * back
        row = []
        for j in range(m + 1):
            b = 2 * np.pi * j / m
            # a drop: round above, long below, lying against the back
            x = wide * (0.5 - 0.5 * np.cos(b))
            y = 0.020 * np.sin(b) if np.sin(b) > 0 else high * np.sin(b) * (0.75 + 0.25 * np.cos(b * 2))
            q = inner + out * (x + 0.55 * max(0.0, -y) * back + 0.45 * max(0.0, -y) * (1 - back)) + [0, y, 0]
            fold = 0.004 * np.sin(a * 6 + b * 2) + 0.003 * np.sin(a * 11 - b)
            q = q + out * fold * back
            h = under.find_nearest(Vector(q))
            if h[0] is not None:
                p, nn = np.array(h[0]), np.array(h[1])
                s = (q - p) @ nn
                want = 0.004 + 0.012 * (0.5 - 0.5 * np.cos(b))
                if s < want and h[3] < 0.08:
                    q = p + nn * want if (nn @ out) > -0.3 or abs(nn[1]) > 0.5 else q
            row.append(q)
        rows.append(row)
    q, t, uv = _grid(rows)
    ctr = np.array(rows).mean(1).repeat(m + 1, 0)[t[:, 0]]
    a, b, d = q[t[:, 0]], q[t[:, 1]], q[t[:, 2]]
    if ((np.cross(b - a, d - a) * ((a + b + d) / 3 - ctr)).sum(1) < 0).mean() > 0.5:
        t, uv = t[:, ::-1], uv[:, ::-1]
    w = np.zeros((len(q), weights.shape[1]))
    w[:, bones.id["spine_03"]] = 0.85
    w[:, bones.id["neck_01"]] = 0.15
    out = [(Part("hood", q, t, uv, w), {"pictures": {}, "paint": [{"stuff": ex.get("stuff", "fleece"), "color": c, "folds": 0}]})]
    for s in (1, -1):
        path = [neck + [s * 0.030, -0.040, 0.092]]
        for k in range(7):
            p = path[-1] + [s * (0.002 + 0.0012 * np.sin(k)), -0.024, 0.010 if k < 3 else 0.0]
            h = under.ray_cast(Vector((p[0], p[1], p[2] + 0.2)), Vector((0, 0, -1)), 0.4)
            if h[0] is not None:
                p[2] = h[0][2] + 0.004
            path.append(p)
        g = _tube(path, 0.0026, 5)
        q, t, uv = _grid(g)
        out.append((Part("lace", q, t, uv, _weigh(q, weights, body)), {"pictures": {}, "paint": [{"stuff": "cotton", "color": ex.get("lace", "c8c4b8")}]}))
    return out


def patch(ex, body, weights, bones, cloth, src):
    """A pocket sewn on: a piece of the garment lifted off by a few millimetres, with a dark seam round it."""
    p = cloth[ex.get("piece", 0)]
    neck = bones.at[bones.id["neck_01"]] * 0.1
    x0, y0, x1, y1 = ex["box"]
    rows = []
    t = mesh.tree(p.pos, p.tri)
    n, m = 9, 13
    for i in range(n):
        ky = i / (n - 1)
        row = []
        for j in range(m):
            kx = j / (m - 1)
            y = neck[1] + y0 + (y1 - y0) * ky
            half = 1 - ex.get("slant", 0.0) * (1 - ky) ** 1.5
            x = (x0 + x1) / 2 + (x1 - x0) * (kx - 0.5) * half
            h = t.ray_cast(Vector((x, y, 0.6)), Vector((0, 0, -1)), 1.0)
            z = h[0][2] if h[0] is not None else 0.1
            edge = min(kx, 1 - kx, ky, 1 - ky)
            row.append([x, y, z + (0.0065 if edge > 0 else 0.0)])
        rows.append(row)
    q, tr, uv = _grid(rows)
    if np.cross(q[tr[:, 1]] - q[tr[:, 0]], q[tr[:, 2]] - q[tr[:, 0]])[:, 2].mean() < 0:
        tr, uv = tr[:, ::-1], uv[:, ::-1]
    return [(Part("pocket", q, tr, uv, _weigh(q, weights, body)), {"pictures": {}, "paint": [{"stuff": ex.get("stuff", "fleece"), "color": ex["color"], "pattern": "hem"}]})]


MAKE = {"zip": zipper, "knit_cap": knit_cap, "cap": peak_cap, "hood": hood, "pocket": patch}


def lens(ex, bones, cloth, n):
    """Two clear panes in the frame of a pair of glasses."""
    f = [c for c in cloth if c.name == ex["thing"]][0]
    pos, tri, uv = [], [], []
    for k, s in enumerate("lr"):
        e = bones.at[bones.id["eye_" + s]] * 0.1
        q = f.pos[(np.sign(f.pos[:, 0]) == np.sign(e[0])) & (f.pos[:, 2] > e[2] + 0.004)]
        lo, hi = q.min(0), q.max(0)
        c = np.array([(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, np.median(q[:, 2]) - 0.001])
        r = np.array([(hi[0] - lo[0]) * 0.42, (hi[1] - lo[1]) * 0.40])
        o = len(pos)
        pos.append(c + [0, 0, 0.0015])
        for i in range(12):
            a = 2 * np.pi * i / 12
            sq = lambda x: np.sign(x) * abs(x) ** 0.6
            pos.append(c + [r[0] * sq(np.cos(a)), r[1] * sq(np.sin(a)), -abs(np.cos(a)) * 0.001])
        for i in range(12):
            tri.append((o, o + 1 + i, o + 1 + (i + 1) % 12))
            uv.append([(0.5, 0.5), (0.4, 0.4), (0.6, 0.4)])
    return _on_head(np.array(pos), np.array(tri), np.array(uv, float), "lens", bones, n)


# --- hair under a hat ----------------------------------------------------------------------------------------------------------

def under_hat(p, ex, body, bones, cloth):
    """Presses hair inside of a hat, seen from the middle of the head, and leaves out what nobody can see."""
    hats = [c for c in cloth if c.name in ("cap", "flat_cap")]
    if not hats:
        return p
    t = mesh.tree(np.vstack([q.pos for q in hats]), np.vstack([q.tri + o for q, o in zip(hats, np.cumsum([0] + [len(q.pos) for q in hats[:-1]]))]))
    eye = (bones.at[bones.id["eye_l"]] + bones.at[bones.id["eye_r"]]) / 2 * 0.1
    top = body[:13380]
    top = top[top[:, 1] > eye[1]]
    mid = np.array([0, eye[1] + 0.035, (top[:, 2].min() + top[:, 2].max()) / 2])
    d = p.pos - mid
    r = np.linalg.norm(d, axis=1)
    d /= np.maximum(r, 1e-6)[:, None]
    deep = np.zeros(len(r), bool)
    for i in range(len(r)):
        h = t.ray_cast(Vector(mid), Vector(d[i]), 0.2)
        if h[0] is not None:
            r[i] = min(r[i], h[3] - ex.get("gap", 0.004))
            e = d[i] - [0, 0.22, 0]
            deep[i] = t.ray_cast(Vector(mid), Vector(e / np.linalg.norm(e)), 0.2)[0] is not None
    p.pos = mid + d * r[:, None]
    p.normal = mesh.smooth(p.pos, p.tri)
    return p.keep(~deep[p.tri].all(1))


HAIR = {"under_hat": under_hat}
