"""Everything a face needs beside its skin: ten shapes that move it, eyes, lashes, teeth.

    moves(body) -> {"blink_l": [n, 3], ...}      metres in the rest pose, for every point of the source
"""
import numpy as np

import ppl_data
from ppl_body import BONE, normals
from ppl_net import Net

SHAPES = ["blink_l", "blink_r", "brow_down", "brow_up", "squint", "jaw_open", "grit", "pain", "shout", "smile"]
## What each one is mixed of. "both" stands for left and right.
MIX = {
    "blink_l": {"eye-left-closure": 1.0, "eyebrows-left-down": 0.12},
    "blink_r": {"eye-right-closure": 1.0, "eyebrows-right-down": 0.12},
    "brow_down": {"eyebrows-both-down": 1.0, "nose-compression": 0.7, "eye-both-slit": 0.12},
    "brow_up": {"eyebrows-both-up": 0.9, "eyebrows-both-extern-up": 0.4, "eyebrows-both-inner-up": 0.35, "eye-both-opened-up": 0.45},
    "squint": {"eye-both-slit": 0.85, "eyebrows-both-down": 0.35},
    "jaw_open": {"mouth-open": 0.8},
    "grit": {"mouth-part-later": 0.75, "mouth-retraction": 0.45, "mouth-upward-retraction": 0.25, "eyebrows-both-down": 0.75, "nose-both-elevation": 0.4, "eye-both-slit": 0.25, "neck-platysma": 0.4},
    "pain": {"mouth-upward-retraction": 0.55, "mouth-depression-retraction": 0.45, "mouth-open": 0.28, "eyebrows-both-inner-up": 0.6, "eyebrows-both-down": 0.5, "nose-compression": 0.8, "nose-both-elevation": 0.6, "eye-both-closure": 0.55, "eye-both-slit": 0.25},
    "shout": {"mouth-open": 1.0, "mouth-upward-retraction": 0.45, "mouth-depression-retraction": 0.25, "eyebrows-both-down": 0.9, "nose-compression": 0.6, "nose-both-elevation": 0.6, "nose-both-dilatation": 0.6, "eye-both-opened-up": 0.25, "neck-platysma": 0.6},
    "smile": {"mouth-corner-puller": 0.85, "eye-both-slit": 0.30, "mouth-part-later": 0.12},
}
EYE = 0.150          # radius in the source, dm


def origins(folk):
    """How much of each of the three origins is in a person, together 1."""
    out = {}
    for name, much in folk["targets"].items():
        for o in ("african", "asian", "caucasian"):
            if name.startswith(o + "-"):
                out[o] = out.get(o, 0) + much
    total = sum(out.values()) or 1.0
    return {k: v / total for k, v in (out or {"caucasian": 1.0}).items()}


def moves(body):
    out = {}
    for name, mix in MIX.items():
        d = np.zeros_like(body.raw)
        for unit, much in mix.items():
            for one in ([unit.replace("both", "left"), unit.replace("both", "right")] if "both" in unit else [unit]):
                for o, share in origins(body.folk).items():
                    at, m = ppl_data.target(o + "/" + one)
                    d[at] += m * much * share
        d = _over_the_eye(body, d)
        out[name] = body.turned(d, body.weight)
    return out


def _over_the_eye(body, d):
    """Lids slide over the ball, they do not go through it."""
    p = body.raw + d
    for s in (".L", ".R"):
        c = body.raw[body.base.joints["eye" + s][0]].mean(0)
        v = p - c
        far = np.linalg.norm(v, axis=1)
        most = EYE * _eye_size(body, s) * 1.045
        some = (far < most) & (np.linalg.norm(d, axis=1) > 1e-6) & (v[:, 2] > 0)
        d = d.copy()
        d[some] += (v * (most / np.maximum(far, 1e-9) - 1)[:, None])[some]
    return d


def _eye_size(body, s):
    v = body.raw[np.unique(body.base.faces["helper-l-eye" if s == ".L" else "helper-r-eye"])]
    return np.linalg.norm(v - (v.min(0) + v.max(0)) / 2, axis=1).mean() / EYE


def grid(quads):
    """The points of a strip of quads as [rows, columns], the long way across."""
    quads = [list(q) for q in quads]
    flat, count = np.unique(quads, return_counts=True)
    start = int(flat[count == 1][0])
    q = next(q for q in quads if start in q)
    i = q.index(start)
    ways = []
    for first in (q[(i + 1) % 4], q[(i + 3) % 4]):       # both ways from a corner: the edge a-b goes over quad after quad
        line, a, b, was = [(start, first)], start, first, None
        while True:
            q = next((q for q in quads if q is not was and a in q and b in q), None)
            if q is None:
                break
            x = [k for k in q if k not in (a, b)]
            c = next(k for k in x if (q.index(k) - q.index(a)) % 4 in (1, 3))
            a, b, was = c, next(k for k in x if k != c), q
            line.append((a, b))
        ways.append(line)
    long, short = (ways[0], ways[1]) if len(ways[0]) > len(ways[1]) else (ways[1], ways[0])
    rows = [[a for a, _ in long], [b for _, b in long]]
    while len(rows) < len(short):
        before, last, line = rows[-2], rows[-1], []
        for a, b in zip(last[:-1], last[1:]):
            q = next(q for q in quads if a in q and b in q and not set(q) & set(before))
            x = [k for k in q if k not in (a, b)]
            c = next(k for k in x if (q.index(k) - q.index(a)) % 4 in (1, 3))
            line.append(c)
            end = next(k for k in x if k != c)
        rows.append(line + [end])
    return np.array(rows)


def eyes(body):
    """Two balls, only the front of them; uv is the direction, so that the shader can draw the iris and turn the look. color.r = light that the lids leave."""
    nets = []
    for s, group in ((".L", "helper-l-eye"), (".R", "helper-r-eye")):
        c = body.raw[body.base.joints["eye" + s][0]].mean(0)
        size = EYE * _eye_size(body, s)
        rings, sides = np.radians([0, 9, 17, 25, 35, 47, 61, 78, 96]), 16
        d, uv, tris = [], [], []
        for r in rings:
            for k in range(sides):
                a = 2 * np.pi * k / sides
                d.append([np.sin(r) * np.cos(a), np.sin(r) * np.sin(a), np.cos(r)])
                uv.append([0.5 + 0.5 * r / rings[-1] * np.cos(a), 0.5 + 0.5 * r / rings[-1] * np.sin(a)])
        for i in range(len(rings) - 1):
            for k in range(sides):
                a, b = i * sides + k, i * sides + (k + 1) % sides
                tris += [(a, a + sides, b + sides)] + ([(a, b + sides, b)] if i else [])
        d = np.array(d)
        bulge = 1.0 + 0.045 * np.exp(-(np.arccos(np.clip(d[:, 2], -1, 1)) / 0.42) ** 4)       # the clear dome over the iris
        p = c + d * size * bulge[:, None]
        w = np.zeros((len(p), 27))
        w[:, BONE["head"]] = 1
        color = np.ones((len(p), 4))
        color[:, 0] = _open_to_light(body, c, d)
        nets.append(Net(body.move((p * [-0.1, 0.1, -0.1] - [0, body.floor, 0]) * body.scale, w), tris, w, np.array(uv), color))
    return nets


def _open_to_light(body, c, d):
    """Dark under the lids: the nearer a place of the ball is to the skin around it, seen from the front, the less light."""
    skin = body.raw[np.unique(body.base.faces["body"])] - c
    far = np.linalg.norm(skin, axis=1)
    lid = skin[(far < EYE * 1.35) & (skin[:, 2] > EYE * 0.45)]
    q = d * EYE
    gap = np.sqrt(((q[:, None, :2] - lid[None, :, :2]) ** 2).sum(-1))
    above = np.where(lid[:, 1] > 0.0, 1.0, 0.45)
    dark = (above[None] * np.exp(-(gap / 0.030) ** 2)).max(1)
    hidden = np.array([((np.abs(lid[:, 0] - x) < 0.03) & ((lid[:, 1] - y) * np.sign(y) < 0)).any() and abs(y) > 0.05 for x, y, _ in q])
    return np.where(hidden, 0.25, 1 - 0.75 * dark)


def lashes(body, moves_, band, strong=0.8):
    """Upper and lower lashes on strips of the source. `band` = the place of the drawn lashes in the hair picture: x0, y0, x1, y1."""
    nets = []
    for side in ("l", "r"):
        for k, much in ((2, strong), (1, strong * 0.55)):
            g = grid(body.base.faces["helper-%s-eyelashes-%d" % (side, k)])
            root = body.raw[g].mean(1)[:, 2]
            if root[0] > root[-1]:
                g = g[::-1]                              # the first row sits on the lid
            rows, cols = g.shape
            i = g.ravel()
            u, v = np.tile(np.linspace(0, 1, cols), rows), np.repeat(np.linspace(0, 1, rows), cols)
            uv = np.stack([band[0] + (band[2] - band[0]) * u, band[3] + (band[1] - band[3]) * v], 1)
            tris = [t for r in range(rows - 1) for q in range(cols - 1) for a in (r * cols + q,) for t in ((a, a + 1, a + cols + 1), (a, a + cols + 1, a + cols))]
            net = Net(body.rest[i], tris, body.weight[i], uv, np.tile([0.6, 0.0, 0.5, much], (len(i), 1)), {n: m[i] for n, m in moves_.items()})
            nets.append(net)
    return nets


def teeth(body, moves_, a):
    """Two rows on strips of the source; the single teeth are painted (ppl_paint.teeth), and a tongue."""
    nets = []
    for group, (x0, y0, x1, y1) in (("helper-upper-teeth", (660, 810, 900, 842)), ("helper-lower-teeth", (660, 846, 900, 878))):
        g = grid(body.base.faces[group])
        high = body.raw[g].mean(1)[:, 1] * (1 if "upper" in group else -1)
        if high.argmin() == 1:                           # gum, tooth, edge, back
            g = g[::-1]
        rows, cols = g.shape
        i = g.ravel()
        u, v = np.tile(np.linspace(0, 1, cols), rows), np.repeat([0.0, 0.5, 0.92, 1.0], cols)
        uv = np.stack([x0 + (x1 - x0) * u, y0 + (y1 - y0) * v], 1) / 1024
        tris = [t for r in range(rows - 1) for q in range(cols - 1) for k in (r * cols + q,) for t in ((k, k + 1, k + cols + 1), (k, k + cols + 1, k + cols))]
        low = np.array([0, 0.0045, 0])                   # a mouth that shows its teeth shows the upper ones first
        nets.append(Net(body.rest[i] - low, tris, body.weight[i], uv, None, {n: m[i] for n, m in moves_.items()}))
    q = body.base.faces["helper-tongue"]
    t = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
    t = t[body.raw[t].mean(1)[:, 2] > 0.95]
    t = t[normals(body.raw, t)[t].mean(1)[:, 1] > 0.1]
    i, back = np.unique(t, return_inverse=True)
    nets.append(Net(body.rest[i], back.reshape(-1, 3), body.weight[i], np.tile([[950 / 1024, 846 / 1024]], (len(i), 1)), None, {n: m[i] for n, m in moves_.items()}))
    return nets
