"""Clothes: cut out of the close-fitting suit of the source along clean lines, set off from the skin, with a hem that has a thickness.

    cloth, hidden = wear(body, folk, skin)      cloth: a Net; hidden(p, w) > 0 where a place of the skin lies under cloth and need not be drawn

A piece in folk["wear"]: {"piece": "trousers", "colour": "2a2d38", "cut": [1.3, 3.9], "loose": 0.03, "weave": "cloth", "trim": "c9a24a"}
Heights of trunk and legs are counted by joints, the same on every body: 0 sole, 1 ankle, 2 knee, 3 hip joint, 4 waist, 5 under the chest, 6 shoulder joint, 7 neck.
Along an arm: 0 shoulder, 1 elbow, 2 wrist.
"""
import numpy as np

import ppl_atlas
import ppl_body
from ppl_body import BONE, arm_dir
from ppl_net import Net, join
from ppl_thin import common

ARMS = [BONE[n + s] for s in ("_l", "_r") for n in ("uarm", "farm", "hand", "fing", "tips", "thumb")]
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
WEAVES = {"cloth": (330, 0.92, 0.22), "knit": (190, 0.95, 0.30), "leather": (420, 0.52, 0.05), "plain": (100, 0.80, 0.10), "metal": (100, 0.30, 0.0), "bandage": (700, 0.95, 0.30), "printed": (330, 0.92, 0.22)}      # threads a metre, roughness, sheen
PIECES = {
    "trousers": {"net": "tights", "cut": (0.95, 3.95), "loose": 0.022, "fold": 0.8, "layer": 1},
    "shorts": {"net": "tights", "cut": (2.35, 3.95), "loose": 0.024, "fold": 0.6, "layer": 1},
    "tights": {"net": "tights", "cut": (1.05, 4.0), "loose": 0.001, "fold": 0.12, "layer": 1, "weave": "knit"},
    "shirt": {"net": "tights", "cut": (3.7, 9), "arm": 0.55, "loose": 0.012, "fold": 0.6, "neck": (0.075, 0.03), "layer": 2},
    "vest": {"net": "tights", "cut": (3.7, 9), "arm": 0.02, "loose": 0.006, "fold": 0.3, "neck": (0.070, 0.10), "layer": 2, "strap": 0.105},
    "crop": {"net": "tights", "cut": (4.75, 9), "arm": 0.0, "loose": 0.002, "fold": 0.1, "neck": (0.066, 0.10), "layer": 2, "strap": 0.095, "weave": "knit"},
    "jacket": {"net": "tights", "cut": (3.4, 9), "arm": 1.9, "loose": 0.020, "fold": 0.7, "neck": (0.09, 0.02), "open": (0.03, 0.10), "layer": 3},
    "skirt": {"net": "skirt", "cut": (1.6, 3.95), "loose": 0.010, "fold": -0.8, "layer": 3},
    "gloves": {"net": "skin", "part": "hand", "loose": 0.0022, "fold": 0.1, "layer": 4, "weave": "leather", "arm": (1.72, 9)},
    "wraps": {"net": "tights", "sleeve": (1.25, 2.02), "loose": 0.003, "fold": 0.3, "layer": 4},
    "sleeves": {"net": "tights", "sleeve": (0.9, 1.95), "loose": 0.002, "fold": 0.2, "layer": 1},
    "boots": {"net": "tights", "cut": (-9, 1.35), "loose": 0.007, "fold": 0.15, "layer": 2, "weave": "leather", "sole": 0.012},
    "shoes": {"net": "tights", "cut": (-9, 0.86), "loose": 0.006, "fold": 0.1, "layer": 2, "weave": "leather", "sole": 0.012},
    "socks": {"net": "tights", "cut": (-9, 1.4), "loose": 0.001, "fold": 0.2, "layer": 0, "weave": "knit"},
}


class Places:
    """Where a point of the rest pose is on the body: height by joints, way along the arm, which part it hangs on."""

    def __init__(self, body):
        r = body.bones
        self.body = body
        neck = r[BONE["neck"], 1]
        crotch, shoulder = r[BONE["thigh_r"], 1], r[BONE["uarm_r"], 1]
        self.y = [-0.02, r[BONE["foot_r"], 1], r[BONE["shin_r"], 1], crotch, crotch + 0.40 * (shoulder - crotch), crotch + 0.70 * (shoulder - crotch), shoulder, max(neck, shoulder + 0.02), max(neck, shoulder + 0.02) + 0.1]

    def height(self, p):
        return np.interp(p[:, 1], self.y, [0, 1, 2, 3, 4, 5, 6, 7, 8])

    def along(self, p):
        """0 at the shoulder, 1 at the elbow, 2 at the wrist; small for everything on the trunk."""
        r = self.body.bones
        s = np.where(p[:, 0] < 0, -1.0, 1.0)
        a = np.abs(r[BONE["uarm_r"], 0]), r[BONE["uarm_r"], 1]
        d = arm_dir(1.0)
        t = (np.abs(p[:, 0]) - a[0]) * d[0] + (p[:, 1] - a[1]) * d[1]
        up, low = (np.linalg.norm(r[BONE["uarm_r"] + k + 1] - r[BONE["uarm_r"] + k]) for k in (0, 1))
        return np.interp(t, [-1, 0, up, up + low, up + low + 1], [-1 / up, 0, 1, 2, 2 + 1 / low])

    def on_arm(self, w):
        return w[:, ARMS].sum(1)


def inside(at, one, p, w):
    """> 0 where a piece covers the body, in metres from its edge."""
    h, arm, on = at.height(p), at.along(p), at.on_arm(w)
    side = np.abs(p[:, 0])
    if one.get("part") == "hand":
        lo, hi = one["arm"]
        d = (arm - lo) * 0.25
        if "fingers" in one:                             # without fingers: they end at the first joint
            d = np.minimum(d, (one["fingers"] - arm) * 0.25)
        return np.where(on > 0.5, d, -1.0)
    if "sleeve" in one:
        lo, hi = one["sleeve"]
        d = np.minimum(arm - lo, hi - arm) * 0.27
        d = np.where(on > 0.5, d, -1.0)
        return d if one.get("sides", "both") == "both" else np.where((p[:, 0] < 0) == (one["sides"] == "l"), d, -1.0)
    lo, hi = one["cut"]
    metre = lambda a: np.interp(a, range(9), at.y) if a >= 0 else -9.0
    slope = one.get("slant", 0.0) * p[:, 0]              # a hem that is not level
    low = p[:, 1] - metre(lo) - slope if lo >= 0 else np.full(len(p), 9.0)
    if lo >= 0:
        low = np.where(on > 0.5, 9.0, low)
    high = metre(hi) - p[:, 1] if hi < 8 else np.full(len(p), 9.0)
    if hi < 6:
        high = np.where(on > 0.3, -1.0, high)
    d = np.minimum(low, high)
    if "arm" in one:                                     # how long its sleeve is; without one the hole is a clean upright cut
        shoulder = abs(at.body.bones[BONE["uarm_r"], 0])
        edge = (one["arm"] - arm) * 0.28 if one["arm"] >= 0.12 else np.where(on > 0.02, shoulder + one["arm"] * 0.2 - side, 9.0)
        if "strap" in one:                               # over the shoulders only a strap, under the arm wider
            edge = np.minimum(edge, np.where(p[:, 1] > metre(5.0), one["strap"] + 0.10 * smooth(6.1, 5.0, h) ** 1.5 - side, 9.0))
        d = np.minimum(d, edge)
    if "neck" in one:                                    # wide, deep; and nothing climbs up the neck
        wide, deep = one["neck"]
        top = at.y[7]
        dip, low = np.where(p[:, 2] < 0.0, deep, max(deep * 0.3, 0.02)), np.minimum(p[:, 1] - top, -1e-4)
        k = np.hypot(side / wide, low / dip)
        d = np.minimum(d, np.where(p[:, 1] > top, side - wide, k * (k - 1) / np.hypot(side / wide ** 2, low / dip ** 2)))
        d = np.minimum(d, (np.hypot(side, p[:, 2] - at.body.bones[BONE["neck"], 2]) - 0.066 + (top - p[:, 1]) * 1.2) / 1.56)
    if "open" in one:                                    # open in front: half the gap below and above
        gap = np.interp(h, [3.2, 6.5], one["open"])
        d = np.where((p[:, 2] < 0.0) & (on < 0.5), np.minimum(d, side - gap), d)
    if "slit" in one:                                    # a skirt that is open at the sides, up to there
        away = np.abs(np.arctan2(p[:, 0], -p[:, 2])) - np.pi / 2
        d = np.where(h < one["slit"], np.minimum(d, np.abs(away) * 0.15 - one.get("gap", 0.02)), d)
    if "front" in one:                                   # only a panel in front (or behind: "back")
        d = np.minimum(d, one["front"] - side)
    return d


def under(at, one, p, w):
    """The same for what lies below and can not be seen: of a skirt only the part above its slits."""
    d = inside(at, dict(one, slit=0), p, w)
    if one["net"] == "skirt":
        d = np.minimum(d, p[:, 1] - np.interp(max(one.get("slit", 2.0), 2.0) + 0.25, range(9), at.y))
    return d


def suit(body, group):
    """The suit or the skirt of the source as a net in the rest pose, with half of its triangles."""
    def make():
        b = body.base
        t, u = ppl_atlas.tris4(b.faces["helper-" + group], b.face_uv["helper-" + group])
        poses = [ppl_body.Body({"height": 1.75, "targets": {o + "-young": 1.0, "universal-%s-young-maxmuscle-%sweight" % (s, w): 1.0}}).rest for o, s, w in (("african-male", "male", "max"), ("african-female", "female", "min"))]
        return poses, t, t, None
    t, _ = common(group, 2700 if group == "tights" else 700, make)
    i, back = np.unique(t, return_inverse=True)
    return Net(body.rest[i], back.reshape(-1, 3), body.weight[i])


def off(body, net, p, n, least, snug=False):
    """At least so far from the skin; `snug`: exactly so far. What one point is pushed its neighbours are too, so that nothing is ragged."""
    skin, normal = body.rest[body.skin_points], body.skin_normals
    push, lowest = np.zeros(len(p)), np.zeros(len(p))
    for i in range(0, len(p), 1500):
        q = p[i:i + 1500]
        far = ((q[:, None] - skin[None]) ** 2).sum(-1)
        k = np.argpartition(far, 4, axis=1)[:, :4]
        gap = np.einsum("nkc,nkc->nk", q[:, None] - skin[k], normal[k])
        push[i:i + 1500] = least - (gap.mean(1) if snug else gap.min(1))
        lowest[i:i + 1500] = 0.0015 - gap.min(1)
    push = push if snug else np.maximum(push, 0)
    id_ = net.same()
    e = id_[np.concatenate([net.tris[:, [0, 1]], net.tris[:, [1, 2]], net.tris[:, [2, 0]]])]
    first = np.unique(id_, return_index=True)[1]
    push, need = push[first], push[first] * 0.7
    for _ in range(4):
        total, count = np.zeros(len(push)), np.full(len(push), 1e-9)
        for a, b in ((0, 1), (1, 0)):
            np.add.at(total, e[:, a], push[e[:, b]])
            np.add.at(count, e[:, a], 1)
        push = 0.4 * push + 0.6 * total / count
        push = push if snug else np.maximum(push, need)
    return p + n * np.maximum(push[id_], lowest)[:, None]


def shade(p, n, points, normal):
    """How much light comes in, 0..1: less where another part of the body stands opposite."""
    out = np.ones(len(p))
    for i in range(0, len(p), 1000):
        v = points[None] - p[i:i + 1000, None]
        far = np.linalg.norm(v, axis=2)
        up = np.einsum("nkc,nc->nk", v, n[i:i + 1000]) / np.maximum(far, 1e-6)
        faces = np.maximum(-np.einsum("nkc,kc->nk", v, normal) / np.maximum(far, 1e-6), 0)
        out[i:i + 1000] = np.exp(-(np.maximum(up - 0.1, 0) * faces * (far > 0.012) / (1 + (far / 0.055) ** 2)).sum(1) * 0.16)
    return np.clip(out, 0.25, 1)


def metric(net, body):
    """uv in metres / 4: around each limb and along it. Limbs and trunk meet at a seam, as in clothes."""
    r, w, p = body.bones, net.w, net.p
    limb = np.stack([w[:, :5].sum(1) + w[:, [5, 12]].sum(1), w[:, 6:12].sum(1), w[:, 13:19].sum(1), w[:, 19:23].sum(1), w[:, 23:27].sum(1)], 1)
    of = limb[net.tris].sum(1).argmax(1)
    corner = np.zeros((len(net.tris), 3, 2))
    for k, (bone, size, d) in enumerate(((0, 0.15, None), (6, 0.050, arm_dir(-1.0)), (13, 0.050, arm_dir(1.0)), (19, 0.075, None), (23, 0.075, None))):
        some = of == k
        q = p[net.tris[some]] - (r[bone] if k else [0, 0, 0])
        d = np.array([0, 1.0, 0]) if d is None else -d
        a = unit(np.cross(d, [0, 0, 1.0]))
        angle = np.arctan2(q @ a, -(q @ np.cross(a, d)) * (1 if k else 1))
        angle = angle[:, :1] + (angle - angle[:, :1] + np.pi) % (2 * np.pi) - np.pi
        corner[some] = np.stack([(angle + 2 * np.pi) * size + k * 0.013, q @ d + 1.2], -1) / 4
    key = np.concatenate([net.tris.reshape(-1, 1), np.round(corner.reshape(-1, 2) * 16384).astype(int)], 1)
    _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True)
    i = net.tris.reshape(-1)[first]
    out = net.each(lambda a: a[i])
    out.tris = back.reshape(-1, 3)
    out.uv = corner.reshape(-1, 2)[first]
    return out


def hem(net, n, thick, worn=True):
    """Along every open edge the cloth turns in: a rim as thick as the cloth."""
    e = net.edge()
    if len(e) == 0:
        return net
    i, back = np.unique(e, return_inverse=True)
    back = back.reshape(-1, 2)
    into = np.zeros((len(i), 3))                         # from the edge to the middle of the cloth
    mid = net.p[net.tris].mean(1)
    near = {}
    for f, t in enumerate(net.tris):
        for v in t:
            near.setdefault(v, []).append(f)
    for a, v in enumerate(i):
        into[a] = mid[near[v]].mean(0) - net.p[v]
    out_n = unit(-(into - n[i] * (into * n[i]).sum(1, keepdims=True)))
    rim = net.each(lambda a: a[i])
    k = len(i)
    parts = Net(np.concatenate([net.p[i], net.p[i] - n[i] * thick]), np.concatenate([[(b, a, a + k), (b, a + k, b + k)] for a, b in back]).reshape(-1, 3),
                np.tile(rim.w, (2, 1)), np.tile(rim.uv, (2, 1)), np.tile(rim.color, (2, 1)), {m: np.tile(v, (2, 1)) for m, v in rim.moves.items()}, np.concatenate([unit(out_n + 0.5 * n[i]), unit(out_n - 0.6 * n[i])]))
    parts.color[k:, 1] *= 0.45
    if worn:
        parts.color[:k, 2] = 1.0
    net.n = n
    return join([net, parts])


def slot(folk, colours, colour, weave, name):
    """The number of a colour of this person; there are eight."""
    for i, s in enumerate(colours):
        if s["colour"] == colour and s["weave"] == weave:
            return i
    if len(colours) == 16:
        raise ValueError("%s wears more than sixteen colours" % folk["name"])
    threads, rough, sheen = WEAVES[weave]
    used = [s["name"] for s in colours]
    colours.append({"name": name if name not in used else "%s_%d" % (name, len(colours)), "colour": colour, "weave": weave, "threads": threads, "rough": rough, "sheen": sheen})
    return len(colours) - 1


def piece(body, at, folk, one, colours, skin):
    name = one["piece"]
    if one["net"] == "skin":                             # a glove is the hand once more, with all that it can do
        net = skin.each(lambda a: a.copy())
        net.uv, net.color = np.zeros_like(net.uv), np.ones((len(net.p), 4))
    else:
        net = suit(body, one["net"])
    edge = lambda p, w: inside(at, one, p, w)
    net = net.cut(edge(net.p, net.w), edge)
    if len(net.tris) == 0:
        raise ValueError("%s: nothing is left of the %s; look at its cut" % (folk["name"], name))
    net.n = None
    net = parted(at, one, folk, colours, net, edge)
    far, up = edge(net.p, net.w), net.color[:, 1].copy()  # color.g holds how much higher a trim lies, for now
    n = net.smooth_normals()
    h = at.height(net.p)
    loose = np.full(len(h), one["loose"])
    if name in ("trousers", "shorts", "skirt"):          # close at the belt, wide below
        loose = loose * (0.25 + 0.75 * smooth(3.95, 3.2, h)) + one.get("flare", 0.0) * smooth(3.0, 1.0, h)
    p = net.p + n * (loose + 0.0025 * one["layer"])[:, None]
    fold, q = one["fold"], net.p
    if one["loose"] > 0.009 and one["net"] != "skirt":   # big folds in the shape itself, small ones in the shader
        wave = np.sin(q[:, 1] * 95 + 3.0 * np.sin(q[:, 0] * 31 + q[:, 2] * 23)) * smooth(2.4, 1.0, h) + 0.7 * np.sin(q[:, 1] * 60 + q[:, 0] * 45 + 2.0 * np.sin(q[:, 2] * 30)) * smooth(2.0, 3.0, h)
        p += n * (wave * one["loose"] * 0.10 * abs(fold) * (0.25 + 0.75 * smooth(2.0, 1.3, h)) * smooth(0.0, 0.03, far))[:, None]
    if one["net"] == "skirt":
        a = np.arctan2(q[:, 0], -q[:, 2])
        p += n * (np.sin(a * 9 + 1.5 * np.sin(a * 4)) * 0.010 * smooth(3.9, 2.5, h))[:, None]
    if one["net"] != "skin":
        tight = one["loose"] < 0.004
        p = off(body, net, p, n, 0.0012 + 0.0022 * one["layer"] + (one["loose"] if tight else 0.006 if one["net"] == "skirt" else 0.0), tight)
    if "sole" in one:                                    # flat below, with an edge that stands out
        low = smooth(0.030, 0.012, p[:, 1])
        p[:, 1] = np.where(p[:, 1] < one["sole"] * 1.6, np.where(n[:, 1] < -0.3, -0.004, np.maximum(p[:, 1], 0.004)), p[:, 1])
        p += unit(n * [1, 0, 1]) * (low * 0.006)[:, None]
    left, right = net.w[:, 19:23].sum(1) > 0.8, net.w[:, 23:27].sum(1) > 0.8
    if one["net"] != "skirt":
        p[:, 0] = np.where(left, np.minimum(p[:, 0], -0.003), np.where(right, np.maximum(p[:, 0], 0.003), p[:, 0]))
    net.p = p + n * (up * 0.0014)[:, None]
    net.color[:, 1] = 1.0
    net.color[:, 2] = 0.8 * smooth(0.006, 0.0, far) * (one["weave"] != "metal")
    net = metric(net, body)
    return hem(net, net.smooth_normals(), one.get("thick", 0.004 if one["weave"] != "leather" else 0.006))


def parted(at, one, folk, colours, net, edge):
    """Divides a piece into its colours: the cloth, a trim along the edge, a stripe down the leg, a sole."""
    def painted(part, colour, weave, name, up=0.0, fold=0.0):
        if len(part.tris):
            part.color = np.tile([slot(folk, colours, colour, weave, name) / 15, up, 0.0, 0.5 - 0.5 * np.clip(fold, -1, 1)], (len(part.p), 1))
        return part
    parts = []

    def split(net, on, colour, weave, name, up):
        side = on(net.p, net.w)
        parts.append(painted(net.cut(side, on), colour, weave, name, up))
        return net.cut(-side, lambda p, w: -on(p, w))
    weave = one["weave"]
    if "sole" in one:
        net = split(net, lambda p, w: one["sole"] * 1.6 - p[:, 1], one.get("sole_colour", "1a1716"), "plain", "sole", 0.0)
    if "trim" in one:
        net = split(net, lambda p, w: one.get("trim_wide", 0.018) - edge(p, w), one["trim"], one.get("trim_weave", weave), "trim", 1.0)
    if "stripe" in one:
        net = split(net, lambda p, w: np.minimum(0.016 - np.abs(p[:, 2] - 0.005), np.abs(p[:, 0]) - 0.075), one["stripe"], weave, "stripe", 1.0)
    return join([painted(net, one["colour"], weave, one.get("name", one["piece"]), 0.0, one["fold"])] + parts)


def around(body, at, base, side, high, thick, out=0.0, tilt=0.0):
    """A strap: the line where `side` is 0 on a net, made into a band with clean edges. `high` and `thick` in metres."""
    base.uv[:, 0] = side
    ring = base.cut(side)
    e = ring.edge()
    e = e[np.abs(ring.uv[e, 0]).max(1) < 1e-9]           # not the old edges, only the new one
    id_ = ring.same()
    follow = {id_[b]: (id_[a], a) for a, b in e}
    loops, seen = [], set()
    for start in list(follow):
        if start in seen:
            continue
        loop, x = [], start
        while x in follow and x not in seen:
            seen.add(x)
            x, point = follow[x]
            loop.append(point)
        loops.append(loop)
    nets = []
    for loop in loops:
        p, w = ring.p[loop], ring.w[loop]
        m = len(loop)
        if m < 8:
            continue
        axis = np.linalg.svd(p - p.mean(0))[2][2]
        axis = axis * np.sign(axis[np.argmax(np.abs(axis))])
        far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(np.concatenate([p, p[:1]]), axis=0), axis=1))])
        count = max(14, int(far[-1] / 0.038))
        x = np.linspace(0, far[-1], count + 1)
        pick = lambda v: np.stack([np.interp(x, far, np.append(v[:, k], v[0, k])) for k in range(v.shape[1])], 1)
        p, w = pick(p), pick(w)
        middle = p.mean(0)
        n = unit((p - middle) - axis * ((p - middle) @ axis)[:, None])
        smooth_p = p.copy()
        for _ in range(3):
            smooth_p[:-1] = (np.roll(smooth_p[:-1], 1, 0) + 2 * smooth_p[:-1] + np.roll(smooth_p[:-1], -1, 0)) / 4
            smooth_p[-1] = smooth_p[0]
        p = np.where(((p - smooth_p) * n).sum(1, keepdims=True) > 0, p, smooth_p) + n * out
        shape = [(-0.5, 0.0, -0.9), (-0.5, 0.75, -0.75), (-0.36, 1.0, 0.0), (0.36, 1.0, 0.0), (0.5, 0.75, 0.75), (0.5, 0.0, 0.9)]
        P = np.stack([p + axis * (a * high) + n * (b * thick) for a, b, _ in shape], 1)
        N = np.stack([unit(n + axis * k * 1.6) for _, _, k in shape], 1)
        j = len(shape)
        i = (np.arange(count)[:, None] * j + np.arange(j - 1)[None]).reshape(-1, 1)
        t = np.concatenate([i, i + j, i + j + 1, i, i + j + 1, i + 1], 1).reshape(-1, 3)
        q = P.reshape(-1, 3)
        f = np.cross(q[t[0, 1]] - q[t[0, 0]], q[t[0, 2]] - q[t[0, 0]])
        if f @ N.reshape(-1, 3)[t[0, 0]] < 0:
            t = t[:, [0, 2, 1]]
        uv = np.stack([np.repeat(x, j) / 4, np.tile([(a + 0.5) * high for a, _, _ in shape], count + 1) / 4 + 0.1], 1)
        c = np.ones((len(q), 4))
        c[:, 3] = 0.5
        c[:, 1] = np.tile([0.45, 0.8, 1, 1, 0.8, 0.45], count + 1)
        c[:, 2] = np.tile([0, 1.0, 0.25, 0.25, 1.0, 0], count + 1)
        nets.append(Net(q, t, np.repeat(w, j, 0), uv, c, None, N.reshape(-1, 3)))
    return join(nets)


def box(body, middle, size, turn, weight, round_=0.25):
    """A buckle, a knot, a plate: a block with broken edges. turn: its three directions."""
    g = np.array([-1, -1 + round_, 1 - round_, 1.0])
    x, y = np.meshgrid(g, g, indexing="ij")
    rim = np.maximum(np.abs(x), np.abs(y)) > 0.999
    z = np.where(rim, 0.0, 1.0)
    q = np.stack([x, y, z], -1).reshape(-1, 3)
    n = unit(np.stack([x * rim * 1.2, y * rim * 1.2, np.where(rim, 0.6, 1.0)], -1).reshape(-1, 3))
    i = (np.arange(3)[:, None] * 4 + np.arange(3)[None]).reshape(-1, 1)
    t = np.concatenate([i, i + 4, i + 5, i, i + 5, i + 1], 1).reshape(-1, 3)
    p = middle + (q * size) @ turn
    if np.linalg.det(turn) < 0:
        t = t[:, [0, 2, 1]]
    c = np.ones((16, 4))
    c[:, 3], c[:, 2] = 0.5, rim.reshape(-1) * 0.8
    return Net(p, t, np.tile(weight, (16, 1)), q[:, :2] * 0.01 + 0.2, c, None, n @ turn)


def extra(body, at, folk, one, colours, top):
    """What is not cut from a suit: belts, bands around limbs, a sash with ends that hang."""
    kind = one["piece"]
    base = suit(body, "tights")
    base.p = base.p + base.smooth_normals() * one.get("out", 0.012)
    metre = lambda a: np.interp(a, range(9), at.y)
    h = one.get("at", 3.9)
    paint = lambda net, colour, weave, name: net.color.__setitem__((slice(None), 0), slot(folk, colours, colour, weave, name) / 15)
    if kind in ("belt", "sash"):
        trunk = base.only(at.on_arm(base.w)[base.tris].max(1) < 0.2)
        d = trunk.p[:, 1] - metre(h) - one.get("tilt", 0.0) * trunk.p[:, 0] - 0.25 * (trunk.p[:, 2]) * one.get("dip", 0.4)
        high = one.get("high", 0.045)
        ring = around(body, at, trunk, d, high, one.get("thick", 0.007))
        paint(ring, one["colour"], one["weave"], one.get("name", kind))
        out = [ring]
        front = ring.p[ring.p[:, 2].argmin()]
        mid = np.array([0.0, metre(h), front[2] + 0.002])
        w = np.zeros(27)
        w[BONE["hips"]], w[BONE["spine"]] = 0.7, 0.3
        turn = np.array([[-1.0, 0, 0], [0, 1.0, 0], [0, 0, -1.0]])
        if "buckle" in one:
            b = box(body, mid, np.array([0.030, high * 0.62, 0.012]), turn, w)
            paint(b, one["buckle"], "metal", "buckle")
            out.append(b)
        if kind == "sash":
            b = box(body, mid + [0, -0.004, -0.002], np.array([0.026, high * 0.55, 0.022]), turn, w, 0.45)
            paint(b, one["colour"], one["weave"], "sash")
            out.append(b)
            out += [ends(body, one, side, mid, colours, folk) for side in (-1, 1)]
        return join(out)
    lo = one["on"]                                       # a band on a limb: "arm", "leg"
    sides = {"both": (-1, 1), "l": (-1,), "r": (1,)}[one.get("sides", "both")]
    out = []
    for s in sides:
        half = base.only(((base.p[:, 0] * s)[base.tris].min(1) > 0) & ((at.on_arm(base.w)[base.tris].min(1) > 0.5) == (lo == "arm")))
        d = (at.along(half.p) - h) * 0.27 if lo == "arm" else half.p[:, 1] - metre(h)
        out.append(around(body, at, half, d, one.get("high", 0.03), one.get("thick", 0.005)))
    net = join(out)
    paint(net, one["colour"], one["weave"], one.get("name", "band"))
    return net


def ends(body, one, side, knot, colours, folk):
    """One end of a sash on its chain of bones."""
    names = [n for n, _, _ in body.chain]
    first = 27 + names.index("belt%d_0" % side)
    a, b = body.chain[first - 27][2], body.chain_end["belt%d" % side]
    t = np.linspace(0, 1, 9)
    a = a * [1, 1, 0] + [0, 0, min(a[2], knot[2])]
    p = a + (b - a) * t[:, None] + np.array([0, 0, -0.010]) * np.sin(np.pi * np.minimum(t * 3, 1))[:, None]
    wide = one.get("end_wide", 0.034) * (0.55 + 0.45 * smooth(0, 0.3, t))
    x = np.linspace(-1, 1, 4)
    q = p[:, None] + np.stack([x * wide[:, None], np.zeros((9, 4)), 0.006 * np.cos(x * 4 + t[:, None] * 5) * t[:, None]], -1)
    i = (np.arange(8)[:, None] * 4 + np.arange(3)[None]).reshape(-1, 1)
    tris = np.concatenate([i, i + 1, i + 5, i, i + 5, i + 4], 1).reshape(-1, 3)
    w = np.zeros((36, 27 + len(body.chain)))
    k = np.repeat(np.clip(t * 2 - 0.5, 0, 1), 4)
    w[:, first], w[:, first + 1] = 1 - k, k
    c = np.ones((36, 4))
    c[:, 0], c[:, 3] = slot(folk, colours, one["colour"], one["weave"], "sash") / 15, 0.62
    net = Net(q.reshape(-1, 3), tris, w, np.stack([np.tile(x * 0.03, 9) / 4 + 0.1, np.repeat(t, 4) * 0.1], 1), c)
    return hem(net, net.smooth_normals(), 0.004)


def wear(body, folk, skin):
    """All clothes of a person -> net, gloves (with the moves of the hands), colours, and a test for the skin below."""
    b = body.base
    body.skin_points = np.unique(b.faces["body"])
    body.skin_normals = ppl_body.normals(body.rest, body.base_tris)[body.skin_points]
    at, colours, nets, gloves = Places(body), [], [], []
    import ppl_gear
    skirts, covers, done = [], [], []
    list_ = [dict(PIECES.get(x["piece"], {}), **x) for x in folk["wear"] if x["piece"] not in ppl_gear.PIECE]
    for one in list_:
        one.setdefault("weave", "cloth")
        one.setdefault("colour", "40434c")
    cut = [one for one in list_ if "net" in one]
    for one in cut:
        net = piece(body, at, folk, one, colours, skin)
        for other in cut:                                # what lies under another piece is not drawn
            if other["layer"] > one["layer"]:
                d = under(at, other, net.p, net.w)
                net = net.only(d[net.tris].min(1) < 0.022)
        (gloves if one["net"] == "skin" else nets).append(net)
    for one in list_:
        if "net" not in one:
            nets.append(extra(body, at, folk, one, colours, nets))
    for one in [dict(x) for x in folk["wear"] if x["piece"] in ppl_gear.PIECE]:      # in their order, from the skin outward
        net = ppl_gear.PIECE[one["piece"]](body, at, folk, one, colours, nets + skirts)
        (skirts if one["piece"] == "wrap_skirt" else nets).append(net)
        kind = one["piece"]
        if kind in ("legs", "singlet"):
            covers.append((one, 0.012) if kind == "legs" else (dict(one, cut=[3.4, one["cut"][1]]), 0.13))
        if kind == "wrap_skirt":
            covers.append((dict(cut=(max(one["cut"][0], 2.60), one["cut"][1])), 0.02))
            covers.append((dict(cut=(one["cut"][0], one["cut"][1]), sink=0.012), 9.0))        # not hidden (a kick shows it), only deeper
        if kind == "mitts":
            covers.append(({"part": "hand", "arm": (1.90, 9)}, 0.0))

    def hidden(p, w):
        d = np.full(len(p), -1.0)
        for one in cut:
            d = np.maximum(d, under(at, one, p, w) - (0.018 if one["net"] != "skin" else 0.006))
        for one, edge in covers:
            d = np.maximum(d, inside(at, one, p, w) - edge)
        return d

    def sink(p, w):                                      # and what is still drawn below cloth lies a little deeper than it is
        d = np.zeros(len(p))
        for one, edge in covers:
            if "cut" in one and "part" not in one:
                d = np.maximum(d, one.get("sink", 0.018) * smooth(-0.004, 0.045, inside(at, one, p, w)))
        return d
    hidden.sink = sink
    skin_p, skin_n = body.rest[body.skin_points][::3], body.skin_normals[::3]
    for net in nets + skirts:
        net.color[:, 1] *= shade(net.p, net.n if net.n is not None else net.smooth_normals(), skin_p, skin_n)
    return (join(nets) if nets else None), (join(gloves) if gloves else None), colours, hidden, (join(skirts) if skirts else None)
