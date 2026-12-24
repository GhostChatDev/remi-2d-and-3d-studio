"""Street things made of simple bodies: kerbs, painted lines, lamps, signals, poles, wires, the raised railway, towers."""
import math
from mesh import *
from facade import sign, signs, R
GREEN = hexa("2a3a34"); IRON = hexa("2c2e30"); GREY = hexa("8c8e8c")
def kerb(t, path, inner, step=1.4):
    """path: points on the road's edge, the pavement lies to the left. Stones, and a gutter of concrete before them."""
    pts = [np.array(p, float) for p in path]; run = 0; stone = 0
    dirs = [(b - a) / np.linalg.norm(b - a) for a, b in zip(pts, pts[1:])]; nor = [np.array([d[1], -d[0]]) for d in dirs]      # to the left (into the pavement)
    corner = [nor[0]] + [(a + b) / (1 + a @ b) for a, b in zip(nor, nor[1:])] + [nor[-1]]
    prof = [(-.36, .004), (0, .004), (0, .128), (.022, .15), (.17, .15)]
    for i in range(len(pts) - 1):
        l = np.linalg.norm(pts[i + 1] - pts[i]); m = max(1, round(l / step)); n3 = (nor[i][0], 0, nor[i][1])
        for k in range(m):
            a = pts[i] + (pts[i + 1] - pts[i]) * k / m; b = pts[i] + (pts[i + 1] - pts[i]) * (k + 1) / m; ca = corner[i] + (corner[i + 1] - corner[i]) * k / m; cb = corner[i] + (corner[i + 1] - corner[i]) * (k + 1) / m; stone += 1; c = mul((.78, .77, .75), R.uniform(.86, 1.04))
            for j in range(len(prof) - 1):
                (o0, y0), (o1, y1) = prof[j], prof[j + 1]; p = [a + ca * o0, b + cb * o0, b + cb * o1, a + ca * o1]; col = (.62, .60, .56) if j == 0 else c; q = [(p[0][0], y0, p[0][1]), (p[1][0], y0, p[1][1]), (p[2][0], y1, p[2][1]), (p[3][0], y1, p[3][1])]; u = (k + .02) / m * l
                t.face("ground", q, (*col, (12.5 if j == 0 else 4.5) / 16), 4, uv=[(u / 2.7, o0 + y0), ((u + l / m) / 2.7, o0 + y0), ((u + l / m) / 2.7, o1 + y1), (u / 2.7, o1 + y1)])
def pavement(t, x0, x1, z0, z1, corners, r=2.8):
    """A block; corners: which ones (sx, sz) are round. Returns nothing, draws top and kerb on the road's sides."""
    ch = t.chart(x1 - x0, z1 - z0, 7); st = lambda x, z: ((x - x0) / (x1 - x0), (z1 - z) / (z1 - z0)); col = (1, 1, 1, 12.5 / 16)
    def top(ps): t.face("ground", [(x, .15, z) for x, z in ps], col, 12, light=(ch, [st(*p) for p in ps]))
    xs = sorted({x0, x1, *[(x0 + r if sx < 0 else x1 - r) for sx, sz in corners]}); zs = sorted({z0, z1, *[(z0 + r if sz < 0 else z1 - r) for sx, sz in corners]})
    for a, b in zip(xs, xs[1:]):
        for c, d in zip(zs, zs[1:]):
            hit = [k for k in corners if (a == x0 if k[0] < 0 else b == x1) and (c == z0 if k[1] < 0 else d == z1) and len(xs) > 2]
            if not hit: top([(a, d), (b, d), (b, c), (a, c)]); continue
            sx, sz = hit[0]; mx = b if sx < 0 else a; mz = d if sz < 0 else c; arc = [(mx + sx * r * math.cos(i * math.pi / 16), mz + sz * r * math.sin(i * math.pi / 16)) for i in range(9)]
            for p, q in zip(arc, arc[1:]): top([(mx, mz), p, q] if sx * sz < 0 else [(mx, mz), q, p])
def arc(mx, mz, r, a0, a1, n=8): return [(mx + r * math.cos(a0 + (a1 - a0) * i / n), mz + r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]
def line(t, x0, z0, x1, z1, col="e8e4d8"):
    p = [(x0, .007, z1), (x1, .007, z1), (x1, .007, z0), (x0, .007, z0)]; t.face("paint", p, (*hexa(col), 10.5 / 16), 10)
def strip(t, x0, x1, z0, z1, fine=1.2):       # pavement far from the crossing, in a few big pieces
    n = max(1, round((x1 - x0) / 14)); m = max(1, round((z1 - z0) / 14))
    for i in range(n):
        for k in range(m):
            a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n; c, d = z0 + (z1 - z0) * k / m, z0 + (z1 - z0) * (k + 1) / m; ch = t.chart(b - a, d - c, fine); t.face("ground", [(a, .15, d), (b, .15, d), (b, .15, c), (a, .15, c)], (1, 1, 1, 12.5 / 16), 12, light=(ch, [(0, 0), (1, 0), (1, 1), (0, 1)]))
def hydrant(t, x, z, turn, y=.15):          # our own: barrel, bonnet, three caps with a nut, a flange with bolts
    stands(t, x, z, .24, .8)
    f = Frame((x, y, z), turn); c = hexa("8a2a1c"); d = mul(c, .8); L = lambda g, rows, col=c, n=12: t.lathe("wall", g, rows, col, 6, n)
    L(f, [(0, .17), (.045, .17), (.055, .115), (.10, .105), (.50, .10), (.53, .135), (.565, .135), (.58, .115), (.64, .105), (.70, .075), (.735, .035)]); L(f.sub(0, .735, 0), [(0, .030), (.05, .028), (.052, 0)], d, 5)
    [t.box("wall", Frame(f(.142 * math.cos(a), .05, .142 * math.sin(a)), turn - a), (0, 0, 0), (.026, .03, .026), d, 6, "fblru") for a in (i * math.tau / 6 for i in range(6))]
    for q, r in ((0, .062), (math.pi / 2, .048), (-math.pi / 2, .048)):       # the caps look forward and to both sides
        g = f.sub(0, .40, 0, q)
        for (z0, r0), (z1, r1), col in (((.08, r), (.135, r), c), ((.135, r * 1.35), (.165, r * 1.35), d), ((.165, r * 1.35), (.185, r * .8), d)): t.tube("wall", g(0, 0, z0), g(0, 0, z1), r0, col, 6, 10, r1)
        t.tube("wall", g(0, 0, .13), g(0, 0, .1351), r, d, 6, 10, r * 1.35); t.tube("wall", g(0, 0, .185), g(0, 0, .222), .017, d, 6, 5, ends=True); t.tube("wall", g(0, 0, .1849), g(0, 0, .1855), r * .8, d, 6, 10, .001)
def easel(t, x, z, turn, face, y=.15, k=1.0):          # a board on two pairs of legs that somebody has written on
    stands(t, x, z, .45, 1.4)
    f = Frame((x, y, z), turn); wood = hexa("7a5634"); W, H = .76 * k, 1.14 * k; low, high = .16 * k, 1.36 * k; lean = .20 * k
    for s in (1, -1):
        g = f.sub(0, 0, 0, 0 if s > 0 else math.pi); at = lambda u, v, o=0: g(u, low * 0 + v, lean * (1 - v / high) + .015 + o)
        for e in (-1, 1): u = e * (W / 2 + .025); t.tube("wall", at(u, 0), at(u, high), .028, wood, 8, 4)
        for v in (low, low + H): t.tube("wall", at(-W / 2, v), at(W / 2, v), .026, wood, 8, 4)
        a, b, c, d = signs[face]; t.face("sign", [at(-W / 2, low, .004), at(W / 2, low, .004), at(W / 2, low + H, .004), at(-W / 2, low + H, .004)], (1, 1, 1), 5, uv=[(a, d), (c, d), (c, b), (a, b)])
def lamp_post(t, x, z, turn, h=6.4, arm=1.9, y=.15):
    stands(t, x, z, .22, h)
    f = Frame((x, y, z), turn); t.lathe("wall", f, [(0, .21), (.08, .21), (.16, .16), (.62, .13), (.72, .15), (.80, .09)], GREEN, 6, 8); t.tube("wall", f(0, .8, 0), f(0, h, 0), .075, GREEN, 6, 8, .05)
    p = [(0, h - .7, 0), (0, h - .1, .22), (0, h + .22, .8), (0, h + .22, arm)]
    for a, b in zip(p, p[1:]): t.tube("wall", f(*a), f(*b), .035, GREEN, 6, 6)
    t.tube("wall", f(0, h - .9, 0), f(0, h + .16, .72), .016, GREEN, 6, 4); t.lathe("wall", f.sub(0, h - .16, arm), [(0, .26), (.05, .25), (.20, .12), (.32, .05), (.40, .03)], GREEN, 6, 10); t.lathe("lamp", f.sub(0, h - .16, arm), [(-.07, 0), (-.03, .13), (.01, .20)], (1, .80, .52, .75), 6, 8); t.meta.setdefault("lamps", []).append([*f(0, h - .2, arm)])
def signal(t, f, lit=0, plate=False):
    """A head with three lights that look to +Z of f. lit: 0 red, 1 yellow, 2 green."""
    c = hexa("22261f"); t.box("wall", f, (0, 0, -.02), (.32, 1.0, .18), c, 6, "fbudlr", .03)
    if plate: t.box("wall", f, (0, 0, -.06), (.52, 1.2, .015), c, 6, "fbudlr")
    t.meta.setdefault("signal_heads", []).append([*f(0, 0, .083), f.turn]); was = t.chunk
    for i, col in enumerate(((1, .16, .08), (1, .62, .10), (.16, 1, .55))):
        t.chunk = "signals"; y = .31 - i * .31; k = .9 if i == lit else .03; q = [(math.cos(a * math.tau / 10) * .112, math.sin(a * math.tau / 10) * .112) for a in range(10)]
        for a in range(1, 9): t.face("lamp", [f(q[0][0], y + q[0][1], .076), f(q[a][0], y + q[a][1], .076), f(q[a + 1][0], y + q[a + 1][1], .076)], (*(col if i == lit else mul(col, .42)), k), 6)
        t.chunk = was
        for a in range(8):
            g = [math.radians(-28 + 236 * s / 8) for s in (a, a + 1)]; p = [(math.cos(g[0]) * .135, y + math.sin(g[0]) * .135), (math.cos(g[1]) * .135, y + math.sin(g[1]) * .135)]; d = [.07 + .20 * (.55 + .45 * max(math.sin(v), 0)) for v in g]
            r = [f(*p[0], d[0]), f(*p[0], .06), f(*p[1], .06), f(*p[1], d[1])]; t.face("wall", r, c, 6); t.face("wall", r[::-1], mul(c, .6), 6)
    if lit != 1: t.meta.setdefault("signals", []).append([*f(0, .31 - lit * .31, .3), lit])
def stands(t, x, z, r, h): t.meta.setdefault("posts", []).append([round(x, 3), round(z, 3), r, h])      # something nobody can walk through: round, metres
def mast(t, x, z, turn, arm, heads, street=None, lit=0, walk=(0,)):
    """turn: where the arm points (+Z of the frame). heads: (place on the arm, where they look). walk: where the signs for people look."""
    stands(t, x, z, .24, 6)
    f = Frame((x, .15, z), turn); c = hexa("3c423e"); t.lathe("wall", f, [(0, .26), (.10, .26), (.16, .18), (.55, .15), (.60, .12)], c, 6, 8); t.tube("wall", f(0, .6, 0), f(0, 6.1, 0), .10, c, 6, 8, .075); t.lathe("wall", f.sub(0, 6.1, 0), [(0, .09), (.10, .07), (.16, 0)], c, 6, 8)
    t.tube("wall", f(0, 5.55, 0), f(0, 6.05, arm), .07, c, 6, 6, .045); t.tube("wall", f(0, 4.5, 0), f(0, 5.68, arm * .22), .022, c, 6, 4)
    for d, look in heads: signal(t, Frame(f(0, 5.55 + .5 * d / arm - .15, d), look), lit, True)
    signal(t, Frame(f(0, 3.0, -.26), heads[0][1]), lit); was = t.chunk
    for look in walk:
        g = Frame((x, .15, z), look); t.box("wall", g, (.30, 2.35, 0), (.34, .36, .22), hexa("22261f"), 6, "fbudlr", .02); t.chunk = "signals"; sign(t, g, "halt", .30, 2.35, .112, .28, .28); t.chunk = was; t.meta.setdefault("walk_heads", []).append([*g(.30, 2.35, .118), look])
    if street: sign(t, Frame((x, .15, z), 0), street[0], .62, 4.35, .02, 1.05, .22); sign(t, Frame((x, .15, z), 0).sub(0, 0, 0, math.pi / 2), street[1], .62, 4.62, .02, 1.05, .22); sign(t, Frame((x, .15, z), math.pi), street[0], -.62, 4.35, .02, 1.05, .22); sign(t, Frame((x, .15, z), -math.pi / 2), street[1], -.62, 4.62, .02, 1.05, .22)
def pole(t, x, z, h=9.8, box=True):
    stands(t, x, z, .18, h)
    c = hexa("8a7a66"); t.tube("wall", (x, 0, z), (x, h, z), .15, c, 9, 8, .11)
    for y, w in ((h - .8, 2.6), (h - 1.7, 1.8)):
        t.box("wall", Frame((x, y, z)), (0, 0, .15), (w, .12, .10), c, 9)
        for i in (-.45, -.2, .2, .45): t.lathe("wall", Frame((x + i * w, y + .06, z + .15)), [(0, .02), (.05, .045), (.09, .03), (.13, .045), (.17, 0)], hexa("5a4a44"), 6, 6)
    if box: t.lathe("wall", Frame((x + .42, h - 3.3, z + .1)), [(0, .16), (.03, .22), (.80, .22), (.86, .16), (.92, 0)], GREY, 6, 10); t.box("wall", Frame((x, h - 3.0, z)), (.2, .2, .1), (.3, .08, .08), IRON, 6)
def wire(t, a, z, sag, r=.014):
    a = np.array(a, float); z = np.array(z, float); n = 8
    q = [a + (z - a) * i / n - np.array([0, sag * 4 * i / n * (1 - i / n), 0]) for i in range(n + 1)]
    for p, s in zip(q, q[1:]): t.tube("wall", p, s, r, hexa("1a1a1c"), 6, 3)
def rail(t, z, posts, x0=-60, x1=60):
    """The raised railway: two riveted girders with stiffeners, cross beams and braces, posts, sleepers, a rail to hold on, and a train of three."""
    c = hexa("42564f"); f = Frame((0, 0, z)); w = x1 - x0; m = (x0 + x1) / 2; B = lambda p, q, col=c, l=6, fc="fbudlr", cut=0: t.box("wall", f, p, q, col, l, fc, cut)
    for s in (0, -6.4):
        front = s == 0; o = .10 if front else -.10
        B((m, 7.2, s), (w, 1.5, .08), mul(c, .92), fc="fb"); [B((m, y, s), (w, h, d), fc="fbud") for y, h, d in ((7.98, .09, .50), (7.90, .16, .24), (6.42, .09, .50), (6.50, .16, .24))]
        B((m, 9.15, s + .3), (w, .06, .06), fc="fbud"); B((m, 8.72, s + .3), (w, .04, .04), fc="fbud")
        for i in range(int(w / 1.5) + 1):
            x = x0 + i * 1.5; B((x, 7.2, s + o), (.09, 1.32, .16), mul(c, 1.05), fc="flr"); B((x, 8.6, s + .3), (.05, 1.1, .05), fc="flr") if i % 2 == 0 else None
            if front and abs(x) < 16:
                for k in range(5): y = 6.68 + k * .26; t.face("wall", [f(x + .12, y - .03, s + .048), f(x + .18, y - .03, s + .048), f(x + .18, y + .03, s + .048), f(x + .12, y + .03, s + .048)], mul(c, 1.7), 6); t.face("wall", [f(x - .18, y - .03, s + .048), f(x - .12, y - .03, s + .048), f(x - .12, y + .03, s + .048), f(x - .18, y + .03, s + .048)], mul(c, 1.7), 6)
        for x in posts:
            for k in (-.19, .19): B((x + k, 3.25, s), (.07, 6.4, .42), fc="fblr")
            for i in range(9): y = .7 + i * .62; g = 1 if i % 2 else -1; t.tube("wall", f(x - .17 * g, y, s + .18), f(x + .17 * g, y + .6, s + .18), .022, c, 6, 4)
            stands(t, x, z + s, .5, 6); B((x, .35, s), (.8, .7, .8), hexa("9a958a"), 4, "fblru", .05); B((x, 6.32, s), (1.0, .14, .60))
            for e in (-1, 1): t.tube("wall", f(x + e * .1, 4.7, s), f(x + e * 2.1, 6.4, s), .10, c, 6, 4)
    for i in range(int(w / 3) + 1): x = x0 + i * 3; B((x, 6.95, -3.2), (.14, .5, 6.2), mul(c, .7), fc="dlr"); (abs(x) < 16) and t.tube("wall", f(x, 6.8, 0), f(x + (3 if i % 2 else -3), 6.8, -6.4), .05, mul(c, .7), 6, 4)
    for i in range(int(w / .75)): x = x0 + i * .75; abs(x) < 18 and B((x, 8.10, .12), (.24, .16, .7), hexa("4a3c30"), 8, "fudlr")
    B((m, 8.05, -3.2), (w, .10, 6.0), hexa("3a3630"), 8, "ud"); [B((m, 8.24, q), (w, .12, .07), hexa("7a6a5a"), 6, "fu") for q in (-.75, -2.2)]
    steel = hexa("b4b8b8"); red = hexa("9c3a28")
    t.chunk = "train"       # a piece of its own, so that it can drive
    for k in range(3):       # the train: ribbed steel, one red stripe, doors with windows
        b = f.sub(-13.2 + k * 14.4, 8.35, -1.5); L = 14.0; q = lambda p, s_, col, l=6, fc="fblru", cut=0: t.box("wall", b, p, s_, col, l, fc, cut)
        q((0, .25, 0), (L - .6, .5, 2.2), hexa("26282a")); q((0, 1.75, 0), (L, 2.6, 2.6), steel, cut=.14); q((0, 3.12, 0), (L - .5, .22, 1.9), mul(steel, .7)); [q((e * 3.6, 3.32, 0), (2.4, .26, 1.4), mul(steel, .62), cut=.04) for e in (-1, 1)]
        [q((0, y, 1.31), (L - .3, .035, .03), mul(steel, .86), fc="fud") for y in (.62, .74, .86, 2.62, 2.74, 2.86)]; q((0, 1.12, 1.312), (L - .06, .22, .012), red, fc="f"); q((L / 2 + .2, 1.6, 0), (.4, 2.2, 1.6), (.03, .03, .03), fc="f")
        for i in range(3):
            x = -4.7 + i * 4.7; q((x, 1.55, 1.322), (1.36, 2.1, .03), mul(steel, 1.05), fc="flru"); q((x, 1.55, 1.34), (.03, 2.1, .01), (.05, .05, .05), fc="f"); [glass(t, b, x + e * .34 - .24, 1.5, x + e * .34 + .24, 2.4, 1.342) for e in (-1, 1)]
        for i in range(2):
            for e in (-.8, .8): x = -2.35 + i * 4.7 + e; q((x, 1.92, 1.315), (1.42, .98, .02), (.06, .06, .065), fc="f"); glass(t, b, x - .66, 1.48, x + .66, 2.36, 1.327)
        for e in (-6.3, 6.3): q((e, 1.92, 1.315), (.9, .98, .02), (.06, .06, .065), fc="f"); glass(t, b, e - .4, 1.48, e + .4, 2.36, 1.327)
def glass(t, f, x0, y0, x1, y1, z): t.face("far", [f(x0, y0, z), f(x1, y0, z), f(x1, y1, z), f(x0, y1, z)], (.9, .9, .9, .97), uv=[(0, 0)] * 4, uv2=[(0, 0)] * 4)
