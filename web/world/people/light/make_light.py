"""Makes the light versions of the finished people: middle, low and far body with one shared picture, few bones and the same moves.

  PYTHONPATH=<folder with bpy> python3 make_light.py --people <folder with the .glb files> [--out <folder>] [--jobs 2] [--side 512] [id ...]

For every <id>.glb it writes <id>_light.glb, and one light.json with the numbers. Nothing in it is tied to one person."""
import argparse
import fcntl
import json
import os
import subprocess
import sys
import time
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.realpath(__file__))
sys.path[:0] = [HERE, os.path.dirname(HERE)]
import bpy                                                                                                  # noqa: E402
import near                                                                                                 # noqa: E402
import parts                                                                                                # noqa: E402
import picture                                                                                              # noqa: E402
import shell                                                                                                # noqa: E402
from mathutils.bvhtree import BVHTree                                                                       # noqa: E402
from types import SimpleNamespace as Dots                                                                   # noqa: E402
from glb import Glb                                                                                         # noqa: E402
from near import HAT, LEGS, SHOES, SKIN, TOP, UNDER, HAIR, unit                                                        # noqa: E402
from thin import thin                                                                                       # noqa: E402

SIZES = {"middle": 4500, "low": 1500, "far": 300}
FINE = {"middle": 24000, "low": 12000, "far": 6000}       # triangles before the careful thinning
BONES = {"middle": 4, "low": 4, "far": 2}                 # bones that may pull at one point
RIM = {"middle": 240, "low": 110}                         # triangles for the frame of glasses
OUT = 0.012                                               # metres outside the skin from where it is looked at


class Ask:
    """Finds the dots near a place. Legs under a long coat are asked apart from the coat."""

    def __init__(self, d, vis, out, legs):
        self.d, self.out, self.t = d, out, []
        for m in ([vis & ~legs, vis & legs] if legs is not None else [vis]):
            i = np.nonzero(m)[0]
            c = i[shell.thin(d.pos[i], 0.005)]
            self.t.append((cKDTree(d.pos[i]), i, cKDTree(d.pos[c]), c))

    def near(self, p, group, k=1, coarse=False):
        dist, idx = np.zeros((len(p), k)), np.zeros((len(p), k), int)
        for g, t in enumerate(self.t):
            m = group == g
            if m.any():
                a, b = t[2 * coarse].query(p[m], k, workers=-1)
                dist[m], idx[m] = a.reshape(-1, k), t[1 + 2 * coarse][b.reshape(-1, k)]
        return dist, idx

    def mean(self, v, p, group, k, wide):
        d, i = self.near(p, group, k, True)
        w = np.exp(-(d / wide) ** 2) + 1e-9
        return (v[i] * w[..., None]).sum(1) / w.sum(1)[:, None]

    def top(self, p, n, group, k=40):
        """What somebody sees who looks straight at the skin from outside: of all layers under a place only the uppermost answers,
        so the edge of a lapel or a collar stays one clean line. Returns the dots, their weights and how far the nearest is."""
        out = []
        for a in range(0, len(p), 100000):
            q, m = p[a:a + 100000], n[a:a + 100000]
            d, i = self.near(q, group[a:a + 100000], k)
            v = self.d.pos[i] - q[:, None]
            up = (v * m[:, None]).sum(2)
            side2 = np.maximum((v * v).sum(2) - up * up, 0)
            face = (self.out[i] * m[:, None]).sum(2)
            ok = (side2 < 0.0032 ** 2) & (face > 0.15) & (up < 0.012)
            best = np.where(ok, up, -9.0).max(1)
            w = np.exp(-side2 / 0.0015 ** 2) * np.exp(-((up - best[:, None]) / 0.0022) ** 2) * ok
            none = w.sum(1) < 1e-4                            # nothing straight below (a closed gap): the nearest dots answer
            old = np.exp(-(d / 0.0034) ** 2) * np.clip(face, 0.02, 1) + 1e-7 * np.clip(face, 0.02, 1)
            w = np.where(none[:, None], old, w)
            c = np.argsort(-w, 1)[:, :12]
            w = np.take_along_axis(w, c, 1)
            out.append((np.take_along_axis(i, c, 1), (w / w.sum(1, keepdims=True)).astype(np.float32), d[:, 0]))
        return [np.concatenate(x) for x in zip(*out)]


class Sight:
    """Looks at the near person itself, straight down on the skin from a little outside: edges of collars, cuffs and lapels stay as clean as they are."""

    def __init__(self, d, use):
        """use: which triangles of the near person count."""
        c = np.concatenate([s["corners"] for s in d.sheets])
        self.d, self.num = d, np.nonzero(use)[0]
        self.c = c[self.num]
        self.kind = np.concatenate([s["kind"] for s in d.sheets])[self.num]
        self.hair = self.kind == HAIR
        self.flat = unit(np.cross(self.c[:, 1] - self.c[:, 0], self.c[:, 2] - self.c[:, 0]))
        self.t = BVHTree.FromPolygons(self.c.reshape(-1, 3).tolist(), np.arange(3 * len(self.c)).reshape(-1, 3).tolist(), all_triangles=True)

    def first(self, p, way, long, cut, facing=0.0):
        """From p along way: number and shares of the first triangle that is not see-through there and turns its outer side to us (-1 = none), and how far it is."""
        who, dist, at = np.full(len(p), -1), np.zeros(len(p)), np.zeros(len(p))
        k = np.zeros((len(p), 3), np.float32)
        left = np.arange(len(p))
        for _ in range(8):
            if len(left) == 0:
                break
            o = p[left] + way[left] * at[left, None]
            hit = [self.t.ray_cast(a, b, l) for a, b, l in zip(o.tolist(), way[left].tolist(), (long - at[left]).tolist())]
            ok = np.array([h[2] is not None for h in hit], bool)
            left, hit = left[ok], [h for h in hit if h[2] is not None]
            if len(left) == 0:
                break
            i, far = np.array([h[2] for h in hit]), np.array([h[3] for h in hit])
            q = p[left] + way[left] * (at[left] + far)[:, None]
            b = picture.bary(q, self.c[i, 0], self.c[i, 1], self.c[i, 2])
            good = self.hair[i] | ((self.flat[i] * way[left]).sum(1) < -facing) if facing is not None else np.ones(len(i), bool)
            good &= self.d.at(self.num[i], b)["full"] > cut
            who[left[good]], k[left[good]], dist[left[good]] = i[good], b[good], (at[left] + far)[good]
            at[left] += far + 0.0001
            left = left[~good]
        return who, k, dist


def field(d, m, F, low, legs):
    """The block of space round the person; with a long coat the legs have one of their own."""
    hair = d.kind == HAIR
    if legs is None:
        f, v, o = shell.build(d.pos[m], d.normal[m], fill=F, low_from=low, cards=hair[m])
        return [f], v, o
    a, v1, o1 = shell.build(d.pos[m & ~legs], d.normal[m & ~legs], fill=F, low_from=low, cards=hair[m & ~legs])
    b, v2, o2 = shell.build(d.pos[m & legs], d.normal[m & legs], steep=45, high_to=d.pos[m & legs][:, 1].max() - 0.24, cards=hair[m & legs])
    v, o = np.zeros(m.sum(), bool), np.zeros((m.sum(), 3), np.float32)
    l = legs[m]
    v[~l], v[l], o[~l], o[l] = v1, v2, o1, o2
    return [a, b], v, o


def glasses(d, want):
    """The frame of the glasses as a thin thing of its own, or None: painted on the face it would be a band as broad as a thumb from the side."""
    s = [x for x in d.sheets if x["look"][0] == "cloth" and x["on"].any()]
    if not s:
        return None
    c = np.concatenate([x["corners"][x["on"]] for x in s])
    p, t = np.unique(np.round(c.reshape(-1, 3), 5), axis=0, return_inverse=True)
    return parts.fewer(p, t.reshape(-1, 3), want)


def sharp(p, t, d, neck):
    """The block of space rounds off nose, lips and lids: the skin of the face goes back to where it is on the near person."""
    face = np.nonzero(p[:, 1] > neck + 0.02)[0]
    n = unit(parts.vote(shell.links(t, len(p)), 1, shell.normals(p, t))[0])[face]
    eye = Sight(d, np.concatenate([~x["drop"] & ~x["on"] for x in d.sheets]))
    w, k, far = eye.first(p[face] + n * 0.006, -n, 0.012, 0.45, 0.3)
    ok = w >= 0
    ok[ok] = eye.kind[w[ok]] == SKIN
    step = np.zeros(len(p))
    step[face[ok]] = 0.006 - far[ok]
    known = np.zeros(len(p))
    known[face[ok]] = 1
    f = shell.links(t, len(p))                                 # single points must not run ahead of their neighbours
    for _ in range(2):
        a, b = f @ step + 2 * step, f @ known + 2 * known
        step = np.where(known > 0, a / np.maximum(b, 1), 0)
    out = p.copy()
    out[face] += n * step[face, None]
    return out


def forms(path, name):
    """The three bodies of a person, still without a picture, and all that the painter needs to know."""
    t0 = time.time()
    f = near.File(path)
    b = near.Bones(f)
    d = near.Dust(f, b)
    names = [b.names[i] for i in b.keep]
    joint = lambda n: b.at[b.id[n]]
    neck, hip, hand = joint("neck_01")[1], joint("thigh_l")[1], abs(joint("hand_l")[0])
    solid = ~d.on
    kinds = d.kind[solid]
    lower = np.isin(kinds, (LEGS, SHOES))
    coat = (kinds == LEGS).any() and d.pos[solid][kinds == TOP][:, 1].min() < 0.85 * hip
    hem = d.pos[solid][kinds == TOP][:, 1].min() if coat else 0.0
    if coat:                                                   # what the coat hides of the legs is ragged in the near person: cut it straight
        solid &= ~(np.isin(d.kind, (LEGS, SHOES)) & (d.pos[:, 1] > hem + 0.17))
        kinds = d.kind[solid]
        lower = np.isin(kinds, (LEGS, SHOES))
    legs = np.zeros(len(solid), bool)
    legs[solid] = lower
    is_hand = lambda x, y, z: np.abs(x) > hand - 0.01
    is_head = lambda x, y, z: y > neck + 0.03
    fs, vis, out = field(d, solid, [(is_head, 0.008), (is_hand, 0.016)], hip + 0.25, legs if coat else None)
    for x in fs:                                               # closed once here, then all sizes have it
        g = shell.ndimage.gaussian_filter(x.f, 0.6)
        shut = shell.closed(g < 0, x.h)
        x.f[shut & (g >= 0)] = -x.h
    sd = Dots(**{k: getattr(d, k)[solid] for k in ("pos", "normal", "bump", "color", "rough", "shade", "weight", "kind", "piece")})
    ask = Ask(sd, vis, out, lower if coat else None)
    print("  %s block %.0f s" % (name, time.time() - t0), flush=True)
    body = lambda x, y, z: (y < neck + 0.03)
    bodies = {}
    for s, want in SIZES.items():
        rim = glasses(d, RIM[s]) if s in RIM else None
        want -= len(rim[1]) if rim else 0
        ps, ts, gs, at = [], [], [], 0
        for g, x in enumerate(fs):
            if s != "middle":
                x = x.filled(0.010, body)
            if s == "far":
                x = x.coarse().filled(0.03)
            p, t = x.skin(rounds=3 if s != "middle" else 4)
            if coat and g == 0:                                # the coat is open below, and only its outer side stays
                mid = p[t].mean(1)
                away = ask.near(mid, np.zeros(len(mid), int))[0][:, 0]
                n = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
                down = n[:, 1] < -0.5 * np.linalg.norm(n, axis=1)
                r = x.h * 1.6
                gone = (mid[:, 1] < hip - 0.05) & ((away > r + 0.004) | (down & (mid[:, 1] < hem + 2.5 * x.h)))
                t = t[~parts.tidy_cut(t, gone)]
                p, t = shell.clean(p, t, 0.05)
            k = FINE[s] * (1.0 if len(fs) == 1 else (0.78, 0.22)[g])
            p, t = parts.one_piece(*parts.fewer(p, t, k))
            if g == 0 and s != "far":
                p = sharp(p, t, d, neck)
            ps.append(p), ts.append(t + at), gs.append(np.full(len(p), g))
            at += len(p)
        p, t, g = np.vstack(ps), np.vstack(ts), np.concatenate(gs)
        w = ask.mean(sd.weight, p, g, 8, 0.008)
        kind = sd.kind[ask.near(p, g)[1][:, 0]]
        c = parts.charts(p, t, w, kind, names, coat)
        under = (g == 1) & (p[:, 1] > hem + 0.03)
        imp = parts.importance(p, w, kind, names, {"eyes": joint("eye_l")}, under, s)
        soft = shell.normals(p, t)
        soft, = parts.vote(shell.links(t, len(p)), {"middle": 1, "low": 2, "far": 2}[s], soft)
        q, u, c2 = thin(p, t, c, imp, want)
        q, u, c2 = parts.tidy_body(q, u, c2)
        g2 = g[cKDTree(p).query(q)[1]] if len(fs) > 1 else np.zeros(len(q), int)
        if coat:                                               # legs keep clear of the cloth over them
            l = (g2 == 1) & (q[:, 1] > hem + 0.02)
            k = np.clip((q[l, 1] - hem - 0.02) / 0.08, 0, 1) * 0.35
            mx = np.where(q[l, 0] > 0, 1, -1) * abs(joint("calf_l")[0])
            q[l, 0] += (mx - q[l, 0]) * k
            q[l, 2] += (joint("calf_l")[2] - q[l, 2]) * k
        # soft normals from the fine shell, not from the few large triangles
        n = np.zeros_like(q)
        for h in np.unique(g2):
            i = np.nonzero(g == h)[0]
            wide = {"middle": 0.006, "low": 0.014, "far": 0.03}[s]
            dd, ii = cKDTree(p[i]).query(q[g2 == h], 12, workers=-1)
            own = shell.normals(q, u)[g2 == h]
            nn = unit(soft[i])[ii]
            k = np.exp(-(dd / wide) ** 2) * np.clip((nn * own[:, None]).sum(2) + 0.2, 0.01, 1) + 1e-9
            n[g2 == h] = unit((nn * k[..., None]).sum(1))
        w = ask.mean(sd.weight, q, g2, {"middle": 8, "low": 16, "far": 24}[s], {"middle": 0.010, "low": 0.016, "far": 0.03}[s])
        top = np.argsort(-w, 1)[:, :BONES[s]]
        keep = np.zeros_like(w)
        np.put_along_axis(keep, top, np.take_along_axis(w, top, 1), 1)
        keep[keep < 0.04] = 0
        if rim:
            m = len(q)
            q, u, c2, g2 = np.vstack([q, rim[0]]), np.vstack([u, rim[1] + m]), np.r_[c2, np.full(len(rim[1]), parts.RIM)], np.r_[g2, np.zeros(len(rim[0]), int)]
            n = np.vstack([n, shell.normals(*rim)])
            keep = np.vstack([keep, np.eye(keep.shape[1])[np.full(len(rim[0]), names.index("head"))]])
        bodies[s] = dict(pos=q, tri=u, chart=c2, group=g2, normal=n, weight=keep / keep.sum(1, keepdims=True))
    print("  %s bodies %.0f s" % (name, time.time() - t0), flush=True)
    return dict(f=f, b=b, d=d, sd=sd, ask=ask, out=out, bodies=bodies, coat=coat, hem=hem, neck=neck)


def colours(s_, side, name):
    """One picture for all three bodies, painted from the near person."""
    t0 = time.time()
    f, b, d, sd, ask, out, bodies, coat, hem, neck = (s_[k] for k in ("f", "b", "d", "sd", "ask", "out", "bodies", "coat", "hem", "neck"))
    kinds = sd.kind
    M = bodies["middle"]
    rim = M["chart"] == parts.RIM
    M["uv"] = np.zeros((len(M["tri"]), 3, 2))
    M["uv"][~rim] = picture.unfold(M["pos"], M["tri"][~rim], M["chart"][~rim])
    if rim.any():                                              # the frame of glasses has one colour: one free spot of the picture is enough
        spot, room = picture.free(M["uv"][~rim], side)
        M["uv"][rim] = (spot[::-1] + 0.5) / side
    for s in ("low", "far"):
        B = bodies[s]
        B["uv"] = picture.same_place(B["pos"], B["tri"], B["chart"], M["pos"], M["tri"], M["chart"], M["uv"])
    big = side * 2
    who, k = picture.lay(M["uv"], big)                         # triangles without a size in the picture, those of the frame, lie nowhere
    m = who >= 0
    tr = M["tri"][who[m]]
    P = (M["pos"][tr] * k[m][..., None]).sum(1)
    N = unit((M["normal"][tr] * k[m][..., None]).sum(1))
    G = M["group"][tr[:, 0]]
    # what lies on the skin there: seen on the near person itself; where nothing lies straight below (a closed gap) the nearest dots answer
    sheet = lambda n: np.concatenate([x[n] for x in d.sheets])
    use, kind3 = ~sheet("drop") & ~sheet("on"), sheet("kind")
    high = sheet("corners")[..., 1].mean(1)
    shin = np.isin(kind3, (LEGS, SHOES))
    got = {n: np.zeros((len(P),) + v, np.float32) for n, v in dict(color=(3,), rough=(), shade=(), bump=(3,), kind=(), piece=(3,)).items()}
    away = np.ones(len(P))
    for h in np.unique(G):
        l = np.nonzero(G == h)[0]
        eye = Sight(d, use & ((shin & (high < hem + 0.19) if h else ~shin) if coat else True))
        w, kk, _ = eye.first(P[l] + N[l] * OUT, -N[l], OUT + 0.018, 0.45)
        f_ = w >= 0
        r_ = d.at(eye.num[w[f_]], kk[f_])
        for n in got:
            got[n][l[f_]] = r_[n]
        hr = r_["kind"] == HAIR                                 # cards may face either way
        got["bump"][l[f_][hr]] = N[l[f_][hr]]
        sk = r_["kind"] == SKIN                                 # light goes into skin: half of the small bumps show, as in skin.gdshader
        got["bump"][l[f_][sk]] = r_["bump"][sk] * 0.5 + r_["normal"][sk] * 0.5
        away[l[f_]] = 0
        l = l[f_][hr]                                           # many thin strands lie over each other: half of what is seen is the mean of them
        for a_ in range(0, len(l), 100000):
            x = l[a_:a_ + 100000]
            i, wt, _ = ask.top(P[x], N[x], G[x])
            got["color"][x] = (got["color"][x] + (sd.color[i] * wt[..., None]).sum(1)) / 2
            got["shade"][x] = (sd.shade[i] * wt).sum(1)
    m2 = np.nonzero(away > 0)[0]
    i, wt, dist = ask.top(P[m2], N[m2], G[m2])
    best = i[:, 0]
    side_ = np.where((out * sd.normal).sum(1, keepdims=True) < 0, -sd.bump, sd.bump)
    for n, v in (("color", sd.color), ("rough", sd.rough), ("shade", sd.shade), ("bump", side_)):
        got[n][m2] = (v[i] * (wt[..., None] if v.ndim > 1 else wt)).sum(1)
    got["kind"][m2], got["piece"][m2] = sd.kind[best], sd.piece[best]
    print("  %s looked at %.0f s, %.1f%% by the nearest dots" % (name, time.time() - t0, 100 * len(m2) / len(P)), flush=True)
    col, rough, shade, bump = got["color"], got["rough"], got["shade"], got["bump"]
    hairy = (got["kind"] == HAIR).astype(np.float32)
    lost = np.zeros(len(P))
    lost[m2] = np.clip((dist - 0.004) / 0.006, 0, 1)
    wrong = np.clip((0.35 - (unit(bump) * N).sum(1)) / 0.35, 0, 1)     # nearly upright walls inside a crease: no black dots there
    j = np.maximum(np.maximum(hairy, lost), wrong)[:, None]
    want = unit(unit(bump) * (1 - j) + N * j + N * 0.15)
    # what can be dyed: whole pieces of cloth. The coat is the largest piece above, and every other one of its colour (collar, pockets);
    # what is printed on it in quite another colour (shirt and tie of a suit) keeps its own.
    grey = np.array([0.2126, 0.7152, 0.0722])
    tone = lambda c: (np.log2(c @ grey + 0.002), c / (c.sum(-1, keepdims=True) + 0.003))

    def like(kinds_, not_=None):
        t = sd.kind == kinds_[0]
        if not_ is not None:
            t &= np.abs(sd.piece - not_).sum(1) > 1e-5
        if not t.any():
            return None, np.zeros(len(P), np.float32)
        u, n = np.unique(sd.piece[t], axis=0, return_counts=True)
        c = u[n.argmax()]
        (l0, h0), (l1, h1), (l2, h2) = tone(c), tone(got["piece"]), tone(col)
        near_ = (np.abs(l1 - l0) < 0.7) & (np.linalg.norm(h1 - h0, axis=1) < 0.14)
        own = (np.abs(l2 - l1) < 2.6) & (np.linalg.norm(h2 - h1, axis=1) < 0.30)
        return c, (np.isin(got["kind"], kinds_) & near_ & own).astype(np.float32)
    main_, up = like((TOP, UNDER))                                 # collar, hood and pocket are pieces of their own that hang on the trunk only
    lo = like((LEGS,))[1] if (kinds == LEGS).any() else like((TOP,), main_)[1]
    clothes = (got["kind"] >= HAT).astype(np.float32)
    # brows and lashes lie over the face, seen from the front
    at_ = np.nonzero((N[:, 2] > 0.1) & (P[:, 1] > neck) & (G == 0))[0]
    brows = sheet("on") & ~sheet("drop") & np.concatenate([np.full(len(x["on"]), x["look"][0] == "soft") for x in d.sheets])
    if brows.any():
        eye = Sight(d, brows)
        q = P[at_] + [0, 0, 0.03]
        q[:, 2] = np.maximum(q[:, 2], eye.c[..., 2].max() + 0.005)
        for _ in range(3):                                     # up to three layers; they are of one colour, so their order does not matter
            w, kk, dd = eye.first(q, np.tile([0.0, 0, -1], (len(q), 1)), 0.30, 0.05, None)
            f_ = w >= 0
            if not f_.any():
                break
            r_ = d.at(eye.num[w[f_]], kk[f_])
            at_, q = at_[f_], q[f_] - [[0, 0, 1]] * (dd[f_, None] + 0.0002)
            much = (np.clip(r_["full"], 0, 1) * r_["shade"])[:, None]
            ok = q[:, 2] > P[at_, 2] - 0.004                    # not what lies behind the face
            col[at_[ok]] = (col[at_] * (1 - much) + r_["color"] * much)[ok]
    # hidden corners get a little darker in the colour too
    col = col * (0.80 + 0.20 * shade[:, None])
    img = lambda v, ch: picture.half(_whole(v, m, big, ch), m.astype(np.float32))
    rough = np.where(got["kind"] == SKIN, np.maximum(rough, 0.5), rough)      # a wet lip as wide as one dot of the picture would be a white line
    c1, h1 = img(col, 3)
    skull = img(((P[:, 1] > neck + 0.03) & (G == 0)).astype(np.float32)[:, None], 1)[0][..., 0]
    even = np.stack([shell.ndimage.gaussian_filter(c1[..., c] * h1, 1.0) for c in range(3)], -1) / np.maximum(shell.ndimage.gaussian_filter(h1, 1.0), 1e-3)[..., None]
    c1 = np.clip(c1 + (c1 - even) * (0.45 * skull * (h1 > 0.99))[..., None], c1 * 0.6, c1 * 1.5)      # eyes and brows stay clear at one dot and a half to the millimetre
    o1, _ = img(np.column_stack([shade, np.where(hairy > 0.5, 1.0, np.minimum(rough, 0.92)), 0.5 + 0.5 * up - 0.5 * lo * (1 - up), 0.5 + 0.5 * clothes]), 4)      # never quite see-through: the engine repaints such dots
    w1, _ = img(want, 3)
    have = h1 > 0
    color = near.dark(picture.grow(c1, have, 10))
    orm = picture.grow(o1, have, 10)
    want1 = unit(w1)
    patch = np.zeros(have.shape, bool)
    if rim.any():
        frame = np.median(d.color[d.on & (d.shade == np.float32(0.9))], 0)
        yy, xx = np.ogrid[:side, :side]
        patch = np.maximum(abs(yy - spot[0]), abs(xx - spot[1])) <= max(room - 2, 1)
        color[patch], orm[patch] = near.dark(frame), (1.0, 0.45, 0.5, 1.0)
    pics = {"color": color, "orm": orm}
    for s in ("middle", "low"):
        B = bodies[s]
        B["frame"] = picture.frames(B["pos"], B["tri"], B["uv"], B["normal"])
        wh, kk = picture.lay(B["uv"], side)
        n = picture.tilt(B["frame"], np.where(have, wh, -1), kk, want1)
        n = picture.grow(n, have & (wh >= 0), 8)
        n[patch] = (0, 0, 1)
        if s == "low":
            n = picture.half(n, np.ones(n.shape[:2], np.float32))[0]
        pics[s] = unit(n) * 0.5 + 0.5
    bodies["far"]["frame"] = picture.frames(bodies["far"]["pos"], bodies["far"]["tri"], bodies["far"]["uv"], bodies["far"]["normal"])
    # mean colours, so that the game can dye coat and trousers
    facts = {"near": d.near, "coat_grey": round(float((col[up > 0.8] @ grey).mean()), 4) if (up > 0.8).any() else 0.2,
             "legs_grey": round(float((col[lo > 0.8] @ grey).mean()), 4) if (lo > 0.8).any() else 0.2, "long_coat": bool(coat), "tall": round(float(d.pos[:, 1].max()), 3)}
    for s, B in bodies.items():
        facts[s] = len(B["tri"])
    facts["points"] = {s: len(B["frame"]["pos"]) for s, B in bodies.items()}
    print("  %s painted %.0f s" % (name, time.time() - t0), flush=True)
    return pics, facts


def _whole(v, m, big, ch):
    a = np.zeros((big, big, ch), np.float32)
    a[m] = v
    return a


def write(path, f, b, bodies, pics, name, coat):
    g = Glb()
    im = lambda a: Image.fromarray(np.round(np.clip(a, 0, 1) * 255).astype(np.uint8))
    c = g.picture(im(pics["color"]), name + "_light", 93)
    o = g.picture(im(picture.half(pics["orm"], np.ones(pics["orm"].shape[:2], np.float32))[0]), name + "_light_orm")
    mats = {}
    for s in SIZES:
        d = {"name": s, "pbrMetallicRoughness": {"baseColorTexture": {"index": c}, "metallicRoughnessTexture": {"index": o}, "metallicFactor": 0}, "doubleSided": coat}
        if s in pics:
            d["normalTexture"] = {"index": g.picture(im(pics[s]), "%s_%s_n" % (name, s))}
        mats[s] = g.material(d)
    root = g.node({"name": name})
    g.j["scenes"][0]["nodes"] = [root]
    bn, back = [], {i: k for k, i in enumerate(b.keep)}
    up = []
    for i in b.keep:
        p = b.parent[i]
        while p >= 0 and p not in back:
            p = b.parent[p]
        up.append(p)
        bn.append(g.node({"name": b.names[i], "translation": (b.at[i] - (b.at[p] if p >= 0 else 0)).tolist()}))
    for i, p in enumerate(up):
        if p >= 0:
            g.j["nodes"][bn[back[p]]].setdefault("children", []).append(bn[i])
    inv = np.tile(np.eye(4), (len(bn), 1, 1))
    inv[:, 3, :3] = -b.at[b.keep]
    g.j["skins"].append({"joints": bn, "skeleton": bn[0], "inverseBindMatrices": g.values(inv.reshape(-1, 16).astype("<f4"), "MAT4")})
    kids = [bn[0]]
    for s, B in bodies.items():
        r = B["frame"]
        p = g.surface(r["pos"], r["normal"], r["uv"], np.ones((len(r["pos"]), 4)), B["weight"][r["at"]], r["tri"], mats[s])
        del p["attributes"]["COLOR_0"]
        p["attributes"]["TANGENT"] = g.values(r["tangent"].astype("<f4"), "VEC4", 34962)
        kids.append(g.node({"name": s.capitalize(), "mesh": g.mesh(s, [p]), "skin": 0}))
    g.j["nodes"][root]["children"] = kids
    node = {b.nodes[i]: bn[k] for k, i in enumerate(b.keep)}
    for a in f.j["animations"]:
        time_, tr = f.move(a["name"])
        t = max((v[0] for v in tr.values()), key=len)
        g.move(a["name"], t, [(node[n], path, v if len(v) == len(t) else np.repeat(v[:1], len(t), 0)) for (n, path), (_, v) in tr.items() if n in node])
    g.save(path)
    return os.path.getsize(path)


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--people", required=True)
    a.add_argument("--out", default="")
    a.add_argument("--side", type=int, default=512, help="dots along one side of the picture")
    a.add_argument("--pictures", default="", help="folder for the pictures, to look at them")
    a.add_argument("--jobs", type=int, default=1, help="how many people at the same time")
    a.add_argument("ids", nargs="*")
    args = a.parse_args()
    out = args.out or args.people
    os.makedirs(out, exist_ok=True)
    ids = args.ids or sorted(n[:-4] for n in os.listdir(args.people) if n.endswith(".glb") and not n.endswith("_light.glb"))
    if args.jobs > 1 and len(ids) > 1:
        rest = ["--people", args.people, "--out", out, "--side", str(args.side)] + (["--pictures", args.pictures] if args.pictures else [])
        run = [subprocess.Popen([sys.executable, os.path.realpath(__file__)] + rest + ids[k::args.jobs]) for k in range(min(args.jobs, len(ids)))]
        sys.exit(max(p.wait() for p in run))
    book = os.path.join(out, "light.json")
    people = os.path.join(args.people, "people.json")
    known = json.load(open(people)) if os.path.exists(people) else {}
    for i in ids:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        t0 = time.time()
        s = forms(os.path.join(args.people, i + ".glb"), i)
        pics, fact = colours(s, args.side, i)
        fact["bytes"] = write(os.path.join(out, i + "_light.glb"), s["f"], s["b"], s["bodies"], pics, i, fact["long_coat"])
        fact["bones"], sec = len(s["b"].keep), time.time() - t0
        fact["moves"] = {m: {k: v[k] for k in ("time", "speed")} for m, v in known.get(i, {}).get("moves", {}).items()}
        if args.pictures:
            os.makedirs(args.pictures, exist_ok=True)
            for n, p in pics.items():
                Image.fromarray(np.round(np.clip(p, 0, 1) * 255).astype(np.uint8)).save(os.path.join(args.pictures, "%s_%s.png" % (i, n)))
        with open(book, "a+") as h:                            # another run may have written meanwhile
            fcntl.flock(h, fcntl.LOCK_EX)
            h.seek(0)
            facts = json.loads(h.read() or "{}")
            facts[i] = fact
            h.seek(0)
            h.truncate()
            h.write(json.dumps(facts, indent=1, sort_keys=True))
        print("%-8s near %5d middle %4d low %4d far %3d  %.2f MB  %.0f s" % (i, fact["near"], fact["middle"], fact["low"], fact["far"], fact["bytes"] / 1e6, sec), flush=True)


if __name__ == "__main__":
    main()
