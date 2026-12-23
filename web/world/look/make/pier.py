"""The ferry pier of our city: planks, piles, ropes, a ticket house, a ferry, and the towers across the water. Writes made/pier.glb, .json, .npz like street.py."""
import json, math, numpy as np
from mesh import *
from facade import *
import facade as F, things as T, towers as TW
from street import save
P2 = math.pi / 2; SEA = -1.55; WOOD = (1.15, 1.08, 1.0); DARKW = (.66, .58, .50); R = F.R
def plank(t, f, x0, x1, z, w, y, tone, thick=.07):       # one board across; its own piece of the picture
    v = R.randrange(9) * .222 + .012; o = R.random() * 2; up = [f(x0, y, z + w / 2), f(x1, y, z + w / 2), f(x1, y, z - w / 2), f(x0, y, z - w / 2)]; L = (x1 - x0) / 2
    t.face("wall", up, tone, 8, uv=[(v, o), (v, o + L), (v + .20, o + L), (v + .20, o)])
    for s in (1, -1): p = [f(x0, y - thick, z + s * w / 2), f(x1, y - thick, z + s * w / 2), f(x1, y, z + s * w / 2), f(x0, y, z + s * w / 2)]; t.face("wall", p if s > 0 else p[::-1], mul(tone, .4), 8)
    for x, s in ((x0, -1), (x1, 1)): p = [f(x, y - thick, z - s * w / 2 * -1), f(x, y - thick, z - s * w / 2), f(x, y, z - s * w / 2), f(x, y, z + s * w / 2)]; t.face("wall", p if s > 0 else p[::-1], mul(tone, .8), 8)
def pile(t, x, z, top=.95, r=.17):
    t.tube("wall", (x, SEA - .3, z), (x + R.uniform(-.02, .02), top, z), r * 1.05, DARKW, 9, 9, r); t.lathe("wall", Frame((x, top - .02, z)), [(0, r * 1.06), (.05, r * 1.06), (.09, r * .7), (.10, 0)], hexa("5c6a66"), 6, 9); t.lathe("wall", Frame((x, SEA, z)), [(-.1, r * 1.1), (.35, r * 1.1), (.42, r * 1.02)], (.20, .24, .14), 9, 9)
    for y in (.52, .56, .60): t.lathe("wall", Frame((x, y, z)), [(0, r * 1.05), (.02, r * 1.2), (.045, r * 1.05)], hexa("b8a070"), 14, 9)
def rope(t, a, b, sag=.28, r=.022):
    a, b = np.array(a, float), np.array(b, float); n = 9; q = [a + (b - a) * i / n - (0, sag * 4 * i / n * (1 - i / n), 0) for i in range(n + 1)]
    for p, s in zip(q, q[1:]): t.tube("wall", p, s, r, hexa("a8946a"), 14, 5)
def bulb_line(t, a, b, sag, n):
    T.wire(t, a, b, sag, .010); a, b = np.array(a, float), np.array(b, float)
    for i in range(n): k = (i + .5) / n; p = a + (b - a) * k - (0, sag * 4 * k * (1 - k), 0); t.lathe("wall", Frame(tuple(p)), [(-.05, .018), (0, .018)], T.IRON, 6, 5); t.lathe("lamp", Frame(tuple(p)), [(-.13, 0), (-.10, .035), (-.05, .016)], (1, .78, .46, .9), 6, 6)
def kiosk(t, x, z):
    f = Frame((x, 0, z), .0); w, d, h = 3.6, 3.0, 2.75; col = hexa("2f5a52"); cream = hexa("d8ccae")
    for a, b, c, e in (((-w / 2, d / 2), (w / 2, d / 2), 0, w), ((w / 2, d / 2), (w / 2, -d / 2), 1, d), ((-w / 2, -d / 2), (-w / 2, d / 2), 2, d)):
        P = lambda k, y, o=0: f(a[0] + (b[0] - a[0]) * k + (o if c == 1 else -o if c == 2 else 0), y, a[1] + (b[1] - a[1]) * k + (o if c == 0 else 0)); n = round(e / .15)
        for i in range(n): k0, k1 = i / n, (i + 1) / n; m = mul(col, R.uniform(.88, 1.06)); t.face("wall", [P(k0 + .002, 0, .012), P(k1 - .002, 0, .012), P(k1 - .002, 1.0, .012), P(k0 + .002, 1.0, .012)], m, 6)
        t.face("wall", [P(0, 1.0), P(1, 1.0), P(1, h), P(0, h)], cream, 6)
    g = f.sub(0, 0, d / 2); side = f.sub(w / 2, 0, 0, P2)
    for q, W in ((g, w), (side, d)):
        t.box("wall", q, (0, 1.02, .06), (W + .1, .08, .22), cream, 6, "fud", .015); t.box("wall", q, (0, 2.30, .04), (W, .50, .06), col, 6, "fud"); [t.box("wall", q, (e * (W / 2 - .06), 1.4, .03), (.14, 2.8, .10), col, 6, "flr", .01) for e in (-1, 1)]
        for e in (-1, 1):
            m = e * W * .245; a = W * .42; F.glass(t, q, m - a / 2, 1.10, m + a / 2, 2.0, .02, 7, W, .3 + e * .1, off=(0, 0)); [t.box("wall", q, (m + k * a, 1.55, .035), (.045, .98, .05), cream, 6, "flr") for k in (-.5, 0, .5)]; [t.box("wall", q, (m, y, .035), (a + .04, .05, .05), cream, 6, "fud") for y in (1.09, 2.02)]
    sign(t, g, "tickets", 0, 2.31, .075, 1.9, .40); sign(t, side, "ferry", 0, 2.31, .075, 1.7, .40); e = .55; A, B = w / 2 + e, d / 2 + e; y0, y1 = h - .02, h + 1.05; tile = hexa("6a7a72"); r = .5
    for p in ([(-A, y0, B), (A, y0, B), (r, y1, 0), (-r, y1, 0)], [(A, y0, -B), (-A, y0, -B), (-r, y1, 0), (r, y1, 0)], [(A, y0, B), (A, y0, -B), (r, y1, 0)], [(-A, y0, -B), (-A, y0, B), (-r, y1, 0)]): t.face("wall", [f(*q) for q in p], tile, 7)
    t.box("wall", f, (0, h - .07, 0), (A * 2, .13, B * 2), cream, 6, "fbdlr"); t.tube("wall", f(-r, y1, 0), f(r, y1, 0), .05, col, 6, 6); t.lathe("wall", f.sub(0, y1, 0), [(0, .10), (.12, .05), (.5, .03), (.52, .09), (.62, .06), (.7, 0)], hexa("b89448"), 6, 8)
    for q in (-1.2, 1.2): t.lathe("lamp", f.sub(q, h - .30, B - .15), [(0, 0), (.04, .07), (.12, .05)], (1, .80, .5, .9), 6, 8); t.lathe("wall", f.sub(q, h - .18, B - .15), [(0, .13), (.05, .10), (.10, .03)], col, 6, 8); t.meta.setdefault("sign_lamps", []).append([*f(q, h - .32, B - .15)])
    a = f.sub(A - .02, h + .42, .3, P2); t.tube("wall", f(w / 2, h + .5, .3), f(A + .75, h + .5, .3), .025, T.IRON, 6, 5); b = Frame(f(A + .35, h + .08, .3), 0); t.box("wall", b, (0, 0, 0), (.78, .60, .05), col, 6, "fbudlr"); sign(t, b, "line7", 0, 0, .03, .74, .56 * .74 / .74); sign(t, Frame(b.at, math.pi), "line7", 0, 0, .03, .74, .56)
def bench(t, x, z, turn):
    f = Frame((x, .02, z), turn)
    for i in range(4): plank(t, f.sub(0, 0, 0), -.85, .85, -.18 + i * .12, .10, .46, mul(WOOD, .95), .04)
    for i in range(3): t.box("wall", f, (0, .62 + i * .13, -.27 - i * .03), (1.7, .10, .035), mul(WOOD, .9), 8, "fbudlr")
    for e in (-.7, .7): t.box("wall", f, (e, .23, .0), (.05, .46, .44), T.IRON, 6, "fblr"); t.box("wall", f, (e, .66, -.30), (.05, .44, .05), T.IRON, 6, "fblru"); t.box("wall", f, (e, .66, -.02), (.05, .04, .5), T.IRON, 6, "fblrud")
def ferry(t, x, z, turn, k=1.0):
    f = Frame((x, SEA, z), turn); white = hexa("e4e0d4"); red = hexa("a03c2c"); green = hexa("2f5a52")
    st = [(-1, .02), (-.93, .34), (-.80, .66), (-.6, .90), (-.3, 1), (.3, 1), (.7, .97), (.92, .86), (1, .72)]; L, W = 11 * k, 3.1 * k; ring = lambda y, g, o=0: [(q * L * (1 + (o if q < 0 else 0)), y + (.55 * max(0, -q - .3) ** 1.6 if y > 1 else 0), w * W * g) for q, w in st]
    rows = [(ring(-.3, .80, -.05), red), (ring(.28, .90, -.03), red), (ring(.30, .90, -.03), white), (ring(1.75, 1.0), white), (ring(1.76, 1.03), green), (ring(1.98, 1.03), green)]
    for (a, c), (b, _) in zip(rows, rows[1:]):
        for s in (1, -1):
            for i in range(len(st) - 1): p = [(q[0], q[1], q[2] * s) for q in (a[i], a[i + 1], b[i + 1], b[i])]; t.face("wall", [f(*q) for q in (p if s > 0 else p[::-1])], c, 6)
        q = [(a[-1][0], a[-1][1], a[-1][2]), (a[-1][0], a[-1][1], -a[-1][2]), (b[-1][0], b[-1][1], -b[-1][2]), (b[-1][0], b[-1][1], b[-1][2])]; t.face("wall", [f(*v) for v in q], c, 6)
    d = rows[-1][0]
    for i in range(len(st) - 1): t.face("wall", [f(d[i][0], d[i][1] - .15, d[i][2]), f(d[i + 1][0], d[i + 1][1] - .15, d[i + 1][2]), f(d[i + 1][0], d[i + 1][1] - .15, -d[i + 1][2]), f(d[i][0], d[i][1] - .15, -d[i][2])], hexa("8a5a40"), 8)
    def cabin(x0, x1, y0, h, w, n):
        t.box("wall", f, ((x0 + x1) / 2, y0 + h / 2, 0), (x1 - x0, h, w), white, 6, "fblru"); t.box("wall", f, ((x0 + x1) / 2, y0 + h + .06, 0), (x1 - x0 + .8, .12, w + .8), green, 6, "fbudlr")
        for i in range(n):
            m = x0 + (i + .5) * (x1 - x0) / n; g = (x1 - x0) / n * .39
            for s, q in ((1, f.sub(0, 0, w / 2)), (-1, f.sub(0, 0, -w / 2, math.pi))): t.face("far", [q(m * s - g, y0 + h * .42, .02), q(m * s + g, y0 + h * .42, .02), q(m * s + g, y0 + h * .84, .02), q(m * s - g, y0 + h * .84, .02)], (.9, .9, .9, .97), uv=[(0, 0)] * 4, uv2=[(0, 0)] * 4)
        for s, q in ((1, f.sub(x1, 0, 0, P2)), (-1, f.sub(x0, 0, 0, -P2))): t.face("far", [q(-w * .4, y0 + h * .42, .02), q(w * .4, y0 + h * .42, .02), q(w * .4, y0 + h * .84, .02), q(-w * .4, y0 + h * .84, .02)], (.9, .9, .9, .97), uv=[(0, 0)] * 4, uv2=[(0, 0)] * 4)
    cabin(-6.4 * k, 8 * k, 1.85, 2.3, 4.6 * k, 12); cabin(-5.2 * k, 3.4 * k, 4.3, 2.1, 3.8 * k, 7); cabin(-4.8 * k, -2.0 * k, 6.5, 1.9, 2.6 * k, 3)
    t.lathe("wall", f.sub(1.6 * k, 6.5, 0), [(0, .75), (1.0, .72), (1.0, .74), (1.7, .72), (1.7, .73), (2.5, .70), (2.5, .5)], green, 6, 12); t.lathe("wall", f.sub(1.6 * k, 7.5, 0), [(0, .76), (.7, .75)], hexa("d8a838"), 6, 12); t.tube("wall", f(-3.4 * k, 8.4, 0), f(-3.4 * k, 11.5, 0), .05, white, 6, 5)
    for s in (-1, 1):       # rail round the open deck
        for y in (.45, .9): t.tube("wall", f(3.6 * k, 4.4 + y, s * 2.1 * k), f(7.8 * k, 4.4 + y, s * 2.1 * k), .02, white, 6, 4)
        for i in range(6): t.tube("wall", f((3.6 + i * .84) * k, 4.35, s * 2.1 * k), f((3.6 + i * .84) * k, 5.3, s * 2.1 * k), .02, white, 6, 4)
        t.meta.setdefault("glows", []); [t.box("wall", f, (q * k, 2.95, s * 2.36 * k), (.5, .5, .1), hexa("d86a30"), 6, "fb") for q in ()]
def gull(t, x, y, z, s, a):
    f = Frame((x, y, z), a)
    for e in (-1, 1): t.face("far", [f(0, 0, .10 * s), f(e * .55 * s, .22 * s, .02 * s), f(e * .5 * s, .20 * s, -.14 * s), f(0, 0, -.12 * s)], (.20, .20, .22, .92), uv=[(0, 0)] * 4, uv2=[(0, 0)] * 4); t.face("far", [f(e * .55 * s, .22 * s, .02 * s), f(e * 1.15 * s, .10 * s, -.18 * s), f(e * .5 * s, .20 * s, -.14 * s)], (.14, .14, .16, .92), uv=[(0, 0)] * 3, uv2=[(0, 0)] * 3)
def main():
    t = Town(); t.fine = 14; t.chunk = "pier"; f = Frame(); near, end = 12.0, -23.0; z = near; W0, W1 = -2.0, 2.7
    while z > end: w = R.uniform(.185, .215); x0 = W0 if not (-12.4 < z < -3.4) else -7.2; plank(t, f, x0 + R.uniform(-.03, .03), W1 + R.uniform(-.03, .03), z - w / 2, w - .012, R.uniform(-.006, .006), mul(WOOD, R.uniform(.70, 1.0))); z -= w
    t.fine = 6
    for x in (W0 + .05, W1 - .05): t.box("wall", f, (x, -.20, (near + end) / 2), (.16, .26, near - end), DARKW, 8, "lrfbd")
    t.box("wall", f, (-4.6, -.20, -3.45), (5.2, .26, .14), DARKW, 8, "f"); t.box("wall", f, (-4.6, -.20, -12.3), (5.2, .26, .14), DARKW, 8, "fb")
    zs = [9.4, 6.0, 2.6, -.8, -4.2, -7.6, -11.0, -14.4, -17.8, -21.2]
    for s, x in ((1, W1 + .16), (-1, W0 - .16)):
        last = None
        for i, z in enumerate(zs):
            if s < 0 and -12.4 < z < -3.2: last = None; continue
            pile(t, x, z, .95 + R.uniform(-.05, .08)); last and rope(t, (x, .56, last), (x, .56, z), R.uniform(.20, .32)); last = z
            if i % 2 == 0: t.tube("wall", (x, SEA - .2, z), (-x * .2 + .3, -.3, z), .07, DARKW, 9, 5)
    for x, z in ((-7.3, -3.5), (-7.3, -8.0), (-7.3, -12.3), (-4.6, -12.5)): pile(t, x, z, .95)
    rope(t, (-7.3, .56, -3.5), (-7.3, .56, -8)); rope(t, (-7.3, .56, -8), (-7.3, .56, -12.3)); rope(t, (-7.3, .56, -12.3), (-4.6, .56, -12.5)); rope(t, (-4.6, .56, -12.5), (W0 - .16, .56, -14.4))
    kiosk(t, -5.0, -9.4)
    posts = [(W1 - .22, 4.6), (W1 - .22, -4.2), (W1 - .22, -13.0), (W1 - .22, -21.4), (W0 + .22, -17.0)]
    for i, (x, z) in enumerate(posts):
        t.lathe("wall", Frame((x, 0, z)), [(0, .16), (.06, .16), (.12, .11), (.5, .09), (.56, .11), (.62, .06), (3.3, .042), (3.32, .08), (3.38, .03)], T.GREEN, 6, 8); g = Frame((x, 3.38, z)); t.lathe("lamp", g, [(0, .06), (.05, .13), (.20, .16), (.34, .12), (.38, 0)], (1, .82, .52, .9), 6, 10); t.lathe("wall", g.sub(0, .34, 0), [(0, .15), (.03, .17), (.10, .10), (.16, .02), (.24, .02), (.26, 0)], T.GREEN, 6, 10); t.meta.setdefault("lamps", []).append([x, 3.3, z])
    for a, b in ((0, 1), (1, 2), (2, 3)): bulb_line(t, (posts[a][0], 3.25, posts[a][1]), (posts[b][0], 3.25, posts[b][1]), .55, 13)
    bulb_line(t, (posts[1][0], 3.25, posts[1][1]), (-3.0, 3.0, -7.6), .4, 9)
    bench(t, -4.9, -5.6, .35); bench(t, 1.9, -9.6, -P2)
    for x, z, a in ((-2.4, -11.4, .3), (2.0, 1.2, 1.1)):         # iron bollards with a coil of rope
        t.lathe("wall", Frame((x, 0, z)), [(0, .20), (.05, .20), (.07, .12), (.30, .11), (.34, .19), (.42, .20), (.47, .12), (.48, 0)], (.13, .14, .15), 6, 12); [t.lathe("wall", Frame((x - .02 * i, .03 + i * .045, z + .02 * i)), [(0, .27 - i * .012), (.022, .30 - i * .012), (.045, .27 - i * .012)], hexa("b09a6c"), 14, 14) for i in range(4)]
    a = np.load("made/props.npz"); g = lambda n: {k: a[f"{n}|{k}"] for k in "PNUI"}; t.chunk = "props"; put = lambda n, x, z, r=0, y=0, k=1.0: t.shape("prop", g(n), Frame((x, y, z), r), (1, 1, 1), k)
    put("crate", 1.75, -2.6, .1); put("crate", 1.95, -14.2, 1.4); put("crate", 1.9, -14.3, 1.5, .44); put("carton", 1.7, -15.4, .4); put("board", -2.7, -6.9, .45); put("can", -3.0, -8.2, .3); put("planter", -6.6, -7.6, 0); [put("plant", -6.6 + e, -7.6, e * 9, .37, 1.6) for e in (-.25, .05, .28)]
    t.shape("prop", g("buoy"), Frame((W1 + .02, .28, -7.6), P2 * 2 + P2), (1, 1, 1), .80)
    t.chunk = "ferry"; t.fine = 5; ferry(t, 21, -50, .32); T.rail
    t.chunk = "far"; TW.shore(t, signs["sea"]); q = lambda p, c: t.face("far", p, (*c, .92), uv=[(0, 0)] * 4, uv2=[(0, 0)] * 4); st = hexa("6a6660")
    q([(-320, SEA - .5, -192), (320, SEA - .5, -192), (320, 1.6, -192), (-320, 1.6, -192)], st); q([(-320, 1.6, -192), (320, 1.6, -192), (320, 1.6, -600), (-320, 1.6, -600)], mul(st, .7))
    # a bridge of ropes, far to the right
    n = lambda x0, y0, x1, y1, z, h: q([(x0, y0, z), (x1, y1, z), (x1, y1 + h, z), (x0, y0 + h, z)], hexa("5a4a4a")); Z = -330; n(60, 20, 330, 20, Z, 2.4)
    for x in (118, 232): [n(x + e, SEA, x + e + 2.4, SEA, Z, 66) for e in (-4, 4)]; [n(x - 4, y, x + 6.4, y, Z, 2.2) for y in (30, 46, 62)]
    for x0, x1, a0, a1 in ((60, 119, 22, 64), (119, 233, 64, 64), (233, 330, 64, 26)):
        m = 14; c = [(x0 + (x1 - x0) * i / m, (a0 + (a1 - a0) * i / m) - (38 if x0 == 119 else 9) * 4 * i / m * (1 - i / m)) for i in range(m + 1)]
        for a_, b_ in zip(c, c[1:]): n(*a_, *b_, Z, .8); n(a_[0], 22, a_[0] + .35, 22, Z, max(.1, a_[1] - 22))
    for x, y, z, s, a in ((9, 7.5, -30, 1.0, .4), (13, 9.5, -38, 1.0, -.3), (4.5, 11, -46, 1.1, .8), (-9, 10, -36, 1.0, .1), (17, 6.2, -34, .9, 1.0), (24, 14, -60, 1.2, .5)): gull(t, x, y, z, s, a)
    t.meta["people_light"] = [t.probe(p) for p in ((0.4, 1.9, -5), (1, 1.9, -12))]; save(t, "pier", 2048)
if __name__ == "__main__": main()
