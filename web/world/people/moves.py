"""Moves for the people, made by code: a stand that breathes, a walk, a run, a talk with hands, a way of listening.

Every bone rests without a turn, so all turns below are meant in the body's own axes: x to its left, y up, z forward.
Feet are placed first and the legs follow (two-bone solve), so a planted foot never slides or sinks.
Times and angles follow how people walk; the clips of kit/rig ("walk", "run", "talk") were the model for stride and gesture.
"""
import math
import numpy as np

X, Y, Z = np.eye(3)


def rot(axis, deg):
    a = math.radians(deg)
    x, y, z = np.asarray(axis, float) / np.linalg.norm(axis)
    c, s = math.cos(a), math.sin(a)
    t = 1 - c
    return np.array([[t * x * x + c, t * x * y - s * z, t * x * z + s * y], [t * x * y + s * z, t * y * y + c, t * y * z - s * x], [t * x * z - s * y, t * y * z + s * x, t * z * z + c]])


def angles(bow, turn, lean):
    """bow = forward, turn = to its left, lean = to its left side."""
    return rot(Y, turn) @ rot(X, bow) @ rot(Z, -lean)


def unit(v):
    return v / max(np.linalg.norm(v), 1e-9)


def frame(along, hinge):
    h = unit(hinge - along * (hinge @ along))
    return np.column_stack([h, along, np.cross(h, along)])


def quat(m):
    t = np.trace(m)
    if t > 0:
        s = math.sqrt(t + 1) * 2
        q = [(m[2, 1] - m[1, 2]) / s, (m[0, 2] - m[2, 0]) / s, (m[1, 0] - m[0, 1]) / s, s / 4]
    else:
        i = int(np.argmax(np.diag(m)))
        j, k = (i + 1) % 3, (i + 2) % 3
        s = math.sqrt(max(1 + m[i, i] - m[j, j] - m[k, k], 1e-12)) * 2
        q = [0, 0, 0, (m[k, j] - m[j, k]) / s]
        q[i], q[j], q[k] = s / 4, (m[j, i] + m[i, j]) / s, (m[k, i] + m[i, k]) / s
    return np.array(q) / np.linalg.norm(q)


def ease(x):
    x = min(max(x, 0.0), 1.0)
    return x * x * (3 - 2 * x)


def keys(t, rows):
    """Soft way through (time, value) rows; values may be lists. Goes round when first and last are alike."""
    for (a, va), (b, vb) in zip(rows, rows[1:]):
        if a <= t <= b:
            k = ease((t - a) / max(b - a, 1e-9))
            return np.asarray(va, float) * (1 - k) + np.asarray(vb, float) * k
    return np.asarray(rows[-1][1], float)


class Solver:
    def __init__(self, bones, at, tip):
        self.b, self.at, self.tip = bones, at, tip
        self.id = bones.id
        self.over = self.sink = 0.0
        J = lambda n: at[self.id[n]]
        self.leg = np.linalg.norm(J("calf_l") - J("thigh_l")) + np.linalg.norm(J("foot_l") - J("calf_l"))
        self.ankle = J("foot_l")[1]
        self.arm, self.hand, self.curl, self.fan = {}, {}, {}, {}
        for s, side in (("l", 1), ("r", -1)):
            u, l = unit(J("lowerarm_" + s) - J("upperarm_" + s)), unit(J("hand_" + s) - J("lowerarm_" + s))
            h = unit(np.cross(u, l)) if np.linalg.norm(np.cross(u, l)) > 0.05 else unit(np.cross(u, Z))
            self.arm[s] = (frame(u, h), frame(l, h))
            w = J("hand_" + s)
            a, z = J("index_01_" + s) - w, J("pinky_01_" + s) - w
            along = unit(J("middle_01_" + s) - w)
            palm = unit(np.cross(a, z)) * -side           # out of the palm
            self.hand[s] = (along, palm)
            for f in ("index", "middle", "ring", "pinky", "thumb"):
                d = unit(tip[self.id[f + "_02_" + s]] - J(f + "_01_" + s))
                m = tip[self.id["middle_02_" + s]] - J("middle_01_" + s)
                m, q = unit(m - palm * (m @ palm)), unit(d - palm * (d @ palm))
                self.fan[f + s] = math.degrees(math.atan2(np.cross(m, q) @ palm, m @ q))      # how far it stands off the middle finger
                self.curl[f + s] = unit(np.cross(d, palm)) if f != "thumb" else unit(np.cross(d, unit(palm * 0.5 + (z - a) / np.linalg.norm(z - a))))

    def rest(self):
        n = len(self.b.names)
        self.R = [np.eye(3)] * n
        self.move = np.zeros(3)

    def place(self, n):
        """Where a joint is now."""
        i = self.id[n] if isinstance(n, str) else n
        p = self.b.parent[i]
        if p < 0:
            return self.at[i].copy()
        v = self.place(p) + self.R[p] @ (self.at[i] - self.at[p])
        return v + (self.move if self.b.names[i] == "pelvis" else 0)

    def pose(self, d):
        """d: hips (x, y, z), hip (bow, turn, lean), spine, chest, neck, head (angles, each against the one below),
        shrug (left, right), arm_l / arm_r (forward, out, inward turn, elbow, palm turn, wrist bend), grip_l/r, feet (see leg)."""
        self.rest()
        g = lambda k, z=(0, 0, 0): np.asarray(d.get(k, z), float)
        R, I = self.R, self.id
        self.move = g("hips")
        P = angles(*g("hip"))
        for n in ("pelvis",):
            R[I[n]] = P
        a = g("spine")
        for k, n in enumerate(("spine_01", "spine_02", "spine_03")):
            P = P @ angles(*(a / 2 if k < 2 else g("chest")))
            R[I[n]] = P
        chest = P
        N = chest @ angles(*g("neck"))
        R[I["neck_01"]] = N
        H = N @ angles(*g("head"))
        R[I["head"]] = H
        eye = angles(*g("eyes"))
        R[I["eye_l"]] = R[I["eye_r"]] = H @ eye
        for s, side in (("l", 1), ("r", -1)):
            sh = g("shrug")[0 if side > 0 else 1]
            fw = g("shrug_f")[0 if side > 0 else 1]
            C = chest @ rot(Z, side * sh) @ rot(Y, -side * fw)
            R[I["clavicle_" + s]] = C
            f, out, inn, elbow, palm, wrist = (list(g("arm_" + s, (0, 8, 10, 15, 10, 0))) + [0] * 6)[:6]
            can = frame(-Y, -X)
            swing = chest @ rot(Z, side * out) @ rot(-X, f)
            full = swing @ rot(Y, -side * inn)
            fu, fl = self.arm[s]
            up = full @ can @ fu.T
            low = full @ rot(-X, elbow) @ can @ fl.T
            R[I["upperarm_" + s]] = up
            # half of the turn round the arm is taken at the shoulder end
            along = up @ fu[:, 1]
            plain = self._least(chest @ fu[:, 1], along) @ chest
            R[I["upperarm_twist_" + s]] = self._part(plain, up, along, 0.5)
            R[I["lowerarm_" + s]] = low
            ha, hp = self.hand[s]
            want = full @ rot(-X, elbow) @ rot(Y, -side * palm) @ rot(Z, -side * wrist)
            hand = want @ np.column_stack([-side * X, -Y, np.cross(-side * X, -Y)]) @ np.column_stack([unit(hp - ha * (hp @ ha)), ha, np.cross(unit(hp - ha * (hp @ ha)), ha)]).T
            R[I["hand_" + s]] = hand
            la = low @ fl[:, 1]
            R[I["lowerarm_twist_" + s]] = self._part(low, self._least(hand @ ha, la) @ hand, la, 0.6)
            grip = float(d.get("grip_" + s, 0.25))
            apart = float(d.get("apart_" + s, 0.0))
            for q, f in enumerate(("index", "middle", "ring", "pinky")):
                b = hand @ rot(hp, -self.fan[f + s] * (0.8 - 0.1 * abs(q - 1)))
                for j, (lo, hi) in enumerate(((8, 78), (14, 95), (8, 60))):
                    k = grip * (0.75 + 0.17 * q)
                    b = b @ rot(self.curl[f + s], -6 + lo + (hi - lo) * k)
                    if j == 0 and apart:
                        b = b @ rot(hp, side * (1.5 - q) * apart)
                    R[I["%s_0%d_%s" % (f, j + 1, s)]] = b
            b = hand
            for j in range(3):
                b = b @ rot(self.curl["thumb" + s], (10 + 26 * grip) * (0.5 if j == 0 else 1))
                R[I["thumb_0%d_%s" % (j + 1, s)]] = b
        for s, side in (("l", 1), ("r", -1)):
            self.leg_to(s, side, d["foot_" + s])
        return self

    @staticmethod
    def _least(a, b):
        """The smallest turn that brings direction a to direction b."""
        a, b = unit(a), unit(b)
        c = np.cross(a, b)
        n = np.linalg.norm(c)
        return np.eye(3) if n < 1e-7 else rot(c / n, math.degrees(math.atan2(n, a @ b)))

    @staticmethod
    def _part(a, b, axis, share):
        """Between turn a and turn b, which differ by a turn round axis."""
        m = b @ a.T
        s = 0.5 * np.array([m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1]]) @ axis
        c = (np.trace(m) - 1) / 2
        return rot(axis, math.degrees(math.atan2(s, c)) * share) @ a

    def leg_to(self, s, side, foot):
        """foot: (ankle place, pitch (toes up), toe-out, toe bend, knee out)."""
        want, pitch, out, toe, knee = foot
        I, R = self.id, self.R
        h = self.place("thigh_" + s)
        a, b, c = (self.at[I[n + s]] for n in ("thigh_", "calf_", "foot_"))
        l1, l2 = np.linalg.norm(b - a), np.linalg.norm(c - b)
        v = want - h
        L = np.linalg.norm(v)
        L2 = min(L, (l1 + l2) * 0.9985)
        self.over = max(self.over, L - L2)
        flat = v[0] ** 2 + v[2] ** 2                 # how far the hips would have to sink for this leg to reach
        self.sink = max(self.sink, -v[1] - math.sqrt(max(((l1 + l2) * 0.9975) ** 2 - flat, 0.0)))
        ax = v / L
        fwd = rot(Y, side * (out * 0.7 + knee)) @ (R[I["pelvis"]] @ Z)
        fwd = unit(fwd - ax * (fwd @ ax))
        cs = (l1 * l1 + L2 * L2 - l2 * l2) / (2 * l1 * L2)
        k = h + ax * (l1 * cs) + fwd * (l1 * math.sqrt(max(0, 1 - cs * cs)))
        e = h + ax * L2
        hinge = np.cross(ax, fwd)
        # at rest the knee bends about the body's own cross axis
        for n, d0, d1 in (("thigh_", b - a, k - h), ("calf_", c - b, e - k)):
            R[I[n + s]] = frame(unit(d1), hinge) @ frame(unit(d0), np.cross(unit(d0), Z)).T
        F = rot(Y, side * out) @ rot(X, -pitch)
        R[I["foot_" + s]] = F
        R[I["ball_" + s]] = F @ rot(X, -toe)

    def locals(self):
        out = np.zeros((len(self.R), 4))
        for i, p in enumerate(self.b.parent):
            out[i] = quat(self.R[p].T @ self.R[i] if p >= 0 else self.R[i])
        return out


class Gait:
    """The way of one foot through a step. Everything in shares of one whole step (left and right)."""

    def __init__(self, sv, speed, cycle, stance, strike, push, lift, width, kick=0.0, flat=0.10, rise=0.42):
        self.sv, self.v, self.T, self.st = sv, speed, cycle, stance
        self.strike, self.push, self.lift, self.width, self.kick, self.flat, self.rise = strike, push, lift, width, kick, flat, rise
        I, at = sv.id, sv.at
        self.ball = at[I["ball_l"]] - at[I["foot_l"]]
        self.ball = np.array([0, self.ball[1], self.ball[2]])      # the heel lifts round this joint while the toes stay flat
        self.heel = np.array([0, -sv.ankle, -0.05 * sv.leg / 0.85])
        self.stride = speed * cycle
        self.front = self.stride * stance * 0.5 + 0.0

    def ground(self, t):
        """Ankle and pitch while the foot carries weight."""
        z = self.front - self.v * self.T * t
        flat = np.array([0, self.sv.ankle, z])
        if t < self.flat:
            p = self.strike * (1 - ease(t / self.flat))
            return flat + self.heel - rot(X, -p) @ self.heel, p, 0.0
        if t > self.rise:
            k = (t - self.rise) / (self.st - self.rise)
            p = -self.push * (0.35 * k + 0.65 * k * k)
            return flat + self.ball - rot(X, -p) @ self.ball, p, min(-p * 0.97, 54)
        return flat, 0.0, 0.0

    def foot(self, t, side, out):
        t = t % 1.0
        if t <= self.st:
            a, p, toe = self.ground(t)
        else:
            k = (t - self.st) / (1 - self.st)
            d = 1 - self.st
            e = 0.004
            a0, p0, toe0 = self.ground(self.st)
            a1, p1, _ = self.ground(0.0)
            v0 = (a0 - self.ground(self.st - e)[0]) / e * d
            v1 = (self.ground(e)[0] - a1) / e * d
            h = lambda k: (2 * k ** 3 - 3 * k * k + 1) * a0 + (k ** 3 - 2 * k * k + k) * v0 + (-2 * k ** 3 + 3 * k * k) * a1 + (k ** 3 - k * k) * v1
            a = h(k)
            a[1] = max(a[1], self.sv.ankle * 0.98 + self.lift * math.sin(math.pi * k)) if self.kick == 0 else a[1] + self.lift * math.sin(math.pi * k)
            a[1] += self.kick * math.sin(math.pi * min(k / 0.72, 1)) ** 2
            p = keys(k, [(0, p0), (0.45, -self.push * 0.22 if self.kick == 0 else -self.push * 0.8), (0.8, self.strike * 0.9), (1, p1)])
            toe = toe0 * (1 - ease(k / 0.3))
        return [np.array([side * self.width, 0, 0]) + a, float(p), out, toe, 0.0]


def walk(sv, st):
    leg = sv.leg / 0.86
    speed = st.get("speed", 1.30) * leg * 0.95
    T = st.get("beat", 1.10) * math.sqrt(leg) * 0.95
    g = Gait(sv, speed, T, 0.60, 21, 58, 0.060, st.get("width", 0.075))
    H, S, A = st.get("hips", 1.0), st.get("chest", 1.0), st.get("arms", 1.0)
    out = st.get("toes", 7)

    def at(t):
        c = 2 * math.pi * t
        # both feet are down near t = 0.06 and 0.56: there the body is lowest
        y = -0.022 * leg + 0.015 * leg * math.cos(2 * c - 2 * 2 * math.pi * 0.31)
        side = 0.021 * math.sin(c + 0.15)
        turn = 6.0 * H * math.cos(c + 0.35)
        lean = 3.6 * H * math.sin(c - 0.10)
        d = {"hips": (side, y, 0.006 * math.cos(2 * c)), "hip": (st.get("bow", 2.5), -turn, -lean)}
        d["spine"] = (st.get("spine", 1.0), turn * 1.0, lean * 0.95)
        d["chest"] = (st.get("chest_bow", 1.0) + 0.8 * math.cos(2 * c - 0.6), 4.5 * S * math.cos(c + 0.35), lean * 0.2)
        d["neck"] = (2.0 + st.get("neck", 0), -2.2 * S * math.cos(c + 0.35), -lean * 0.1)
        d["head"] = (-4.5 - 0.9 * math.cos(2 * c - 0.6) + st.get("look", 0), -2.2 * S * math.cos(c + 0.35), 0)
        d["shrug"] = (-2 - 1.0 * math.cos(2 * c), -2 - 1.0 * math.cos(2 * c))
        for s, ph in (("l", 0.0), ("r", math.pi)):
            w = math.cos(c + ph + 0.20)              # +1: this leg is in front, this arm behind
            f = 2 - 19 * A * w
            el = 16 + 12 * (0.5 - 0.5 * math.cos(c + ph + 0.65))
            d["arm_" + s] = (f, st.get("out", 9) + 1.5 * w, 9, el, 28, 4 - 7 * math.cos(c + ph + 0.9))
            d["grip_" + s] = st.get("grip", 0.26)
        d["foot_l"] = g.foot(t, 1, out)
        d["foot_r"] = g.foot(t + 0.5, -1, out)
        return d
    return at, T, speed


def run(sv, st):
    leg = sv.leg / 0.86
    # a long coat allows only a jog: shorter steps, lower knees
    speed, T = st.get("run", 3.2) * leg, 0.68 * math.sqrt(leg)
    g = Gait(sv, speed, T, st.get("run_down", 0.32), 6, st.get("run_push", 62), 0.05, 0.05, kick=st.get("run_kick", 0.18), flat=0.05, rise=0.16)

    def at(t):
        c = 2 * math.pi * t
        y = -0.016 * leg - 0.022 * leg * math.cos(2 * (c - 2 * math.pi * 0.15))
        turn = 9 * math.cos(c + 0.5)
        lean = 3.0 * math.sin(c + 0.3)
        d = {"hips": (0.010 * math.sin(c + 0.5), y, 0), "hip": (7, -turn, -lean), "spine": (4, turn * 1.2, lean), "chest": (4, 8 * math.cos(c + 0.5), 0),
             "neck": (-4, -5 * math.cos(c + 0.5), 0), "head": (-10, -4 * math.cos(c + 0.5), 0), "shrug": (3, 3)}
        for s, ph in (("l", 0.0), ("r", math.pi)):
            w = math.cos(c + ph + 0.45)
            d["arm_" + s] = (2 - 36 * w, 12 + 3 * w, 24 - 14 * w, 88 - 12 * w, 10, 0)
            d["grip_" + s] = 0.62
        d["foot_l"] = g.foot(t, 1, 4)
        d["foot_r"] = g.foot(t + 0.5, -1, 4)
        return d
    return at, T, speed


def stand_feet(sv, wide, ahead=0.02, out=9):
    return {"foot_l": [np.array([wide, sv.ankle, ahead]), 0, out, 0, 3], "foot_r": [np.array([-wide, sv.ankle, -ahead]), 0, out + 4, 0, 3]}


def idle(sv, st):
    T = 7.0
    wide = st.get("stand", 0.105) * sv.leg / 0.86

    def at(t):
        c = 2 * math.pi * t
        br = math.sin(2 * c)                                   # two breaths
        sway = keys(t, [(0, 0.55), (0.38, 0.75), (0.56, -0.35), (0.86, -0.25), (1, 0.55)])
        d = stand_feet(sv, wide)
        d["hips"] = (0.030 * sway, -0.012 - 0.006 * abs(sway) + 0.0012 * br, -0.012)
        d["hip"] = (1.5, 3 * sway, -2.6 * sway)
        d["spine"] = (0.5, -2 * sway, 2.4 * sway)
        d["chest"] = (st.get("chest_bow", 1.0) - 1.3 * br, -1.0 * sway, 0.7 * sway)
        d["neck"] = (4 + st.get("neck", 0) + 0.6 * br, 0, 0)
        turn = keys(t, [(0, 0), (0.12, 0), (0.22, 9), (0.40, 11), (0.52, -4), (0.70, -7), (0.85, 0), (1, 0)])
        d["head"] = (-4 + st.get("look", 0) + 0.5 * br, turn, -0.10 * turn)
        d["eyes"] = (0, keys(t, [(0, 0), (0.11, 0), (0.13, 7), (0.24, 0), (0.44, 0), (0.46, -8), (0.56, 0), (1, 0)]), 0)
        d["shrug"] = (-3 + 0.9 * br, -3 + 0.9 * br)
        out = st.get("out", 9)
        d["arm_l"] = (-1 + 0.8 * br, out + 0.5 * br - sway, 24, 15 + 1.2 * br, 26, 3)
        d["arm_r"] = (1 + 0.8 * br, out + 0.5 * br + sway, 26, 18 - 1.0 * br, 30, 3)
        d["grip_l"], d["grip_r"] = 0.24, 0.28
        return d
    return at, T, 0


def talk(sv, st):
    T = 6.4
    wide = st.get("stand", 0.105) * sv.leg / 0.86
    out = st.get("out", 9)
    # (forward, out, inward, elbow, palm turn, wrist)
    low_r, low_l = [4, out, 28, 26, 24, 2], [2, out, 26, 22, 24, 2]
    R = [(0, [18, 13, 34, 78, -28, -4]), (0.09, [26, 18, 22, 86, -52, -14]), (0.17, [20, 14, 34, 78, -30, 6]), (0.26, [28, 20, 18, 84, -58, -14]), (0.36, [18, 13, 38, 74, -18, 4]),
         (0.47, low_r), (0.60, low_r), (0.70, [22, 14, 36, 88, -20, 0]), (0.78, [30, 17, 22, 80, -50, -16]), (0.88, [20, 13, 34, 82, -34, 4]), (1, [18, 13, 34, 78, -28, -4])]
    L = [(0, low_l), (0.20, low_l), (0.29, [24, 18, 20, 74, -46, -10]), (0.38, [16, 13, 34, 66, -20, 2]), (0.50, [20, 14, 30, 72, -36, -8]), (0.58, [14, 12, 34, 60, -14, 2]), (0.70, low_l), (1, low_l)]
    G = [(0, 0.22), (0.09, 0.08), (0.17, 0.25), (0.26, 0.05), (0.47, 0.28), (0.60, 0.28), (0.78, 0.06), (0.88, 0.24), (1, 0.22)]

    def at(t):
        c = 2 * math.pi * t
        br = math.sin(2 * c)
        sway = 0.5 + 0.35 * math.sin(c + 0.6)
        d = stand_feet(sv, wide, 0.035)
        d["hips"] = (-0.028 * sway, -0.016, -0.010)
        d["hip"] = (1.5, -3 * sway, 2.4 * sway)
        d["spine"] = (1.0 + 0.8 * math.sin(3 * c), 1.5 * sway, -2.2 * sway)
        d["chest"] = (0.5 - 0.8 * br, 2.5 * math.sin(c * 2 + 1.0), 0)
        d["neck"] = (4 + st.get("neck", 0), 1.5 * math.sin(c * 2), 0)
        nod = keys(t, [(0, 0), (0.07, 4), (0.14, -1), (0.24, 5), (0.32, 0), (0.50, -3), (0.60, 2), (0.76, 5), (0.84, 0), (1, 0)])
        d["head"] = (-4 + nod, keys(t, [(0, 3), (0.2, -4), (0.45, 6), (0.65, 2), (0.8, -5), (1, 3)]), keys(t, [(0, 2), (0.3, -4), (0.55, 4), (0.8, -2), (1, 2)]))
        d["shrug"] = (-2 + 0.8 * br, -2 + 0.8 * br + 3 * keys(t, G[:0] + [(0, 0), (0.09, 1), (0.17, 0), (0.26, 1.3), (0.4, 0), (0.78, 1), (0.9, 0), (1, 0)]))
        d["arm_r"], d["arm_l"] = keys(t, R), keys(t, L)
        d["grip_r"] = float(keys(t, G))
        d["grip_l"] = float(keys(t, [(0, 0.26), (0.2, 0.26), (0.29, 0.08), (0.4, 0.2), (0.5, 0.1), (0.7, 0.26), (1, 0.26)]))
        d["apart_r"] = 3.0
        return d
    return at, T, 0


def listen(sv, st):
    f, T, _ = idle(sv, st)

    def at(t):
        d = f((t + 0.5) % 1.0)
        nod = keys(t, [(0, 0), (0.30, 0), (0.335, 6), (0.37, 0), (0.41, 5), (0.45, 0), (0.80, 0), (0.84, 5), (0.88, 0), (1, 0)])
        h = d["head"]
        d["head"] = (h[0] + nod, h[1] * 0.25, 3)
        d["eyes"] = (0, 0, 0)
        # one hand rests in front, holding the other wrist's sleeve height
        d["arm_l"] = (14, 9, 52, 72, 40, 0)
        d["arm_r"] = (10, 10, 50, 66, 46, 0)
        return d
    return at, T, 0


CLIPS = [("idle", idle, 10), ("walk", walk, 30), ("run", run, 34), ("talk", talk, 15), ("listen", listen, 10)]


class Skirt:
    """Keeps the long part of a coat outside of the legs: for every picture of a move it asks where the legs are and opens
    the six skirt bones just far enough. The cloth falls back slower than it was pushed, so it swings after the stride."""

    def __init__(self, plan, bones):
        self.p, self.b = plan, bones
        pos, w = plan["legs"]
        hip, low = plan["hinge"], plan["rows"][-1, :, 1].min()
        near = (pos[:, 1] < hip - 0.03) & (pos[:, 1] > low - 0.16)
        k = np.nonzero(near)[0][::2]
        self.pos, self.w = pos[k], w[k]
        self.use = np.nonzero(self.w.max(0) > 0.01)[0]
        rows = plan["rows"]
        mid = plan["mid"]
        self.bins = 36
        a = np.radians(np.arange(self.bins) * 10 - 180)
        self.az = a
        self.y = rows[:, 0, 1]
        self.r = np.zeros((len(rows), self.bins))              # how far the sheet hangs off the middle, by height and way round
        for i, q in enumerate(rows):
            d = q - mid
            t = np.arctan2(d[:, 0], d[:, 2])
            r = np.hypot(d[:, 0], d[:, 2])
            for j, x in enumerate(a):
                n = np.abs((t - x + np.pi) % (2 * np.pi) - np.pi) < 0.16
                self.r[i, j] = r[n].min() if n.any() else np.interp(x, np.sort(t), r[np.argsort(t)])
        z = plan["az"]
        self.mix = np.zeros((self.bins, len(z)))
        for j, x in enumerate(a):
            v = (x - z[0]) % (2 * np.pi) + z[0]
            i = np.searchsorted(z, v, side="right") - 1
            n = (i + 1) % len(z)
            f = (v - z[i]) / ((z[n] - z[i]) % (2 * np.pi))
            f = f * f * (3 - 2 * f)
            self.mix[j, i] += 1 - f
            self.mix[j, n] += f
        self.axis = [np.cross([0, -1.0, 0], [math.sin(x), 0, math.cos(x)]) for x in z]

    def ask(self, sv):
        """How far the cloth has to open on every side (angle), in the pose the solver holds."""
        P = sv.R[sv.id["pelvis"]]
        at = sv.place("pelvis")
        q = np.zeros_like(self.pos)
        for b in self.use:
            q += self.w[:, b:b + 1] * ((self.pos - sv.at[b]) @ sv.R[b].T + sv.place(int(b)))
        q = (q - at) @ P + sv.at[sv.id["pelvis"]]              # as seen from the hips
        d = q - self.p["mid"]
        r = np.hypot(d[:, 0], d[:, 2])
        deep = self.p["hinge"] - q[:, 1]
        ok = (deep > 0.12) & (q[:, 1] > self.y.min() - 0.03)
        j = np.round((np.degrees(np.arctan2(d[:, 0], d[:, 2])) + 180) / 10).astype(int) % self.bins
        yi = np.interp(-q[:, 1], -self.y, np.arange(len(self.y)))
        y0 = np.clip(yi.astype(int), 0, len(self.y) - 2)
        f = np.clip(yi - y0, 0, 1)
        need = np.zeros(self.bins)
        for side in (-1, 0, 1):                                # a point pushes a little to both sides too
            k = (j + side) % self.bins
            have = self.r[y0, k] * (1 - f) + self.r[y0 + 1, k] * f - self.r[0, k]
            s = np.arctan2(r + 0.010 - 0.010 * abs(side) - self.r[0, k], deep) - np.arctan2(have, deep)
            np.maximum.at(need, k[ok], s[ok])
        return need

    def solve(self, needs):
        """needs: (pictures, ways round). Gives angles in degrees, (pictures, bones)."""
        n = len(needs)
        x = np.zeros((n, self.mix.shape[1]))
        for _ in range(60):
            miss = np.maximum(needs - x @ self.mix.T, 0)
            x += miss @ self.mix / np.maximum((self.mix ** 2).sum(1).max(), 1e-6) * 0.35
        x = np.clip(x, 0, 1.25)
        self.miss = float(np.maximum(needs - x @ self.mix.T, 0).max())
        y = x.copy()
        keep = 0.90 if n > 1 else 1
        for _ in range(3):
            for k in range(n):
                y[k] = np.maximum(x[k], y[k - 1] * keep)
        s = (np.roll(y, 1, 0) + 2 * y + np.roll(y, -1, 0)) / 4
        return np.degrees(np.maximum(s, x))


def write(g, nodes, bones, joints, tips, look):
    coat = Skirt(look["_coat"], bones) if look.get("_coat") else None
    sv = Solver(bones, joints, tips)
    st = look.get("walk", {})
    facts = {}
    for name, make, fps in CLIPS:
        f, T, speed = make(sv, st)
        n = int(round(T * fps))
        quats, moves, needs, sinks = [], [], [], np.zeros(n)
        for _ in range(3):                             # feet keep their places: where a leg is too short the hips go down, softly
            for k in range(n):
                sv.sink = 0.0
                d = f(k / n)
                d["hips"] = np.array(d["hips"], float) - [0, sinks[k], 0]
                sv.pose(d)
                sinks[k] += sv.sink
            wide = np.maximum.reduce([np.roll(sinks, j) for j in (-1, 0, 1)])
            apart = np.abs(np.arange(n)[:, None] - np.arange(n)[None])
            w = np.exp(-(np.minimum(apart, n - apart) / (n * 0.03)) ** 2)
            sinks = (w / w.sum(1, keepdims=True)) @ wide
        sv.over = 0.0
        for k in range(n + 1):
            d = f((k % n) / n)
            d["hips"] = np.array(d["hips"], float) - [0, sinks[k % n], 0]
            sv.pose(d)
            quats.append(sv.locals())
            moves.append(joints[bones.id["pelvis"]] + sv.move)
            if coat and k < n:
                needs.append(coat.ask(sv))
        q = np.array(quats)
        if coat:
            w = coat.solve(np.array(needs))
            for i, (bn, ax) in enumerate(zip(coat.p["names"], coat.axis)):
                q[:, bones.id[bn]] = [quat(rot(ax, w[k % n, i])) for k in range(n + 1)]
        for k in range(1, n + 1):                      # the short way round
            flip = (q[k] * q[k - 1]).sum(1) < 0
            q[k][flip] *= -1
        t = np.arange(n + 1) * T / n
        tr = [(nodes[bones.id["pelvis"]], "translation", np.array(moves))]
        for i, bn in enumerate(bones.names):
            if i:
                tr.append((nodes[i], "rotation", q[:, i]))
        g.move(name, t, tr)
        facts[name] = {"time": round(T, 3), "speed": round(float(speed), 3), "leg_short_by_mm": round(sv.over * 1000, 1), "sink_mm": round(float(sinks.max()) * 1000, 1)}
        if coat:
            facts[name]["coat_opens"] = [round(float(w.max()), 1), round(math.degrees(coat.miss), 1)]
    return {"moves": facts}
