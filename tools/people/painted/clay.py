"""Only the sculpted bodies in clay, to judge form: python3 clay.py out names..."""
import sys, time
import numpy as np
import ppl_atlas, ppl_face, ppl_glb, ppl_hand, ppl_net, ppl_body
from ppl_body import BONE
from folk2 import FOLK
import hero
out = sys.argv[1]
z = np.load(__import__("ppl_data").home() + "/skin_14000.npz")
for who in sys.argv[2:]:
    t0 = time.time()
    b = hero.Hero(FOLK[who])
    a = ppl_atlas.atlas()
    for s in ("_l", "_r"):
        for part in ("fing", "tips", "thumb"):
            b.weight[:, BONE["hand" + s]] += b.weight[:, BONE[part + s]]
            b.weight[:, BONE[part + s]] = 0
    w = hero.helpers(b.weight)
    hands = {}
    for name, p in ppl_hand.shapes(b).items():
        for s, side in (("_l", -1), ("_r", 1)):
            hands[name + s] = (p - b.rest) * (b.rest[:, :1] * side > 0)
    t, tu = z["tris"], z["uv"]
    part = a.uv_part[tu[:, 0]]
    moves = ppl_face.moves(b)
    def net(some, m):
        n = ppl_net.of_points(b, t[some], tu[some], a.uv, m)
        pair = t[some].astype(np.int64) * (len(a.uv) + 1) + tu[some]
        i = np.unique(pair) // (len(a.uv) + 1)
        n.n, n.w = b.n[i], w[i]
        return n
    head = np.isin(part, ["head", "mouth"])
    hand = part == "hand"
    H = hero.help_bones(b)
    g = ppl_glb.Glb(ppl_body.NAMES + [n for n, _, _ in H], ppl_body.PARENTS + [0] * len(H), np.concatenate([b.bones, [p for _, _, p in H]]))
    g.mesh("face", [net(head, moves).surface("skin")], ppl_face.SHAPES)
    g.mesh("hands", [net(hand, hands).surface("skin")], [s + e for s in ppl_hand.SHAPES for e in ("_l", "_r")])
    g.mesh("body", [net(~head & ~hand, {}).surface("skin")])
    eyes = ppl_net.join(ppl_face.eyes(b)); eyes.w = np.pad(eyes.w, ((0, 0), (0, len(H))))
    g.mesh("eyes", [eyes.surface("eye")])
    g.write("%s/%s.glb" % (out, who), who, {"look": b.look, "eyes": "888888", "hair": "888888", "cloth": [], "say": ""})
    print(who, b.look, round(time.time() - t0, 1), "s")
