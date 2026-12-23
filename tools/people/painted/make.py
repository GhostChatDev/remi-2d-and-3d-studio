"""python3 make.py <out folder> bohdan tavita ramiro      -> <name>.glb with <name>_skin.webp, _skin2 (stroke, open, gloss), _skin3 (slopes), and the same for wear"""
import os
import sys
import time

import numpy as np
from PIL import Image

import hairdo
import hero
import ppl_atlas
import ppl_body
import ppl_face
import ppl_glb
import ppl_hand
import ppl_net
import sheet
import skinpaint
import wardrobe
import wearpaint
from folk2 import FOLK
from ppl_body import BONE
from ppl_thin import thin
from shapes import smooth, welded


# a hand like a wrestler's: open, every finger bent a little and on its own
ppl_hand.SHAPES["claw"] = {2: (8, 44, 62, 0.17), 3: (6, 42, 60, 0.03), 4: (8, 44, 62, -0.11), 5: (12, 48, 66, -0.27)}
ppl_hand.THUMB["claw"] = ((0.60, 0.70, 0.38), (0.74, 0.54, 0.40), (0.88, 0.28, 0.38))
ppl_hand.PRESS["claw"] = 0.0


def light_in(points, normals, parts, reach=0.15):
    """How open every point is among all nets of a person. parts: [(p, tris)]. Limbs that only stand close in the rest pose do not darken each other: that shade would stay when they part."""
    got = [hero.discs(p, t, 3) for p, t in parts]
    q, m, a = (np.concatenate([g[k] for g in got]) for k in range(3))
    q, m, a = q.astype(np.float32), m.astype(np.float32), a.astype(np.float32)
    out = np.ones(len(points))
    cell = np.floor(points / 0.10).astype(int)
    _, back = np.unique(cell, axis=0, return_inverse=True)
    back = back.reshape(-1)
    for c in range(back.max() + 1):
        i = np.flatnonzero(back == c)
        lo, hi = points[i].min(0) - reach * 1.5, points[i].max(0) + reach * 1.5
        k = ((q > lo) & (q < hi)).all(1)
        if k.any():
            out[i] = hero.occlusion((points[i] + normals[i] * 0.003).astype(np.float32), normals[i].astype(np.float32), q[k], m[k], a[k], reach)
    return np.clip(out, 0.05, 1)


def save(path, picture, quality=90):
    Image.fromarray(np.round(np.clip(picture, 0, 1) * 255).astype(np.uint8)).save(path, quality=quality, method=4)


def make(who, to, skin=14000):
    clock = time.time()
    say = lambda *a: print("  %5.1f s " % (time.time() - clock), *a, flush=True)
    folk = dict(FOLK[who])
    b = hero.Hero(folk)
    a = ppl_atlas.atlas()
    moves = ppl_face.moves(b)
    for k, v in folk.get("mimic", {"brow_down": 0.65}).items():      # eyes that can be read from afar: brows press down less
        moves[k] = moves[k] * v
    hands = {}
    for name, p in ppl_hand.shapes(b).items():
        for s, side in (("_l", -1), ("_r", 1)):
            hands[name + s] = (p - b.rest) * (b.rest[:, :1] * side > 0)
    for s in ("_l", "_r"):
        for part in ("fing", "tips", "thumb"):
            b.weight[:, BONE["hand" + s]] += b.weight[:, BONE[part + s]]
            b.weight[:, BONE[part + s]] = 0
    say("body")
    closet, extra, info, hidden = wardrobe.dress(b, folk)
    locks, under, ex2, sway = hairdo.groom(b, folk, moves, 27 + len(extra))
    extra += ex2
    info["sway"] = info.get("sway", []) + sway
    pieces = closet.pieces + locks
    say("%d pieces" % len(pieces))
    z = np.load(__import__("ppl_data").home() + "/skin_%d.npz" % skin)
    t, tu = z["tris"], z["uv"]
    seen = hidden(b.rest, b.weight)[t].min(1) < 0
    t, tu = t[seen], tu[seen]
    # light that comes in: skin and clothes shade each other
    parts = [(b.rest, a.tri)] + [(o.p, o.tris) for o in pieces]
    skin_i = np.unique(a.tri)
    normals = [o.normals() for o in pieces]
    points = np.concatenate([b.rest[skin_i]] + [o.p for o in pieces])
    normal = np.concatenate([b.n[skin_i]] + normals)
    ao = light_in(points, normal, parts)
    legs = lambda w: np.stack([w[:, 19:23].sum(1), w[:, 23:27].sum(1)], 1)
    own = np.concatenate([legs(b.weight[skin_i])] + [legs(o.w) for o in pieces])
    weight = [b.weight] + [o.w for o in pieces]
    for k in (0, 1):                                     # a leg alone: what belongs to the other one is left out
        some = np.flatnonzero(own[:, k] > 0.02)
        alone = [(p, t[legs(w)[t].mean(1)[:, 1 - k] < 0.35]) for (p, t), w in zip(parts, weight)]
        much = smooth(0.05, 0.6, own[some, k])
        ao[some] = ao[some] * (1 - much) + light_in(points[some], normal[some], alone) * much
    skin_ao = np.ones(len(b.rest))
    skin_ao[skin_i] = ao[:len(skin_i)]
    cut = np.cumsum([len(skin_i)] + [len(o.p) for o in pieces])
    aos = [ao[cut[k]:cut[k + 1]] for k in range(len(pieces))]
    q = b.base.points[skin_i]                            # an eye is not a hole: light gets in under the brow
    eye = np.exp(-(np.hypot((np.abs(q[:, 0]) - 0.31) / 0.30, (q[:, 1] - 7.30) / 0.17)) ** 4) * (q[:, 2] > 0.6)
    ao[:len(skin_i)] = np.maximum(ao[:len(skin_i)], 0.72 * eye)
    fork = np.concatenate([np.zeros(len(skin_i))] + [np.asarray(o.more.get("fork", np.zeros(len(o.p)))) for o in pieces])
    ao = np.maximum(ao, 0.62 * smooth(0.0, 0.5, fork))
    say("light")
    curve = hero.curvature(b.rest, a.tri, (1, 5))
    if not os.environ.get("KEEP"):                       # KEEP=1: the skin stays as it was painted last
        colour, touch, slope = skinpaint.paint(b, folk, skin_ao, curve, under)
        save(to + "/%s_skin.webp" % who, colour)
        save(to + "/%s_skin2.webp" % who, touch, 85)
        save(to + "/%s_skin3.webp" % who, np.concatenate([slope * 0.4 + 0.5, slope[..., :1] * 0 + 0.5], -1), 92)
    say("skin painted")
    colour, touch, slope, uv = wearpaint.paint(pieces, aos, folk)
    save(to + "/%s_wear.webp" % who, colour)
    save(to + "/%s_wear2.webp" % who, touch, 85)
    save(to + "/%s_wear3.webp" % who, np.concatenate([slope * 0.4 + 0.5, slope[..., :1] * 0 + 0.5], -1), 92)
    say("wear painted")
    # the file
    count = 27 + len(extra)
    H = hero.help_bones(b)
    wide = lambda w: hero.helpers(np.pad(w, ((0, 0), (0, count - w.shape[1]))))
    part = a.uv_part[tu[:, 0]]

    def net(some, m):
        n = ppl_net.of_points(b, t[some], tu[some], a.uv, m)
        i = np.unique(t[some].astype(np.int64) * (len(a.uv) + 1) + tu[some]) // (len(a.uv) + 1)
        n.n, n.w = b.n[i], wide(b.weight)[i]
        return n
    head, hand = np.isin(part, ["head", "mouth"]), part == "hand"
    glb = ppl_glb.Glb(ppl_body.NAMES + [n for n, _, _ in extra] + [n for n, _, _ in H], ppl_body.PARENTS + [0] * (len(extra) + len(H)), np.concatenate([b.bones] + [[p] for _, _, p in extra] + [[p] for _, _, p in H]))
    done = []
    for o, n, u in zip(pieces, normals, uv):
        done.append(finish(o, n, u, wide))
    say("thinned: " + ", ".join("%s %d" % (o.style, len(d.tris)) for o, d in zip(closet.pieces, done)) + ", hair %d" % sum(len(d.tris) for d in done[len(closet.pieces):]))
    faces = [d for d, o in zip(done, pieces) if o.moves]
    others = [d for d, o in zip(done, pieces) if not o.moves]
    teeth = ppl_face.teeth(b, moves, a)
    for q in teeth:
        q.w = wide(q.w)
    glb.mesh("face", [ppl_net.join([net(head, moves)] + teeth, False).surface("skin"), ppl_net.join(faces).surface("wear")], ppl_face.SHAPES)
    if hand.any():
        glb.mesh("hands", [net(hand, hands).surface("skin")], [s + e for s in ppl_hand.SHAPES for e in ("_l", "_r")])
    glb.mesh("body", [net(~head & ~hand, {}).surface("skin"), ppl_net.join(others).surface("wear")])
    eyes = ppl_net.join(ppl_face.eyes(b))
    eyes.w = wide(eyes.w)
    glb.mesh("eyes", [eyes.surface("eye")])
    info.update({"look": {k: float(v) for k, v in b.look.items()}, "eyes": folk["eyes"], "cloth": [], "hair": "888888", "extra": [{"name": n, "place": np.round(p, 5).tolist()} for n, _, p in extra]})
    glb.write("%s/%s.glb" % (to, who), who, info)
    say("%s: %d triangles, %s" % (who, sum(len(s["tris"]) for s in glb.all), ", ".join("%s %d" % (s["name"], len(s["tris"])) for s in glb.all)))


def finish(o, n, uv, wide):
    """A piece as a net for the file: fewer triangles, a point once for each place on the picture."""
    key = np.round(uv.reshape(-1, 2) * 16).astype(np.int64)
    _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True)
    corner = back.reshape(-1, 3)
    places = uv.reshape(-1, 2)[first] / sheet.SIZE
    tris = o.tris
    if o.want and len(tris) > o.want:                    # points at one place are one point, or the hem would come off
        _, one, same = np.unique(np.round(o.p / 2e-5).astype(np.int64), axis=0, return_index=True, return_inverse=True)
        tris, corner = thin([o.p], one[same.reshape(-1)][tris], corner, o.want)
    pair = tris.astype(np.int64) * (len(places) + 1) + corner
    used, back = np.unique(pair, return_inverse=True)
    i, c = used // (len(places) + 1), used % (len(places) + 1)
    colour = np.zeros((len(i), 4))
    colour[:, 0], colour[:, 3] = o.flag, 1.0
    if "inside" in o.more:
        colour[:, 1] = o.more["inside"][i]
    if "round" in o.more:                                # loose cloth: which way it hangs from the hips, and which layer it is
        colour[:, 2], colour[:, 3] = o.more["round"][i], o.more["layer"][i]
    return ppl_net.Net(o.p[i], back.reshape(-1, 3), wide(o.w)[i], places[c], colour, {k: v[i] for k, v in o.moves.items()}, n[i])


if __name__ == "__main__":
    os.makedirs(sys.argv[1], exist_ok=True)
    for who in sys.argv[2:]:
        make(who, sys.argv[1])
