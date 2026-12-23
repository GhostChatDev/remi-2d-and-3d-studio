"""The skin, painted: zones of colour as in a portrait, light from above laid into the paint, furrows warm and dark, edges light; then all of it in strokes."""
import numpy as np

import ppl_atlas
import ppl_paint
import relief
import strokes
from ppl_paint import bump, dots, noise, rgb, step
from sheet import SIZE, Sheet, fill, unit

smooth = relief.smooth


def paint(body, folk, ao, curve, scalp=None):
    """-> colour [SIZE, SIZE, 3], touch [SIZE, SIZE, 3] (stroke, open, gloss), slope [1024, 1024, 2]. ao, curve: per point of the source."""
    a = ppl_atlas.atlas()
    small = Sheet(body.rest, a.tri, a.uv[a.tri_uv] * 1024, 1024, True)
    big = Sheet(body.rest, a.tri, a.uv[a.tri_uv] * SIZE, SIZE, True, 1.5)
    # muscles finer than the net can carry them
    q = small.flat(body.base.points)
    fine = relief.relief(q, unit(small.flat(body.plain_n)), small.flat(body.arm), folk.get("muscle", 1.0), 0.85)
    rest = (fine - small.flat(body.mm)) * 0.001
    part = a.part[a.face * 0] if False else a.part[small.f]
    hand = np.isin(part, ["hand", "foot", "mouth", "small"])
    rest[hand] = 0
    h = small.picture(rest + face_lines(q, folk, part == "head") * 0.001)
    uvs, g = small.slopes(h)
    grad = small.picture(g)
    slope = small.picture(uvs)
    slope = fill(slope, (small.face >= 0).reshape(1024, -1))
    grad = np.repeat(np.repeat(fill(grad, (small.face >= 0).reshape(1024, -1)), SIZE // 1024, 0), SIZE // 1024, 1).reshape(-1, 3)[big.at]
    n = unit(unit(big.flat(body.n)) - grad)
    ref, gloss = colours(body, folk, big, a.part[big.f], n, big.flat(ao), big.flat(curve[0]), big.flat(curve[1]), np.linalg.norm(grad, axis=1), scalp)
    part = a.part[big.f]
    head = part == "head"
    q = big.flat(body.base.points)
    face = head & (q[:, 2] > 0.45)
    size = np.where(face, 0.42, np.where(head, 0.6, np.where(np.isin(part, ["hand", "foot"]), 0.45, 1.0)))
    near = np.hypot((np.abs(q[:, 0]) - 0.31) / 0.30, (q[:, 1] - 7.3) / 0.20)
    size = np.where(face, size * (0.55 + 0.45 * smooth(0.7, 1.6, np.minimum(near, np.hypot(q[:, 0] / 0.36, (q[:, 1] - 6.61) / 0.22)))), size)
    up = np.array([0, 1.0, 0])
    way = np.cross(n, up) + 0.55 * np.stack([noise(q, 0.5, s) for s in (31, 32, 33)], -1)       # around the form, never quite
    arm = relief.arm_place(q)[0]
    chart = np.zeros(SIZE * SIZE, np.int32)
    names = {k: i + 1 for i, k in enumerate(np.unique(a.part))}
    chart[big.at] = [names[x] for x in part]
    img, touch = strokes.lay(big.picture(ref), chart.reshape(SIZE, -1), big.picture(big.dense[big.f] * size, 100.0), big.picture(big.angle(way)),
                             [(0.090, 0.030, 1.5, 0.80, 0.045, 0), (0.048, 0.016, 1.3, 0.75, 0.045, 0.010), (0.022, 0.0075, 1.6, 0.80, 0.03, 0.022), (0.011, 0.0042, 1.6, 0.85, 0.02, 0.045)], len(folk["name"]))
    img = img * 0.80 + big.picture(ref) * 0.20
    inside = (big.face >= 0).reshape(SIZE, -1)
    out = np.concatenate([img, touch[..., None], big.picture(big.flat(ao))[..., None], big.picture(gloss)[..., None]], -1)
    out = np.clip(fill(out * inside[..., None], inside), 0, 1)
    teeth(out, folk)
    return out[..., :3], out[..., 3:], slope


def face_lines(q, folk, head):
    """Furrows of the face in mm: beside the mouth, between the brows, on the forehead, under the eyes; age makes them deep."""
    x, y, z = q.T
    ax = np.abs(x)
    age = np.clip((folk["years"] - 20) / 45, 0, 1)
    front = head * smooth(0.6, 0.85, z)
    line = lambda d, w: np.exp(-(d / w) ** 2)
    out = np.zeros(len(q))
    nose = 6.93 - (ax - 0.185) * 1.75 - 1.3 * (ax - 0.185) ** 2
    out -= (0.45 + 2.0 * age) * line(y - nose, 0.055 - 0.018 * age) * step(0.175, 0.22, ax) * step(0.37, 0.24, ax)
    for k, at in enumerate((7.62, 7.74, 7.86)):
        out -= 1.6 * step(0.35, 0.8, age) * line(y - at - 0.02 * np.cos(ax * 7 + k), 0.016) * step(0.46, 0.25, ax)
    out -= (0.6 + 1.5 * age) * line(ax - 0.055 - 0.10 * (y - 7.45), 0.016) * step(7.36, 7.42, y) * step(7.62, 7.52, y)
    under = 7.175 - 0.42 * (ax - 0.30) ** 2 - 0.10 * (0.30 - ax)
    out -= (0.5 + 1.3 * age) * line(y - under, 0.018) * step(0.17, 0.21, ax) * step(0.45, 0.38, ax)
    out -= 0.9 * line(y - 6.455 + 0.6 * ax * ax, 0.022) * step(0.18, 0.10, ax)
    out -= 0.6 * line(x, 0.022) * step(6.68, 6.72, y) * step(6.86, 6.80, y)
    return out * front


def colours(body, folk, sh, part, n, ao, sharp, wide, bent, scalp):
    q = sh.flat(body.base.points)
    x, y, z = q.T
    ax = np.abs(x)
    head, trunk, hand, foot, mouth = (part == k for k in ("head", "body", "hand", "foot", "mouth"))
    front = head * smooth(0.55, 0.85, z)
    main, deep = rgb(folk["skin"][0]), rgb(folk["skin"][1])
    lum = main.mean()
    red = np.clip(main * [1.02, 0.66, 0.60] + [0.06, 0, 0], 0, 1)
    gold = np.clip(main * [1.08, 1.04, 0.86] + 0.02, 0, 1)
    cool = np.clip(main * [0.80, 0.90, 0.96], 0, 1)
    violet = np.clip(main * [0.62, 0.46, 0.56], 0, 1) + np.array([0.03, 0.0, 0.05]) * lum
    c = np.empty(q.shape, np.float32)
    c[:] = main

    def mix(colour, much):
        c[:] = c + (colour - c) * np.clip(much, 0, 1)[..., None]
    n1, n2 = noise(q, 0.9, 1), noise(q, 0.35, 2)
    mix(red, 0.16 + 0.20 * n1 + 0.10 * n2)
    mix(gold, 0.12 - 0.25 * n1)
    # three bands of a face: gold, red, cool
    mix(gold, 0.55 * front * smooth(7.35, 7.65, y))
    cheek = bump(ax, y, 0.42, 6.98, 0.22, 0.20) * front
    nose = (bump(x, y, 0, 6.95, 0.15, 0.13) + 0.7 * bump(ax, y, 0.14, 6.91, 0.06, 0.07)) * front * (z > 1.1)
    ear = head * step(0.68, 0.76, ax) * step(6.75, 6.85, y) * step(7.46, 7.36, y) * (z < 0.75)
    mix(red, 0.44 * cheek + 0.52 * nose + 0.60 * ear + 0.35 * bump(x, y, 0, 6.33, 0.16, 0.10) * front)
    jaw = ppl_paint.beard_zone(x, y, z, None) * head
    mix(cool * [0.93, 0.97, 1.0], jaw * folk.get("stubble", 0.45) * 0.75)
    # joints and hands are redder
    t, _, _ = relief.arm_place(q)
    limb = sh.flat(body.arm)
    mix(red, limb * trunk * (0.55 * np.exp(-((t - 1.0) / 0.16) ** 2) + 0.25 * smooth(1.5, 2.0, t)))
    mix(red, trunk * 0.45 * bump(ax, y, 1.38, -3.25, 0.45, 0.35) * (z > 0.2))
    mix(red, hand * (0.35 + 0.30 * smooth(0.0, 0.8, sharp / 60)))
    mix(red, foot * 0.35)
    mix(cool, 0.30 * trunk * smooth(3.4, 1.2, y) * (y > 0) * (limb < 0.3))
    # light from above in the paint itself, shade in a colour of its own
    v = 0.5 + 0.5 * n[:, 1] + 0.12 * n1
    lit = np.clip(main * [1.20, 1.12, 0.98] + [0.05, 0.035, 0.0], 0, 1)
    mix(violet, 0.62 * smooth(0.46, 0.04, v) * (1 - 0.6 * head))
    mix(lit, 0.55 * smooth(0.58, 0.96, v))
    # furrows: warm and dark; edges: light
    k = np.where(head, 0.60, 1.55) * np.where(hand, 1.05, np.where(foot, 0.6, 1.0))
    cav = np.clip(-sharp / 34 * k, 0, 1) * 0.65 + np.clip(-wide / 20 * k, 0, 1) * 0.45
    edge = np.clip(sharp / 42 * k, 0, 1) * 0.45 + np.clip(wide / 26 * k, 0, 1) * 0.30
    dark = np.clip(deep * [0.95, 0.70, 0.72], 0, 1)
    mix(dark, 0.85 * np.clip(cav, 0, 1))
    mix(np.clip(lit * 1.05 + 0.03, 0, 1), 0.60 * np.clip(edge, 0, 1) * smooth(0.25, 0.7, v))
    shut = 1 - ao
    mix(dark * 0.55 + violet * 0.45, 1.05 * smooth(0.22, 0.95, shut))
    # eyes: the socket, the line of the upper lid, light on the brow bone
    socket = np.exp(-((np.hypot((ax - 0.30) / 0.24, (y - 7.31) / 0.125)) ** 3)) * front
    mix(violet * 0.55 + dark * 0.45, 0.22 * socket)
    rim = np.exp(-((np.hypot((ax - 0.31) / 0.142, (y - 7.283) / 0.062) - 1.0) / 0.20) ** 2) * front
    mix(dark * 0.32, rim * (0.95 * smooth(7.26, 7.31, y) + 0.30 * smooth(7.29, 7.24, y)))
    mix(lit, 0.45 * bump(ax, y, 0.36, 7.50, 0.16, 0.045) * front + 0.35 * bump(x, y, 0, 7.12, 0.030, 0.16) * front * (z > 1.1) + 0.5 * bump(x, y, 0, 6.985, 0.05, 0.05) * front)
    # lips
    lip, top, low = ppl_paint.lips(x, y)
    lip = lip * front
    lips = np.clip(main * [0.78, 0.50, 0.48] + [0.07, 0.0, 0.02], 0, 1)
    mix(lips * np.where(y > 6.61, 0.80, 1.12)[:, None], 0.82 * lip)
    mix(np.clip(lips * 1.45 + 0.08, 0, 1), 0.45 * bump(x, y, 0.03, 6.545, 0.10, 0.020) * front)
    mix(dark * 0.30, 0.95 * front * np.exp(-((y - 6.607) / 0.014) ** 2) * step(0.31, 0.23, ax))
    mix(dark * 0.35, 0.95 * bump(ax, y, 0.085, 6.862, 0.045, 0.026) * front * step(0.25, -0.25, sh.flat(body.plain_n)[:, 1]))
    if folk.get("stubble", 0) > 0:
        d, who = dots(q, 0.030, 8)
        mix(rgb((folk.get("hair") or [{"colour": "2a201c"}])[0]["colour"]) * 0.6 + dark * 0.4, jaw * folk["stubble"] * step(0.44, 0.10, d) * (who > 0.45) * 0.5)
    if scalp is not None:                                # what lies under hair is dark, its edge soft
        s = sh.flat(scalp)
        mix(rgb((folk.get("hair") or [{"colour": "2a201c"}])[0]["colour"]) * 0.55 + dark * 0.2, 0.92 * s)
    # freckles and sun on the shoulders
    if folk.get("freckles"):
        d, who = dots(q, 0.17, 5)
        mix(red * 0.75, folk["freckles"] * smooth(4.2, 5.4, y) * trunk * step(0.24, 0.12, d) * (who > 0.4))
    ink(folk, body, q, mix, main, trunk, z)
    if folk.get("shorts"):                               # tight dark cloth under a skirt is only paint
        lo, hi, tone = folk["shorts"]
        import ppl_wear
        h = sh.flat(ppl_wear.Places(body).height(body.rest))
        mix(rgb(tone) * (1 + 0.15 * n2)[:, None] * (0.6 + 0.5 * v)[:, None], trunk * (h > lo) * (h < hi) * (limb < 0.3))
    gum = np.array([0.40, 0.12, 0.13], np.float32) * (0.6 + 0.4 * lum)
    mix(gum, 0.92 * mouth)
    gloss = 0.25 + 0.30 * nose + 0.35 * lip + 0.20 * bump(x, y, 0, 7.8, 0.4, 0.3) * front + 0.18 * trunk * smooth(0.5, 0.9, v)
    return np.clip(c, 0, 1), np.clip(gloss, 0, 1)


def ink(folk, body, q, mix, main, trunk, z):
    """Bold bands of our own on arm and chest, drawn with a full brush: teeth, waves, steps. Big enough to be read from afar."""
    if not folk.get("ink"):
        return
    x, y = q[:, 0], q[:, 1]
    colour = main * 0.16 + np.array([0.025, 0.06, 0.09])
    t, a, r = relief.arm_place(q)
    some = trunk * step(-0.16, -0.12, t) * step(0.86, 0.84, t) * (x > 0.85) * (sh_arm(body, q) > 0.25)
    wobble = 0.05 * noise(q, 0.25, 41)
    mix(colour, 0.90 * some * pattern(a / 360 * 7 + wobble, (t + 0.16) * 6.0 + wobble))
    rr, turn = np.hypot(x - 1.85, y - 4.95), np.arctan2(y - 4.95, x - 1.85)
    some = trunk * (z > 0.1) * step(0.62, 0.66, rr) * step(1.68, 1.64, rr) * (x > 0.14) * (x < 1.95) * (y > 3.62) * (sh_arm(body, q) < 0.55)
    mix(colour, 0.90 * some * pattern(turn * 1.75 + wobble, (rr - 0.64) / 0.34 + wobble))


def sh_arm(body, q):
    return smooth(1.65, 2.1, np.abs(q[:, 0]) + 0.35 * (5.4 - q[:, 1]))


def pattern(u, v):
    row, f = np.floor(v), v % 1
    kind = (row.astype(int) % 3 + 3) % 3
    tri = np.abs(u % 1 - 0.5) * 2
    soft = lambda d: np.clip(d / 0.07 + 0.5, 0, 1)
    teeth_ = soft(tri * 0.78 + 0.02 - f)
    wave = soft(0.17 - np.abs(f - 0.5 - 0.20 * np.sin(u * 2 * np.pi)))
    step_ = soft(np.minimum(0.62 - f, np.where((u * 2) % 1 < 0.5, 0.2, 0.62 - f + (f - 0.30))))
    line = np.maximum(soft(0.10 - f), soft(f - 0.92))
    return np.maximum(line, np.select([kind == 0, kind == 1], [teeth_, wave], step_))


def teeth(out, folk):
    """ppl_paint.teeth() draws on a picture of 1024: twice as large here."""
    k = out.shape[0] // 1024
    s = np.zeros((1024, 1024, 6), np.float32)
    ppl_paint.teeth(s, np.clip((folk["years"] - 20) / 45, 0, 1))
    y0, y1, x0, x1 = 800, 885, 648, 975
    m = np.repeat(np.repeat(s[y0:y1, x0:x1], k, 0), k, 1)
    some = m[..., :3].sum(-1) > 0
    part = out[y0 * k:y1 * k, x0 * k:x1 * k]
    part[some, :3] = np.clip(m[some, :3] * 0.42 + np.array([0.90, 0.86, 0.78]) * 0.55, 0, 1)
    part[some, 3:] = [0.5, 1.0, 0.6]
