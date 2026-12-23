"""Hands as whole shapes: every finger is bent over its three joints, so a fist is closed and the thumb lies across.

    shapes(body) -> {"fist": [n, 3], "grip": ..., "point": ..., "open": ...}   places of all points of the rest pose with both hands in that shape
"""
import numpy as np

from ppl_body import BONE, SIDES, arm_dir, turn_about, turn_to

## For each finger from the first to the little one: how far its three parts are bent from the line of the arm towards the palm, in degrees, and how much it leans to the thumb.
SHAPES = {
    "fist": {2: (74, 178, 238, -0.16), 3: (79, 183, 240, -0.03), 4: (85, 188, 242, 0.02), 5: (91, 191, 242, 0.10)},
    "grip": {2: (52, 130, 172, 0.02), 3: (56, 134, 176, 0.0), 4: (62, 138, 180, 0.03), 5: (68, 140, 182, 0.06)},
    "point": {2: (4, 8, 12, 0.02), 3: (79, 183, 240, 0.0), 4: (85, 188, 242, 0.02), 5: (91, 191, 242, 0.10)},
    "open": {2: (-6, -2, 0, 0.13), 3: (-6, -2, 0, 0.02), 4: (-4, 0, 2, -0.09), 5: (-2, 2, 4, -0.22)},
}
## Where the three parts of the thumb point: along the arm, to the thumb side, into the palm.
THUMB = {"fist": ((0.68, 0.20, 0.70), (0.84, 0.10, 0.54), (0.16, -0.98, 0.06)), "grip": ((0.66, 0.36, 0.66), (0.60, -0.10, 0.80), (0.30, -0.62, 0.72)),
         "point": ((0.70, 0.10, 0.71), (0.86, -0.25, 0.44), (0.20, -0.98, -0.02)), "open": ((0.62, 0.74, 0.26), (0.74, 0.66, 0.12), (0.84, 0.54, 0.05))}

PRESS = {"fist": 0.20, "grip": 0.08, "point": 0.12, "open": 0.0}


def shapes(body):
    out = {}
    for name, table in SHAPES.items():
        p = body.rest.copy()
        for s, S, side in SIDES:
            h = BONE["hand" + s]
            d = arm_dir(side)
            thumb_way = np.array([0, 0, -1.0])
            palm = np.array([side * d[1], -side * d[0], 0.0])                    # to the body
            at = lambda bone, end=0: body.A[h] @ body.j(bone, end) + body.T[h]
            move = np.zeros_like(p)
            share = np.zeros(len(p))
            for finger in range(1, 6):
                turn, shift = np.eye(3), np.zeros(3)     # of the part before
                for k in range(3):
                    bone = "finger%d-%d%s" % (finger, k + 1, S)
                    a, b, before = at(bone), at(bone, 1), turn
                    way = turn @ (b - a)
                    if finger == 1:
                        x = THUMB[name][k]
                    else:
                        bend = np.radians(table[finger][k])
                        x = (np.cos(bend), table[finger][3] * (1 if k == 0 else 0.4), np.sin(bend))
                        axis = np.cross(d, palm)         # over the back of the hand, never through it
                        now = np.arctan2(way @ palm, way @ d)
                        turn = turn_about(axis, (bend - now + np.pi / 2) % (2 * np.pi) - np.pi / 2) @ turn
                        way = turn @ (b - a)
                    own = turn_to(way, d * x[0] + thumb_way * x[1] + palm * x[2]) @ turn
                    place = before @ a + shift
                    turn, shift = own, place - own @ a
                    i, w = body.base.weights[bone]
                    skin = body.rest[i]
                    if finger > 1:                       # flesh that is pressed goes to the sides and closes the gaps
                        skin = skin + thumb_way * ((skin - a) @ thumb_way - np.clip((skin - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1) * ((b - a) @ thumb_way))[:, None] * PRESS[name]
                    move[i] += w[:, None] * (skin @ turn.T + shift)
                    share[i] += w
            total = np.zeros(len(p))
            for bone, (i, w) in body.base.weights.items():
                if bone.endswith(S) and (bone.startswith("finger") or bone.startswith("metacarpal") or bone.startswith("wrist") or bone.startswith("lowerarm")):
                    total[i] += w
            some = share > 1e-6
            f = share[some] / np.maximum(total[some], 1e-9)
            p[some] = move[some] / np.maximum(total[some], 1e-9)[:, None] + body.rest[some] * (1 - f)[:, None]
        out[name] = p
    return out
