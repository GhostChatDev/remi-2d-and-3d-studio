"""The towers at the end of the street and across the water: eight kinds, all our own shapes, everything one mesh and one shader (far.gdshader).
   COLOR alpha: (kind + .5) / 10 = wall with windows, .92 plain, .97 glass, .99 our lantern, .945 a small red lamp. UV2: seed and length of the wall."""
import math, random
from mesh import *
R = random.Random(41); Z = [(0, 0)] * 4
BRICK, STONE, LOFT, PIERS, GLASS, BANDS, FLATS, OLD = range(8); FLOOR = (3.3, 3.4, 3.8, 3.6, 3.7, 3.5, 3.0, 3.4)
class Tower:
    def __init__(s, t, x, z, w, d, kind, tone, turn=0.0, rich=2): s.t = t; s.w = w; s.d = d; s.kind = kind; s.tone = tone; s.f = Frame((x, 0, z), turn); s.seed = R.random(); s.rich = rich; s.cx = 0
    def quad(s, p, col, a=.92, uv=None, uv2=None): s.t.face("far", [s.f(*q) for q in p], (*mul(col, 1), a), uv=uv or Z[:len(p)], uv2=uv2 or Z[:len(p)])
    def box(s, x, y0, y1, z, w, d, col, a=.92, faces="flru"):
        i, j = w / 2, d / 2
        if "f" in faces: s.quad([(x - i, y0, z + j), (x + i, y0, z + j), (x + i, y1, z + j), (x - i, y1, z + j)], col, a)
        if "r" in faces: s.quad([(x + i, y0, z + j), (x + i, y0, z - j), (x + i, y1, z - j), (x + i, y1, z + j)], mul(col, 1), a)
        if "l" in faces: s.quad([(x - i, y0, z - j), (x - i, y0, z + j), (x - i, y1, z + j), (x - i, y1, z - j)], mul(col, 1), a)
        if "u" in faces: s.quad([(x - i, y1, z + j), (x + i, y1, z + j), (x + i, y1, z - j), (x - i, y1, z - j)], mul(col, .75), a)
        if "d" in faces: s.quad([(x - i, y0, z - j), (x + i, y0, z - j), (x + i, y0, z + j), (x - i, y0, z + j)], mul(col, .5), a)
    def walls(s, y0, y1, w, d, kind=None, tone=None, z=0):
        kind = s.kind if kind is None else kind; tone = tone or s.tone; i, j = w / 2, d / 2
        for p, l in (((-i, j, i, j), w), ((i, j, i, -j), d), ((-i, -j, -i, j), d)):
            s.quad([(p[0], y0, p[1] + z), (p[2], y0, p[3] + z), (p[2], y1, p[3] + z), (p[0], y1, p[1] + z)], tone, (kind + .5) / 10, [(0, y0), (l, y0), (l, y1), (0, y1)], [(s.seed, l)] * 4)
        s.quad([(-i, y1, j + z), (i, y1, j + z), (i, y1, -j + z), (-i, y1, -j + z)], mul(tone, .5))
    def round_(s, y, w, d, high, out, tone=None): s.box(0, y, y + high, 0, w + 2 * out, d + 2 * out, tone or mul(s.tone, 1.08), faces="flrud" if s.rich > 1 else "flru")
    def ribs(s, y0, y1, w, d, step, deep=.45, wide=.8, tone=None):     # piers that stand before the wall
        n = max(2, round(w / step)); c = tone or mul(s.tone, 1.06)
        for i in range(n + 1): s.box((i / n - .5) * (w - wide) , y0, y1, d / 2 + deep / 2, wide, deep, c, faces="flr")
        m = max(2, round(d / step))
        for i in range(m + 1):
            for e, q in ((1, "r"), (-1, "l")):
                z = (i / m - .5) * (d - wide); s.box(e * (w / 2 + deep / 2), y0, y1, z, deep, wide, c, faces="f" + q)
    def cornice(s, y, w, d, big=1.0): s.round_(y - 1.7 * big, w, d, .5 * big, .22 * big); s.round_(y - .9 * big, w, d, .9 * big, .62 * big); s.box(0, y, y + .9, d / 2 - .15, w, .3, s.tone, faces="fu"); [s.box(e * (w / 2 - .15), y, y + .9, 0, .3, d, s.tone, faces="lru") for e in (-1, 1)]
    def lathe(s, x, y, z, rows, col, sides=8):
        for (y0, r0), (y1, r1) in zip(rows, rows[1:]):
            for i in range(sides):
                a, b = i * math.tau / sides, (i + 1) * math.tau / sides; p = [(x + math.sin(a) * r0, y + y0, z + math.cos(a) * r0), (x + math.sin(b) * r0, y + y0, z + math.cos(b) * r0), (x + math.sin(b) * r1, y + y1, z + math.cos(b) * r1), (x + math.sin(a) * r1, y + y1, z + math.cos(a) * r1)]
                if r1 < .001: p = p[:3]
                if r0 < .001: p = [p[0], p[2], p[3]]
                if math.cos((a + b) / 2) > -.45: s.quad(p, col)
    def tank(s, x, y, z, k=1.0):
        for a in (-1, 1):
            for b in (-1, 1): s.box(x + a * k, y, y + 2.2 * k, z + b * k, .22, .22, (.14, .14, .14), faces="flr")
        s.lathe(x, y + 2.2 * k, z, [(0, 1.55 * k), (2.9 * k, 1.5 * k), (2.9 * k, 1.75 * k), (4.0 * k, 0)], hexa("6e543c"), 9)
    def house(s, x, y, z, w, d, h): s.box(x, y, y + h, z, w, d, mul(s.tone, .8)); s.box(x, y + h, y + h + .25, z, w + .5, d + .5, mul(s.tone, .55)); s.box(x + w * .2, y, y + 2.1, z + d / 2 + .02, .9, .04, (.12, .12, .13), faces="f")
    def vents(s, y, w, d, n=5): [s.box(R.uniform(-.4, .4) * w, y, y + R.uniform(.8, 1.8), R.uniform(-.1, .42) * d, R.uniform(1, 2.6), R.uniform(1, 2.4), mul((.52, .53, .52), R.uniform(.7, 1.1))) for _ in range(n)]
    def mast(s, x, y, h, r=.32):
        s.box(x, y, y + h * .55, 0, r * 2, r * 2, (.42, .40, .38), faces="flr"); s.box(x, y + h * .55, y + h, 0, r, r, (.55, .30, .24), faces="flr"); s.box(x, y + h, y + h + .7, 0, .7, .7, (1, .12, .06), .945)
        for i in range(3): s.box(x, y + h * (.3 + .2 * i), y + h * (.3 + .2 * i) + .14, 0, 2.4 - i * .6, .14, (.42, .40, .38), faces="fu")
def brick(t, x, z, w, d, h, tone, turn=0, rich=2):      # brick, stone foot, setbacks, cornice, tank
    s = Tower(t, x, z, w, d, BRICK, tone, turn, rich); pale = (.74, .69, .60); k = h > 34; y = h * (.66 if k else 1); s.walls(0, y, w, d)
    if rich > 1: s.round_(4.4, w, d, .5, .22, pale); s.round_(y * .82, w, d, .35, .16, pale)
    s.cornice(y, w, d)
    if k: a, b = w * .74, d * .74; s.walls(y, h, a, b); s.cornice(h, a, b, .8); s.tank(-a * .22, h, 0); s.house(a * .2, h, 0, a * .3, b * .3, 3); [s.box(e * (w / 2 - 1.5), y, y + 1.4, d / 2 - 1.4, 1.2, 1.0, (.22, .30, .14)) for e in (-1, 1)]
    else: s.tank(-w * .22, h, d * .05); s.house(w * .2, h, 0, w * .3, d * .35, 2.8); s.vents(h, w, d, 4)
def stone(t, x, z, w, d, h, tone, turn=0, rich=2):      # light stone with long piers, three steps
    s = Tower(t, x, z, w, d, PIERS, tone, turn, rich); y = 0
    for i, (q, k) in enumerate(((.56, 1), (.82, .78), (1, .56))):
        a, b, y1 = w * k, d * k, h * q; s.walls(y, y1, a, b)
        if rich > 1: s.ribs(max(y, 5) if i == 0 else y, y1 + 1.2, a, b, 2.0 * 2 if w < 30 else 5)
        s.round_(y1, a, b, .7, .25); y = y1
        if rich > 1: [s.box(e * a * .42, y1, y1 + 2.6, b * .42, 1.3, 1.3, mul(tone, 1.05)) for e in (-1, 1)]
    if rich > 1: s.round_(5, w, d, .8, .3)
    s.house(0, h, 0, w * .3, d * .3, 4); s.mast(0, h + 4, h * .16)
def glass(t, x, z, w, d, h, tone, turn=0, rich=2):      # dark glass, thin bars, a cut in the crown
    s = Tower(t, x, z, w, d, GLASS, tone, turn, rich); s.walls(5, h, w, d); s.box(0, 0, 5, 0, w - 2, d - 2, (.10, .11, .12), .97); [s.box(e * (w / 2 - .6), 0, 5, d / 2 - .6, .9, .9, (.5, .5, .48)) for e in (-1, -.33, .33, 1)]
    s.box(-w * .2, h, h + 5, 0, w * .6, d * .8, mul(tone, .8)); s.round_(h, w, d, .4, .12, (.35, .37, .38)); s.vents(h, w, d, 3); s.mast(-w * .2, h + 5, 12)
    if rich > 1: n = round(w / 3); [s.box((i / n - .5) * w, 5, h + 1, d / 2 + .1, .16, .22, (.42, .44, .45), faces="flr") for i in range(n + 1)]; m = round(d / 3); [s.box(e * (w / 2 + .1), 5, h + 1, (i / m - .5) * d, .22, .16, (.42, .44, .45), faces="f" + q) for i in range(m + 1) for e, q in ((1, "r"), (-1, "l"))]
def flats(t, x, z, w, d, h, tone, turn=0, rich=2):      # concrete with balconies
    s = Tower(t, x, z, w, d, FLATS, tone, turn, rich); s.walls(0, h, w, d); n = int(h / 3.0)
    if rich > 1:
        for i in range(1, n):
            for a, b in ((-.46, -.06), (.06, .46)): m = (a + b) / 2 * w; q = (b - a) * w; s.box(m, i * 3 - .12, i * 3 + .06, d / 2 + .7, q, 1.4, mul(tone, 1.05), faces="flrd"); s.box(m, i * 3 + .06, i * 3 + .98, d / 2 + 1.36, q, .08, mul(tone, .86) if i % 2 else (.36, .44, .46), faces="flr")
        for a in (-.48, 0, .48): s.box(a * w, 0, h + 1, d / 2 + .7, .5, 1.42, mul(tone, .96), faces="flr")
    s.house(0, h, 0, w * .35, d * .4, 4.5); s.vents(h, w, d, 4)
def bands(t, x, z, w, d, h, tone, turn=0, rich=2):      # long strips of glass, slabs that stand out
    s = Tower(t, x, z, w, d, BANDS, tone, turn, rich); s.walls(0, h, w, d)
    if rich > 1: [s.round_(i * 3.5 - .1, w, d, .75, .22, tone) for i in range(1, int(h / 3.5) + 1)]
    s.house(w * .1, h, 0, w * .5, d * .5, 4); s.vents(h, w, d, 5)
def pointed(t, x, z, w, d, h, tone, turn=0, rich=2):    # steps and a green copper point
    s = Tower(t, x, z, w, d, STONE, tone, turn, rich); y = 0
    for q, k in ((.60, 1), (.80, .80), (1, .60)): s.walls(y, h * q, w * k, d * k); s.cornice(h * q, w * k, d * k, .8) if rich > 1 else s.round_(h * q, w * k, d * k, .8, .3); y = h * q
    a, b = w * .28, d * .28; c = hexa("5c8a7a"); p = h + w * .85
    s.quad([(-a, h, b), (a, h, b), (0, p, 0)], c); s.quad([(a, h, b), (a, h, -b), (0, p, 0)], c); s.quad([(-a, h, -b), (-a, h, b), (0, p, 0)], c); s.mast(0, p - 1.5, 7, .16)
def lantern(t, x, z, w, d, h, tone, turn=0, rich=2):    # our own landmark: a lamp keeper's tower, a glass lantern with a green hood
    s = Tower(t, x, z, w, d, PIERS, tone, turn, rich); s.walls(0, h * .30, w * 1.5, d * 1.3, STONE); s.cornice(h * .30, w * 1.5, d * 1.3); s.walls(h * .30, h * .86, w, d); s.ribs(h * .30, h * .86 + 1.4, w, d, 3.6, .6, 1.0); s.cornice(h * .86, w, d, 1.2)
    a = w * .72; s.walls(h * .86, h, a, a, STONE); s.ribs(h * .86, h, a, a, 4.4, .4, .9); s.cornice(h, a, a, 1.2); q = w * .24; g = q * 2.5
    for p in ((-q, q, q, q), (q, q, q, -q), (-q, -q, -q, q)): s.quad([(p[0], h + 1, p[1]), (p[2], h + 1, p[3]), (p[2], h + g, p[3]), (p[0], h + g, p[1])], (1, .80, .46), .99, [(0, 0), (4, 0), (4, 5), (0, 5)])
    for i in (-1, 1): s.box(i * (q + .3), h, h + g + .4, q + .3, .8, .8, tone)
    s.lathe(0, h + g, 0, [(0, q * 1.65), (.7, q * 1.65), (q * .8, q * 1.05), (q * 1.25, q * .34), (q * 1.55, q * .34), (q * 2.3, 0)], hexa("4f8474"), 10); s.mast(0, h + g + q * 2.1, 7, .14)
def loft(t, x, z, w, d, h, tone, turn=0, rich=2, board=None):     # an old store house with big windows; on its roof a frame with a sign
    s = Tower(t, x, z, w, d, LOFT, tone, turn, rich); s.walls(0, h, w, d); s.cornice(h, w, d, .8)
    if rich > 1: s.ribs(0, h, w, d, 4.2, .35, .7)
    if board:
        hi = 7.0; [s.box(e * w * .4, h, h + 3, 1, .3, .3, (.16, .16, .16)) for e in (-1, -.33, .33, 1)]; s.box(0, h + 2.8, h + 2.8 + hi, 1, w * .98, .3, (.12, .12, .13), faces="flru"); a, b, c, e = board; W = w * .92
        t.face("sign", [s.f(-W / 2, h + 3.1, 1.2), s.f(W / 2, h + 3.1, 1.2), s.f(W / 2, h + 2.5 + hi, 1.2), s.f(-W / 2, h + 2.5 + hi, 1.2)], (.62, .60, .58), 5, uv=[(a, e), (c, e), (c, b), (a, b)])
    else: s.tank(w * .2, h, 0, 1.1)
    s.vents(h, w, d, 3)
def frame(t, x, z, w, d, h, tone, turn=0):    # one that is still being built, with a crane
    s = Tower(t, x, z, w, d, BANDS, tone, turn); g = (.55, .53, .49); y = h * .62; s.walls(0, y, w, d); n = int((h - y) / 3.5)
    for i in range(n + 1): s.box(0, y + i * 3.5, y + i * 3.5 + .4, 0, w, d, g, faces="flrud"); [s.box((e * .5) * (w - .8), y + i * 3.5, y + i * 3.5 + 3.5, d / 2 - .5, .6, .6, g, faces="flr") for e in (-1, -.33, .33, 1)] if i < n else None
    m = w / 2 + 2; c = hexa("d89a28"); top = h + 16
    for e in (-.7, .7): s.box(m + e, 0, top, d / 2 + e * 0, .22, .22, c, faces="flr")
    for i in range(int(top / 2.4)): a, b = (i * 2.4, (i + 1) * 2.4); e = 1 if i % 2 else -1; s.quad([(m - .7 * e, a, d / 2), (m - .7 * e + .16, a, d / 2), (m + .7 * e + .16, b, d / 2), (m + .7 * e, b, d / 2)][::1], c)
    J = 30; s.box(m - J / 2 + 6, top, top + .25, d / 2, J, .25, c); s.box(m - J / 2 + 6, top + 1.5, top + 1.7, d / 2, J, .2, c); s.box(m + 5, top - 2.2, top, d / 2, 2.4, 1.6, (.45, .45, .43)); s.box(m + 1, top - 2, top - .2, d / 2 + .4, 1.4, 1.4, (.8, .82, .8), .97); s.box(m, top, top + 6, d / 2, .24, .24, c)
    for i in range(12): a = m - J + 6 + i * 2.5; s.quad([(a, top + .2, d / 2 + .1), (a + .18, top + .2, d / 2 + .1), (a + 1.4, top + 1.5, d / 2 + .1), (a + 1.2, top + 1.5, d / 2 + .1)], c); s.quad([(a + 1.2, top + 1.5, d / 2 + .1), (a + 1.4, top + 1.5, d / 2 + .1), (a + 2.6, top + .2, d / 2 + .1), (a + 2.4, top + .2, d / 2 + .1)], c)
    s.box(m - J * .55, top - 14, top, d / 2, .08, .08, (.1, .1, .1), faces="f"); s.box(m - J * .55, top - 15, top - 14, d / 2, 1.6, .8, c)
RED, DARK, SAND, LIME, SLATE, ROSE, INK, GREY, OLIVE = [hexa(q) for q in ("7a4434", "54382e", "a08a68", "b8ac94", "4a5a62", "93604a", "343e44", "8c8a84", "6f6a54")]
def street_end(t, board):
    """What one sees at the end of the street: 20 deep in the first row, our lantern tower on the axis, pale ones behind."""
    n = len(t.parts.get(("far", "far"), []))
    # about 120 metres away
    brick(t, -17.5, -84, 15, 16, 25, RED); brick(t, 17, -86, 15, 16, 21, ROSE); loft(t, -18, -106, 16, 18, 29, DARK, .02, 2, None); flats(t, 18, -108, 16, 16, 45, GREY, -.02); brick(t, 17.5, -130, 15, 16, 33, DARK); brick(t, -19, -130, 16, 16, 47, SAND, .02); loft(t, -40, -100, 22, 20, 24, ROSE); loft(t, 42, -100, 22, 20, 30, RED); brick(t, -62, -80, 22, 20, 28, DARK); brick(t, 62, -80, 22, 20, 26, SAND)
    # about 250 metres
    lantern(t, .5, -232, 15, 15, 72, LIME, .05); glass(t, -25, -215, 17, 17, 64, INK, -.10); stone(t, 29, -222, 19, 18, 66, SAND, .10); loft(t, -9, -190, 14, 14, 27, RED, .05, 2, board); bands(t, 15, -186, 13, 14, 34, LIME, -.06); frame(t, -44, -240, 18, 18, 62, GREY, .08); pointed(t, 47, -236, 18, 18, 58, ROSE, -.05); flats(t, -64, -205, 20, 16, 52, LIME, .1); bands(t, 66, -205, 20, 18, 48, SLATE, -.1)
    # about 500 metres: pale, only boxes with windows
    for a in ((glass, -19, -430, 24, 22, 128, SLATE, .14), (stone, 21, -470, 26, 24, 142, LIME, -.08), (pointed, -52, -480, 26, 24, 118, SAND, .1), (bands, 44, -420, 24, 22, 96, GREY, .12), (glass, 68, -470, 26, 24, 134, INK, -.1), (brick, 3, -500, 22, 22, 74, ROSE, 0), (stone, -80, -440, 26, 24, 108, OLIVE, .06), (flats, -38, -400, 20, 18, 78, GREY, -.05), (brick, 92, -430, 28, 22, 86, RED, .05), (bands, -110, -470, 30, 22, 98, GREY, .1)): a[0](t, *a[1:], rich=1)
def other_ends(t):
    """East and west along Harbor St and south of Lantern Av: blocks on, one across the end, and paler ones over it. turn: where the front looks."""
    E, W, N = -math.pi / 2, math.pi / 2, math.pi
    for x in (61.5, 79): (brick if x < 70 else loft)(t, x, -20.2, 16, 16, 22 + x * .06, SAND if x < 70 else RED, 0, 2); (loft if x < 70 else brick)(t, x + 3, 14.2, 16, 16, 15.5 if x < 70 else 20, ROSE if x < 70 else SAND, N, 2)
    for x in (-62.5, -79.5): (loft if x > -70 else brick)(t, x, -20.2, 16.5, 16, 24 if x > -70 else 19, RED if x > -70 else LIME, 0, 2); (brick if x > -70 else flats)(t, x - 4, 14.2, 16.5, 16, 18 if x > -70 else 27, DARK if x > -70 else GREY, N, 2)
    stone(t, 168, -9, 20, 18, 66, LIME, E + .1, 1); flats(t, 150, 18, 18, 16, 46, GREY, E, 1); glass(t, 250, 12, 22, 20, 104, SLATE, E - .1, 1); bands(t, 142, -30, 18, 16, 40, SAND, E, 1); brick(t, 240, -46, 24, 20, 78, ROSE, E, 1)
    pointed(t, -172, -2, 20, 20, 62, ROSE, W - .06, 2); bands(t, -150, 20, 18, 16, 42, LIME, W, 1); glass(t, -248, -26, 22, 20, 98, INK, W + .1, 1); flats(t, -146, -27, 18, 16, 38, OLIVE, W, 1); stone(t, -260, 24, 24, 20, 90, SAND, W, 1)
    stone(t, -6, 138, 22, 18, 62, SAND, N + .05, 2); flats(t, 20, 116, 16, 15, 38, GREY, N, 1); brick(t, -30, 112, 18, 16, 34, DARK, N, 1); glass(t, 28, 205, 22, 20, 96, SLATE, N - .1, 1); bands(t, -34, 200, 20, 18, 74, LIME, N, 1)
def shore(t, board):
    """The same towers across the water, for the pier: x to the right, the bank lies at z = -190. A gap is left where the sun goes down."""
    for i in range(16): x = -190 + i * 25 + R.uniform(-4, 4); (brick if i % 3 else loft)(t, x, -206 - R.uniform(0, 8), R.uniform(17, 24), 16, R.uniform(9, 22), R.choice([RED, ROSE, DARK, SAND, GREY]), 0, 1)
    lantern(t, -24, -250, 15, 15, 74, LIME, .05); glass(t, -52, -240, 18, 18, 66, INK, .1); stone(t, -84, -262, 20, 19, 78, SAND, .1); loft(t, -6, -226, 22, 14, 25, RED, 0, 2, board); bands(t, -112, -250, 20, 18, 52, LIME); frame(t, 6, -268, 18, 18, 56, GREY, .08); flats(t, 74, -240, 20, 16, 50, LIME, -.1); pointed(t, 98, -262, 19, 19, 64, ROSE, -.05); brick(t, 124, -240, 20, 18, 44, DARK); bands(t, -146, -250, 24, 18, 44, SLATE)
    for a in ((glass, -66, -400, 24, 22, 132, SLATE, .14), (stone, -38, -430, 24, 24, 138, LIME, -.08), (pointed, -120, -420, 26, 24, 120, SAND, .1), (bands, -96, -390, 24, 22, 100, GREY, .1), (glass, 120, -420, 26, 24, 120, INK, -.1), (stone, 160, -430, 26, 24, 104, OLIVE, 0), (flats, -10, -390, 20, 18, 84, GREY, -.05), (brick, -170, -380, 28, 22, 80, RED, .05), (bands, 200, -400, 26, 22, 84, GREY, .1), (glass, -210, -430, 28, 22, 110, SLATE, 0)): a[0](t, *a[1:], rich=1)
