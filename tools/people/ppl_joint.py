"""Helper bones: they stand between two bones and turn half as far, so an elbow, a knee, a shoulder keep their flesh when they bend.
Nothing else in the tool knows of them: at the very end split() shares the weights of the 27 bones out to them, by the place of a point,
the same for skin and cloth, so that cloth stays on the skin it lies on. rig_flesh.gd turns them (HELPERS there says how).
"""
import numpy as np

from ppl_body import BONE, SIDES, arm_dir

KINDS = ["sho", "elb", "fore", "bic", "hip", "kne"]
OF = {"sho": "clav", "elb": "uarm", "fore": "uarm", "bic": "uarm", "hip": "hips", "kne": "thigh"}
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def names():
    return ["x_%s%s" % (k, s) for s, _, _ in SIDES for k in KINDS]


def places(body):
    """-> [(name, parent, place)]"""
    r, out = body.bones, []
    for s, _, side in SIDES:
        d = arm_dir(side)
        up = np.linalg.norm(r[BONE["farm" + s]] - r[BONE["uarm" + s]])
        at = {"sho": r[BONE["uarm" + s]], "elb": r[BONE["farm" + s]], "fore": r[BONE["farm" + s]], "bic": r[BONE["uarm" + s]] + d * up * 0.56 + [0, 0, -0.012],
              "hip": r[BONE["thigh" + s]], "kne": r[BONE["shin" + s]]}
        out += [("x_%s%s" % (k, s), BONE["hips"] if k == "hip" else BONE[OF[k] + s], at[k]) for k in KINDS]
    return out


def split(body, p, w):
    """Weights on 27 + chain bones -> the same with the helpers behind them."""
    first = w.shape[1]
    out = np.concatenate([w, np.zeros((len(p), len(KINDS) * 2))], 1)
    r, size = body.bones, body.look["height"] / 1.78
    for side_i, (s, _, side) in enumerate(SIDES):
        x = {k: first + side_i * len(KINDS) + i for i, k in enumerate(KINDS)}
        d = arm_dir(side)
        clav, uarm, farm, chest, hips, thigh, shin = (BONE[n] for n in ("clav" + s, "uarm" + s, "farm" + s, "chest", "hips", "thigh" + s, "shin" + s))
        long_u, long_f = np.linalg.norm(r[farm] - r[uarm]), np.linalg.norm(r[farm + 1] - r[farm])
        # elbow: by the place along the arm
        u = (p - r[farm]) @ d
        s_ = out[:, uarm] + out[:, farm]
        t = smooth(-0.056 * size, 0.062 * size, u)
        away = smooth(0.09, 0.0, -(p - r[uarm]) @ d)     # not on the chest
        mine = s_ * away > 1e-4
        half = (1 - np.abs(2 * t - 1)) * s_
        low = np.maximum(2 * t - 1, 0) * s_
        turn = smooth(0.12, 0.88, u / long_f)            # the wrist turns, the elbow does not
        top = np.maximum(1 - 2 * t, 0) * s_
        for i, v in ((uarm, top), (x["elb"], half), (x["fore"], low * (1 - turn)), (farm, low * turn)):
            out[:, i] = np.where(mine, v, out[:, i])
        # shoulder: by the weights
        rest = out[:, chest] + out[:, clav]
        sum_ = rest + out[:, uarm]
        t = out[:, uarm] / np.maximum(sum_, 1e-9)
        h = (1 - np.abs(2 * t - 1)) * sum_ * (u < -0.06)
        k = np.maximum(1 - 2 * t, 0) * sum_ / np.maximum(rest, 1e-9)
        some = h > 1e-5
        for i in (chest, clav):
            out[:, i] = np.where(some, out[:, i] * k, out[:, i])
        out[:, uarm] = np.where(some, np.maximum(2 * t - 1, 0) * sum_, out[:, uarm])
        out[:, x["sho"]] += np.where(some, h, 0)
        # the biceps swells
        q = p - (r[uarm] + d * long_u * 0.56)
        a = q @ d / (long_u * 0.40)
        f = -q[:, 2] / 0.05
        much = np.clip(1 - a * a, 0, 1) ** 1.0 * smooth(-0.5, 0.6, f) * 0.8
        out[:, x["bic"]] = out[:, uarm] * much
        out[:, uarm] *= 1 - much
        # hip and knee
        t = out[:, thigh] / np.maximum(out[:, thigh] + out[:, hips], 1e-9)
        sum_ = out[:, thigh] + out[:, hips]
        some = (out[:, thigh] > 1e-4) & (out[:, hips] > 1e-4)
        out[:, x["hip"]] = np.where(some, (1 - np.abs(2 * t - 1)) * sum_, 0)
        out[:, hips] = np.where(some, np.maximum(1 - 2 * t, 0) * sum_, out[:, hips])
        out[:, thigh] = np.where(some, np.maximum(2 * t - 1, 0) * sum_, out[:, thigh])
        s_ = out[:, thigh] + out[:, shin]
        t = smooth(0.080 * size, -0.078 * size, p[:, 1] - r[shin, 1])
        mine = s_ > 1e-4
        for i, v in ((thigh, np.maximum(1 - 2 * t, 0) * s_), (x["kne"], (1 - np.abs(2 * t - 1)) * s_), (shin, np.maximum(2 * t - 1, 0) * s_)):
            out[:, i] = np.where(mine, v, out[:, i])
    return out
