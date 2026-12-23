"""House fronts for the street: walls with true window holes, sashes, sills, cornices, shops with doors set back, awnings, fire stairs."""
import json, math, random
from mesh import *
OW, OH, SILL, FLOOR, SHOP = 1.36, 2.1, .72, 3.4, 4.3      # window, its height over the floor, a floor, the shop's height
ROOM_W, ROOM_H = 2.7, 3.0
IMAGES = ["noodles", "tables", "wash", "pawn", "bakery", "books", "lobby", "radio"]
signs = json.load(open("made/signs.json")); R = random.Random(5)
def sign(t, f, name, x, y, z, w, h, back=False, mat="sign"):
    a, b, c, d = signs[name]; t.face(mat, [f(x - w / 2, y - h / 2, z), f(x + w / 2, y - h / 2, z), f(x + w / 2, y + h / 2, z), f(x - w / 2, y + h / 2, z)], (1, 1, 1), 5, uv=[(a, d), (c, d), (c, b), (a, b)])
def glass(t, f, x0, y0, x1, y1, z, room, W, seed, frame=0.0, off=(0, 0), corners=None):
    """A pane that shows a room. room: 0 = a flat upstairs, 1.. = IMAGES. off: the pane's place in the room."""
    q = int(round(f.turn / (math.pi / 2))) % 4; col = ((room + .5) / 16, seed, frame, (q + .5) / 4); p = corners or [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)]
    t.face("glass", [f(*c) for c in p], col, uv=[(c[0] - off[0], c[1] - off[1]) for c in p], uv2=[(W, max(0, -c[2])) for c in p])
def sash(t, f, x, y, z, col, deep=1):
    """Two sashes in a frame; the lower one stands further in."""
    b = lambda cx, cy, w, h, zz, d, fc: t.box("wall", f, (cx, cy, zz), (w, h, d), col, 6, fc)
    b(x - OW / 2 + .04, y + OH / 2, .08, OH, z + .05, .10, "fr"); b(x + OW / 2 - .04, y + OH / 2, .08, OH, z + .05, .10, "fl"); b(x, y + OH - .045, OW - .16, .09, z + .05, .10, "fd"); b(x, y + .05, OW - .16, .10, z + .04, .10, "fu")
    m = y + OH * .50; b(x, m, OW - .16, .07, z + .05, .07, "fud")
    for s in (-1, 1): b(x + s * (OW / 2 - .105), y + OH * .75, .05, OH * .46, z + .035, .05, "fl" if s > 0 else "fr"); b(x + s * (OW / 2 - .105), y + OH * .28, .05, OH * .44, z + .01, .05, "fl" if s > 0 else "fr")
def front(t, f, w, floors, wall, trim, col, tcol, near=True, frame="e6dfcf", g=SHOP, units=None, style=0, coldrooms=False, ac=.12):
    """The wall over the shop. f stands in the middle of the front's foot."""
    H = g + FLOOR * floors; n = max(1, int(w / ROOM_W)); gap = w / n; ch = t.chart(w, H - g, t.fine); st = lambda x, y: (x / w + .5, (y - g) / (H - g))
    def cell(x0, y0, x1, y1): t.face("wall", [f(x0, y0, 0), f(x1, y0, 0), f(x1, y1, 0), f(x0, y1, 0)], col, wall, light=(ch, [st(x0, y0), st(x1, y0), st(x1, y1), st(x0, y1)]))
    xs = [-w / 2 + (i + .5) * gap for i in range(n)]
    for k in range(floors):
        y = g + k * FLOOR; cell(-w / 2, y, w / 2, y + SILL); cell(-w / 2, y + SILL + OH, w / 2, y + FLOOR); a = -w / 2
        for x in xs: cell(a, y + SILL, x - OW / 2, y + SILL + OH); a = x + OW / 2
        cell(a, y + SILL, w / 2, y + SILL + OH)
        for x in xs:
            y0 = y + SILL; y1 = y0 + OH; x0 = x - OW / 2; x1 = x + OW / 2; d = -.22
            for p in ([(x0, y0, d), (x0, y0, 0), (x0, y1, 0), (x0, y1, d)][::-1], [(x1, y0, 0), (x1, y0, d), (x1, y1, d), (x1, y1, 0)][::-1], [(x0, y1, d), (x1, y1, d), (x1, y1, 0), (x0, y1, 0)]): t.face("wall", [f(*q) for q in p], mul(col, .92), wall)
            seed = R.random(); glass(t, f, x0, y0, x1, y1, d, 0, ROOM_W, seed, 0.0 if near else 1.0, (x - ROOM_W / 2, y + .02))
            if near: sash(t, f, x, y0, d, mul(hexa(frame), R.uniform(.86, 1)))
            t.box("wall", f, (x, y0 - .07, .04), (OW + .3, .14, .30), tcol, trim, "fudlr", .02 if near else 0)
            if style == 0: t.box("wall", f, (x, y1 + .14, .03), (OW + .36, .28, .10), tcol, trim, "fudlr", .02 if near else 0)
            elif style == 1:
                t.box("wall", f, (x, y1 + .10, .03), (OW + .24, .20, .08), tcol, trim, "flr"); t.box("wall", f, (x, y1 + .27, .09), (OW + .46, .13, .28), mul(tcol, .97), trim, "fudlr", .03 if near else 0)
                if near: t.box("wall", f, (x, y1 + .15, .07), (.22, .34, .20), tcol, trim, "flrd", .02)
            else: t.box("wall", f, (x, y1 + .13, .02), (OW + .22, .26, .06), mul(col, .80), wall, "flrd")
            if near and R.random() < ac: t.meta.setdefault("aircon", []).append([*f(x, y0 + .02, .10), f.turn])
    cornice(t, f, w, H, trim, tcol, near); t.box("wall", f, (0, H + .95, -.3), (w, .7, .35), mul(col, .95), wall, "fb"); t.box("wall", f, (0, H + 1.34, -.3), (w + .1, .10, .5), tcol, trim, "fbudlr")
    t.box("wall", f, (0, g - .02, .06), (w, .16, .12), tcol, trim, "fudlr"); return xs, gap, H
def cornice(t, f, w, H, trim, col, near):
    prof = [(-.62, 0), (-.62, .06), (-.50, .06), (-.46, .14), (-.10, .16), (0, .30), (.16, .62), (.24, .66), (.42, .70), (.50, .58), (.60, 0)]
    if not near: prof = [(-.50, 0), (-.46, .14), (-.05, .16), (.20, .66), (.45, .70), (.60, 0)]
    c = t.chart(w, 1.8, 4); L = len(prof) - 1
    for i in range(L):
        (y0, z0), (y1, z1) = prof[i:i + 2]; q = [(0, i / L), (1, i / L), (1, (i + 1) / L), (0, (i + 1) / L)]
        t.face("wall", [f(-w / 2 - z0, H + y0, z0), f(w / 2 + z0, H + y0, z0), f(w / 2 + z1, H + y1, z1), f(-w / 2 - z1, H + y1, z1)], col, trim, light=(c, q))
    for s in (-1, 1):       # both ends are shut
        for (y0, z0), (y1, z1) in zip(prof, prof[1:]):
            p = [f(s * (w / 2 + z0), H + y0, z0), f(s * (w / 2), H + y0, -.01), f(s * (w / 2), H + y1, -.01), f(s * (w / 2 + z1), H + y1, z1)]
            if z0 + z1 > .02: t.face("wall", p if s > 0 else p[::-1], mul(col, .9), trim, uv2=None, light=(c, [(.5, .5)] * 4), uv=[(0, 0), (.1, 0), (.1, .1), (0, .1)])
    if near:
        n = int(w / .74)
        for i in range(n):
            x = -w / 2 + (i + .5) * w / n; big = i % 4 == 1
            t.box("wall", f, (x, H - (.22 if big else .06), .28), (.20 if big else .13, .56 if big else .22, .30 if big else .26), mul(col, .97), trim, "flrd", .02)
def awning(t, f, x, w, c1, c2, y=3.12, out=1.35, near=True):
    n = max(2, int(w / .38)); s = w / n; rows = [(y, .16), (y - .20, .60), (y - .46, 1.02), (y - .72, out)]
    if not near: rows = [rows[0], rows[-1]]
    ch = t.chart(w, 1.6, 6); cu = t.chart(w, 1.6, 4)
    for i in range(n):
        a = x - w / 2 + i * s; b = a + s; c = c1 if i % 2 == 0 else c2; e = y - .72
        for j in range(len(rows) - 1):
            (y0, z0), (y1, z1) = rows[j + 1], rows[j]; p = [f(a, y0, z0), f(b, y0, z0), f(b, y1, z1), f(a, y1, z1)]; st = [(i / n, 1 - (j + 1) / 4), ((i + 1) / n, 1 - (j + 1) / 4), ((i + 1) / n, 1 - j / 4), (i / n, 1 - j / 4)]
            t.face("wall", p, c, 14, light=(ch, st)); t.face("wall", p[::-1], mul(c, .75), 14, light=(cu, st[::-1]))
        for p in ([(a, e - .22, out), (b, e - .22, out), (b, e, out), (a, e, out)],): t.face("wall", [f(*q) for q in p], mul(c, .94), 14); t.face("wall", [f(*q) for q in p][::-1], mul(c, .6), 14)
    for s in (-1, 1):
        q = x + s * w / 2; p = [(q, y - .72, .12), (q, y - .72, out), (q, y, .16)]; p = p if s > 0 else p[::-1]
        for r in (p, p[::-1]): t.face("wall", [f(*k) for k in r], mul(c1, .9), 14)
        if near: t.tube("wall", f(q - s * .05, y - .74, .1), f(q - s * .05, y - .74, out - .02), .018, hexa("55565a"), 6, 4)
def shop(t, f, w, name, paint, rooms, near=True, awn=None, order="", lamps=True, tubes=()):
    """order: one letter for each piece: w window, d door, r roller shutter down, p plain wall. rooms: numbers of IMAGES, spread over the front."""
    n = len(order); pw = .42; k = (w - pw) / n; dark = mul(paint, .82); H = 3.2; rn = len(rooms); RW = w / rn; metal = hexa("4c4a46")
    def room_at(x): i = min(int((x + w / 2) / RW), rn - 1); return rooms[i], -w / 2 + i * RW
    def pane(p):    # p: corners in the shop's own frame
        mid = sum(q[0] for q in p) / 4; r, x0 = room_at(mid); glass(t, f, 0, 0, 0, 0, 0, r + 1, RW, .5, 0, (x0, 0), p)
    for i in range(n + 1):     # pillars
        x = -w / 2 + pw / 2 + i * k; t.box("wall", f, (x, 1.68, .04), (pw, 3.36, .28), paint, 6, "flr", .015 if near else 0); t.box("wall", f, (x, .20, .07), (pw + .08, .40, .30), dark, 6, "fulr", .015 if near else 0); t.box("wall", f, (x, 3.22, .08), (pw + .08, .12, .34), paint, 6, "fulrd")
        if near:
            for y0, y1 in ((.58, 1.5), (1.66, 3.0)):   # a sunk field
                a, z = pw / 2 - .09, .181; t.face("wall", [f(x - a, y0, z), f(x + a, y0, z), f(x + a, y1, z), f(x - a, y1, z)], mul(paint, .62), 6); t.face("wall", [f(x - a + .015, y0, z + .001), f(x + a, y0, z + .001), f(x + a, y1 - .015, z + .001), f(x - a + .015, y1 - .015, z + .001)], mul(paint, .93), 6)
    for i, kind in enumerate(order):
        a = -w / 2 + pw + i * k; b = a + k - pw; mid = (a + b) / 2; bw = b - a; bar = lambda x, y, ww, h, z=-.06, d=.10, fc="fudlr": t.box("wall", f, (x, y, z), (ww, h, d), metal, 6, fc)
        if kind == "w":
            t.box("wall", f, (mid, .27, -.02), (bw, .54, .16), dark, 6, "fu", .012 if near else 0); pane([(a, .56, -.08), (b, .56, -.08), (b, H, -.08), (a, H, -.08)])
            if near:
                t.box("wall", f, (mid, .28, .065), (bw - .3, .30, .02), mul(paint, .95), 6, "fudlr"); bar(mid, .57, bw, .07); bar(mid, H - .04, bw, .08); bar(mid, 2.52, bw, .055)
                for x in ((a + .03, b - .03, mid) if bw > 2.4 else (a + .03, b - .03)): bar(x, 1.88, .06, 2.62, fc="flr")
        elif kind == "d":       # the door stands back, with slanted panes beside it
            dw = 1.05; z = -.95; x0, x1 = mid - dw / 2, mid + dw / 2
            t.box("wall", f, ((a + x0) / 2, .27, -.02), (.02, .02, .02), dark, 6, "f")
            for q in ([(a, .5, 0), (x0, .5, z), (x0, H, z), (a, H, 0)], [(x1, .5, z), (b, .5, 0), (b, H, 0), (x1, H, z)]):
                pane(q); low = [(c[0], 0 if c[1] < 1 else .5, c[2]) for c in q]; t.face("wall", [f(*c) for c in low], dark, 6)
            pane([(x0 + .12, .38, z), (x1 - .12, .38, z), (x1 - .12, 2.12, z), (x0 + .12, 2.12, z)]); pane([(x0, 2.32, z), (x1, 2.32, z), (x1, H, z), (x0, H, z)]); wood = mul(paint, .95)
            for q in ((x0 + .06, 1.1, .12, 2.2), (x1 - .06, 1.1, .12, 2.2)): t.box("wall", f, (q[0], q[1], z + .02), (q[2], q[3], .06), wood, 6, "flr")
            t.box("wall", f, (mid, .19, z + .02), (dw - .24, .38, .06), wood, 6, "fu"); t.box("wall", f, (mid, 2.17, z + .02), (dw - .24, .10, .06), wood, 6, "fd"); t.box("wall", f, (mid, 2.27, z + .03), (dw, .10, .10), metal, 6, "fud"); t.box("wall", f, (mid + .30, 1.05, z + .10), (.04, .34, .05), hexa("c8a860"), 6, "fudlr")
            t.face("wall", [f(a, .012, 0), f(b, .012, 0), f(x1, .012, z), f(x0, .012, z)], hexa("8a8478"), 13); t.face("wall", [f(x0, H, z), f(x1, H, z), f(b, H, 0), f(a, H, 0)], hexa("b8b0a0"), 5); t.meta.setdefault("doors", []).append([*f(mid, 3.05, -.45)])
        elif kind == "r":
            t.face("wall", [f(a, 0, -.06), f(b, 0, -.06), f(b, H, -.06), f(a, H, -.06)], hexa("b4b2ac"), 7); t.box("wall", f, (mid, H - .16, .02), (bw, .32, .26), hexa("8c8a84"), 6, "fd")
        else: t.face("wall", [f(a, 0, 0), f(b, 0, 0), f(b, H, 0), f(a, H, 0)], paint, 6)
    t.box("wall", f, (0, 3.235, .0), (w, .11, .26), dark, 6, "fdb")       # the lintel: no gap over the panes
    # the board with the name
    t.box("wall", f, (0, 3.70, .08), (w, .84, .30), dark, 6, "fudlr", .02 if near else 0); sign(t, f, name, 0, 3.70, .238, w - .24, .72); t.box("wall", f, (0, 4.16, .16), (w + .06, .10, .46), paint, 6, "fudlr", .02 if near else 0); t.box("wall", f, (0, 3.30, .12), (w + .02, .06, .38), paint, 6, "fud")
    if lamps and near:
        m = max(2, round(w / 3.2))
        for i in range(m):
            x = -w / 2 + (i + .5) * w / m; q = [(x, 4.30, .12), (x, 4.50, .34), (x, 4.52, .62), (x, 4.36, .80)]
            for p, s in zip(q, q[1:]): t.tube("wall", f(*p), f(*s), .016, hexa("26282a"), 6, 4)
            t.lathe("wall", f.sub(x, 4.16, .82), [(0, .15), (.10, .10), (.17, .035), (.20, 0)], hexa("20383a"), 6, 8); t.lathe("lamp", f.sub(x, 4.17, .82), [(-.03, 0), (.01, .10)], (1, .82, .55, .25), 6, 6); t.meta.setdefault("sign_lamps", []).append([*f(x, 4.12, .82)])
    if awn:
        for x, ww in awn[2]: awning(t, f, x, ww, hexa(awn[0]), hexa(awn[1]), near=near)
    for name2, x, y, ww, hh in tubes: sign(t, f, name2, x, y, -.02, ww, hh)
    t.meta.setdefault("shops", []).append([*f(0, 1.9, .05), f.turn, w, rooms])
def stairs(t, f, floors, first=SHOP + SILL - .35, col="26282a"):
    c = hexa(col); W = 3.5; D = 1.05; b = lambda x, y, z, w, h, d, fc="fbudlr": t.box("wall", f, (x, y, z), (w, h, d), c, 6, fc)
    for k in range(floors):
        y = first + k * FLOOR; b(0, y, .06 + D, W, .10, .05); b(0, y, .10, W, .10, .05); b(-W / 2, y, .6, .05, .10, D); b(W / 2, y, .6, .05, .10, D)
        for i in range(8): b(0, y + .03, .18 + i * .12, W, .025, .05, "fud")
        for h in (.5, 1.0): b(0, y + h, .06 + D, W, .035, .035, "fbud"); b(-W / 2, y + h, .6, .035, .035, D, "lrud"); b(W / 2, y + h, .6, .035, .035, D, "lrud")
        for i in range(12): b(-W / 2 + i * W / 11, y + .5, .06 + D, .022, 1.0, .022, "fblr")
        for s in (-1, 1): t.tube("wall", f(s * (W / 2 - .1), y - .02, 1.05), f(s * (W / 2 - .1), y - .8, .04), .02, c, 6, 4)
        if k < floors - 1:
            s = -1 if k % 2 else 1; a = (s * -1.15, y + .05); z = (s * 1.05, y + FLOOR)
            for q in (.28, .72): t.tube("wall", f(a[0], a[1], q), f(z[0], z[1], q), .035, c, 6, 4)
            for i in range(1, 12): u = i / 12; b(a[0] + (z[0] - a[0]) * u, a[1] + (z[1] - a[1]) * u, .5, .20, .025, .44, "fbud")
            t.tube("wall", f(a[0], a[1] + .85, .74), f(z[0], z[1] + .85, .74), .016, c, 6, 4)
