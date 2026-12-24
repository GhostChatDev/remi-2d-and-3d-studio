"""Our own pieces, made by rule on top of any body: a zip, a long coat skirt, a hood, a pocket, laces, a cap, a knitted cap, glass."""
import numpy as np
from scipy.spatial import cKDTree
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

def cut_at(p, y0, which):
    """Cuts the chosen triangles off below a level, with a clean straight edge."""
    y = p.pos[p.tri][:, :, 1] - y0
    p_in = ~which | (y >= 0).all(1)
    cross = which & (y > 0).any(1) & (y < 0).any(1)
    cols = {"pos": [], "normal": [], "weight": []}
    tri, uv, zone, n0 = [], [], [], len(p.pos)
    for t in np.nonzero(cross)[0]:
        ring = []
        for i in range(3):
            j = (i + 1) % 3
            a, b = y[t, i], y[t, j]
            if a >= 0:
                ring.append((i, i, 0.0))
            if (a >= 0) != (b >= 0):
                ring.append((i, j, a / (a - b)))
        at = []
        for i, j, k in ring:
            for c, v in (("pos", p.pos), ("normal", p.normal), ("weight", p.weight)):
                cols[c].append(v[p.tri[t, i]] * (1 - k) + v[p.tri[t, j]] * k)
            at.append((n0 + len(cols["pos"]) - 1, p.uv[t, i] * (1 - k) + p.uv[t, j] * k))
        for q in range(1, len(at) - 1):
            tri.append([at[0][0], at[q][0], at[q + 1][0]])
            uv.append([at[0][1], at[q][1], at[q + 1][1]])
            zone.append(p.zone[t])
    if not tri:
        return p.keep(p_in)
    q = Part(p.name, np.vstack([p.pos, np.array(cols["pos"])]), np.vstack([p.tri[p_in], np.array(tri)]), np.concatenate([p.uv[p_in], np.array(uv)]),
             np.vstack([p.weight, np.array(cols["weight"])]), {}, np.vstack([p.normal, np.array(cols["normal"])]), np.concatenate([p.zone[p_in], np.array(zone)]))
    return q.keep(np.ones(len(q.tri), bool))


def coat(p, fit, names, ex, body, bones):
    """First half of a long coat: the jacket is cut off straight above its hem. skirt() hangs the long part on it later."""
    z = names.index(ex.get("zone", "jacket"))
    trunk = np.abs(p.pos[p.tri][:, :, 0]).max(1) < 0.30
    arm = [i for n, i in bones.id.items() if n.startswith(("upperarm", "lowerarm", "hand"))]
    trunk &= p.weight[p.tri][:, :, arm].sum((1, 2)) < 0.3
    mine = (p.zone == z) & trunk
    level = p.pos[np.unique(p.tri[mine]), 1].min() + ex.get("trim", 0.06)
    ex["_level"], ex["_zone"] = level, z
    if "pants" in names:                     # all of the trousers, to know later where the legs are under the cloth
        k = p.keep(p.zone == names.index("pants"))
        ex["_legs"] = (k.pos, k.weight)
    p = cut_at(p, level, mine)
    if "buttons" in names:                   # a button that hung on the cut off edge goes as a whole
        b = p.zone == names.index("buttons")
        who = mesh.pieces(p)
        low = np.full(who.max() + 1, 9.0)
        np.minimum.at(low, who, p.pos[p.tri][:, :, 1].min(1))
        far = np.zeros(who.max() + 1)
        np.maximum.at(far, who, np.abs(p.pos[p.tri][:, :, 0]).max(1))
        p = p.keep(~(b & (low[who] < level + 0.02) & (far[who] < 0.2)))
    if "pants" in names:                     # what the skirt hides for good
        p = p.keep(~((p.zone == names.index("pants")) & (p.pos[p.tri][:, :, 1].min(1) > level - ex.get("down", 0.42) + ex.get("legs", 0.24))))
    return p


SKIRT = {"skirt_fl": 32, "skirt_sl": 90, "skirt_bl": 148, "skirt_br": -148, "skirt_sr": -90, "skirt_fr": -32}      # degrees round the body, 0 = front


def skirt(p, ex, bones):
    """Second half of a long coat: one clean sheet from the front edge round the body and 6 cm past the beginning again,
    so that the front lies double. It hangs on six bones of its own, which moves.py keeps outside of the legs."""
    level, down, flare, z = ex["_level"], ex.get("down", 0.42), ex.get("flare", 0.10), ex["_zone"]
    arm = [i for n, i in bones.id.items() if n.startswith(("upperarm", "lowerarm", "hand"))]
    at = p.pos[p.tri]
    m = (p.zone == z) & (p.weight[p.tri][:, :, arm].sum((1, 2)) < 0.3) & (at[:, :, 1].min(1) < level + 0.16) & (np.abs(at[:, :, 0]).max(1) < 0.32)
    j = p.keep(m)
    t = mesh.tree(j.pos, j.tri)
    lo = j.pos[j.pos[:, 1] < level + 0.05]
    mid = np.array([0, 0, (lo[:, 2].min() + lo[:, 2].max()) / 2])
    edge = ex.get("edge", -0.03)                                # x of the front edge one sees; the sheet runs on under it
    over = ex.get("over", 0.075)
    front = lo[:, 2].max() - mid[2]
    way = np.sign(edge) if edge else 1.0
    a_end = np.arctan2(edge, front)
    a_start = np.arctan2(edge - way * over, front)
    n = ex.get("columns", 40)
    ang = a_start + (a_end - a_start + way * 2 * np.pi) * np.linspace(0, 1, n + 1)      # away from the edge, all the way round, back to it
    d = np.stack([np.sin(ang), 0 * ang, np.cos(ang)], 1)

    def out_at(y):
        r = np.full(n + 1, np.nan)
        nn = np.zeros((n + 1, 3))
        for i in range(n + 1):
            for yy in (y, y + 0.006, y + 0.014):
                h = t.ray_cast(Vector(mid * [1, 0, 1] + d[i] * 0.6 + [0, yy, 0]), Vector(-d[i]), 0.6)
                if h[0] is not None:
                    r[i] = 0.6 - h[3]
                    nn[i] = h[1]
                    break
        ok = ~np.isnan(r)
        k = np.arange(n + 1)
        r = np.interp(k, k[ok], r[ok])
        return r
    laps = [level + 0.026, level + 0.012, level + 0.001]
    top = [out_at(y) for y in laps]
    k = np.linspace(0, 1, n + 1)
    layer = np.where(k > 0.5, np.clip((k - 0.80) / 0.12, 0, 1) * 0.0014, -np.clip((0.16 - k) / 0.10, 0, 1) * 0.0010)
    rows = [d * (top[0] - 0.0030)[:, None] + mid + [0, laps[0], 0], d * (top[1] - 0.0015)[:, None] + mid + [0, laps[1], 0], d * (top[2] + 0.0004)[:, None] + mid + [0, laps[2], 0]]
    base = top[2] + 0.0004
    # further down the outline of the hips turns into one soft oval, the same for both layers of the front
    turn_ = (ang - a_start) * way
    g = np.radians(np.arange(0, 360, 5))
    o = np.interp(g, turn_, base)
    for _ in range(8):
        o = (np.roll(o, 1) + 2 * o + np.roll(o, -1)) / 4
    s = np.interp(turn_ % (2 * np.pi), np.append(g, 2 * np.pi), np.append(o, o[0]))
    steps = ex.get("rows", 7)
    wave = lambda a: 0.008 * np.sin(a * 5 + 0.7) + 0.005 * np.sin(a * 9 + 2.0)
    legs = ex["_legs"][0] - mid
    la, lr = np.arctan2(legs[:, 0], legs[:, 2]), np.hypot(legs[:, 0], legs[:, 2])
    need = np.zeros(len(g))
    round_ = lambda v: np.interp(turn_ % (2 * np.pi), np.append(g, 2 * np.pi), np.append(v, v[0]))
    for r in range(1, steps + 1):
        q = r / steps
        y = laps[2] - down * q                                   # wide enough for the trousers under it
        near = np.nonzero(np.abs(legs[:, 1] - y) < 0.05)[0]
        for i, x in enumerate(a_start + g * way):
            f = near[np.abs((la[near] - x + np.pi) % (2 * np.pi) - np.pi) < 0.22]
            if len(f):
                need[i] = max(need[i], lr[f].max() + 0.013)
        more = need.copy()
        for _ in range(5):
            more = np.maximum(need, (np.roll(more, 1) + 2 * more + np.roll(more, -1)) / 4)
        more = round_(more)
        rad = base * (1 - min(q * 5, 1)) + s * min(q * 5, 1) + flare * down * q + wave(ang) * q * q * np.clip(np.sin(k * np.pi) * 5, 0, 1)
        rad = np.maximum(rad, base + (more - base) * min(q * 3, 1))
        twice = turn_ >= 2 * np.pi
        rad[twice] = np.interp(turn_[twice] - 2 * np.pi, turn_, rad)
        rad = rad + layer
        rows.append(d * rad[:, None] + mid + [0, laps[2] - down * q, 0])
    hem = rows[-1] - d * 0.012 + [0, 0.004, 0]                   # turned in, so that the edge has a thickness
    rows.append(hem)
    rows = np.array(rows)
    back = (rows[:, -3] - rows[:, -1]) * [1, 0, 1]               # and so has the front edge: 2 cm go back behind the cloth, along the cloth
    back /= np.maximum(np.linalg.norm(back, axis=1, keepdims=True), 1e-9)
    inside = np.cross(back, [0, 1.0, 0])
    inside *= np.sign(-(inside @ d[-1]))[:, None]
    flap = (rows[:, -1] + back * 0.020 + inside * 0.005)[:, None]
    rows = np.concatenate([rows, flap], 1)
    pos, tri, uv = _grid(rows)
    c = pos[tri]
    if (np.cross(c[:, 1] - c[:, 0], c[:, 2] - c[:, 0]) * (c.mean(1) - mid) * [1, 0, 1]).sum(1).mean() < 0:
        tri, uv = tri[:, ::-1], uv[:, ::-1]
    # weights: at the top like the jacket there, further down the two nearest bones of the skirt
    hold = mesh.carry(j, Part("t", pos, tri, uv, None, normal=np.zeros_like(pos))).weight
    I = bones.id
    names = list(SKIRT)
    az = np.radians([SKIRT[q] for q in names])
    a = np.append(ang, ang[-1])
    a = np.tile(a, len(rows))
    w = np.zeros((len(pos), len(bones.names)))
    order = np.argsort(az)
    az2, nm = az[order], [names[i] for i in order]
    aw = (a - az2[0]) % (2 * np.pi) + az2[0]
    i = np.searchsorted(az2, aw, side="right") - 1
    nxt = (i + 1) % 6
    gap = (az2[nxt] - az2[i]) % (2 * np.pi)
    f = (aw - az2[i]) / gap
    f = f * f * (3 - 2 * f)
    ids = np.array([I[q] for q in nm])
    w[np.arange(len(pos)), ids[i]] += 1 - f
    w[np.arange(len(pos)), ids[nxt]] += f
    g = np.clip((level - pos[:, 1]) / ex.get("soft", 0.12), 0, 1)
    g = (g * g * (3 - 2 * g))[:, None]
    pel = hold * (1 - g) + w * g
    q = Part("skirt", pos, tri, uv, pel)
    hip = bones.at[I["thigh_l"], 1] * 0.1
    r_hinge = np.interp((az2 - ang.min()) % (2 * np.pi), np.sort((ang - ang.min()) % (2 * np.pi)), base[np.argsort((ang - ang.min()) % (2 * np.pi))])
    for b, x, r in zip(nm, az2, r_hinge):
        bones.at[I[b]] = (mid + np.array([np.sin(x) * r, hip, np.cos(x) * r])) * 10
        bones.tip[I[b]] = bones.at[I[b]] - [0, 3, 0]
    low = pos.reshape(rows.shape)[2:-1, :-1]
    ex["_plan"] = {"names": nm, "az": az2, "hinge": hip, "mid": mid, "rows": low, "ang": ang, "legs": ex.get("_legs")}
    # the jacket's soft light runs on over the seam
    q.normal = mesh.smooth(pos, tri)
    first = np.arange(3 * rows.shape[1])
    q.normal[first] = mesh.carry(j, Part("t", pos[first], np.zeros((0, 3), int), np.zeros((0, 3, 2)), None, normal=np.zeros((len(first), 3)))).normal
    return q


def slim(p, fit, names, ex, body, bones):
    """Lets a jacket that stands off like a padded one lie closer: shoulders, chest and arms come in, the front edge and hem stay."""
    z = names.index(ex.get("zone", "jacket"))
    t = _whole_skin(body, bones)
    on = np.zeros(len(p.pos), bool)
    on[np.unique(p.tri[p.zone == z])] = True
    by = np.zeros(len(p.pos))
    way = np.zeros_like(p.pos)
    lo = p.pos[on][:, 1].min()
    for i in np.nonzero(on)[0]:
        h = t.find_nearest(Vector(p.pos[i]))
        q = np.array(h[0]) - p.pos[i]
        d = np.linalg.norm(q)
        way[i] = q / max(d, 1e-6)
        by[i] = max(0.0, min(ex.get("by", 0.016), d - ex.get("gap", 0.012)))
    x, y, zz = p.pos.T
    keep = 1 - np.exp(-(x / 0.105) ** 6) * (zz > 0)              # collar, front edges and what is worn under them stay
    keep = keep * np.clip((y - lo - 0.02) / 0.16, ex.get("hem", 0.35), 1)
    by = by * keep
    _, same = np.unique(np.round(p.pos * 5000).astype(int), axis=0, return_inverse=True)
    same = same.reshape(-1)
    ed = same[np.concatenate([p.tri[:, [0, 1]], p.tri[:, [1, 2]], p.tri[:, [2, 0]]])]
    n = same.max() + 1
    full = np.zeros((n, 3))
    c0 = np.bincount(same, minlength=n)
    for k in range(3):
        full[:, k] = np.bincount(same, (way * by[:, None])[:, k], n) / c0
    for _ in range(ex.get("soft", 8)):
        s, c = full.copy(), np.ones(n)
        for a, b in (ed.T, ed.T[::-1]):
            np.add.at(s, a, full[b])
            np.add.at(c, a, 1)
        full = s / c[:, None]
    p.pos = p.pos + full[same] * on[:, None]
    p.normal = mesh.smooth(p.pos, p.tri)
    if "shirt" in names:                     # what is worn under it moves in as well
        s = p.zone == names.index("shirt")
        if s.any():
            p = mesh.join(p.name, [p.keep(~s), tuck(p.keep(s), [p.keep(p.zone == z)], 0.035, 0.004)])
    return p


def _whole_skin(body, bones):
    return mesh.tree(body[:13380], SKIN_FACES["f"])


SKIN_FACES = {}


CHANGE = {"coat": coat, "slim": slim}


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


def teeth_row(full):
    """Two rows of teeth as smooth bands along the outer side of the ready ones. The single teeth are painted (paint.teeth_picture)."""
    who = mesh.pieces(full)
    ids, n = np.unique(who, return_counts=True)
    mid_z = full.pos[:, 2].max() - 0.048
    got = []
    for i, k in zip(ids, n):
        if k > 1000:
            continue
        v = full.pos[np.unique(full.tri[who == i])]
        for side in ((-1, 1) if np.ptp(v[:, 0]) > 0.0125 and abs(v[:, 0].mean()) < 0.002 else (0,)):      # the two in the middle hang together
            q = v[v[:, 0] * side >= 0] if side else v
            c = q.mean(0)
            out = c - [0, c[1], mid_z]
            out /= np.linalg.norm(out)
            d = (q - c) @ out
            f = q[d > np.quantile(d, 0.8)].mean(0)
            got.append((c[1], f[0], f[2], q[:, 1].min(), q[:, 1].max(), i))
    got = np.array(got)
    parts = []
    # upper and lower teeth differ by the height against their own neighbours, so they are told apart by the order along the row
    split = np.polyfit(got[:, 2], got[:, 0], 1)
    up = got[:, 0] > np.polyval(split, got[:, 2])
    for upper in (True, False):
        r = got[up == upper]
        r = r[np.argsort(r[:, 1])]
        m = len(r) // 2
        r = r[max(0, m - 6):m + 6]
        x, zz, lo, hi = r[:, 1], r[:, 2], r[:, 3], r[:, 4]
        edge = lambda a: np.r_[a[0] * 1.5 - a[1] * 0.5, (a[1:] + a[:-1]) / 2, a[-1] * 1.5 - a[-2] * 0.5]
        X, Z, L, H = edge(x), edge(zz), edge(lo), edge(hi)
        out = np.column_stack([X, 0 * X, Z - mid_z])
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        at = np.column_stack([X, 0 * X, Z])
        up_ = np.array([0, 1.0, 0])
        rows = [at + up_ * (H + 0.004)[:, None] - out * 0.0015, at + up_ * (H - 0.001)[:, None], at + up_ * L[:, None] - out * 0.0006] if upper else \
               [at + up_ * H[:, None] - out * 0.0010, at + up_ * (L + 0.001)[:, None], at + up_ * (L - 0.004)[:, None] - out * 0.0015]
        v = [0.0, 0.15, 0.5] if upper else [0.5, 0.85, 1.0]
        pos = np.vstack(rows)
        n_ = len(X)
        tri, uv = [], []
        for i in range(2):
            for j in range(n_ - 1):
                a, b, c, d = i * n_ + j, i * n_ + j + 1, (i + 1) * n_ + j + 1, (i + 1) * n_ + j
                p = lambda q, w: (0.002 + 0.996 * q / (n_ - 1), v[w])
                tri += [(a, d, c), (a, c, b)]
                uv += [(p(j, i), p(j, i + 1), p(j + 1, i + 1)), (p(j, i), p(j + 1, i + 1), p(j + 1, i))]
        own = full.keep(np.isin(who, got[up == upper][:, 5].astype(int)))          # each row moves with its own teeth only
        parts.append(mesh.carry(own, Part("teeth", pos, np.array(tri), np.array(uv), None, normal=np.zeros_like(pos))))
        parts[-1].normal = mesh.smooth(pos, np.array(tri))
    return mesh.join("teeth", parts)


def close_holes(p, weld=0.002, longest=0.12):
    """Closes small tears: border lines shorter than `longest` metres that no sleeve or hem can be. Says how many it closed and
    how many longer ones (cuffs, hems, collars) stay open."""
    kd = cKDTree(p.pos)
    group = np.arange(len(p.pos))
    for a, b in kd.query_pairs(weld):
        while group[a] != a:
            a = group[a]
        while group[b] != b:
            b = group[b]
        group[max(a, b)] = min(a, b)
    for i in range(len(group)):
        group[i] = group[group[i]]
    t = group[p.tri]
    seen = {}
    for i, q in enumerate(t):
        for k in range(3):
            a, b = q[k], q[(k + 1) % 3]
            if a != b:
                seen.setdefault((min(a, b), max(a, b)), []).append((a, b, i, k))
    follow = {}
    for v in seen.values():
        if len(v) == 1:
            follow.setdefault(v[0][0], []).append(v[0])
    tri, uv, zone, closed, left = [], [], [], 0, 0
    while follow:
        start = next(iter(follow))
        loop, at = [], start
        while at in follow:
            s = follow[at].pop()
            if not follow[at]:
                del follow[at]
            loop.append(s)
            at = s[1]
            if at == start:
                break
        long = sum(np.linalg.norm(p.pos[s[0]] - p.pos[s[1]]) for s in loop)
        if at != start or len(loop) < 3 or long > longest:
            left += 1
            continue
        closed += 1
        one = p.uv[loop[0][2], loop[0][3]]
        for j in range(1, len(loop) - 1):
            tri.append((loop[0][0], loop[j + 1][0], loop[j][0]))
            uv.append((one, one, one))
            zone.append(p.zone[loop[0][2]])
    if tri:
        p.tri = np.vstack([p.tri, np.array(tri)])
        p.uv = np.concatenate([p.uv, np.array(uv)])
        p.zone = np.r_[p.zone, zone]
    return p, closed, left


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


def rubbed(p, zones):
    """Points along open borders and sharp outer edges of a piece: there leather and denim wear off first."""
    t = p.tri[np.isin(p.zone, zones)]
    if len(t) == 0:
        return np.zeros((0, 3))
    _, first, same = np.unique(np.round(p.pos * 3000).astype(int), axis=0, return_index=True, return_inverse=True)
    same = same.reshape(-1)
    pos = p.pos[first]
    q = same[t]
    c = pos[q]
    n = np.cross(c[:, 1] - c[:, 0], c[:, 2] - c[:, 0])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    m = c.mean(1)
    seen = {}
    for i, (a, b, d) in enumerate(q):
        for e in ((a, b), (b, d), (d, a)):
            seen.setdefault((min(e), max(e)), []).append(i)
    out = []
    for (a, b), who in seen.items():
        if a == b:
            continue
        sharp = len(who) == 1 or (len(who) == 2 and n[who[0]] @ n[who[1]] < 0.55 and (m[who[1]] - m[who[0]]) @ n[who[0]] < 0)
        if sharp:
            k = max(2, int(np.linalg.norm(pos[a] - pos[b]) / 0.004))
            f = np.linspace(0, 1, k)[:, None]
            out.append(pos[a] * (1 - f) + pos[b] * f)
    return np.vstack(out) if out else np.zeros((0, 3))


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
