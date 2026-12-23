"""Clothes: cut out of the close-fitting suit of the source along clean lines, set off from the skin, with a hem that has a thickness.

    cloth, hidden = wear(body, folk, skin)      cloth: a Net; hidden(p, w) > 0 where a place of the skin lies under cloth and need not be drawn

A piece in folk["wear"]: {"piece": "trousers", "colour": "2a2d38", "cut": [1.3, 3.9], "loose": 0.03, "weave": "cloth", "trim": "c9a24a"}
Heights of trunk and legs are counted by joints, the same on every body: 0 sole, 1 ankle, 2 knee, 3 hip joint, 4 waist, 5 under the chest, 6 shoulder joint, 7 neck.
Along an arm: 0 shoulder, 1 elbow, 2 wrist.
"""
import numpy as np

import ppl_atlas
import ppl_band
import ppl_body
from ppl_body import BONE, arm_dir
from ppl_net import Net, join, smooth, unit
from ppl_thin import common

ARMS = [BONE[n + s] for s in ("_l", "_r") for n in ("uarm", "farm", "hand", "fing", "tips", "thumb")]
WEAVES = {"cloth": (330, 0.92, 0.22), "knit": (190, 0.95, 0.30), "leather": (420, 0.52, 0.05), "plain": (100, 0.80, 0.10), "metal": (100, 0.38, 0.0)}      # threads a metre, roughness, sheen
PIECES = {
    "trousers": {"net": "tights", "cut": (0.95, 3.95), "loose": 0.019, "fold": 0.8, "layer": 1},
    "shorts": {"net": "tights", "cut": (2.35, 3.95), "loose": 0.020, "fold": 0.6, "layer": 1},
    "tights": {"net": "tights", "cut": (1.05, 4.0), "loose": 0.001, "fold": 0.12, "layer": 1, "weave": "knit"},
    "shirt": {"net": "tights", "cut": (3.7, 9), "arm": 0.55, "loose": 0.012, "fold": 0.6, "neck": (0.075, 0.03), "layer": 2},
    "vest": {"net": "tights", "cut": (3.7, 9), "arm": 0.02, "loose": 0.006, "fold": 0.3, "neck": (0.070, 0.10), "layer": 2, "strap": 0.105},
    "crop": {"net": "tights", "cut": (4.75, 9), "arm": 0.0, "loose": 0.002, "fold": 0.1, "neck": (0.066, 0.10), "layer": 2, "strap": 0.095, "weave": "knit"},
    "jacket": {"net": "tights", "cut": (3.4, 9), "arm": 1.9, "loose": 0.020, "fold": 0.7, "neck": (0.09, 0.02), "open": (0.03, 0.10), "layer": 3},
    "skirt": {"net": "skirt", "cut": (1.6, 3.95), "loose": 0.010, "fold": -0.8, "layer": 3},
    "gloves": {"net": "skin", "part": "hand", "loose": 0.0022, "fold": 0.1, "layer": 4, "weave": "leather", "arm": (1.72, 9)},
    "wraps": {"net": "tights", "sleeve": (1.25, 1.93), "loose": 0.003, "fold": 0.3, "layer": 4},
    "sleeves": {"net": "tights", "sleeve": (0.9, 1.93), "loose": 0.002, "fold": 0.2, "layer": 1},
    "boots": {"net": "tights", "cut": (-9, 1.35), "loose": 0.007, "fold": 0.15, "layer": 2, "weave": "leather", "sole": 0.012},
    "shoes": {"net": "tights", "cut": (-9, 0.86), "loose": 0.006, "fold": 0.1, "layer": 2, "weave": "leather", "sole": 0.012},
    "socks": {"net": "tights", "cut": (-9, 1.4), "loose": 0.001, "fold": 0.2, "layer": 0, "weave": "knit"},
}

BIG = {"trousers", "shorts", "tights", "shirt", "vest", "crop", "jacket", "skirt"}      # so much cloth that points in the middle may go


class Places:
    """Where a point of the rest pose is on the body: height by joints, way along the arm, which part it hangs on."""

    def __init__(self, body):
        r = body.bones
        self.body = body
        neck = r[BONE["neck"], 1]
        crotch, shoulder = r[BONE["thigh_r"], 1], r[BONE["uarm_r"], 1]
        self.y = [-0.02, r[BONE["foot_r"], 1], r[BONE["shin_r"], 1], crotch, crotch + 0.40 * (shoulder - crotch), crotch + 0.70 * (shoulder - crotch), shoulder, max(neck, shoulder + 0.02), max(neck, shoulder + 0.02) + 0.1]

        q = body.rest[np.unique(body.base.faces["body"])]
        self.mid = q[np.abs(q[:, 0]) < 0.03]             # the line down the front and the back

    def collar(self, p, wide, deep):
        """Metres outside of a neck hole: a leaning oval through a place on the chest, one on the back and one on each shoulder. One smooth line."""
        top, z = self.y[7], self.body.bones[BONE["neck"], 2]
        places = []
        for drop, pick in ((deep, np.argmin), (deep * 0.6 - 0.02, np.argmax)):
            near = self.mid[np.abs(self.mid[:, 1] - top + drop) < 0.02]
            places.append(np.array([top - drop, near[pick(near[:, 2]), 2]]))
        middle, half = (places[0] + places[1]) / 2, np.linalg.norm(places[0] - places[1]) / 2
        u = (places[0] - places[1]) / (2 * half)
        q = p[:, 1:] - middle
        t, up = q @ u, q @ np.array([-u[1], u[0]])
        there = np.clip((np.array([top, z]) - middle) @ u / half, -0.7, 0.7)
        w = wide / np.sqrt(1 - there ** 2)
        k = np.hypot(p[:, 0] / w, t / half)
        d = k * (k - 1) / np.maximum(np.hypot(p[:, 0] / w ** 2, t / half ** 2), 1e-6)
        return np.minimum(d + 1.3 * np.maximum(-up, 0), top + 0.05 - p[:, 1])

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
        joint = at.body.bones[BONE["uarm_r"]]
        if one["arm"] >= 0.12:
            edge = (one["arm"] - arm) * 0.28
        else:                                            # an upright cut over the shoulder that turns round under the arm
            below = np.hypot(p[:, 1] - joint[1], p[:, 2] - joint[2]) - (joint[1] - metre(5.2))
            edge = np.maximum(abs(joint[0]) + one["arm"] * 0.2 - side, np.minimum(below, (0.35 - on) * 0.15))
        if "strap" in one:                               # over the shoulders only a strap, under the arm wider
            edge = np.minimum(edge, np.where(p[:, 1] > metre(5.0), one["strap"] + 0.10 * smooth(6.1, 5.0, h) ** 1.5 - side, 9.0))
        d = np.minimum(d, edge)
    if "neck" in one:                                    # wide, deep; and nothing climbs up the neck
        d = np.minimum(d, at.collar(p, *one["neck"]))
    if "open" in one:                                    # open in front: half the gap below and above
        gap = np.interp(h, [3.2, 6.5], [one["open"][0], min(one["open"][1], one["neck"][0] - 0.012)])
        e = np.where(on < 0.5, side - gap + 3 * np.maximum(p[:, 2] + 0.03, 0), 9.0)
        d = np.minimum(d, e) - np.maximum(0.03 - np.abs(d - e), 0) ** 2 / 0.12      # round where the front meets the neck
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
    """-> places, weights: the cloth moves as the skin below it does. At least so far from the skin; `snug`: exactly so far. What one point is pushed its neighbours are too, so that nothing is ragged."""
    skin, normal = body.rest[body.skin_points], body.skin_normals
    leg = lambda w: (w[:, 23:27].sum(1) > 0.6).astype(int) - (w[:, 19:23].sum(1) > 0.6)
    own, its = leg(net.w), leg(body.weight[body.skin_points])      # heavy thighs touch: each cloth looks only at its own
    push, lowest, like = np.zeros(len(p)), np.zeros(len(p)), np.zeros_like(net.w)
    for i in range(0, len(p), 1500):
        q = p[i:i + 1500]
        far = ((q[:, None] - skin[None]) ** 2).sum(-1)
        far += np.abs(own[i:i + 1500, None] - its[None]) > 1
        k = np.argpartition(far, 4, axis=1)[:, :4]
        gap = np.einsum("nkc,nkc->nk", q[:, None] - skin[k], normal[k])
        near = 1 / (np.take_along_axis(far, k, 1) + 1e-5)
        like[i:i + 1500] = np.einsum("nk,nkb->nb", near / near.sum(1, keepdims=True), body.weight[body.skin_points][k])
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
    return p + n * np.maximum(push[id_], lowest)[:, None], like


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


def hem(net, n, thick):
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
    parts.color[:k, 2] = 1.0
    net.n = n
    return join([net, parts])


def slot(folk, colours, colour, weave, name):
    """The number of a colour of this person; there are eight."""
    for i, s in enumerate(colours):
        if s["colour"] == colour and s["weave"] == weave:
            return i
    if len(colours) == 8:
        raise ValueError("%s wears more than eight colours" % folk["name"])
    threads, rough, sheen = WEAVES[weave]
    used = [s["name"] for s in colours]
    colours.append({"name": name if name not in used else "%s_%d" % (name, len(colours)), "colour": colour, "weave": weave, "threads": threads, "rough": rough, "sheen": sheen})
    return len(colours) - 1


def piece(body, at, folk, one, colours, skin, boots=()):
    name = one["piece"]
    if one["net"] == "skin":                             # a glove is the hand once more, with all that it can do
        net = skin.each(lambda a: a.copy())
        net.uv, net.color = np.zeros_like(net.uv), np.ones((len(net.p), 4))
    else:
        net = suit(body, one["net"])
    edge = lambda p, w: inside(at, one, p, w)
    if one["net"] == "tights":                           # small triangles where a seam will be
        net = net.finer(edge, 0.012 + one.get("trim_wide", 0.018) * ("trim" in one), 0.034)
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
        loose = loose * (0.15 + 0.85 * smooth(3.95, 2.5, h)) + one.get("flare", 0.0) * smooth(3.0, 1.0, h)
        for boot in boots:                               # tucked in, and wide again above
            loose = loose * (0.08 + 0.92 * smooth(-0.005, -0.06, inside(at, boot, net.p, net.w)))
    p = net.p + n * (loose + 0.0025 * one["layer"])[:, None]
    fold, q = one["fold"], net.p
    if one["loose"] > 0.009 and one["net"] != "skirt":   # big folds in the shape itself, small ones in the shader
        wave = np.sin(q[:, 1] * 95 + 3.0 * np.sin(q[:, 0] * 31 + q[:, 2] * 23)) * smooth(2.4, 1.0, h) + 0.7 * np.sin(q[:, 1] * 60 + q[:, 0] * 45 + 2.0 * np.sin(q[:, 2] * 30)) * smooth(2.0, 3.0, h)
        wave *= smooth(3.95, 3.5, h) if name in ("trousers", "shorts") else 1.0
        wave *= 0.55 + 0.45 * np.sin(q[:, 0] * 37 + q[:, 1] * 19 + 2.0 * np.sin(q[:, 2] * 41 + q[:, 1] * 13))      # no ring goes all the way round
        p += n * (wave * loose * 0.10 * abs(fold) * (0.25 + 0.75 * smooth(2.0, 1.3, h)) * smooth(0.0, 0.03, far))[:, None]
    if one["net"] == "skirt":
        a = np.arctan2(q[:, 0], -q[:, 2])
        p += n * (np.sin(a * 9 + 1.5 * np.sin(a * 4)) * 0.010 * smooth(3.9, 2.5, h))[:, None]
    if one["net"] != "skin":
        tight = one["loose"] < 0.004
        p, like = off(body, net, p, n, 0.0015 + 0.0006 * one["layer"] + one["loose"] if tight else 0.0012 + 0.0022 * one["layer"] + 0.006 * (one["net"] == "skirt"), tight)
        net.w = like if one["net"] != "skirt" else net.w
    if "sole" in one:                                    # flat below, with an edge that stands out
        line = one["sole"] * 1.6
        p[:, 1] = np.where(q[:, 1] > line + 1e-4, np.maximum(p[:, 1], line), np.where(q[:, 1] > line - 1e-4, line, -0.004))
        p += unit(n * [1, 0, 1]) * (smooth(line + 0.012, line - 0.004, q[:, 1]) * 0.005)[:, None]
    near = smooth(0.05, 0.004, far)                      # near an edge nothing slides along the body: the hem is brought back to its line
    for _ in range(4):
        g = np.stack([edge(p + e, net.w) - edge(p - e, net.w) for e in np.eye(3) * 2e-4], 1)
        g = unit(np.where(np.abs(g) > 1e-3, 0, g))
        miss = edge(p, net.w) - far
        new = p - g * (np.clip(miss, -0.01, 0.01) * near)[:, None]
        p = np.where((np.abs(edge(new, net.w) - far) < np.abs(miss))[:, None], new, p)
    net.p = p + n * (up * 0.0014)[:, None]
    net.color[:, 1] = 1.0
    net.color[:, 2] = 0.8 * smooth(0.006, 0.0, far) * (one["weave"] != "metal")
    net = metric(net, body)
    return hem(net, net.smooth_normals(), one.get("thick", 0.004 if one["weave"] != "leather" else 0.006))


def parted(at, one, folk, colours, net, edge):
    """Divides a piece into its colours: the cloth, a trim along the edge, a stripe down the leg, a sole."""
    def painted(part, colour, weave, name, up=0.0, fold=0.0):
        if len(part.tris):
            part.color = np.tile([slot(folk, colours, colour, weave, name) / 7, up, 0.0, 0.5 - 0.5 * np.clip(fold, -1, 1)], (len(part.p), 1))
        return part
    parts = []

    def split(net, colour, weave, name, up, *limits):    # one limit after the other: a stripe can be finer than a triangle
        rest = []
        for on in limits:
            side = on(net.p, net.w)
            rest.append(net.cut(-side, lambda p, w: -on(p, w)))
            net = net.cut(side, on)
        parts.append(painted(net, colour, weave, name, up))
        return join(rest)
    weave = one["weave"]
    if "sole" in one:
        net = split(net, one.get("sole_colour", "1a1716"), "plain", "sole", 0.0, lambda p, w: one["sole"] * 1.6 - p[:, 1])
    if "trim" in one:
        net = split(net, one["trim"], one.get("trim_weave", weave), "trim", 1.0, lambda p, w: one.get("trim_wide", 0.018) - edge(p, w))
    if "stripe" in one:
        net = split(net, one["stripe"], weave, "stripe", 1.0, lambda p, w: np.abs(p[:, 0]) - 0.09, lambda p, w: p[:, 2] + 0.011, lambda p, w: 0.021 - p[:, 2])
    return join([painted(net, one["colour"], weave, one.get("name", one["piece"]), 0.0, one["fold"])] + parts)


def wear(body, folk, skin):
    """All clothes of a person -> net, gloves (with the moves of the hands), colours, and a test for the skin below."""
    b = body.base
    body.skin_points = np.unique(b.faces["body"])
    body.skin_normals = ppl_body.normals(body.rest, body.base_tris)[body.skin_points]
    at, colours, nets, gloves = Places(body), [], [], []
    list_ = [dict(PIECES.get(x["piece"], {}), **x) for x in folk["wear"]]
    for one in list_:
        one.setdefault("weave", "cloth")
        one.setdefault("colour", "40434c")
    cut = [one for one in list_ if "net" in one]
    for one in cut:
        net = piece(body, at, folk, one, colours, skin, [x for x in cut if x["piece"] == "boots"] if one["piece"] == "trousers" else [])
        for other in cut:                                # what lies under another piece is not drawn
            if other["layer"] > one["layer"]:
                d = under(at, other, net.p, net.w)
                net = net.only(d[net.tris].min(1) < 0.022)
        (gloves if one["net"] == "skin" else nets).append(net)
    for one in list_:
        if "net" not in one:
            nets.append(ppl_band.extra(body, at, folk, one, colours))

    def hidden(p, w):
        d = np.full(len(p), -1.0)
        for one in cut:
            d = np.maximum(d, under(at, one, p, w) - (0.018 if one["net"] != "skin" else 0.006))
        return d
    skin_p, skin_n = body.rest[body.skin_points][::3], body.skin_normals[::3]
    for net in nets:
        net.color[:, 1] *= shade(net.p, net.n if net.n is not None else net.smooth_normals(), skin_p, skin_n)
    return (join(nets) if nets else None), (join(gloves) if gloves else None), colours, hidden
