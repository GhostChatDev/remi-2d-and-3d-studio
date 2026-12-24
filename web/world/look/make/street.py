"""The street corner: writes made/street.glb (all that stands still), made/street.json (lamps, cars, trees ...) and made/street.npz for light.py."""
import json, math, sys, numpy as np
from mesh import *
from facade import *
import facade as F, things as T, tree as TR, towers as TW
P2 = math.pi / 2
SHADE = ("right_row", "right_far", "left_far", "behind", "ends", "quay")
def house(t, x0, x1, z0, z1, floors, wall, col, stone, look, sides):
    """sides: {"s": front to the cross street, "e"/"w": front to the main street}: a dict for shop() each, or None for a bare wall."""
    H = SHOP + FLOOR * floors; t.meta.setdefault("solid", []).append([x0, x1, z0, z1, H + 1.3]); f = {"s": Frame(((x0 + x1) / 2, .15, z1), 0), "e": Frame((x1, .15, (z0 + z1) / 2), P2), "w": Frame((x0, .15, (z0 + z1) / 2), -P2), "n": Frame(((x0 + x1) / 2, .15, z0), math.pi)}; W = {"s": x1 - x0, "n": x1 - x0, "e": z1 - z0, "w": z1 - z0}
    for k in "senw":
        s = sides.get(k)
        if s is None:
            if k == "n" and "n" not in sides: continue
            t.face("wall", [f[k](-W[k] / 2, 0, 0), f[k](W[k] / 2, 0, 0), f[k](W[k] / 2, H + 1.3, 0), f[k](-W[k] / 2, H + 1.3, 0)], mul(col, .9), wall); continue
        s = dict(s); near = s.get("near", True); front(t, f[k], W[k], floors, wall, WALL["stone"], col, stone, near, look.get("frame", "e6dfcf"), style=look.get("style", 0)); shop(t, f[k], W[k], **s)
    t.face("wall", [(x0, H, z1), (x1, H, z1), (x1, H, z0), (x0, H, z0)], (.35, .34, .33), 5)
    if t.chunk in SHADE:       # a plain box throws the shadow of this house, its fine parts need not be drawn a second time
        w = t.chunk; t.chunk = "shade"; a, b, c, d, h = x0 + .1, x1 - .1, z0 + .1, z1 - .1, H + 1.2
        for p in ([(a, 0, d), (b, 0, d), (b, h, d), (a, h, d)], [(b, 0, c), (a, 0, c), (a, h, c), (b, h, c)], [(a, 0, c), (a, 0, d), (a, h, d), (a, h, c)], [(b, 0, d), (b, 0, c), (b, h, c), (b, h, d)], [(a, h, d), (b, h, d), (b, h, c), (a, h, c)]): t.face("shade", p, (1, 1, 1), 5, uv=[(0, 0)] * 4, uv2=[(0, 0)] * 4)
        t.chunk = w
def ground(t):
    xs = [-300, -90, -40, -22, -7.0, -6.2, -4.4, -.2, 4.0, 5.7, 6.5, 22, 40, 90, 300]; zs = [-300, -130, -90, -64, -44, -26, -9, -8.2, -3, 2.2, 3, 14, 40, 60, 300]
    big = t.chart(44, 70, 9); st = lambda x, z: ((x + 22) / 44, (26 - z) / 70 if False else (14 - z) / 58)
    for a, b in zip(xs, xs[1:]):
        for c, d in zip(zs, zs[1:]):
            def damp(x, z): return max(1 if x in (-7.0, 6.5) and not (-9 < z < 3) else 0, 1 if z in (-9, 3) and not (-7 < x < 6.5) else 0)
            p = [(a, 0, d), (b, 0, d), (b, 0, c), (a, 0, c)]; inside = a >= -22 and b <= 22 and c >= -44 and d <= 14
            t.face("ground", p, None, 10, uv=[(q[0] / 4, q[2] / 4) for q in p], light=(big, [st(q[0], q[2]) for q in p]) if inside else None, grade=[(1, damp(q[0], q[2]), 1, 10.5 / 16) for q in p])
    for x0, x1, z0, z1, k in ((-90, -7, -90, -9, (1, 1)), (6.5, 90, -90, -9, (-1, 1)), (-90, -7, 3, 60, (1, -1)), (6.5, 90, 3, 60, (-1, -1))):
        a, b = (max(x0, -36), x1) if x0 < 0 else (x0, min(x1, 36)); c, d = max(z0, -64), min(z1, 24); T.pavement(t, a, b, c, d, [k])
    for a in ((-87.7, -36, -13, -9), (36, 88, -13, -9), (-91.7, -36, 3, 7), (36, 90, 3, 7), (-11, -7, 24, 60), (6.5, 10.4, 24, 60)): T.strip(t, *a)
    for a, b in (((-36, -9), (-87.7, -9)), ((88, -9), (36, -9)), ((-91.7, 3), (-36, 3)), ((36, 3), (90, 3)), ((-7, 24), (-7, 60)), ((6.5, 60), (6.5, 24))): T.kerb(t, [a, b], 0, 6.0)
    r = 2.8; pi = math.pi
    T.kerb(t, [(-7, -64), (-7, -9 - r)] + T.arc(-7 - r, -9 - r, r, 0, pi / 2)[1:] + [(-36, -9)], 0); T.kerb(t, [(36, -9), (6.5 + r, -9)] + T.arc(6.5 + r, -9 - r, r, pi / 2, pi)[1:] + [(6.5, -64)], 0)
    T.kerb(t, [(-36, 3), (-7 - r, 3)] + T.arc(-7 - r, 3 + r, r, -pi / 2, 0)[1:] + [(-7, 24)], 0); T.kerb(t, [(6.5, 24), (6.5, 3 + r)] + T.arc(6.5 + r, 3 + r, r, -pi, -pi / 2)[1:] + [(36, 3)], 0)
    for i in range(9): x = -6.1 + i * 1.42; T.line(t, x, -8.3, x + .62, -5.3); T.line(t, x, -.2, x + .62, 2.8)
    for i in range(8): z = -7.6 + i * 1.2; T.line(t, -10.6, z, -7.7, z + .55); T.line(t, 7.2, z, 10.1, z + .55)
    for s in (-.32, -.06): T.line(t, s, -62, s + .12, -10.2, "c8952e"); T.line(t, s, 4.2, s + .12, 24, "c8952e")
    for s in (-3.12, -2.86): T.line(t, 11.6, s, 36, s + .12, "c8952e"); T.line(t, -36, s, -12.2, s + .12, "c8952e")
    T.line(t, -4.7, -10.3, -.4, -9.9); T.line(t, -.1, 3.5, 4.2, 3.9); T.line(t, 11.0, -8.0, 11.4, -3.2); T.line(t, -11.9, -2.8, -11.5, 2.4)
    for s, d in ((4.3, 1), (-4.8, -1)):
        for i in range(8): z = -13 - i * 6.1; T.line(t, s, z, s + .10, z + 1.0); T.line(t, min(s, s + d * 2.0), z + .45, max(s, s + d * 2.0), z + .55)
    for x, z in ((-6.82, -12.5), (6.32, -12.5), (-10.5, -8.82), (10.5, -8.82), (-6.82, -34), (6.32, -34)):     # drains
        f = Frame((x, .012, z), P2 if abs(x) < 8 else 0); t.face("wall", [f(-.45, 0, .17), f(.45, 0, .17), f(.45, 0, -.17), f(-.45, 0, -.17)], (.03, .03, .03), 6)
        for i in range(9): t.box("wall", f, (-.4 + i * .1, .01, 0), (.045, .02, .34), T.IRON, 6, "fudlr")
def pit(t, x, z, h):       # a tree stands here
    T.stands(t, x, z, .30, h)
    f = Frame((x, .15, z)); t.face("ground", [f(-.6, .012, .6), f(.6, .012, .6), f(.6, .012, -.6), f(-.6, .012, -.6)], (.30, .20, .12, 11.5 / 16), 11)
    for a, b, w, d in ((0, .62, 1.36, .10), (0, -.62, 1.36, .10), (.62, 0, .10, 1.14), (-.62, 0, .10, 1.14)): t.box("wall", f, (a, .015, b), (w, .05, d), (.62, .60, .56), 4, "fbudlr")
    t.meta.setdefault("trees", []).append([x, .15, z, h])
def newsbox(t, x, z, col, turn=0):
    T.stands(t, x, z, .34, 1.2)
    f = Frame((x, .15, z), turn); c = hexa(col); t.box("wall", f, (0, .16, 0), (.38, .32, .32), T.IRON, 6, "fblr"); t.box("wall", f, (0, .72, 0), (.50, .82, .42), c, 6, "fbudlr", .025); t.box("wall", f, (0, .82, .212), (.38, .40, .02), mul(c, .5), 6, "f"); sign(t, f, "poster%d" % R.randrange(6), 0, .82, .225, .30, .34); t.box("wall", f, (0, 1.17, .02), (.52, .08, .46), mul(c, .8), 6, "fbulr", .02)
def meter(t, x, z, turn):
    T.stands(t, x, z, .12, 1.4)
    f = Frame((x, .15, z), turn); t.tube("wall", f(0, 0, 0), f(0, 1.05, 0), .03, T.GREY, 6, 6); t.box("wall", f, (0, 1.18, 0), (.17, .28, .12), hexa("4a5054"), 6, "fblr", .02); t.lathe("wall", f.sub(0, 1.32, 0), [(0, .09), (.06, .07), (.09, 0)], hexa("4a5054"), 6, 8); t.box("wall", f, (0, 1.24, .063), (.11, .09, .01), hexa("b8c4b0"), 6, "f")
def main():
    t = Town(); t.fine = 9
    t.chunk = "ground"; ground(t)
    stone = (.86, .83, .77); red = (.98, .90, .86); W = {"near": True}
    t.chunk = "right_corner"
    house(t, 9.6, 23.4, -25, -12.2, 3, 0, red, stone, dict(style=1, frame="e2dccb"), {"s": dict(name="noodles", paint=hexa("1c4450"), rooms=[0, 1], order="wdww", awn=("2c6a78", "e6dcc2", [(-5.05, 3.0), (1.75, 6.4)]), tubes=[("late", -5.05, 2.0, 1.5, .38), ("open", -1.2, 2.72, .6, .3)]),
                                                                     "w": dict(name="wash", paint=hexa("b8b2a2"), rooms=[2, 2], order="wdw", lamps=False, awn=("96362a", "e8e0cc", [(0, 11.2)]))})
    f = Frame((16.5, .15, -12.2)); stairs(t, f.sub(3.9, 0, 0), 3); sign_hang(t, Frame((9.6, .15, -14.0), -P2), "eat", 5.0, 1.5, .94)
    t.chunk = "right_row"
    house(t, 9.6, 22, -39, -25, 5, 4, (.96, .92, .84), stone, dict(style=1, frame="3a3a36"), {"w": dict(name="hotel", paint=hexa("2c3c2a"), rooms=[6, 6], order="wdw", awn=("3c5a3a", "3c5a3a", [(0, 4.6)]))}); stairs(t, Frame((9.6, .15, -20.6), -P2), 3); sign_hang(t, Frame((9.6, .15, -31), -P2), "hotel_blade", 9.6, 1.1, 6.4)
    house(t, 9.6, 22, -51.5, -39, 4, 2, (1, .95, .9), stone, dict(style=0, frame="d8ceb8"), {"w": dict(name="radio", paint=hexa("6a5420"), rooms=[7, 3], order="wdw", near=False, awn=("a8842c", "ddd2b4", [(0, 9.6)]))}); house(t, 9.6, 22, -62.5, -51.5, 6, 3, (1.0, .96, .9), stone, dict(style=2, frame="d0c8b8"), {"w": dict(name="tools", paint=hexa("28463c"), rooms=[5], order="wdw", near=False)})
    t.chunk = "right_far"
    house(t, 23.4, 38, -28, -12.2, 6, 4, (.90, .90, .92), stone, dict(style=0, frame="303438"), {"s": dict(name="savings", paint=hexa("3a4254"), rooms=[6, 6], order="wdww", near=False)})
    t.chunk = "left_corner"
    house(t, -24.6, -10.1, -25, -12.2, 4, 1, (.98, .92, .82), stone, dict(style=0, frame="4a2c26"), {"s": dict(name="diner", paint=hexa("6a2420"), rooms=[1, 0], order="wwdw", awn=("a43328", "ece2ca", [(-3.6, 6.7), (5.4, 3.0)]), tubes=[("late", -3.6, 2.0, 1.6, .4), ("open", 2.1, 2.72, .6, .3)]),
                                                                       "e": dict(name="pawn", paint=hexa("46304e"), rooms=[3, 3], order="wdr", tubes=[("sale", -4.2, 1.2, .7, .46)])})
    stairs(t, Frame((-14.9, .15, -12.2), 0), 4); sign_hang(t, Frame((-10.1, .15, -13.6), P2), "eat", 5.1, 1.6, 1.0)
    t.chunk = "left_row"
    house(t, -22, -10.1, -38.5, -25, 3, 0, (1.0, .84, .72), stone, dict(style=2), {"e": dict(name="bakery", paint=hexa("7a4a20"), rooms=[4, 4], order="wdw", awn=("b8782c", "efe2c6", [(0, 11.8)]))}); stairs(t, Frame((-10.1, .15, -21.0), P2), 4)
    house(t, -22, -10.1, -51.5, -38.5, 6, 4, (.92, .88, .82), stone, dict(style=1, frame="3c3c3a"), {"e": dict(name="books", paint=hexa("24324e"), rooms=[5, 5], order="wdw", near=False)}); house(t, -22, -10.1, -62.5, -51.5, 4, 3, (1.05, .95, .85), stone, dict(style=0), {"e": dict(name="tools", paint=hexa("28463c"), rooms=[7], order="wdw", near=False)})
    t.chunk = "left_far"; house(t, -40, -24.6, -26, -12.2, 5, 2, (1.1, 1.0, .95), stone, dict(style=0), {"s": dict(name="tools", paint=hexa("28463c"), rooms=[5, 7], order="wdww", near=False)})
    t.chunk = "behind"; t.fine = 3
    house(t, 9.6, 24, 6.2, 22, 0, 3, (1, .95, .88), stone, dict(style=0), {"w": dict(name="books", paint=hexa("24324e"), rooms=[5, 4], order="wdww", near=False), "n": dict(name="bakery", paint=hexa("6a3a20"), rooms=[4, 4], order="wdww", near=False)})
    house(t, 24, 40, 6.2, 22, 3, 4, (.9, .88, .84), stone, dict(style=0), {"n": dict(name="savings", paint=hexa("3a4254"), rooms=[6, 6], order="wdww", near=False)}); house(t, -26, -10.1, 6.2, 22, 2, 0, (1, .9, .84), stone, dict(style=0), {"e": dict(name="radio", paint=hexa("6a5420"), rooms=[7, 3], order="wdww", near=False), "n": dict(name="wash", paint=hexa("8a3a30"), rooms=[2, 2], order="wdww", near=False)})
    t.fine = 7; t.chunk = "right_corner"; quoins(t, 9.6, -12.2, -1, .15 + SHOP, SHOP + 3 * FLOOR, stone); t.chunk = "left_corner"; quoins(t, -10.1, -12.2, 1, .15 + SHOP, SHOP + 4 * FLOOR, stone)
    t.chunk = "roofs"      # what stands on the roofs
    f = Frame((15.2, 15.6, -15.5), .12)
    for x in (-4, -1.4, 1.4, 4): t.tube("wall", f(x, -1.3, 0), f(x, 2.0, 0), .07, T.IRON, 6, 4); t.tube("wall", f(x, -1.3, -2.2), f(x, 2.6, -.1), .05, T.IRON, 6, 4)
    t.box("wall", f, (0, 3.9, 0), (10.4, 4.0, .3), hexa("4a4c4c"), 6); sign(t, f, "sea", 0, 3.9, .16, 10.1, 3.79)
    for x in (-3.4, 0, 3.4): t.tube("wall", f(x, 1.7, .1), f(x, 1.5, 1.1), .025, T.IRON, 6, 4); t.box("wall", f, (x, 1.5, 1.15), (.5, .1, .2), T.IRON, 6)
    for x, z, h in ((-15.5, -17, 19.2), (12.5, -33, 22.6)):
        g = Frame((x, h, z)); [t.tube("wall", g(a, -1.6, b), g(a * .9, 1.3, b * .9), .07, T.IRON, 6, 4) for a in (-1.1, 1.1) for b in (-1.1, 1.1)]; t.lathe("wall", g.sub(0, 1.3, 0), [(0, 0), (.02, 1.55), (3.0, 1.45), (3.05, 1.65), (4.1, .1), (4.3, 0)], hexa("8a7058"), 8, 14)
        for y in (1.7, 2.4, 3.1, 3.9): t.lathe("wall", g.sub(0, y, 0), [(0, 1.56), (.05, 1.56)], T.IRON, 6, 14)
    for x, z, h, w in ((20, -18, 14.9, 2.4), (-20.5, -16, 18.2, 2.6), (13, -44, 18.4, 2.2)): t.box("wall", Frame((x, h, z)), (0, .9, 0), (w, 2.4, w * 1.3), (.8, .72, .66), 3, "fblru")
    for x, z, h in ((11.3, -13.6, 15.9), (-11.9, -14, 19.3), (-12.4, -30, 15.9)): t.tube("wall", (x, h - 1.2, z), (x, h + 2.4, z), .022, T.GREY, 6, 4); [t.tube("wall", (x - .5 + .1 * i, h + 2.2 - i * .28, z), (x + .5 - .1 * i, h + 2.2 - i * .28, z), .010, T.GREY, 6, 3) for i in range(4)]
    t.chunk = "things"; t.fine = 8
    T.mast(t, 7.3, -10.0, -P2, 6.2, [(3.2, 0), (6.0, 0)], ("street_b", "street_a"), 0, (0, -P2)); T.mast(t, -7.9, 3.9, P2, 5.4, [(5.2, math.pi)], ("street_b", "street_a"), 0, (P2, math.pi)); T.mast(t, -7.9, -10.0, 0, 5.4, [(3.0, P2), (5.2, P2)], None, 2, (0, P2)); T.mast(t, 7.3, 3.9, math.pi, 5.4, [(5.2, -P2)], None, 2, (-P2, math.pi))
    for x, z, a in ((-7.65, -18.5, P2), (7.15, -22.5, -P2), (-7.65, -34, P2), (7.15, -38, -P2), (-7.65, -50, P2), (13.6, -9.65, 0), (-15.2, -9.65, 0), (27, -9.65, 0), (-29, -9.65, 0), (-13, 3.65, math.pi), (12.5, 3.65, math.pi)): T.lamp_post(t, x, z, a)
    for z, b in ((-12.4, 1), (-32, 0), (-54, 0)): T.pole(t, -8.6, z, 10.4, b)
    for i in (-.45, -.2, .2, .45):
        x = -8.6 + i * 2.6; T.wire(t, (x, 9.85, -12.3), (x, 9.85, -31.9), .5); T.wire(t, (x, 9.85, -31.9), (x, 9.85, -53.9), .5); T.wire(t, (x, 9.85, -12.3), (x - .3, 10.2, 24), .9) if abs(i) > .3 else None
    T.wire(t, (-8.6, 8.9, -12.3), (9.6, 12.4, -13), .9, .02); T.wire(t, (-8.6, 8.9, -31.9), (9.6, 11, -28), .8, .02); T.wire(t, (-8.6, 8.8, -12.3), (-14, 9.2, -12.2), .3)
    for x, z, h in ((11.6, -10.0, 6.0), (20.4, -10.0, 6.6), (7.5, -28.5, 6.2), (7.5, -43, 6.4), (-8.0, -26.5, 6.4), (-8.0, -42, 6.8), (-19.5, -10.0, 6.4), (-8.0, -57, 6.6)): pit(t, x, z, h)
    T.hydrant(t, -10.0, -9.75, .4); T.hydrant(t, 7.35, -30.2, -1.2); T.easel(t, 13.6, -10.9, .15, "soups")
    newsbox(t, 7.2, -12.7, "8a2c22", math.pi / 2); newsbox(t, 7.2, -13.3, "2a4e70", math.pi / 2); newsbox(t, 7.2, -13.9, "96782c", math.pi / 2)      # not behind the crossing: people have to get through
    for x, z, a in ((7.05, -15.5, P2), (7.05, -19.5, P2), (7.05, -25.5, P2), (7.05, -31.5, P2), (-7.55, -15.8, -P2), (-7.55, -22, -P2), (-7.55, -29, -P2), (-13, -9.55, 0), (16.6, -9.55, 0), (23, -9.55, 0)): meter(t, x, z, a)
    T.stands(t, -10.9, -9.9, .12, 2.6); f = Frame((-10.9, .15, -9.9)); t.tube("wall", f(0, 0, 0), f(0, 2.6, 0), .025, T.GREY, 6, 6); sign(t, f, "no_park", 0, 2.3, .03, .36, .6); t.box("wall", f, (0, 2.3, 0), (.36, .6, .02), T.GREY, 6, "b")
    f = Frame((-10.1, .15, -13.5), P2)
    for i, x in enumerate((-24.2, -24.95)): pass
    t.chunk = "rail"; t.fine = 3; T.rail(t, -65.0, (-30, -19, -7.8, 7.3, 19, 30))
    t.chunk = "far"; TW.street_end(t, signs["sea"]); ends(t, stone)
    t.chunk = "trees"; t.fine = 5; [TR.tree(t, x, y, z, h * 1.05, 20 + i) for i, (x, y, z, h) in enumerate(t.meta["trees"])]
    t.chunk = "things_ends"; t.fine = 4; n = len(t.meta["trees"]); [T.lamp_post(t, x, z, a) for x, z, a in ((7.15, 6.7, -P2), (-7.65, 6.2, P2), (7.15, 21, -P2), (-7.65, 26, P2), (7.15, 38, -P2), (-7.65, 44, P2), (7.15, 54, -P2), (41, -9.65, 0), (-43, -9.65, 0), (55, 3.65, math.pi), (-57, 3.65, math.pi), (70, -9.65, 0), (-73, -9.65, 0), (29, 3.65, math.pi), (-29, 3.65, math.pi))]
    [pit(t, x, z, h) for x, z, h in ((7.5, 13.5, 6.0), (-8.0, 17.5, 6.4), (7.5, 30, 6.6), (-8.0, 35, 6.2), (47, -10, 6.4), (-35, -10, 6.2), (36, 4.6, 6.2), (-37, 4.6, 6.6))]
    t.chunk = "trees_ends"; t.fine = 3; [TR.tree(t, x, y, z, h * 1.05, 40 + i) for i, (x, y, z, h) in enumerate(t.meta["trees"][n:])]
    q = 2 * P2; t.meta["cars"] = [[3.0, 0, -14.6, 0, "sedan", "1f3f74", 1], [-3.4, 0, -4.0, P2 + .03, "sedan", "1b1d20", 1], [5.35, 0, -20.4, 0, "wagon", "8c8a82", 0], [5.35, 0, -26.6, 0, "sedan", "6e1c18", 0], [5.35, 0, -38.6, 0, "van", "dcd8cc", 0], [5.35, 0, -45, 0, "sedan", "3c4a5c", 0],
        [-5.85, 0, -17.6, q, "sedan", "b8a47c", 0], [-5.85, 0, -24.0, q, "van", "2f5a50", 0], [-5.85, 0, -30.4, q, "sedan", "a8aaa8", 0], [-5.85, 0, -43, q, "wagon", "34463c", 0], [-2.6, 0, -37, q, "cab", "d9a528", 1], [2.0, 0, -50, 0, "sedan", "8a8c90", 1],
        [17.2, 0, -7.85, P2, "cab", "d9a528", 0], [23.8, 0, -7.85, P2, "wagon", "4a1c1c", 0], [-15.6, 0, -7.85, P2, "wagon", "6c7a80", 0], [-22, 0, -7.85, P2, "sedan", "7c2a22", 0],
        [45.5, 0, -7.85, P2, "van", "c8c0ac", 0], [-38, 0, 1.85, -P2, "wagon", "3a4a5a", 0], [-5.85, 0, 25, q, "sedan", "5a5c58", 0], [5.35, 0, 33, 0, "wagon", "7a3a24", 0], [2.6, 0, 27, 0, "sedan", "2a4a44", 1], [-30, 0, -4.6, -P2, "cab", "d9a528", 1]]
    props(t); field(t); t.meta["car_light"] = [t.probe((c[0], 1.75, c[2])) for c in t.meta["cars"]]; t.meta["people_light"] = [t.probe((p[0], p[1] + 1.95, p[2])) for p in PEOPLE]; t.meta["people"] = [list(p) for p in PEOPLE]; save(t, "street", 2048)
def field(t, step=2.0, high=1.45):
    """How light it is at a man's chest, every two metres over road and pavement: for all that moves. Written to made/street.json as light_field."""
    x0, z0, nx, nz = -96.0, -72.0, 97, 70; rows = []
    for k in range(nz):
        for i in range(nx): x, z = x0 + i * step, z0 + k * step; rows.append(t.probe((x + .013, high, z + .017)) if (-9.6 <= x <= 9.2 or -11.8 <= z <= 5.8) else -1)
    t.meta["light_field"] = dict(x=x0, z=z0, step=step, wide=nx, deep=nz, dots=rows)
# who stands where: x, height over the ground, z, turn, who, what, at which part of the step
PEOPLE = [(1.4, 0, 4.0, 0, "hero", "walk", .12), (8.75, .15, -13.2, math.pi - .1, "nadia", "walk", .30), (12.95, .15, -9.95, math.pi / 2 + .15, "lia", "talk", .25), (12.15, .15, -9.85, -math.pi / 2 + .1, "teo", "listen", .10), (3.9, 0, -6.9, math.pi / 2, "mira", "walk", .62), (-9.4, .15, -10.9, 2.5, "bruno", "idle", .30), (8.5, .15, -20.5, .1, "haru", "walk", .85), (-8.55, .15, -14.55, math.pi + .05, "emil", "walk", .45)]
def props(t):
    a = np.load("made/props.npz"); g = lambda n: {k: a[f"{n}|{k}"] for k in "PNUI"}; t.chunk = "props"; wide = dict(box_a=.45, box_b=.62, can=.34, carton=.32, crate=.42, bag=.40, planter=.55, table=.42, chair=.30); put = lambda n, x, z, turn=0, y=.15, k=1.0, col=(1, 1, 1): (T.stands(t, x, z, wide[n] * k, 1) if n in wide else None, t.shape("prop", g(n), Frame((x, y, z), turn), col, k))
    put("box_b", -11.9, -11.6, 0, k=1.1); put("box_a", 9.25, -16.4, -P2); put("can", 7.4, -17.0, .3); put("can", 14.9, -9.9, 1.2); put("carton", -9.6, -17.2, .5); put("carton", -9.5, -17.9, 1.4, k=.8); put("crate", 9.1, -23.2, .1)
    for x, z, r in ((-9.4, -16.4, .4), (-9.0, -16.0, 2.0), (-9.6, -15.7, 3.1), (7.3, -21.0, 1.0), (7.6, -21.6, 2.6), (7.2, -21.9, .2), (19.0, -10.2, 1.7), (18.5, -10.1, .2)): put("bag", x, z, r, k=1.3)
    for x in (11.9, 15.0, 18.4): put("planter", x, -11.75, 0); [put("plant", x + e, -11.75, e * 9, .52, 1.6) for e in (-.25, .05, .28)]
    for x, z, r in ((16.2, -10.9, 0), (18.9, -11.0, .5)): put("table", x, z, r); put("chair", x - .62, z + .05, P2 + r); put("chair", x + .62, z - .08, -P2 + r * .5)
    for x, z in ((2.3, -2.4), (-3.2, -13.0), (2.2, -28), (-2.9, 6.0), (13.0, -4.3)): put("cover", x, z, x, -.052)
    for q in t.meta.get("aircon", []):          # a box that hangs in the window
        f = Frame(q[:3], q[3]); c = mul((.84, .82, .76), R.uniform(.75, 1)); b = lambda *a, **k: t.box("wall", f, *a, **k); b((0, .22, .16), (.66, .42, .52), c, 6, "flrud", .02); b((0, .22, .425), (.54, .30, .01), (.10, .10, .10), 6, "f"); [b((0, .10 + i * .05, .432), (.54, .018, .012), mul(c, .8), 6, "fu") for i in range(6)]; b((0, -.03, .20), (.05, .05, .4), T.IRON, 6, "flrd")
def sign_hang(t, f, name, y, w, h):     # a board that stands out from the wall, to be read from both sides
    t.box("wall", f, (0, y, w / 2 + .18), (.16, h, w), hexa("24201e"), 6, "fud")
    for s in (-1, 1): g = f.sub(s * .082, 0, w / 2 + .18, s * P2); sign(t, g, name, 0, y, 0, w, h)
    for e in (-1, 1): t.tube("wall", f(0, y + e * h * .42, 0), f(0, y + e * h * .42, .2), .03, T.IRON, 6, 4)
    t.meta.setdefault("hangs", []).append([*f(0, y, w / 2 + .18), f.turn, w, h, name])
def ends(t, stone):
    """The other three ways out of the crossing: house rows, a house across the end of each, towers over it. From no place on the crossing may one see where the world stops."""
    t.chunk = "ends"; t.fine = 1.2; S = lambda name, paint, rooms, order="wdww", **k: dict(name=name, paint=hexa(paint), rooms=rooms, order=order, near=False, lamps=False, **k)
    # Lantern Av to the south: two houses on each side, one across
    house(t, 9.6, 24, 22, 40, 2, 1, (.98, .92, .82), stone, dict(style=0), {"w": S("bakery", "7a4a20", [4, 4]), "n": None}); house(t, 9.6, 24, 40, 60, 3, 0, (1, .88, .8), stone, dict(style=1), {"w": S("tools", "28463c", [5, 7], "wwdww"), "n": None})
    house(t, -26, -10.1, 22, 41, 3, 3, (1, .95, .88), stone, dict(style=1), {"e": S("hotel", "2c3c2a", [6, 6]), "n": None}); house(t, -26, -10.1, 41, 60, 2, 2, (1.05, .98, .92), stone, dict(style=2), {"e": S("pawn", "46304e", [3, 3], "wwdww")})
    house(t, -26, 24, 70, 84, 4, 0, (1, .9, .82), stone, dict(style=1), {"n": S("savings", "3a4254", [6, 1, 5, 6], "wwdwwwwdww", awn=("3c5a3a", "e6dcc2", [(-9, 9), (9, 9)]))}); T.strip(t, -26, 24, 66, 70)
    # Harbor St, one more house on each side
    house(t, 38, 53, -27, -12.2, 4, 0, (1, .86, .76), stone, dict(style=2), {"s": S("bakery", "6a3a20", [4, 0])}); house(t, 40, 56, 6.2, 22, 2, 1, (.96, .92, .84), stone, dict(style=0), {"n": S("radio", "6a5420", [7, 3])})
    house(t, -54, -40, -27, -12.2, 3, 4, (.96, .92, .84), stone, dict(style=1), {"s": S("books", "24324e", [5, 5])}); house(t, -42, -26, 6.2, 22, 3, 3, (1, .95, .88), stone, dict(style=1), {"n": S("diner", "6a2420", [1, 0])}); house(t, -58, -42, 6.2, 22, 2, 0, (1, .88, .8), stone, dict(style=0), {"n": S("tools", "28463c", [7, 5])})
    house(t, 100, 114, -23, 17, 5, 4, (1.05, 1.0, .92), stone, dict(style=1, frame="3a3a36"), {"w": S("savings", "3a4254", [6, 4, 5, 6], "wwdwwwwdww", awn=("8a3a2c", "e6dcc2", [(-9, 8), (9, 8)]))}); T.strip(t, 96, 100, -23, 17)
    house(t, -114, -100, -23, 17, 4, 1, (1, .94, .84), stone, dict(style=0), {"e": S("books", "24324e", [5, 7, 1, 5], "wwdwwwwdww", awn=("2c5a50", "e6dcc2", [(-9, 8), (9, 8)]))}); T.strip(t, -100, -96, -23, 17)
    # a tea merchant's old board on the bare wall over the bakery
    f = Frame((23.94, 0, 14.1), -P2); t.box("wall", f, (0, 10.9, .0), (12.8, 1.6, .12), hexa("2c2620"), 8, "fud"); sign(t, f, "quay4", 0, 10.9, .07, 12.2, 1.144)
    t.chunk = "far"; TW.other_ends(t)
def quoins(t, x, z, s, y0, y1, col):
    n = int((y1 - y0) / .56)
    for i in range(n): a, b = (.62, .40) if i % 2 else (.40, .62); t.box("wall", Frame((x - s * (a / 2 - .05), y0 + (i + .5) * .56, z - b / 2 + .05)), (0, 0, 0), (a, .53, b), mul(col, R.uniform(.9, 1)), 4, "flr", .02)
def save(t, name, size):
    t.meta["light_size"] = size
    print("used rows", t.pack(size), "of", size, "charts", len(t.charts)); a = t.arrays(); write_glb(f"made/{name}.glb", {k: v for k, v in a.items() if k[1] != "probe"})
    for k in ("car_light", "people_light"): t.meta[k] = [[t.spots[i][0] + t.spots[i][2] // 2, t.spots[i][1] + t.spots[i][3] // 2] for i in t.meta.get(k, [])]
    if "light_field" in t.meta: q = t.meta["light_field"]; q["dots"] = [t.spots[i][1] * size + t.spots[i][0] if i >= 0 else -1 for i in q["dots"]]
    json.dump(t.meta, open(f"made/{name}.json", "w"))
    flat = {f"{c}|{m}|{k}": v for (c, m), d in a.items() for k, v in d.items() if k in "PNUVCI"}; np.savez(f"made/{name}.npz", **flat); np.save(f"made/{name}_spots.npy", np.array(t.spots)); tri = {}
    for (c, m), d in a.items(): tri[c] = tri.get(c, 0) + len(d["I"]) // 3
    print("triangles", sum(tri.values()), tri); print("surfaces", len(a))
if __name__ == "__main__": main()
