"""Hair of the face."""
import numpy as np

import ppl_body
from ppl_hair import Skull, net_of, strips
from ppl_net import join, smooth, unit
from ppl_strands import PLACES


def beard(body, folk, tris, moves, chance, zone):
    """Hair of the face. It sits on the skin and goes along with every face. folk["beard"]: {"long", "cards", "only": "lip" | "chin"}"""
    opt = folk["beard"]
    p, plain = body.raw, body.base.points
    skull, normal_ = Skull(body), ppl_body.normals(body.raw, body.base_tris)
    where = lambda q: zone(q[:, 0], q[:, 1], q[:, 2], None) * {"lip": (q[:, 1] > 6.60) & (np.abs(q[:, 0]) < 0.31) & (q[:, 1] < 6.80 - 0.35 * np.abs(q[:, 0])), "chin": (np.abs(q[:, 0]) < 0.36) | ((q[:, 1] > 6.60) & (np.abs(q[:, 0]) < 0.30))}.get(opt.get("only"), 1.0)
    much = where(plain)
    near = tris[(much[tris].max(1) > 0.05) & (plain[tris][:, :, 2].min(1) > 0.15)]
    i, back = np.unique(near, return_inverse=True)       # a closed layer first, thin at its edge
    x0, y0, x1, y1 = PLACES["full"]
    uv = np.stack([x0 + (x1 - x0) * (0.02 + 0.96 * np.abs((np.arctan2(plain[i, 0], plain[i, 2] - 0.4) * 2.2) % 2 - 1)), y0 + (y1 - y0) * np.clip((7.3 - plain[i, 1]) / 1.5, 0.02, 0.98)], 1)
    c = np.ones((len(i), 4))
    c[:, 0], c[:, 2], c[:, 3] = 0.6, 0.3, smooth(0.15, 0.9, much[i]) * 0.9
    layer = net_of(skull, (p[i] + normal_[i] * 0.035, back.reshape(-1, 3), uv, c, normal_[i]))
    layer.moves = {name: m[i] for name, m in moves.items()}
    count = int(opt.get("cards", 260))
    t = tris[(plain[tris][:, :, 1].min(1) > 5.9) & (np.abs(plain[tris][:, :, 0]).max(1) < 0.80) & (plain[tris][:, :, 2].min(1) > 0.2)]
    q = p[t]
    size = np.linalg.norm(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]), axis=1)
    i = chance.choice(len(t), count * 9, p=size / size.sum())
    b = chance.dirichlet([1, 1, 1], len(i))
    at = np.einsum("nk,nkc->nc", b, plain[t[i]])
    much = where(at)
    lip = (at[:, 1] > 6.60) & (np.abs(at[:, 0]) < 0.30)
    keep = chance.random(len(i)) < 0.35 + 0.65 * np.exp(-(at[:, 0] / 0.35) ** 2)      # most on the chin
    much = much * keep
    some = np.flatnonzero(much > 0.45)[:count]
    i, b, at, lip = i[some], b[some], at[some], lip[some]
    k = len(some)
    corner = t[i]
    root = np.einsum("nk,nkc->nc", b, p[corner])
    normal = unit(np.einsum("nk,nkc->nc", b, normal_[corner]))
    long = opt.get("long", 0.5) * chance.uniform(0.7, 1.15, k) * np.where(lip, np.minimum(1.0, opt.get("lip", 0.20) / opt.get("long", 0.5)), 0.45 + 0.75 * smooth(6.9, 6.35, at[:, 1]) * smooth(0.55, 0.1, np.abs(at[:, 0])))
    side = np.sign(at[:, 0] + 1e-6)
    down = np.stack([np.where(lip, side * (0.9 + 5.0 * np.abs(at[:, 0])), -0.25 * at[:, 0]), np.full(k, -1.0), np.where(lip, 0.1, 0.12)], -1) + chance.normal(0, 0.13, (k, 3))
    f = unit(down - normal * (down * normal).sum(-1, keepdims=True) * 0.8)
    rim = smooth(0.95, 0.5, much[some]) + 0.8 * smooth(0.45, 0.62, np.abs(at[:, 0]))      # fine and short where the beard ends
    long = long * (1 - 0.45 * np.minimum(rim, 1))
    steps = 3
    P, N = [root - normal * 0.01], [normal]
    for s in range(steps):
        f = unit(f + np.array([0, -0.16, 0]) - normal * 0.06 * (s > 1))
        P.append(P[-1] + f * (long / steps)[:, None] + normal * (0.065 if s == 0 else 0.0))
        N.append(unit(normal * 0.8 + f * 0.1))
    q, nn = np.stack(P, 1), np.stack(N, 1)
    along = unit(np.gradient(q, axis=1))
    t01 = np.broadcast_to(np.linspace(0, 1, steps + 1)[None], (k, steps + 1))
    width = chance.uniform(0.13, 0.24, k)[:, None] * np.where(lip, 0.45, 1.0)[:, None] * (1 - 0.3 * t01)
    order = np.argsort(q[:, 0, 1])                       # what is higher lies over what is lower
    kinds = np.array(["loose", "loose", "thick", "thin"], dtype=object)[chance.integers(0, 4, k)]
    kinds[rim + chance.uniform(-0.2, 0.2, k) > 0.6] = "wisp"
    net = net_of(skull, strips(q[order], np.cross(nn, along)[order], width[order], nn[order], kinds[order], (0.45 + 0.55 * t01)[order], t01[order], columns=2, round_=0.0))
    each = (steps + 1) * 2
    net.moves = {name: np.repeat(np.einsum("nk,nkc->nc", b[order], m[corner[order]]), each, 0) for name, m in moves.items()}
    return join([layer, net])
