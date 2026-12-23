"""Puts a painted person together from what pnt_read read: body, face, hair, clothes, weapon, and what each stuff looks like."""
import numpy as np

import pnt_hair
import pnt_mesh as M
import pnt_wear as W
from pnt_body import BUILDS, Body
from pnt_brush import bright, mix, noise, rgb, shadow, soft
from pnt_mesh import Piece
from pnt_read import number


def person(d, told):
    say = lambda word: d.get(word, {})
    look = {"sex": "woman", "build": "usual", "face": []}
    for w in say("body").get("words", []):
        for x in w.split():
            if x in ("woman", "man"):
                look["sex"] = x
            elif x in BUILDS:
                look["build"] = x
            else:
                told.append("line %d: body does not know \"%s\". Known: woman, man, %s" % (d["body"]["line"], x, ", ".join(BUILDS)))
    age = number(say("age"), "number", 30, 10, 85, told, "age")
    look["age"] = age
    look["folk"] = [x for w in say("folk").get("words", []) for x in w.split() if x in ("caucasian", "african", "asian")]
    from pnt_base import TRAITS
    for k, v in say("face").items():
        if k == "words":
            look["face"] += [(w, 1.0) for w in v if _trait(w, TRAITS, told, d["face"]["line"])]
        elif k != "line" and _trait(k, TRAITS, told, d["face"]["line"]):
            look["face"].append((k, v))
    look["face"].append(("large eyes", 1.25))                  # or nobody sees them at 240 px
    look["more"] = {"head": 1.26 * number(say("head"), "number", 1.0, 0.7, 1.5, told, "head")}
    hd = 1.18 * number(say("hands"), "number", 1.0, 0.7, 1.6, told, "hands")
    look["more"].update({"hand_l": hd, "hand_r": hd})
    b = Body.of(look)
    f = W.Figure(b, int(number(say("seed"), "number", 1, 0, 9999, told, "seed")))
    s = f.stuffs = {}
    skin = say("skin").get("colour", "#c08a68")
    s["skin"] = {"kind": "skin", "colour": skin}
    c = lambda word, name=None, usual=None: (say(word).get(name) if name else say(word).get("colour")) or usual

    def stuff(name, kind, colour, **more):
        s[name] = dict({"kind": kind, "colour": colour}, **more)
        return name
    stuff("shade", "flat", "#2a2028")
    if "trousers" in d:
        w = d["trousers"]
        W.trousers(f, stuff("trousers", "cloth", c("trousers", usual="#44506a"), stripe=w.get("stripe"), second=w.get("second")), number(w, "end", 1.0, 0.1, 1.0, told, "trousers") if "boots" not in d else min(number(w, "end", 1.0, 0.1, 1.0, told, "trousers"), 1.12 - number(d["boots"], "high", 0.55, 0.05, 0.95, told, "boots")), number(w, "loose", 0.012, 0.004, 0.05, told, "trousers"))
    if "boots" in d:
        w = d["boots"]
        W.boots(f, stuff("boots", "leather", c("boots", usual="#5a3b28"), second=w.get("second")), number(w, "high", 0.55, 0.05, 0.95, told, "boots"), top=stuff("boots_top", "leather", w["top"]) if "top" in w else None,
                sole=stuff("sole", "leather", w.get("sole", "#33241f")))
    if "wraps" in d:
        for side in "lr":
            for i in range(4):
                W.cuff(f, "shin_" + side, 0.30 + 0.15 * i, 0.14, stuff("wraps", "wool", c("wraps", usual="#b9a27a")), 0.004, "wraps", pieces=("trousers", "boots"))
    if "shirt" in d:
        w = d["shirt"]
        if d.get("coat", {}).get("sleeve", 0) >= w.get("sleeve", 1.3) > 0:          # nobody sees it under the sleeve of the coat, it would only come through
            w = dict(w, sleeve=0.0, words=[x for x in w["words"] if x != "roll"])
        W.shirt(f, stuff("shirt", "cloth", c("shirt", usual="#d8ccb0"), stripe=w.get("stripe"), second=w.get("second")), number(w, "sleeve", 1.3, 0, 2, told, "shirt"), loose=number(w, "loose", 0.010, 0.003, 0.05, told, "shirt"),
                roll="roll" in w["words"], neck=0.812, low=0.50, split=number(w, "split", 0.0, 0, 0.1, told, "shirt"))
    if "gloves" in d:
        for side in "lr":
            hand = b.share("hand_" + side, "fingers_" + side, "tips_" + side, "thumb_" + side) + (b.along("lower_" + side) > 0.88) * b.share("lower_" + side)
            f.add(M.shell(b, hand > 0.5, 0.003, stuff("gloves", "leather", c("gloves", usual="#5a4030")), 1, least=0.002, thick=0.003), "gloves")
            f.hidden |= W.inner(b, hand > 0.5, 1)
    if "coat" in d:
        w = d["coat"]
        W.coat(f, stuff("coat", "cloth", c("coat", usual="#a83a2e"), second=w.get("second")), stuff("lining", "cloth", w.get("lining", "#d99a4a")), number(w, "sleeve", 0, 0, 2, told, "coat"), number(w, "low", 0.27, 0.06, 0.5, told, "coat"),
               number(w, "gap", 18, 1, 80, told, "coat"), number(w, "open", 0.045, 0.0, 0.1, told, "coat"), edge=stuff("edge", "cloth", w["edge"], mud=0) if "edge" in w else None, flare=number(w, "flare", 0.07, 0.0, 0.2, told, "coat"),
               vent="closed" not in w["words"], front=number(w, "front", 1.0, 0.3, 1.0, told, "coat"))
    if "skirt" in d:
        w = d["skirt"]
        W.skirt(f, stuff("skirt", "cloth", c("skirt", usual="#6b7f5a"), stripe=w.get("stripe"), second=w.get("second")), stuff("skirt_in", "cloth", w.get("lining", w.get("colour", "#6b7f5a"))), 0.622, number(w, "low", 0.2, 0.03, 0.5, told, "skirt"),
                number(w, "gap", 0.0, 0.0, 80, told, "skirt"), False, number(w, "flare", 0.05, 0, 0.2, told, "skirt"), name="skirt", edge=stuff("skirt_edge", "cloth", w["edge"], mud=0) if "edge" in w else None, front=number(w, "front", 1, 0.3, 1, told, "skirt"))
    if "sash" in d:
        w = d["sash"]
        hi = number(w, "high", 0.045, 0.02, 0.1, told, "sash")
        n = stuff("sash", "cloth", c("sash", usual="#2f7f86"), mud=0.2)
        W.belt(f, n, 0.622, hi, 0.009, group="sash")
        long = number(w, "long", 0.25, 0.0, 0.5, told, "sash")
        if long:
            mid, a, r = f.girth(0.622, 28, 0.02, 0.006)
            j = 3
            at = mid + np.array([-np.sin(a[j]) * r[j], 0.0, np.cos(a[j]) * r[j]])
            q, t = M.ball(at, (0.017, 0.019, 0.013), 7, 9)
            f.add(Piece(n, q, t, f.one(len(q), "hips")), "sash")
            W.ribbon(f, "sash_a", n, "hips", at + [0.002, -0.008, 0.006], (-0.12, -1, 0.10), long, 0.021, 4, kind="sash")
            W.ribbon(f, "sash_b", n, "hips", at + [-0.008, -0.008, 0.002], (-0.35, -1, 0.05), long * 0.72, 0.017, 3, kind="sash")
    if "belt" in d:
        w = d["belt"]
        W.belt(f, stuff("belt", "leather", c("belt", usual="#5d3a24")), 0.592 if "sash" in d else 0.612, number(w, "high", 0.028, 0.01, 0.08, told, "belt"), 0.007, stuff("buckle", "metal", w["buckle"]) if "buckle" in w else None, tilt=0.10 if "sash" in d else 0.0)
    if "strap" in d:
        W.strap(f, stuff("strap", "leather", c("strap", usual="#5d3a24")), side=number(d["strap"], "side", 1, -1, 1, told, "strap"))
    if "bag" in d:
        bag(f, stuff("bag", "leather", c("bag", usual="#7a5232")), number(d["bag"], "side", 1, -1, 1, told, "bag"))
    if "bracers" in d:
        for side in "lr":
            W.cuff(f, "lower_" + side, 0.42, 0.50, stuff("bracers", "leather", c("bracers", usual="#6a4428")), 0.006, "bracers", bulge=0.3, pieces=("none",))
            if "edge" in d["bracers"]:
                for t in (0.44, 0.84):
                    W.cuff(f, "lower_" + side, t, 0.06, stuff("bracers_edge", "metal", d["bracers"]["edge"]), 0.0095, "bracers", bulge=0, pieces=("none",))
    if "scarf" in d:
        scarf(f, stuff("scarf", "wool", c("scarf", usual="#d8a13a"), stripe=d["scarf"].get("stripe"), every=0.03, mud=0), number(d["scarf"], "long", 0.28, 0, 0.6, told, "scarf"))
    if "cape" in d:
        cape(f, stuff("cape", "reed" if "reed" in d["cape"]["words"] else "cloth", c("cape", usual="#8f8a55"), second=d["cape"].get("second")), stuff("cape_in", "cloth", d["cape"].get("lining", "#4a4433")), number(d["cape"], "low", 0.4, 0.1, 0.7, told, "cape"))
    # head
    if "hair" in d and "hat" in d and "hood" in d["hat"]["words"]:
        d["hair"]["words"] = ["bald"]
    w = say("hair")
    style = ([x for x in w.get("words", []) if x in ("braid", "bun", "short", "long", "bald", "topknot", "curls", "none")] or ["short"])[0]
    stuff("hair", "hair", w.get("colour", "#3a2a26"), second=w.get("light"))
    stuff("tie", "cloth", w.get("tie", "#d8a13a"), mud=0)
    pnt_hair.hair(f, style, "hair", "tie", length=w.get("long"), seed=int(say("seed").get("number", 2)) + 1)
    if "beard" in d:
        w = d["beard"]
        pnt_hair.beard(f, stuff("beard", "hair", c("beard", usual="#8a8078"), second=w.get("light")), number(w, "long", 0.05, 0.01, 0.2, told, "beard"))
    if "hat" in d:
        hat(f, d["hat"], stuff, told)
        brim = b.mark["eye_l.mid"][1] + (0.042 if "pot" not in d["hat"]["words"] else -0.05)
        f.pieces = [p for p in f.pieces if not (p.group == "hair" and p.pos[:, 1].max() > brim + 0.012)]          # what is under a hat stays there
    if "mask" in d:
        mask(f, stuff("mask", "wood", c("mask", usual="#cbb98e"), second=d["mask"].get("second"), mark=d["mask"].get("mark", "#a8402e")))
    if "plates" in d:
        plates(f, stuff("plates", "metal", c("plates", usual="#7f8fae"), second=d["plates"].get("second")), stuff("rim", "metal", d["plates"].get("rim", "#c79a4a")), stuff("under", "leather", "#4a3a34"))
    f.holds = "none"
    if "weapon" in d:
        w = d["weapon"]
        wood = stuff("wood", "wood", c("weapon", usual="#b98a55"), second=w.get("second"), mark=w.get("mark", "#2f7f86"))
        metal = stuff("metal", "metal", w.get("metal", "#d8c9a0"))
        wrap = stuff("wrap", "leather", w.get("wrap", "#5a3426"))
        tie = stuff("ribbon", "cloth", w.get("tie", "#2f7f86"), mud=0)
        kind = ([x for x in w["words"] if x in ("oar", "spear", "maul")] or ["oar"])[0]
        f.holds = kind
        if kind == "oar":
            W.oar(f, wood, metal, wrap, tie, number(w, "long", 0.92, 0.5, 1.3, told, "weapon"))
        elif kind == "spear":
            W.spear(f, wood, metal, tie, number(w, "long", 0.80, 0.4, 1.3, told, "weapon"))
        else:
            W.maul(f, wood, metal, wrap, number(w, "long", 0.62, 0.4, 1.0, told, "weapon"))
    lively(b)
    f.wide()
    eyes(f)
    teeth(f)
    skin_piece(f)
    face = face_paint(f, d)
    f.extra = {"paint": [face], "over": [face.details], "fine": fine_at_face(f)}
    return f


def _trait(w, traits, told, line):
    if w in traits:
        return True
    told.append("line %d: face does not know \"%s\". Known: %s" % (line, w, ", ".join(sorted(traits))))
    return False


def lively(b):
    """A mouth never moves alone: when it smiles the cheeks go up and press the lower lids, an effort narrows the eyes from below, a worried mouth lets the cheeks hang."""
    x, y, z = b.pos.T
    ex, ey, ez = b.mark["eye_l.mid"]
    s, ax = np.where(x > 0, 1.0, -1.0), np.abs(x)
    front = b.share("head") * soft(z - ez, -0.035, -0.005)
    R = b.eye_size
    cheek = front * np.exp(-(((ax - ex * 1.35) / 0.017) ** 2 + ((y - ey + 0.031) / 0.013) ** 2))
    under = front * np.exp(-(((ax - ex) / (R * 1.1)) ** 2 + ((y - ey + R * 0.75) / (R * 0.40)) ** 2)) * (y < ey - R * 0.25)
    for name, up, out, lid in (("smile", 0.0050, 0.0040, 0.0012), ("effort", 0.0022, 0.0018, 0.0010), ("worry", -0.0020, 0.0, 0.0006), ("talk", -0.0016, 0.0, 0.0)):
        d = b.shapes[name]
        d[:, 0] += s * cheek * out * 0.35
        d[:, 1] += cheek * up + under * lid
        d[:, 2] += cheek * out


def skin_piece(f):
    """What is seen of the skin. The head is a piece of its own: only it has the shapes of the face."""
    b = f.body
    head = b.share("head", "neck") > 0.35
    for name, m, fine in (("head", head, 3.6), ("limbs", ~head, 1.0)):
        t = b.tri[(~f.hidden[b.tri]).any(1) & (head[b.tri].all(1) if name == "head" else ~head[b.tri].all(1))]
        if not len(t):
            continue
        ids = np.unique(t)
        new = np.full(len(b.pos), -1)
        new[ids] = np.arange(len(ids))
        p = Piece("skin", b.pos[ids], new[t], b.weight[ids], (0, -1, 0), line=1.0 if name == "limbs" else 0.8, fine=fine)
        if name == "head":
            p.shapes = {k: v[ids] for k, v in b.shapes.items()}
            p.front = (p.pos[:, 2] > b.mark["head.head"][2] - 0.01).astype(float) * 1.2
            # the brush follows the round of the cheeks
            c = b.mark["head.head"] + np.array([0, 0.03, 0])
            r = p.pos - c
            p.flow = np.stack([-r[:, 1] * np.sign(r[:, 0] + 1e-6) * 0.6, -0.05 - np.abs(r[:, 0]), 0 * r[:, 0]], 1)
            p.open = 0.62                        # a face lies free: no dark strokes on its cheeks
            f.head = p
        f.add(p, "skin_" + name)


def eyes(f):
    b = f.body
    for s in "lr":
        q, t = M.ball((0, 0, 0), (1, 1, 1), 11, 16)
        keep = q[:, 2] > -0.25
        ids, t = M.cut(t, keep)
        q = q[ids][:, [0, 1, 2]] * b.eye_size * 0.985
        f.add(Piece("eye", q + b.mark["eye_%s.mid" % s], t, f.one(len(q), "eye_" + s), line=0.0, fine=3.2), "eye")
    f.stuffs["eye"] = {"kind": "eye", "colour": "#efe6da"}


def mouth_of(b):
    """Middle, half width: found where the jaw opens the face."""
    if hasattr(b, "_mouth"):
        return b._mouth
    p, d = b.pos, b.shapes["talk"]
    front = (np.abs(p[:, 0]) < 0.006) & (b.share("head") > 0.6) & (p[:, 2] > b.mark["eye_l.mid"][2]) & (p[:, 1] < b.mark["eye_l.mid"][1] - 0.02)
    i = np.flatnonzero(front)
    down = -d[i, 1]
    low = i[down > down.max() * 0.6]
    up = i[down < down.max() * 0.35]
    up = up[p[up, 1] > np.median(p[low, 1])]
    lip_low = low[np.argsort(-p[low, 1] - 0.6 * p[low, 2])[:3]]
    lip_up = up[np.argsort(p[up, 1] - 0.6 * p[up, 2])[:3]]
    y = (p[lip_low, 1].mean() + p[lip_up, 1].mean()) / 2
    k = np.abs(p[:, 1] - y) < 0.012
    k &= (p[:, 2] > b.mark["eye_l.mid"][2] - 0.02) & (b.share("head") > 0.6)
    side = np.abs(b.shapes["smile"][:, 0]) * k
    x = np.abs(p[side > side.max() * 0.8, 0]).mean()
    z = p[i, 2][np.abs(p[i, 1] - y) < 0.01].max()
    b._mouth = np.array([0, y, z]), float(x)
    return b._mouth


def teeth(f):
    b = f.body
    m, x = mouth_of(b)
    f.stuffs["teeth"] = {"kind": "flat", "colour": "#f0e8d8"}
    f.stuffs["mouth"] = {"kind": "flat", "colour": "#4a1c22"}
    a = np.linspace(-1.05, 1.05, 11)
    for name, y0, y1, r in (("teeth", 0.0052, -0.0006, 0.94),):
        rows = [np.stack([np.sin(a) * x * 0.86, np.full(11, m[1] + y), m[2] - 0.0105 - (1 - np.cos(a)) * x * 1.0], 1) for y in (y0, y1)]
        q, t = np.vstack(rows), M.grid(2, 11, False)
        if M.normals(q, t)[:, 2].sum() < 0:
            t = t[:, ::-1]
        f.add(Piece(name, q, t, f.one(len(q), "head"), line=0.0), "teeth")


def fine_at_face(f):
    """Small strokes near eyes and mouth."""
    b = f.body
    m, x = mouth_of(b)
    pts = np.array([b.mark["eye_l.mid"], b.mark["eye_r.mid"], m])

    def g(p):
        d = np.sqrt(((p[:, None] - pts) ** 2).sum(-1)).min(1)
        return np.interp(d, [0.0, 0.02, 0.05, 0.12], [0.30, 0.42, 0.75, 1.25])
    return g


def face_paint(f, d):
    """Blush, lips, brows, lids, iris."""
    b = f.body
    skin = d.get("skin", {})
    base = rgb(skin.get("colour", "#c08a68"))
    lips = rgb(skin["lips"]) if "lips" in skin else base * np.array([0.86, 0.60, 0.58])
    blush = rgb(skin["cheeks"]) if "cheeks" in skin else np.clip(base * np.array([1.08, 0.80, 0.76]), 0, 1)
    iris = rgb(d.get("eyes", {}).get("colour", "#4f6a4a"))
    brow = rgb(d.get("brows", {}).get("colour") or d.get("hair", {}).get("colour", "#3a2a26"))
    old = max(0.0, (d.get("age", {}).get("number", 30) - 45) / 40)
    man = "man" in " ".join(d.get("body", {}).get("words", [])).split()
    m, mx = mouth_of(b)
    R = b.eye_size
    dark = np.array([0.10, 0.055, 0.07])

    def paint(piece, P, N, Q, c):
        if piece.stuff == "eye":
            s = 1 if piece.pos[:, 0].mean() > 0 else -1
            e = b.mark["eye_l.mid"] if s > 0 else b.mark["eye_r.mid"]
            v = (P - e) / R
            r = np.hypot(v[:, 0] - 0.05 * s, v[:, 1])
            c = shadow(c, 0.55 * soft(v[:, 1], 0.05, 0.75) + 0.35 * soft(r, 0.55, 0.95))
            ir = mix(bright(iris, 0.8), iris * 0.75, soft(v[:, 1], -0.45, 0.35))
            c = mix(c, ir, soft(0.56 - r, 0, 0.05))
            c = mix(c, dark, soft(0.10 - np.abs(r - 0.55), 0, 0.07) * 0.95)
            c = mix(c, dark, soft(0.27 - r, 0, 0.05))
            h = np.hypot(v[:, 0] - 0.20, v[:, 1] - 0.22)
            return mix(c, np.ones(3), soft(0.17 - h, 0, 0.05))
        if piece.stuff == "mask":
            mark = rgb(f.stuffs["mask"]["mark"])
            e = b.mark["eye_l.mid"][1]
            return mix(c, mark, 0.85 * soft(0.0085 + 0.10 * np.maximum(e - 0.03 - P[:, 1], 0) - np.abs(P[:, 0]), 0, 0.003) * soft(e - 0.018 - P[:, 1], 0, 0.006))
        if piece.stuff != "skin":
            return c
        if piece is not getattr(f, "head", None):
            hands = np.zeros(len(P))
            for s in "lr":
                hands = np.maximum(hands, soft(0.035 - np.linalg.norm(P - b.mark["fingers_%s.head" % s], axis=1), 0, 0.03))
            return mix(c, blush, 0.45 * hands)
        x, y, z = P.T
        s = np.where(x > 0, 1.0, -1.0)
        front = soft(z - b.mark["eye_l.mid"][2], -0.03, 0.0)
        el = b.mark["eye_l.mid"]
        ex, ey = el[0], el[1]
        ax = np.abs(x)
        # cheeks, nose, ears
        c = mix(c, blush, front * 0.60 * np.exp(-(((ax - ex * 1.25) / 0.016) ** 2 + ((y - ey + 0.028) / 0.012) ** 2)))
        c = mix(c, blush, front * 0.50 * np.exp(-((x / 0.010) ** 2 + ((y - ey + 0.030) / 0.008) ** 2)))
        c = mix(c, blush, 0.5 * soft(ax, 0.056, 0.066) * soft(z, 0.03, 0.0))
        # shade under brow, lower lip, chin, along the nose
        c = shadow(c, front * 0.55 * np.exp(-(((ax - ex * 0.80) / 0.011) ** 2 + ((y - ey - 0.008) / 0.006) ** 2)))
        c = shadow(c, front * 0.35 * np.exp(-((x / 0.012) ** 2 + ((y - m[1] + 0.019) / 0.004) ** 2)))
        c = shadow(c, 0.30 * soft(ey - 0.066 - y, 0.0, 0.03) * soft(z, 0.09, 0.03))
        if old:
            for q in (0.0135, 0.018):
                c = shadow(c, old * front * 0.8 * np.exp(-((ax - ex) / 0.013) ** 2) * np.exp(-((y - ey + q) / 0.0016) ** 2))
            for q in (0.030, 0.037):
                c = shadow(c, old * front * 0.6 * np.exp(-(x / 0.028) ** 4) * np.exp(-((y - ey - q - 0.002 * np.cos(x * 120)) / 0.0015) ** 2))
            c = shadow(c, old * front * 0.8 * np.exp(-((ax - mx * 1.25 + (y - m[1]) * 0.35) / 0.0022) ** 2) * soft(y - m[1], -0.012, 0.0) * soft(m[1] + 0.028 - y, 0, 0.01))
        if man:
            c = mix(c, c * np.array([0.80, 0.82, 0.88]), front * 0.55 * soft(ey - 0.034 - y, 0, 0.012))
        return details(P, c, 0.0)

    def details(P, c, clear=1.0):
        """What must stay clear: lips, nostrils, lids, brows. Laid on once more with a small brush after the large strokes."""
        x, y, z = P.T
        s = np.where(x > 0, 1.0, -1.0)
        el = b.mark["eye_l.mid"]
        ex, ey = el[0], el[1]
        front = soft(z - el[2], -0.03, 0.0)
        ax = np.abs(x)
        # lips
        w = np.clip(1 - (ax / (mx * 1.02)) ** 2, 0, 1) ** 0.6
        up = 0.0068 * w * (1 - 0.22 * np.exp(-(x / 0.0035) ** 2))
        lo = 0.0088 * w
        dy = y - m[1] + 0.0008 * np.cos(np.clip(ax / mx, 0, 1) * 3.14)
        lip = front * np.where(dy > 0, soft(up - dy, 0.0, 0.0022), soft(lo + dy, 0.0, 0.0022)) * (w > 0)
        c = mix(c, lips * np.where(dy > 0, 0.84, 1.03)[:, None], lip * 0.9)
        c = bright(c, front * 0.30 * np.exp(-((x / (mx * 0.45)) ** 2 + ((dy + 0.0052) / 0.0016) ** 2)))
        c = mix(c, lips * 0.30, clear * front * 0.95 * soft(ax, mx * 1.04, mx * 0.90) * np.exp(-(dy / 0.0014) ** 2))
        inside = (z < m[2] - 0.0125 - (ax / mx) ** 2 * 0.014) & (ax < mx * 0.97) & (np.abs(dy) < 0.02)
        c = mix(c, rgb("#5a2026"), inside * 0.95)
        # nostrils
        c = mix(c, dark * 1.8, clear * front * 0.55 * np.exp(-(((ax - 0.0062) / 0.003) ** 2 + ((y - ey + 0.0385) / 0.002) ** 2)))
        # lids: the edge that lies on the eye is dark above, light below
        e = np.stack([s * ex, np.full(len(x), ey), np.full(len(x), el[2])], 1)
        v = P - e
        r = np.linalg.norm(v, axis=1) / R
        at_eye = soft(1.20 - r, 0.0, 0.10) * (v[:, 2] > -0.1 * R)
        c = mix(c, dark, at_eye * np.where(v[:, 1] > -0.05 * R, 0.96, 0.42))
        # brows
        t = (ax - ex * 0.42) / (ex * 1.45)
        by = ey + 0.0195 + 0.0055 * np.sin(np.clip(t, 0, 1) * 2.4) - 0.0025 * t
        thick = (0.0036 if man else 0.0024) * np.interp(t, [0, 0.25, 0.7, 1.0], [0.55, 1.1, 1.0, 0.25])
        lies = np.interp(t, [0, 0.4, 1.0], [0.35, 1.3, 3.0])              # at the nose the hairs stand up, further out they lie along the arch
        comb = np.sin((ax - (y - by) * lies) * 6.28 / 0.0030)
        thick = thick * (1 + 0.28 * comb)
        hairs = 0.74 + 0.22 * comb
        c = mix(c, brow * 0.55, clear * front * soft(thick * 1.7 - np.abs(y - by), 0, 0.0022) * (t > -0.02) * (t < 1.02) * hairs)
        return c
    paint.details = lambda piece, P, c: details(P, c) if piece is getattr(f, "head", None) else c
    return paint


# --- more things to wear ------------------------------------------------------------------------------------------------------------

def scarf(f, stuff, long):
    b = f.body
    c = f.at("neck") * 0.5 + f.tip("neck") * 0.5
    only = b.share("chest", "clav_l", "clav_r", "neck") > 0.6
    for i, (y, rx, rz, w) in enumerate(((-0.038, 0.062, 0.060, 0.019), (-0.018, 0.056, 0.055, 0.017))):
        a = np.linspace(0, 2 * np.pi, 21)
        ring = np.stack([np.sin(a) * rx, c[1] + y - 0.018 * np.cos(a) + 0.003 * np.sin(a * 5 + i), c[2] + 0.004 + np.cos(a) * rz], 1)
        q, t, par = M.tube(ring, w * (1 + 0.12 * np.sin(a * 4 + i)), w * 0.9, 8, (0, 1, 0), False)
        p = Piece(stuff, q, t, M.near_weight(b, q, 6, only), (1, 0, 0))
        p.param = par
        f.add(p, "scarf")
    if long:
        at = np.array([-0.030, c[1] - 0.045, c[2] - 0.052])
        W.ribbon(f, "scarf_a", stuff, "chest", at, (-0.2, -0.6, -1), long, 0.024, 5, 0.006, "scarf")
        W.ribbon(f, "scarf_b", stuff, "chest", at + [0.02, -0.004, 0], (0.1, -0.8, -1), long * 0.7, 0.021, 4, 0.006, "scarf")


def over_the_head(b, p, lift):
    """A hat grows where the head would come through it: every head has its own forehead."""
    head = b.pos[b.share("head", "neck") > 0.9]
    mid = np.array([0.0, head[:, 1].max() - 0.075, head[:, 2].mean()])
    d = head - mid
    far = np.linalg.norm(d, axis=1)
    d /= far[:, None]
    q = p.pos - mid
    r = np.linalg.norm(q, axis=1)
    near = (q / r[:, None]) @ d.T
    need = np.where(near > 0.97, far, 0).max(1) + lift
    k = np.maximum(need / r, 1.0)
    p.pos = mid + q * np.stack([k, np.where(q[:, 1] > 0.03, k, 1.0), k], 1)       # its lower edge goes out, not up


def cape(f, stuff, lining, low):
    """A round cape from the neck, over both arms' tops."""
    b = f.body
    y0 = 0.852
    rows, cols = 8, 30
    ang = np.linspace(np.radians(34), 2 * np.pi - np.radians(34), cols)
    t = np.linspace(0, 1, rows)
    pos = []
    for k in t:
        y = y0 - (y0 - low) * k - 0.02 * np.cos(ang) * (1 - k)
        rx = np.interp(k, [0, 0.22, 0.5, 1], [0.050, 0.150, 0.190, 0.205])
        rz = np.interp(k, [0, 0.22, 0.5, 1], [0.052, 0.098, 0.128, 0.150])
        w = 1 + 0.07 * k * np.sin(ang * 9) + 0.04 * k * np.sin(ang * 17 + 1)
        pos.append(np.stack([np.sin(ang) * rx * w, y + 0.012 * k * np.sin(ang * 13), -0.004 + np.cos(ang) * rz * w], 1))
    pos = np.vstack(pos)
    chains = []
    ca = np.radians([60, 110, 155, 205, 250, 300])
    for j, x in enumerate(ca):
        c = np.abs(ang - x).argmin()
        pts = [pos[int(round((2 + i * 5 / 2))) * cols + c] if i < 2 else pos[(rows - 1) * cols + c] for i in range(3)]
        chains.append(W.chain(f, "cape%d" % j, "cape", "chest", pts, angle=float(np.degrees(x))))
    f.wide()
    w = np.zeros((len(pos), len(f.bones.names)))
    only = b.share("chest", "clav_l", "clav_r", "neck", "belly") > 0.5
    root = M.near_weight(b, pos, 6, only)
    for c, x in enumerate(ang):
        k = np.interp(x, ca, np.arange(6))
        lo, hi = int(np.floor(k)), min(int(np.floor(k)) + 1, 5)
        for i in range(rows):
            tt = np.array([np.clip((t[i] - 0.28) / 0.72, 0, 1)])
            z = (1 - (k - lo)) * W.hang_weight(f, chains[lo], tt, "chest", 0)[0] + (k - lo) * W.hang_weight(f, chains[hi], tt, "chest", 0)[0]
            q = np.clip((t[i] - 0.15) / 0.25, 0, 1)
            w[i * cols + c] = z * q + root[i * cols + c] * (1 - q)
    tri = M.grid(rows, cols, False)
    n = M.normals(pos, tri)
    if (n * pos * [1, 0, 1]).sum() < 0:
        tri, n = tri[:, ::-1], -n
    q2, t2, w2, ex = M.hem(pos, tri, w, n, 0.006)
    p = Piece(stuff, q2, t2, w2)
    p.param = np.vstack([np.stack([np.repeat(t, cols), np.tile(np.linspace(0, 1, cols), rows)], 1)] * 2)[np.concatenate([np.arange(len(pos)), ex])]
    p.loose[:] = p.param[:, 0]
    f.add(p, "cape")
    i = Piece(lining, pos - n * 0.006, tri[:, ::-1], w)
    i.loose[:] = np.repeat(t, cols)
    i.param = p.param[:len(pos)]
    f.add(i, "cape")


def bag(f, stuff, side):
    mid, a, r = f.girth(0.53, 28, 0.02, 0.008)
    x = side * (r[7] + 0.018)
    c = np.array([x, 0.515, mid[2] - 0.01])
    q, t = M.ball(c, (0.026, 0.045, 0.050), 9, 14)
    q[:, 1] = np.maximum(q[:, 1], c[1] - 0.036)
    f.add(Piece(stuff, q, t, f.one(len(q), "hips")), "bag")
    q, t = M.ball(c + [side * 0.006, 0.016, 0.002], (0.027, 0.033, 0.053), 8, 14)
    f.add(Piece(stuff, q, t, f.one(len(q), "hips")), "bag")


def hat(f, w, stuff, told):
    b = f.body
    eye = b.mark["eye_l.mid"][1]
    crown = b.pos[:, 1].max()
    col = w.get("colour", "#8a7448")
    kind = ([x for x in w["words"] if x in ("reed", "cap", "pot", "hood")] or ["cap"])[0]
    c = np.array([0, 0, 0.012])
    if kind == "reed":
        W.reed_hat(f, stuff("hat", "reed", col, second=w.get("second")), stuff("band", "cloth", w.get("band", "#a8402e")), eye + 0.030, w.get("high", 0.17), w.get("wide", 0.155))
    elif kind == "cap":                          # a soft fisherman's cap
        n = stuff("hat", "wool", col)
        k = [(-0.004, 0.071, 0.079), (0.012, 0.075, 0.083), (0.022, 0.078, 0.087), (0.040, 0.080, 0.088), (0.056, 0.062, 0.070), (0.062, 0.025, 0.028)]
        t = W.turned(f, n, "head", [c + [0, eye + 0.045 + y, -0.008 - 0.3 * max(y - 0.02, 0)] for y, _, _ in k], [x for _, x, _ in k], [z for _, _, z in k], 20, group="hat")
        over_the_head(b, t, 0.007)
        front = t.pos[t.pos[:, 1] < eye + 0.056][:, 2].max()
        q = [[0, eye + 0.047 - 0.003 * i, front - 0.006 + 0.0115 * i] for i in range(4)]
        p = W.turned(f, n, "head", q, [0.062, 0.058, 0.046, 0.024], [0.006] * 4, 14, hint=(0, 1, 0), group="hat")
    elif kind == "pot":                          # a barrel of a helmet with a slit
        n = stuff("hat", "metal", col, second=w.get("second"))
        k = [(-0.075, 0.066, 0.076), (-0.02, 0.080, 0.092), (0.02, 0.082, 0.094), (0.062, 0.070, 0.080), (0.080, 0.040, 0.046), (0.084, 0.004, 0.004)]
        W.turned(f, n, "head", [c + [0, eye + 0.012 + y, 0] for y, _, _ in k], [x for _, x, _ in k], [z for _, _, z in k], 20, group="hat")
        a = np.linspace(-1.15, 1.15, 13)
        slit = np.stack([np.sin(a) * 0.0825, np.full(13, eye + 0.006), 0.012 + np.cos(a) * 0.0945], 1)
        q, t, _ = M.tube(slit, 0.0075, 0.0035, 6, (0, 0, 1), True)
        f.add(Piece("shade", q, t, f.one(len(q), "head"), line=0), "hat")
        r = stuff("hat_rim", "metal", w.get("band", "#c79a4a"))
        W.turned(f, r, "head", M.bend([(0, eye - 0.06, 0.092), (0, eye + 0.05, 0.103), (0, eye + 0.098, 0.03), (0, eye + 0.07, -0.075)], 12), 0.007, 0.007, 7, hint=(1, 0, 0), group="hat")
        W.turned(f, r, "head", [c + [0, eye - 0.070, 0], c + [0, eye - 0.055, 0]], [0.071, 0.075], [0.081, 0.085], 20, group="hat", caps=False)
    else:                                        # hood
        n = stuff("hat", "cloth", col)
        s = pnt_hair.Scalp(f)
        d = b.pos - s.mid
        az = np.degrees(np.arctan2(d[:, 0], d[:, 2]))
        el = np.degrees(np.arcsin(np.clip(d[:, 1] / np.linalg.norm(d, axis=1), -1, 1)))
        m = W.both((b.share("head", "neck") - 0.6) * 0.05, W.either((el - 36) * 0.0015, (np.abs(az) - 62) * 0.0015), b.pos[:, 1] - 0.85)
        f.add(M.shell(b, m, 0.022, n, 14, least=0.012, thick=0.014), "hat")
    


def mask(f, stuff):
    """A plain face of wood with two slits: whose face it is, nobody knows."""
    b = f.body
    eye = b.mark["eye_l.mid"]
    c = np.array([0, eye[1] - 0.012, eye[2] - 0.040])
    u, v = np.meshgrid(np.linspace(-1, 1, 13), np.linspace(-1, 1, 11))
    k = np.sqrt(np.maximum(1 - 0.5 * (u * v) ** 2, 0))
    x = np.sin(u * 1.15) * 0.062 * (1 - 0.22 * np.maximum(-v, 0) ** 1.5) * k
    y = v * 0.074
    z = np.cos(u * 1.15) * 0.080 * np.sqrt(np.maximum(1 - 0.35 * v ** 2, 0)) + 0.010 * np.exp(-(u / 0.16) ** 2) * (np.abs(v + 0.1) < 0.45)
    pos = np.stack([x, y, z], -1).reshape(-1, 3) + c
    tri = M.grid(11, 13, False)
    n = M.normals(pos, tri)
    if n[:, 2].sum() < 0:
        tri, n = tri[:, ::-1], -n
    q, t, w, _ = M.hem(pos, tri, f.one(len(pos), "head"), n, 0.008)
    p = f.add(Piece(stuff, q, t, w, (0, -1, 0), fine=1.8), "mask")
    for s in (-1, 1):
        a = np.linspace(-1, 1, 7)
        line = np.stack([s * (0.024 + a * 0.013), c[1] + 0.020 + 0.004 * a, 0 * a], 1)
        ti = [np.abs(pos[:, :2] - l[:2]).sum(1).argmin() for l in line]
        line[:, 2] = pos[ti, 2] + 0.002
        qq, tt, _ = M.tube(line, 0.0052 * np.sqrt(np.maximum(1 - a ** 2, 0.02)), 0.003, 6, (0, 0, 1), True)
        f.add(Piece("shade", qq, tt, f.one(len(qq), "head"), line=0), "mask")
    f.masked = True


def plates(f, stuff, rim, under):
    """Shoulders, breast, back, skirts of iron and shins. Each hangs on a bone of its own and can fly off."""
    b = f.body
    gm, a, r = f.girth(0.70, 28, 0.03, 0.012)
    W.plate(f, "plate_breast", stuff, "chest", (0, 0.705, gm[2] + r[0] + 0.020), (0, 0.05, 1), (0, 1, 0), (0.108, 0.094), 0.42, rim=rim, point=0.25)
    W.plate(f, "plate_back", stuff, "chest", (0, 0.710, gm[2] - r[14] - 0.018), (0, 0.05, -1), (0, 1, 0), (0.110, 0.098), 0.42, rim=rim)
    for s, k in (("l", 1), ("r", -1)):
        up = f.at("upper_" + s)
        e = f.tip("upper_" + s)
        d = (e - up) / np.linalg.norm(e - up)
        W.plate(f, "plate_shoulder_" + s, stuff, "upper_" + s, up + d * 0.028 + np.array([k * 0.044, 0.044, 0]), (k, 0.95, 0.05), (-k * 0.4, 0.4, 0.0), (0.112, 0.096), 0.85, 7, 9, rim=rim)
        W.plate(f, "plate_arm_" + s, stuff, "upper_" + s, up + d * 0.095 + np.array([k * 0.040, 0.030, 0]), (k, 0.80, 0.05), (-k * 0.4, 0.4, 0.0), (0.080, 0.050), 0.8, 5, 8, rim=rim)
        hm, _, hr = f.girth(0.53, 28, 0.03, 0.010)
        W.plate(f, "plate_hip_" + s, stuff, "thigh_" + s, (k * (hr[5] * 0.86), 0.475, hm[2] + hr[2] * 0.66 + 0.026), (k * 0.75, 0.10, 0.75), (0, 1, 0), (0.074, 0.078), 0.5, 5, 8, rim=rim)
        kn = f.at("shin_" + s)
        W.plate(f, "plate_shin_" + s, stuff, "shin_" + s, (kn[0] * 1.02, kn[1] - 0.090, kn[2] + 0.074), (0, 0.05, 1), (0, 1, 0), (0.054, 0.108), 0.6, 7, 7, rim=rim)
