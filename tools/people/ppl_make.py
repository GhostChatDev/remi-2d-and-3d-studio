"""Puts a person together: skin, face, hands, clothes, hair -> <name>.glb and two pictures beside it."""
import os

import numpy as np
from PIL import Image

import ppl_atlas
import ppl_beard
import ppl_body
import ppl_face
import ppl_glb
import ppl_hair
import ppl_hand
import ppl_net
import ppl_paint
import ppl_wear
from ppl_body import BONE, Body
from ppl_thin import common, thin

PLAIN = {"height": 1.75, "targets": {"caucasian-male-young": 0.5, "asian-female-young": 0.5, "universal-male-young-maxmuscle-averageweight": 0.5, "universal-female-young-maxmuscle-averageweight": 0.5}}


PIECES = list(ppl_wear.PIECES) + ["belt", "sash", "band"]
SKIN, LIGHT = 9800, 4900       # triangles of the whole skin, and in the version for phones


def skin_net(want):
    """The skin with fewer points, the same for everybody: the face keeps most."""
    def make():
        a = ppl_atlas.atlas()
        b = Body(PLAIN)
        m = ppl_face.moves(b)
        h = ppl_hand.shapes(b)
        man, woman = (Body({"height": 1.75, "targets": {o + "-young": 1.0, "universal-%s-young-maxmuscle-%sweight" % (s, w): 1.0}}).rest for o, s, w in (("african-male", "male", "max"), ("african-female", "female", "min")))
        p = b.base.points
        care = np.ones(len(p))
        front = (p[:, 1] > 6.1) & (p[:, 2] > 0.5) & (np.abs(p[:, 0]) < 0.7)
        care[front] = 9.0
        near = lambda x, y, r: front & (np.hypot((np.abs(p[:, 0]) - x) / r, (p[:, 1] - y) / (r * 0.6)) < 1)
        care[near(0.31, 7.29, 0.22) | near(0.0, 6.61, 0.33)] = 20.0
        care[np.unique(a.tri[a.part == "mouth"])] = 0.6
        care[(np.abs(p[:, 0]) > 0.7) & (p[:, 1] > 6.7)] = 2.0
        care[np.unique(a.tri[a.part == "foot"])] = 0.4
        care[np.unique(a.tri[a.part == "hand"])] = 1.2
        poses = [b.rest, b.rest + m["jaw_open"], b.rest + m["blink_l"] + m["blink_r"], h["fist"], h["open"], man, woman]
        some = a.part != "small"                         # the inside of the eye holes: nobody sees it
        return (poses,) + (skin_net(SKIN) if want < SKIN else (a.tri[some], a.tri_uv[some])) + (care,)
    return common("skin", want, make)


def fewer(net, want, fine=None, dear=30.0):
    """The same points with fewer triangles, for phones. Where `fine` is true (trims, belts, soles, hems) triangles go last."""
    net.light = None
    if len(net.tris) > want:
        id_ = net.same()
        id_ = np.unique(id_, return_index=True)[1][id_]      # of the points at one place the first stands for all
        care = np.ones(len(net.p))
        if fine is not None:
            np.maximum.at(care, id_, np.where(fine, dear, 1.0))
        net.light = thin([net.p], id_[net.tris], net.tris, want, care)[1]
    return net


def details(net, colours):
    """Points of what is narrow: every piece but the big ones, and the edge of all."""
    big = np.array([s["name"].rsplit("_", 1)[0] in ppl_wear.BIG for s in colours])
    return ~big[np.round(net.color[:, 0] * 7).astype(int)] | (net.color[:, 2] > 0.3)


def how_to_read(path):
    """Tells Godot how it must read a file, before it reads it with settings that suit flat pictures: far away they would flicker."""
    kind, words = ("scene", ["meshes/ensure_tangents=false", "meshes/generate_lods=false"]) if path.endswith(".glb") else ("texture", ["mipmaps/generate=true", "detect_3d/compress_to=0"])
    if not os.path.exists(path + ".import"):
        with open(path + ".import", "w") as f:
            f.write("[remap]\n\nimporter=\"%s\"\n\n[params]\n\n%s\n" % (kind, "\n".join(words)))


def person(folk, to):
    folk = dict(folk, age=float(np.clip((folk["years"] - 20) / 45, 0, 1)))
    body = Body(folk)
    a = ppl_atlas.atlas()
    tris, tri_uv = skin_net(SKIN)
    whole = tris
    moves = ppl_face.moves(body)
    hands = {}
    for name, p in ppl_hand.shapes(body).items():
        for s, side in (("_l", -1), ("_r", 1)):
            hands[name + s] = (p - body.rest) * (body.rest[:, :1] * side > 0)
    for s in ("_l", "_r"):                               # the hand is one piece; its shapes bend the fingers
        for part in ("fing", "tips", "thumb"):
            body.weight[:, BONE["hand" + s]] += body.weight[:, BONE[part + s]]
            body.weight[:, BONE[part + s]] = 0
    at = ppl_wear.Places(body)                           # what a glove can be cut from: the hand and half of the forearm
    low = ((at.along(body.rest) > 1.4) & (at.on_arm(body.weight) > 0.9))[tris].all(1)
    hand_net = ppl_net.of_points(body, tris[low], tri_uv[low], a.uv, hands)
    cloth, gloves, colours, hidden = ppl_wear.wear(body, folk, hand_net)
    seen = hidden(body.rest, body.weight)[tris].min(1) < 0
    tris, tri_uv = tris[seen], tri_uv[seen]
    where = np.array([{"head": 0, "mouth": 0, "hand": 1}.get(x, 2) for x in a.uv_part[tri_uv[:, 0]]])
    nets = [ppl_net.of_points(body, tris[where == k], tri_uv[where == k], a.uv, m) if (where == k).any() else None for k, m in ((0, moves), (1, hands), (2, {}))]
    n = ppl_body.normals(body.rest, a.tri)               # one skin: the light must not see where it is cut
    few, few_uv = skin_net(LIGHT)
    few_seen = hidden(body.rest, body.weight)[few].min(1) < 0
    few, few_uv = few[few_seen], few_uv[few_seen]
    for k, net in enumerate(nets):
        if net is None:
            continue
        pair = lambda t, u: t.astype(np.int64) * (len(a.uv) + 1) + u
        used = np.unique(pair(tris[where == k], tri_uv[where == k]))
        net.n = n[used // (len(a.uv) + 1)]
        light = pair(few, few_uv)
        light = light[np.isin(light, used).all(1)]
        net.light, net.color = np.searchsorted(used, light), None
    chance = np.random.default_rng(len(folk["name"]) * 7 + 1)
    man = ppl_paint.is_man(folk)
    fur = ppl_face.lashes(body, moves, (0.0, 0.875, 0.25, 1.0), folk.get("lashes", 0.80 - 0.42 * man))
    if "beard" in folk:
        fur.append(ppl_beard.beard(body, folk, whole, moves, chance, ppl_paint.beard_zone))
    if cloth is not None:
        cloth = fewer(cloth, 4800, details(cloth, colours))      # small triangles are needed at the seams, not in the middle
        cloth.tris, cloth.light = cloth.tris if cloth.light is None else cloth.light, None
        cloth = cloth.tidy()
        fewer(cloth, 3400, details(cloth, colours), 4.0)
    names = ppl_body.NAMES + [n for n, _, _ in body.chain]
    glb = ppl_glb.Glb(names, ppl_body.PARENTS + [k for _, k, _ in body.chain], np.concatenate([body.bones] + [[p] for _, _, p in body.chain]))
    glb.mesh("face", [ppl_net.join([nets[0]] + ppl_face.teeth(body, moves, a), False).surface("skin"), ppl_net.join(fur).surface("hair")], ppl_face.SHAPES)
    glb.mesh("hands", [m.surface(n) for m, n in ((nets[1], "skin"), (gloves, "cloth")) if m is not None], [s + e for s in ppl_hand.SHAPES for e in ("_l", "_r")])
    glb.mesh("body", [m.surface(n) for m, n in ((nets[2], "skin"), (cloth, "cloth")) if m is not None])
    hair = ppl_hair.hair(body, folk, chance)
    if hair is not None:
        glb.mesh("hair", [hair.surface("hair")])
    glb.mesh("eyes", [ppl_net.join(ppl_face.eyes(body)).surface("eye")])
    os.makedirs(to, exist_ok=True)
    name = folk["name"]
    glb.write(os.path.join(to, name + ".glb"), name, {"look": body.look, "eyes": folk.get("eyes", "5a3d25"), "hair": folk["hair"]["colour"], "tips": folk["hair"].get("tips", folk["hair"]["colour"]), "cloth": colours, "say": folk.get("say", "")})
    colour, depth = ppl_paint.paint(body, folk)
    for word, picture in (("skin", colour), ("depth", depth)):
        Image.fromarray(np.round(picture * 255).astype(np.uint8)).save(os.path.join(to, "%s_%s.webp" % (name, word)), quality=82, method=6)
    return {"triangles": sum(len(s["tris"]) for s in glb.all), "light": sum(len(s["light"]) for s in glb.all), "kb": round(sum(os.path.getsize(os.path.join(to, name + e)) for e in (".glb", "_skin.webp", "_depth.webp")) / 1024)}
