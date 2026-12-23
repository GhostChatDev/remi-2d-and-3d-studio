#!/usr/bin/env python3
"""Ink and light: a person as a drawing that turns. python3 tools/people/ink/ink_make.py bohdan [--out folder]

Makes <name>.glb (skin, face, hands, eyes, hair and beard as closed shapes, clothes) and <name>_ink.png (lines, thresholds, signs).
"""
import argparse
import json
import os
import sys
import time

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from ink_base import BONE, HELP, arm_dir, fine, relax, smooth, stand_in, unit      # noqa: E402
import ink_face             # noqa: E402
import ink_paint            # noqa: E402
import ink_wear             # noqa: E402
import ppl_atlas            # noqa: E402
import ppl_body             # noqa: E402
import ppl_face             # noqa: E402
import ppl_glb              # noqa: E402
import ppl_hand             # noqa: E402
import ppl_make             # noqa: E402
import ppl_net              # noqa: E402


def along(body, p, w):
    """Metres along the trunk and legs (up) or along an arm (down), without a jump: spikes of a shadow stand across it."""
    r = body.bones
    out = p[:, 1].copy()
    for s, side in (("_l", -1.0), ("_r", 1.0)):
        a = r[BONE["uarm" + s]]
        t = (p - a) @ arm_dir(side)
        arm = w[:, [BONE[n + s] for n in ("uarm", "farm", "hand", "fing", "tips", "thumb")]].sum(1)
        out = out * (1 - arm) + (a[1] - t) * arm
    return out


def person(folk, to, only=""):
    began = time.time()
    folk = dict(folk, age=float(np.clip((folk["years"] - 20) / 45, 0, 1)))
    body = ppl_body.Body(folk)
    f = fine()
    moves = ppl_face.moves(body)
    hands = {}
    for name, p in ppl_hand.shapes(body).items():
        for s, side in (("_l", -1), ("_r", 1)):
            hands[name + s] = (p - body.rest) * (body.rest[:, :1] * side > 0)
    for s in ("_l", "_r"):
        for part in ("fing", "tips", "thumb"):
            body.weight[:, BONE["hand" + s]] += body.weight[:, BONE[part + s]]
            body.weight[:, BONE[part + s]] = 0
    extra = stand_in(body)
    tris, tri_uv = ppl_make.skin_net(ppl_make.SKIN)
    # soft normals: the light sees big shapes only; fingers, ears and toes keep theirs
    part_of = np.full(len(body.rest), "body", dtype=object)
    for name in ("head", "hand", "foot", "mouth"):
        part_of[np.unique(f.tri[f.part == name])] = name
    soft = relax(body.rest, f.tri, 10, 0.6, np.where(np.isin(part_of, ["hand", "foot"]), 0.8, 0.0))
    n = ppl_body.normals(soft, f.tri)
    s_along = along(body, body.rest, body.weight27)
    base = body.base.points

    def net(some, m, region):
        t = ppl_net.of_points(body, tris[some], tri_uv[some], f.uv, m)
        pair = tris[some].astype(np.int64) * (len(f.uv) + 1) + tri_uv[some]
        i = np.unique(pair) // (len(f.uv) + 1)
        t.n = n[i]
        t.uv2 = np.stack([s_along[i], np.zeros(len(i))], 1) if region != 1 else np.stack([base[i, 0], base[i, 1]], 1)
        t.color = np.ones((len(i), 4))
        t.color[:, 2] = region
        if region == 1:
            t.color[:, 2] = np.where(part_of[i] == "mouth", 0.5, 1.0)       # inside of the mouth: dark
        if region == 1:
            t.color[:, 3] = smooth(0.35, 0.62, base[i, 2])                  # how far the drawing of the face reaches
        return t
    kind = f.uv_part[tri_uv[:, 0]]
    if only == "paint":
        return paint(body, folk, to)
    if only == "hair":                                   # only to have the thinned nets ready
        return __import__("ink_hair").all_of(body, folk, moves, f)

    cloth, colours, hidden, sheet = ink_wear.wear(body, folk, f)
    seen = hidden(body.rest, body.weight27)[tris].min(1) < 0
    # one ring more where two nets meet, so that no hole ever opens between them
    head_, hand_ = np.isin(kind, ["head", "mouth"]), kind == "hand"
    edge = np.zeros(len(body.rest), bool)
    edge[np.intersect1d(np.unique(tris[head_ | hand_]), np.unique(tris[~head_ & ~hand_]))] = True
    ring = (head_ | hand_) & edge[tris].any(1)
    nets = {"face": net(np.isin(kind, ["head", "mouth"]), moves, 1), "hands": net((kind == "hand") & seen, hands, 0) if ((kind == "hand") & seen).any() else None,
            "body": net((~head_ & ~hand_ | ring) & seen, {}, 0)}
    names = ppl_body.NAMES + [c[0] for c in body.chain] + HELP
    glb = ppl_glb.Glb(names, ppl_body.PARENTS + [k for _, k, _ in body.chain] + [k for _, k, _ in extra], np.concatenate([body.bones] + [[p] for _, _, p in body.chain] + [[p] for _, _, p in extra]))
    import ink_hair
    fur = ink_hair.all_of(body, folk, moves, f)
    surfaces = [surface(nets["face"], "skin")] + [surface(x, k) for x, k in fur.get("face", [])]
    glb.mesh("face", surfaces, ppl_face.SHAPES)
    if nets["hands"] is not None:
        glb.mesh("hands", [surface(nets["hands"], "skin")], [s + e for s in ppl_hand.SHAPES for e in ("_l", "_r")])
    glb.mesh("body", [surface(nets["body"], "skin")] + [surface(x, k) for x, k in cloth])
    if fur.get("hair"):
        glb.mesh("hair", [surface(x, k) for x, k in fur["hair"]])
    eyes = ppl_net.join(ppl_face.eyes(body))
    glb.mesh("eyes", [surface(eyes, "eye")])
    glb.mesh("teeth", [surface(teeth(body, moves), "teeth")], ppl_face.SHAPES)
    os.makedirs(to, exist_ok=True)
    glb.write(os.path.join(to, folk["name"] + ".glb"), folk["name"], {"look": body.look, "cloth": colours, "ink": folk.get("ink", {}), "skin": folk["skin"], "hair": folk["hair"], "eyes": folk.get("eyes", "5a3d25"), "radii": radii(body), "skirt": skirt_facts(body, folk)})
    sheet.save(os.path.join(to, folk["name"] + "_cloth.png"))
    print("made  %s: %d triangles, %.0f s" % (folk["name"], sum(len(s["tris"]) for s in glb.all), time.time() - began))
    if only == "":
        paint(body, folk, to)


def paint(body, folk, to):
    paper = ink_paint.Paper(body, folk)
    draw(paper, body, folk)
    paper.save(os.path.join(to, folk["name"] + "_ink.png"))
    ink_face.sheet(folk, os.path.join(to, folk["name"] + "_face.png"))


def skirt_facts(body, folk):
    """What the shader needs to hang a skirt: heights, the body at the waist, how thick the legs are."""
    one = next((o for o in folk["dress"] if o["piece"] == "skirt"), None)
    if one is None:
        return {}
    at = ink_wear.Places(body)
    y1, y0 = (float(np.interp(h, range(9), at.y)) for h in (one["cut"][1], one["cut"][0]))
    p = body.rest[body.skin_points]
    ring = p[(p[:, 1] < y1 + 0.02) & (p[:, 1] > y1 - 0.12) & (np.abs(p[:, 0]) < 0.4) & (body.weight27[body.skin_points][:, 5:19].sum(1) < 0.1)]
    hip = p[(np.abs(p[:, 1] - body.bones[BONE["thigh_r"], 1]) < 0.05) & (body.weight27[body.skin_points][:, 5:19].sum(1) < 0.1)]
    return {"long": y1 - y0, "wide": one.get("wide", 1.45), "band": one.get("band", 0.0), "waist_up": y1 - float(body.bones[0, 1]), "waist": [float(np.abs(ring[:, 0]).max()), float(-ring[:, 2].min()), float(ring[:, 2].max())], "hip": [float(np.abs(hip[:, 0]).max()), float(-hip[:, 2].min()), float(hip[:, 2].max())]}


def radii(body):
    """How thick the limbs are, metres: the shadow of an arm on the chest is that of a round bar."""
    r, p, w = body.bones, body.rest, body.weight27
    out = {}
    for a, b in (("uarm_r", "farm_r"), ("farm_r", "hand_r"), ("thigh_r", "shin_r"), ("shin_r", "foot_r")):
        some = w[:, BONE[a]] > 0.8
        d = unit(r[BONE[b]] - r[BONE[a]])
        v = p[some] - r[BONE[a]]
        out[a[:-2]] = round(float(np.median(np.linalg.norm(v - (v @ d)[:, None] * d, axis=1))), 4)
    head = p[w[:, BONE["head"]] > 0.95]
    out["head"] = round(float((head[:, 0].max() - head[:, 0].min()) * 0.44), 4)
    return out


def draw(paper, body, folk):
    ink_paint.muscles(paper)
    ink_paint.signs(paper)
    f = paper.f
    # furrows of this very body: thin lines, and shadow that gathers there
    fine_ = hollow_of(body, f, 1, 7) / body.scale
    wide = hollow_of(body, f, 3, 40) / body.scale
    paper.off += np.clip(-wide * 34, -0.45, 0.30) * np.where(paper.head, 0.8, 1.0)
    some = ~paper.head & ~paper.trunk | (paper.head & (np.abs(paper.x) > 0.66))
    paper.ink[some] = np.maximum(paper.ink[some], np.clip((fine_[some] - 0.022) * 2.2, -ink_paint.REACH, 0.05))
    import ink_hair
    ink_hair.on_the_skin(paper, folk)


def hollow_of(body, f, near, far):
    return f.of(ink_paint.hollow(body.rest, f.tri, near, far)).astype(np.float32)


def teeth(body, moves):
    """Two flat rows, the upper one a little longer than it is in life: a mouth that shouts shows it. uv.x around the row, color.r 1 above, 0.5 below."""
    up, low, tongue = ppl_face.teeth(body, moves, None)
    up.p = up.p - [0, 0.0055, 0]
    low.tris = low.tris[:, [0, 2, 1]]                    # so that both rows look outward
    for net, c in ((up, 1.0), (low, 0.5)):
        net.color = np.tile([c, 0, 0, 1.0], (len(net.p), 1))
        net.uv = np.stack([(net.uv[:, 0] * 1024 - 660) / 240, (net.uv[:, 1] * 1024 - (810 if c == 1.0 else 846)) / 32], 1)
    return ppl_net.join([up, low])


def surface(net, name):
    s = net.surface(name)
    s["uv2"] = getattr(net, "uv2", None)
    return s


def main():
    p = argparse.ArgumentParser()
    p.add_argument("who", nargs="+")
    p.add_argument("--out", default="ink_people")
    p.add_argument("--only", default="", help="shape: nets and cloth picture. paint: skin and face pictures")
    a = p.parse_args()
    for who in a.who:
        path = os.path.join(HERE, "folk", who + ".json")
        folk = json.load(open(path))
        folk["name"] = who
        person(folk, a.out, a.only)


if __name__ == "__main__":
    main()
