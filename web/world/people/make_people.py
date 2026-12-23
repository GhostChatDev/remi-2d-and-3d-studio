#!/usr/bin/env python3
"""Makes game ready people (.glb) from a table of looks. See README.md for how to run it and where the material comes from.

    PYTHONPATH=<folder with bpy> python3 make_people.py --makehuman DIR --mpfb DIR --pack DIR --photos DIR --out DIR [id ...]
"""
import argparse
import json
import os
import sys
import time

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bpy                # noqa: E402,F401  first: other parts of Blender need it
import body as B          # noqa: E402
import dress              # noqa: E402
import extra              # noqa: E402
import glb                # noqa: E402
import mesh               # noqa: E402
import moves              # noqa: E402
import paint              # noqa: E402
from mesh import Part     # noqa: E402
from PIL import Image, ImageDraw     # noqa: E402

FACE_SHAPES = list(B.SHAPES)


def fit_part(src, name, path, body, weights, shapes, moving=False, cut=None):
    """A ready thing of the packs on this body."""
    f = B.Fitted(path)
    pos = f.place(body)
    sh = {}
    if moving:
        for n, d in shapes.items():
            sh[n] = (f.place(body + d) - pos) * 0.1
    w = f.carry(weights)
    p = Part(name, pos * 0.1, f.obj.f, f.obj.corners(), w, sh)
    return p, f


def flat(p, uv, color):
    """Points as the graphics card wants them: one for every pair of place and picture place."""
    t = p.tri.reshape(-1)
    u = np.round(uv.reshape(-1, 2) * 65536).astype(np.int64)
    _, first, inv = np.unique(np.column_stack([t, u]), axis=0, return_index=True, return_inverse=True)
    at = t[first]
    return {"at": at, "pos": p.pos[at], "normal": p.normal[at], "uv": uv.reshape(-1, 2)[first], "color": color[at], "weight": p.weight[at], "tri": inv.reshape(-1, 3)}


def shapes_of(p, at):
    out = []
    for n in FACE_SHAPES:
        d = p.shapes.get(n)
        if d is None or np.abs(d).max() < 1e-6:
            out.append((np.zeros((len(at), 3)), np.zeros((len(at), 3))))
        else:
            nn = mesh.smooth(p.pos + d, p.tri) - mesh.smooth(p.pos, p.tri)
            nn[np.linalg.norm(d, axis=1) < 1e-7] = 0
            out.append((d[at], nn[at]))
    return out


def to_share(p, tris, spare=None, pull=1.0):
    return mesh.fewer(p, min(1.0, tris / max(len(p.tri), 1)), spare, pull)


def build(src, look, table, args):
    t0 = time.time()
    hero = look.get("size", 512) >= 1024
    size = look.get("size", 512)
    cl = lambda kind, n: os.path.join(src.pack, kind, n, n + ".mhclo")
    used = []

    def take(n):
        src.must_be_free(n)
        used.append(n)
        return n
    body = B.shape(src, look["body"])
    bones = B.Bones(src, body)
    weights = bones.weigh(src, body)
    shapes = B.face_shapes(src)

    # clothes ------------------------------------------------------------------------------------------------------
    cloth, jobs, cut = [], [], np.zeros(B.SPOTS, bool)
    floor = body[:B.SKIN_END, 1].min()
    pants_low = None
    for wear in look["wear"]:
        g = table["garments"][wear["thing"]]
        p, f = fit_part(src, wear["thing"], cl("clothes", take(g["from"])), body, weights, shapes)
        z = dress.zones(f, g["zones"])
        names = [q["name"] for q in g["zones"]]
        keep = wear.get("keep", names)
        p.zone = z
        mask = np.isin(z, [names.index(k) for k in keep])
        if wear.get("below") is not None:           # shoes: only what is not deep inside the trousers
            y = p.pos[p.tri][:, :, 1].min(1)
            mask &= y < pants_low + wear["below"]
        p = p.keep(mask)
        hide = f.cut.copy() if wear.get("cut", True) else np.zeros(B.SPOTS, bool)
        if wear.get("show"):                        # an open collar: skin near the throat stays (place from the neck joint, radius)
            q = wear["show"]
            hide &= np.linalg.norm(body * 0.1 - bones.at[bones.id["neck_01"]] * 0.1 - np.array(q[:3]), axis=1) > q[3]
        cut |= hide
        if any(k in names for k in ("pants",)) and "pants" in keep:
            pants_low = p.pos[np.unique(p.tri[p.zone == names.index("pants")]), 1].min()
        if "shoes" in g.get("tags", []) or "shoes" in keep:
            floor = min(floor, p.pos[:, 1].min() * 10)
        for ex in wear.get("extra", []):
            p = extra.CHANGE[ex["do"]](p, f, names, ex, body * 0.1, bones)
        spec = [dict(wear.get("paint", {}).get(q, q in wear.get("paint", {}) and {} or {"stuff": "cotton", "color": "808080"})) for q in names]
        m = f.mat
        pics = {"diffuse": m.get("diffuseTexture"), "normal": m.get("normalmapTexture"), "ao": m.get("aomapTexture")}
        if g.get("no_normal"):
            pics["normal"] = None
        cloth.append(p)
        jobs.append({"pictures": pics, "paint": spec})
    # what lies under another garment is cut away, then every piece gets its share of triangles
    full = list(cloth)
    for i, wear in enumerate(look["wear"]):
        over = [full[j] for j, w in enumerate(look["wear"]) if w["thing"] in wear.get("under", [])]
        p = cloth[i]
        if over:
            p = extra.tuck(p, over)
            if wear.get("under_hem"):                   # nothing of a waistband shows through a sweater
                p = p.keep(p.pos[p.tri][:, :, 1].min(1) < over[0].pos[np.abs(over[0].pos[:, 0]) < 0.25][:, 1].min() + wear["under_hem"])
            p = p.keep(~extra.covered(p, over, 0.05, 0.0005, rings=4)[p.tri].all(1))
        thin = np.ones(len(p.pos))                  # small parts near the face keep their triangles
        fine = [k for k, q in enumerate(table["garments"][wear["thing"]]["zones"]) if q["name"] in ("shirt", "lapel", "tie") and wear["thing"] != "overalls"]
        thin[np.unique(p.tri[np.isin(p.zone, fine)])] = 0.15
        cloth[i] = to_share(p, wear.get("tris", 4000), thin)
    for ex in look.get("extra", []):
        got = extra.MAKE[ex["do"]](ex, body * 0.1, weights, bones, cloth, src)
        for p, job in got:
            cloth.append(p)
            jobs.append(job)

    # skin, eyes, teeth --------------------------------------------------------------------------------------------
    base = src.base
    bf = base.f
    ok = (base.group == "body") & ~(cut[bf].all(1)) & (bf < B.SKIN_END).all(1)
    skin = Part("skin", body * 0.1, bf, base.corners(), weights, {k: v * 0.1 for k, v in shapes.items()})
    skin.normal[:B.SKIN_END] = mesh.smooth(body[:B.SKIN_END] * 0.1, bf[(bf < B.SKIN_END).all(1)])
    skin = skin.keep(ok)
    high = bones.at[bones.id["head"], 1] * 0.1    # the throat goes inside a collar, never through it
    low = np.where(skin.pos[:, 1] < high)[0]
    was = skin.pos.copy()
    skin = extra.tuck(skin, cloth, 0.022, 0.004)
    keep_ = np.ones(len(was), bool)
    keep_[low] = False
    skin.pos[keep_] = was[keep_]
    skin = skin.keep(~extra.covered(skin, cloth, rings=2)[skin.tri].all(1))
    if look.get("only_head_and_hands"):          # nothing else of this person is bare
        at = skin.pos[skin.tri]
        throat = at[:, :, 1].min(1) > bones.at[bones.id["neck_01"], 1] * 0.1 - 0.06
        skin = skin.keep(throat | (np.abs(at[:, :, 0]).min(1) > 0.28))     # head and forearms, nothing of the trunk
    uvp = np.zeros((len(skin.pos), 2))
    uvp[skin.tri.reshape(-1)] = skin.uv.reshape(-1, 2)
    u, v = uvp[:, 0], uvp[:, 1]
    face = np.clip(1 - np.maximum((np.abs(u - 0.875) - 0.065) / 0.03, (np.abs(v - 0.517) - 0.075) / 0.03), 0, 1) * (u > 0.7)
    ears = np.maximum(*[np.clip(1.5 - np.hypot((u - 0.842) / 0.030, (v - q) / 0.030), 0, 1) for q in (0.375, 0.659)])
    # head and hands have a number of their own: in one pot the face eats up the fingers
    piece = mesh.pieces(skin)
    fingers = (v > 0.79) & (u > 0.36) & (u < 0.77)
    count = np.bincount(piece)
    touch = np.bincount(piece, fingers[skin.tri].any(1), len(count))
    side = touch[piece] > 0.5 * count[piece]
    head = ~side & (count[piece] > 100)          # crumbs of skin left under the clothes go
    if head.sum() < 2000 or side.sum() < 1000:
        raise SystemExit("%s: arms and head hang together, their triangles can not be counted apart" % look["id"])
    for_hands = look.get("hand_tris", 1300)
    pots = []
    for mask, tris, spare in ((head, look.get("skin_tris", 4000 if hero else 3500) - for_hands, 1 - 0.75 * np.maximum(face, 0.8 * ears)),
                              (side, for_hands, np.where(fingers, 0.4, 1.0))):
        pot = skin.keep(mask)
        points = np.unique(skin.tri[mask])
        pots.append(to_share(pot, tris, spare[points], 0.0002))
    skin = mesh.join("skin", pots)
    eyes, ef = fit_part(src, "eyes", cl("eyes", "high-poly"), body, weights, shapes)
    # the clear front of this eye is left out: our shader makes the wet light itself
    eyes = eyes.keep(~(eyes.uv > 0.86).all((1, 2)))
    eyes = eyes.keep((eyes.pos[eyes.tri][:, :, 2].max(1) > bones.at[bones.id["eye_l"], 2] * 0.1 - 0.002))   # nor the back of the ball
    eyes = to_share(eyes, 640 if hero else 440)
    eyes.normal = mesh.smooth(eyes.pos, eyes.tri)
    teeth, tf = fit_part(src, "teeth", cl("teeth", take("teeth_base")), body, weights, shapes, True)
    # only the front teeth are ever seen: the budget goes there
    zf = teeth.pos[teeth.tri][:, :, 2]
    teeth = teeth.keep(zf.min(1) > zf.max() - 0.026)
    teeth = to_share(teeth, 900 if hero else 460)

    # hair ---------------------------------------------------------------------------------------------------------
    hairs, hair_pics, hair_paint = [], [], []

    def add_hair(kind, name, color, tris, moving, strength=1.0):
        p, f = fit_part(src, kind, cl({"hair": "hair", "brows": "eyebrows", "lashes": "eyelashes", "beard": "clothes"}[kind], take(name)), body, weights, shapes, moving)
        if kind == "hair":
            w = np.zeros_like(p.weight)          # hair stays with the head; only long ends follow the neck a little
            low = np.clip((bones.at[bones.id["neck_01"], 1] * 0.1 + 0.03 - p.pos[:, 1]) / 0.12, 0, 0.6)
            w[:, bones.id["head"]] = 1 - low
            w[:, bones.id["spine_03"]] = low
            p.weight = w
        p = to_share(p, tris)
        hairs.append(p)
        hair_pics.append(f.mat.get("diffuseTexture"))
        hair_paint.append((color, strength))
        return p
    H = look["hair"]
    if H.get("from"):
        p = add_hair("hair", H["from"], H["color"], H.get("tris", 2600), False, H.get("full", 1.0))
        for ex in H.get("extra", []):
            hairs[-1] = extra.HAIR[ex["do"]](hairs[-1], ex, body * 0.1, bones, cloth)
    add_hair("brows", look["brows"], look.get("brow_color", H["color"]), 190, True)
    add_hair("lashes", look["lashes"], "0c0a09", 300, True)
    for ex in look.get("glass", []):
        hairs.append(extra.lens(ex, bones, cloth, weights.shape[1]))
        hair_pics.append(np.array([[[0.62, 0.70, 0.74, 0.16]]], np.float32))
        hair_paint.append(("a8b4b8", 1.0))
    if look.get("beard"):
        add_hair("beard", look["beard"], H["color"], 900, True)

    # the skull stays inside the hair
    if H.get("from"):
        im = Image.new("L", (512, 512))
        ImageDraw.Draw(im).polygon([(a * 512, b * 512) for a, b in paint.SCALP], fill=255)
        u2 = np.zeros((len(skin.pos), 2))
        u2[skin.tri.reshape(-1)] = skin.uv.reshape(-1, 2)
        on = paint.blur(np.asarray(im, np.float32) / 255, 5)[np.clip((u2[:, 1] * 512).astype(int), 0, 511), np.clip((u2[:, 0] * 512).astype(int), 0, 511)]
        near_ear = np.min([np.hypot((u2[:, 0] - 0.842) / 0.034, (u2[:, 1] - v0) / 0.034) for v0 in (0.375, 0.659)], 0)
        on = np.clip(on * 2 - 1, 0, 1) * np.clip(near_ear - 1, 0, 1)     # softly less towards the forehead and the ears
        was = skin.pos.copy()
        skin = extra.tuck(skin, [hairs[0]], 0.016, 0.003)
        skin.pos = was + (skin.pos - was) * on[:, None]

    # everything stands on the floor
    up = np.array([0, -floor * 0.1, 0])
    for p in cloth + hairs + [skin, eyes, teeth]:
        p.pos = p.pos + up
    joints = bones.at * 0.1 + up
    joints[0] = 0
    tips = bones.tip * 0.1 + up

    # pictures -----------------------------------------------------------------------------------------------------
    # skin: the back of the head takes little room, the face much
    q = skin.uv.copy()
    uu, vv = q[..., 0], q[..., 1]
    head = (uu.mean(1) > 0.62)
    su = np.where(uu < 0.775, 0.775 + (uu - 0.775) * 0.42, uu)
    sv = np.where(np.abs(vv - 0.517) > 0.175, 0.517 + np.sign(vv - 0.517) * (0.175 + (np.abs(vv - 0.517) - 0.175) * 0.42), vv)
    old_uv = skin.uv
    skin.uv = np.where(head[:, None, None], np.stack([su, sv], -1), q)
    wish = [np.where(head, 1.0, np.where((vv.mean(1) > 0.79) & (uu.mean(1) > 0.36), 0.60, 0.34)), 1.25, 0.5]
    parts = [skin, eyes, teeth]
    at = paint.Atlas(parts, wish, size)
    skin.uv = old_uv
    at.old = at.mix(np.concatenate([p.uv for p in parts]))
    S = look["skin"]
    sfold = os.path.join(src.pack, "skins", take(S["from"]))
    scol, sxy, srough = paint.skin_sources(dict(S, seed=look.get("seed", 1)), sfold, H["color"])
    take(look["eyes"])
    eye_pic = paint.load(os.path.join(src.pack, "eyes", "materials", look["eyes"] + "_eye.png"))[..., :3]
    teeth_pic = paint.load(tf.mat["diffuseTexture"])[..., :3]
    col, xy, orm = at.blank(3), at.blank(2), at.blank(3)
    orm[:, 0] = 1
    for i, pics in enumerate(((scol, sxy, srough), (eye_pic,), (teeth_pic,))):
        m = at.part == i
        r = at.S / size
        im = paint.shrink(at, i, pics[0])
        c = mesh.look_up(im, at.old[m])
        if i == 0:
            col[m] = c
            xy[m] = mesh.look_up(paint.shrink(at, i, sxy), at.old[m])
            orm[m, 1] = mesh.look_up(paint.shrink(at, i, srough[..., None]), at.old[m])[:, 0]
        elif i == 1:
            col[m] = np.clip(c * np.array(look.get("eye_light", [1, 1, 1]), np.float32), 0, 1) * 0.92
            pale = np.clip(1.6 - 4.0 * (c.max(1) - c.min(1)) / np.maximum(c.max(1), 0.05), 0, 1) * np.clip(c.mean(1) * 3 - 1, 0, 1)
            col[m] *= (1 - 0.34 * pale)[:, None]            # the white of an eye is never white
            orm[m, 1] = 0.08
        else:
            col[m] = c * np.array([0.86, 0.80, 0.70], np.float32)
            orm[m, 1] = 0.3
    skin_pics = at.whole(col), paint.to_normal(at.whole(xy)), at.whole(orm)

    ca = paint.Atlas(cloth, [w for w in _wishes(cloth, jobs)], size)
    dn = B.Fitted(cl("clothes", take("male_casualsuit05")))
    donor = dress.Donor(dn, body, dn.mat["normalmapTexture"])
    donor.pos += up
    donor.tree = mesh.tree(donor.pos, donor.tri)
    ccol, cxy, corm = dress.paint_clothes(ca, jobs, donor, args.photos)
    cloth_pics = ccol, paint.to_normal(cxy), corm

    ha = paint.Atlas(hairs, [{"hair": H.get("wish", 1.0), "lens": 0.12, "beard": 0.9}.get(p.name, 1.7) for p in hairs], size)
    hcol, hal = ha.blank(3), ha.blank(1)
    for i, pic in enumerate(hair_pics):
        m = ha.part == i
        im = paint.shrink(ha, i, paint.load(pic)) if isinstance(pic, str) else pic
        c = mesh.look_up(im, ha.old[m])
        rgb = paint.hexa(hair_paint[i][0])
        l = c[:, :3] @ paint.GREY
        full = c[:, 3] > 0.5
        l = l / max(np.median(l[full]) if full.any() else 0.2, 0.02)
        hcol[m] = np.clip(rgb * np.clip(0.25 + 0.75 * l ** 0.8, 0.2, 1.9)[:, None], 0, 1)
        hal[m, 0] = np.clip(c[:, 3] * hair_paint[i][1], 0, 1)
    a = ha.whole(hal)
    solid = ha.whole(np.hstack([hcol * np.maximum(hal, 0.02), np.maximum(hal, 0.02)]), 12)
    hair_pic = np.dstack([solid[..., :3] / np.maximum(solid[..., 3:], 1e-3), a[..., 0]])
    if (~_grow(ha)).any():
        hair_pic[..., 3][~_grow(ha)] = 0

    # soft shade per point, colours of the points ---------------------------------------------------------------------
    solid_parts = [skin, eyes, teeth] + cloth
    sh = mesh.shade(solid_parts + [p for p in hairs if p.name == "hair"], 40 if not args.quick else 12)
    white = lambda p, s, g=0.0, b=0.0: np.column_stack([s, np.full(len(p.pos), g), np.broadcast_to(b, (len(p.pos),)), np.ones(len(p.pos))])
    ear = np.zeros(len(skin.pos))
    uvp = np.zeros((len(skin.pos), 2))
    uvp[skin.tri.reshape(-1)] = skin.uv.reshape(-1, 2)
    for v0 in (0.375, 0.659):
        ear = np.maximum(ear, np.clip(1.6 - np.hypot((uvp[:, 0] - 0.842) / 0.022, (uvp[:, 1] - v0) / 0.022), 0, 1))
    colors = [white(skin, sh[0], 0.0, ear), white(eyes, 0.45 + 0.55 * np.clip(sh[1] * 2, 0, 1), 1.0), white(teeth, 0.12 + 0.88 * sh[2], 0.5)]
    for p, s, job in zip(cloth, sh[3:], jobs):
        kind = np.array([dress.STUFF[(q or {}).get("stuff", "cotton")]["kind"] for q in job["paint"]])
        fuzz = np.array([dict(dress.STUFF[(q or {}).get("stuff", "cotton")], **(q or {})).get("fuzz", 0) for q in job["paint"]])
        z = np.zeros(len(p.pos), int)
        z[p.tri.reshape(-1)] = np.repeat(p.zone, 3)
        colors.append(np.column_stack([s, kind[z], fuzz[z], np.ones(len(s))]))
    k = 3 + len(cloth)
    hcolors = []
    for p in hairs:
        if p.name == "hair":
            hcolors.append(white(p, np.clip(sh[k] * 1.25, 0.25, 1), 0.0))
        else:
            hcolors.append(white(p, np.full(len(p.pos), 0.9), {"lashes": 1.0, "lens": 0.75, "beard": 0.0}.get(p.name, 0.5)))

    # the file ---------------------------------------------------------------------------------------------------------
    g = glb.Glb()
    pic = lambda im, n, q=0: g.picture(im, "%s_%s" % (look["id"], n), q)
    im = lambda a: paint.picture(a)
    nrm = lambda a: paint.picture(a * 0.5 + 0.5)
    small = lambda i: i.resize((i.size[0] // 2, i.size[1] // 2), Image.BOX)
    mats = {}
    for n, (c, nn, o) in (("skin", skin_pics), ("cloth", cloth_pics)):
        t = [pic(im(c), n, 92), pic(nrm(nn), n + "_n"), pic(small(im(o)), n + "_orm", 90)]
        mats[n] = g.material({"name": n, "pbrMetallicRoughness": {"baseColorTexture": {"index": t[0]}, "metallicRoughnessTexture": {"index": t[2]}}, "normalTexture": {"index": t[1]}, "doubleSided": n == "cloth"})
    t = pic(im(hair_pic), "hair")
    mats["hair"] = g.material({"name": "hair", "pbrMetallicRoughness": {"baseColorTexture": {"index": t}, "metallicFactor": 0, "roughnessFactor": 0.6}, "alphaMode": "MASK", "alphaCutoff": 0.45, "doubleSided": True})
    mats["soft"] = g.material({"name": "soft", "pbrMetallicRoughness": {"baseColorTexture": {"index": t}, "metallicFactor": 0, "roughnessFactor": 0.6}, "alphaMode": "BLEND", "doubleSided": True})
    far_pic = _far_picture(skin_pics[0], hair_pic, ccol, 512 if hero else 256)
    mats["far"] = g.material({"name": "far", "pbrMetallicRoughness": {"baseColorTexture": {"index": pic(far_pic, "far", 90)}, "metallicFactor": 0, "roughnessFactor": 0.85}})
    n_b = len(bones.names)
    root = g.node({"name": look["id"]})
    g.j["scenes"][0]["nodes"] = [root]
    bn = [g.node({"name": n, "translation": [float(x) for x in (joints[i] - (joints[bones.parent[i]] if bones.parent[i] >= 0 else 0))]}) for i, n in enumerate(bones.names)]
    for i, p in enumerate(bones.parent):
        if p >= 0:
            g.j["nodes"][bn[p]].setdefault("children", []).append(bn[i])
    inv = np.tile(np.eye(4), (n_b, 1, 1))
    inv[:, 3, :3] = -joints                       # stored column by column
    g.j["skins"].append({"joints": bn, "skeleton": bn[0], "inverseBindMatrices": g.values(inv.reshape(n_b, 16).astype("<f4"), "MAT4")})

    def surf(ps, uvs, cs, mat, with_shapes=False):
        fs, at0, ss = [], 0, []
        for p, uv, c in zip(ps, uvs, cs):
            f = flat(p, uv, c)
            f["tri"] = f["tri"] + at0
            at0 += len(f["pos"])
            fs.append(f)
            if with_shapes:
                ss.append(shapes_of(p, f["at"]))
        cat = {k: np.concatenate([f[k] for f in fs]) for k in ("pos", "normal", "uv", "color", "weight", "tri")}
        sh = [(np.concatenate([s[i][0] for s in ss]), np.concatenate([s[i][1] for s in ss])) for i in range(len(FACE_SHAPES))] if with_shapes else None
        return g.surface(cat["pos"], cat["normal"], cat["uv"], cat["color"], cat["weight"], cat["tri"], mats[mat], sh), len(cat["tri"])
    s1, n1 = surf([skin, eyes, teeth], at.new, colors[:3], "skin", True)
    hard = [i for i, p in enumerate(hairs) if p.name in ("hair", "beard")]
    soft = [i for i in range(len(hairs)) if i not in hard]
    pick = lambda a, i: [a[k] for k in i]
    heads, n2 = [s1], 0
    for which, mat in ((hard, "hair"), (soft, "soft")):
        if which:
            s2, k = surf(pick(hairs, which), pick(ha.new, which), pick(hcolors, which), mat, True)
            heads.append(s2)
            n2 += k
    s3, n3 = surf(cloth, ca.new, colors[3:], "cloth")
    head_i = g.mesh("head", heads, FACE_SHAPES)
    body_i = g.mesh("body", [s3])
    fars, fuv = _far([skin, eyes], at.new, hairs, ha.new, cloth, ca.new, colors, hcolors, args)
    s4, n4 = surf([q[0] for q in fars], fuv, [q[1] for q in fars], "far")
    far_i = g.mesh("far", [s4])
    kids = [bn[0]]
    for n, m in (("Head", head_i), ("Body", body_i), ("Far", far_i)):
        kids.append(g.node({"name": n, "mesh": m, "skin": 0}))
    g.j["nodes"][root]["children"] = kids
    facts = moves.write(g, bn, bones, joints, tips, look)
    path = os.path.join(args.out, look["id"] + ".glb")
    g.save(path)
    tall = max(p.pos[:, 1].max() for p in [skin] + hairs)
    facts.update({"id": look["id"], "name": look.get("name", ""), "near": n1 + n2 + n3, "skin": n1, "hair": n2, "cloth": n3, "far": n4, "bones": n_b, "tall": round(float(tall), 3), "size": size,
                  "eyes_y": round(float(joints[bones.id["eye_l"], 1]), 3), "bytes": os.path.getsize(path), "per_metre": round(ca.density / size, 5), "rest": look.get("rest", {"smile": 0.12}), "used": sorted(set(used))})
    print("%-8s near %5d (skin %d hair %d cloth %d) far %4d bones %d tall %.2f  %.1f MB  %.0f s" % (look["id"], n1 + n2 + n3, n1, n2, n3, n4, n_b, tall, facts["bytes"] / 1e6, time.time() - t0), flush=True)
    if args.pictures:
        for n, a in (("skin", skin_pics[0]), ("skin_n", skin_pics[1] * .5 + .5), ("cloth", ccol), ("cloth_n", cloth_pics[1] * .5 + .5), ("orm", corm), ("hair", hair_pic)):
            paint.picture(a).save(os.path.join(args.pictures, look["id"] + "_" + n + ".png"))
        far_pic.save(os.path.join(args.pictures, look["id"] + "_far.png"))
    return facts


def fine_pictures(args):
    """Three small patterns all people share: leather, woven cloth and pores. Red and green = tilt, blue = light and dark."""
    def out(n, xy, l, side=512):
        l = np.clip(0.5 + (l - l.mean()) * 1.0, 0, 1)
        paint.picture(np.dstack([np.clip(xy * 0.5 + 0.5, 0, 1), l])).resize((side, side), Image.LANCZOS).save(os.path.join(args.out, n + ".png"))
    a = paint.Photo.get(args.photos, "brown_leather")
    out("fine_leather", a.n[..., :2] * 2 - 1, a.d @ paint.GREY)
    a = paint.Photo.get(args.photos, "fabric_pattern_07")
    out("fine_weave", a.n[..., :2] * 2 - 1, 1 - a.r[..., 0])
    n, g = 256, np.random.default_rng(4)
    h = np.zeros((n, n), np.float32)
    yy, xx = np.mgrid[0:n, 0:n]
    for x, y, r in zip(g.random(420) * n, g.random(420) * n, 2.0 + 3.2 * g.random(420) ** 2):   # small dents that go round the edge
        dx, dy = (xx - x + n / 2) % n - n / 2, (yy - y + n / 2) % n - n / 2
        h -= np.exp(-(dx * dx + dy * dy) / (r * r)) * (0.5 + 0.5 * r / 4)
    out("fine_skin", np.clip(paint.bumps(h, 1.3), -0.8, 0.8), h, 256)


def _grow(a):
    m = a.mask.reshape(a.side, a.S // a.side, a.side, a.S // a.side).any((1, 3))
    for d in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        m = m | np.roll(m, d, (0, 1))
    return m


def _wishes(parts, jobs):
    for p, j in zip(parts, jobs):
        yield np.array([(q or {}).get("room", 1.0) for q in j["paint"]])[p.zone].astype(float)


def _far_picture(skin, hair, cloth, side):
    """All in one small picture: skin top left, hair top right (without holes), clothes below."""
    h = side // 2
    out = Image.new("RGB", (side, side))
    f = lambda a: paint.picture(a[..., :3])
    out.paste(f(skin * 0.80).resize((h, h), Image.BOX), (0, 0))         # the skin shader gives back less light too
    out.paste(f(hair).resize((h, h), Image.BOX), (h, 0))
    out.paste(f(cloth).resize((side, h), Image.BOX), (0, h))
    return out


def _far(skins, suv, hairs, huv, cloth, cuv, colors, hcolors, args):
    """The far body: one draw call, about 3000 triangles."""
    out, uvs = [], []

    def one(p, uv, c, tris, box, spare=None):
        q = Part(p.name, p.pos, p.tri, uv, np.hstack([p.weight, c]), normal=p.normal)
        q = to_share(q, tris, spare)
        col = q.weight[:, -4:]
        q.weight = q.weight[:, :-4]
        out.append((q, col))
        uvs.append(q.uv * np.array(box[2:]) + np.array(box[:2]))
    one(skins[0], suv[0], colors[0], 760, (0, 0, .5, .5))
    one(skins[1], suv[1], colors[1], 60, (0, 0, .5, .5))
    total = sum(len(p.tri) for p in cloth)
    for p, u, c in zip(cloth, cuv, colors[3:]):
        one(p, u, c, max(1700 * len(p.tri) / total, 24), (0, .5, 1, .5))
    for p, u, c in zip(hairs, huv, hcolors):
        if p.name in ("hair", "beard"):
            one(p, u, c, 440, (.5, 0, .5, .5))
        elif p.name == "brows":
            one(p, u, c, 24, (.5, 0, .5, .5))
    return out, uvs


def main():
    a = argparse.ArgumentParser()
    for n in ("makehuman", "mpfb", "pack", "photos", "out"):
        a.add_argument("--" + n, required=True)
    a.add_argument("--looks", default=os.path.join(HERE, "looks.json"))
    a.add_argument("--pictures", default="", help="folder for the painted pictures, to look at them")
    a.add_argument("--quick", action="store_true", help="coarse soft shade, for tries")
    a.add_argument("ids", nargs="*")
    args = a.parse_args()
    os.makedirs(args.out, exist_ok=True)
    table = json.load(open(args.looks))
    fine_pictures(args)
    src = B.Source(args.makehuman, args.mpfb, args.pack)
    book = os.path.join(args.out, "people.json")
    facts = json.load(open(book)) if os.path.exists(book) else {}
    for look in table["people"]:
        if args.ids and look["id"] not in args.ids:
            continue
        facts[look["id"]] = build(src, look, table, args)
        json.dump(facts, open(book, "w"), indent=1)


if __name__ == "__main__":
    main()
