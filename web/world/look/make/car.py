"""Our own cars, no maker's shape: a smooth clay body as a formula, cut into sheets with true gaps, glass, lamps with depth, seats and a wheel inside.
   python3 make/car.py    writes made/car_<kind>.glb. Front is -Z, metres. No picture is needed.
   COLOR = own colour, alpha 1 = painted in the car's colour. UV = place on made/signs.png (plates) or (-1, how open to the sky). UV2 = roughness, metal; 2 = head lamp, 3 = tail lamp, 4 = turn lamp."""
import json, math, sys, numpy as np, shapely, bpy
from shapely.geometry import Polygon, Point, box as rect
from shapely.ops import unary_union
from shapely import affinity
from scipy.interpolate import PchipInterpolator as Soft
from mesh import write_glb, hexa
signs = json.load(open("made/signs.json"))
PAINT = (1, 1, 1, 1); BLACK = (.045, .045, .05, 0); RUBBER = (.06, .06, .062, 0); CHROME = (.78, .78, .76, 0); DARK = (.02, .02, .022, 0); SEAT = (.20, .17, .15, 0); TRIM = (.12, .12, .125, 0)
def curve(pts): p = np.array(pts, float); return Soft(p[:, 0], p[:, 1:], extrapolate=True)
KINDS = dict(
    sedan=dict(L=2.36, W=.915, n=3.4, m=6.5, wheels=(-1.42, 1.38), wr=.325, wide=.21,
        top=[(-2.4, .74), (-2.1, .79), (-1.5, .865), (-.9, .92), (0, .95), (1.2, .975), (1.9, .97), (2.4, .90)], low=[(-2.4, .23), (-1.9, .20), (0, .20), (1.9, .23), (2.4, .29)],
        base=[(0, 0, -1.04, .925), (.6, .44, -1.0, .925), (1, .70, -.87, .93), (1.25, .785, -.70, .945), (1.9, .81, .10, .955), (2.5, .80, .92, .965), (2.8, .765, 1.24, .97), (3.15, .64, 1.52, .972), (4, 0, 1.66, .965)],
        roof=[(0, 0, -.27, 1.40), (.6, .38, -.24, 1.392), (1, .51, -.16, 1.375), (1.25, .565, -.02, 1.365), (1.9, .585, .36, 1.372), (2.5, .575, .76, 1.36), (2.8, .545, .92, 1.345), (3.15, .42, 1.03, 1.345), (4, 0, 1.08, 1.36)],
        doors=(-.80, .20, 1.08), hood=-1.10, trunk=1.70, side=[(1.36, 1.90), (1.99, 2.60)], rear=(3.24, .08, .93), screen=.93, crown=.050),
    wagon=dict(L=2.38, W=.935, n=4.2, m=8, wheels=(-1.44, 1.36), wr=.365, wide=.235,
        top=[(-2.4, .90), (-2.1, .97), (-1.5, 1.01), (-.9, 1.05), (0, 1.075), (1.2, 1.09), (1.9, 1.09), (2.4, 1.06)], low=[(-2.4, .34), (-1.9, .30), (0, .30), (1.9, .32), (2.4, .38)],
        base=[(0, 0, -1.12, 1.05), (.6, .46, -1.09, 1.05), (1, .72, -.98, 1.055), (1.25, .81, -.80, 1.065), (1.9, .835, .05, 1.08), (2.5, .83, .95, 1.09), (2.9, .82, 1.90, 1.09), (3.15, .72, 2.18, 1.09), (4, 0, 2.27, 1.08)],
        roof=[(0, 0, -.42, 1.70), (.6, .42, -.39, 1.695), (1, .57, -.31, 1.68), (1.25, .64, -.18, 1.67), (1.9, .665, .32, 1.685), (2.5, .66, .95, 1.685), (2.9, .65, 1.72, 1.67), (3.15, .56, 1.94, 1.665), (4, 0, 2.00, 1.675)],
        doors=(-.86, .14, 1.04), hood=-1.18, trunk=2.6, side=[(1.36, 1.92), (2.01, 2.50), (2.60, 2.93)], rear=(3.24, .10, .92), screen=.93, crown=.045),
    van=dict(L=2.48, W=.95, n=11, m=24, wheels=(-1.62, 1.46), wr=.345, wide=.22, bulge=.010,
        dq=[(0, .034, 0), (.10, .014, .10), (.30, .002, .30), (.50, 0, .50), (.66, .002, .665), (.72, .004, .72), (.85, .010, .855), (.94, .016, .955), (1, .026, 1)],
        top=[(-2.5, .94), (-2.2, 1.01), (-1.7, 1.09), (-.9, 1.12), (0, 1.12), (1.2, 1.12), (1.9, 1.12), (2.5, 1.12)], low=[(-2.5, .30), (-1.9, .26), (0, .26), (1.9, .28), (2.5, .34)],
        base=[(0, 0, -1.84, 1.07), (.6, .56, -1.81, 1.075), (1, .81, -1.72, 1.09), (1.25, .905, -1.54, 1.11), (1.9, .922, -.45, 1.12), (2.5, .922, .9, 1.12), (2.9, .920, 2.18, 1.12), (3.02, .895, 2.36, 1.12), (3.15, .82, 2.41, 1.12), (4, 0, 2.435, 1.12)],
        roof=[(0, 0, -1.00, 2.13), (.6, .55, -.98, 2.125), (1, .73, -.89, 2.115), (1.25, .805, -.74, 2.11), (1.9, .838, -.25, 2.125), (2.5, .845, .9, 2.125), (2.9, .843, 2.12, 2.12), (3.02, .82, 2.29, 2.115), (3.15, .75, 2.34, 2.115), (4, 0, 2.365, 2.115)],
        doors=(-1.46, -.42, .95), hood=-1.92, trunk=2.7, side=[(1.36, 1.86)], rear=(3.30, .22, .82), screen=.93, crown=.04))
class Car:
    def __init__(s, k, fine=True):
        s.fine = fine; s.k = k; s.out = {"body": [], "glass": []}; s.top = curve(k["top"]); s.low = curve(k["low"]); s.base = curve(k["base"]); s.roof = curve(k["roof"])
        t = np.linspace(0, 1, 4001); u = np.sin(t * math.pi / 2); x = np.where(t < .5, k["W"] * (t * 2) ** .8, k["W"]); q = []       # the plan of the lower body, half of it, from the front's middle to the back's
        for i in range(4001):
            f = i / 4000 * math.pi; cx, cz = math.sin(f), -math.cos(f); r = (abs(cx / k["W"]) ** k["n"] + abs(cz / k["L"]) ** k["m"]) ** (-1 / 3.0)
            lo, hi = 0, 4.0        # along the ray: |x/W|^n + |z/L|^m = 1
            for _ in range(40):
                mid = (lo + hi) / 2
                if abs(cx * mid / k["W"]) ** k["n"] + abs(cz * mid / k["L"]) ** k["m"] > 1: hi = mid
                else: lo = mid
            q.append((cx * lo, cz * lo))
        q = np.array(q); a = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]; s.A = a[-1]; s.px = Soft(a, q[:, 0]); s.pz = Soft(a, q[:, 1]); s.za = lambda z: float(np.interp(z, q[:, 1], a))
        s.dq = curve(k.get("dq") or [(0, .060, 0), (.10, .026, .10), (.30, .005, .30), (.50, 0, .50), (.66, .006, .665), (.72, .016, .72), (.85, .036, .855), (.94, .062, .955), (1, .115, 1)])
    # surfaces: a function of two numbers each
    def band(s, a, y):       # a: way round the car from the front's middle, y: height as drawn (.2 to .96)
        h = np.clip((y - .2) / .76, 0, 1); d, g = s.dq(h); x, z = s.px(a), s.pz(a); e = 1e-3; tx, tz = s.px(a + e) - s.px(a - e), s.pz(a + e) - s.pz(a - e); l = math.hypot(tx, tz); nx, nz = tz / l, -tx / l; lo = s.low(z)[0]; hi = s.top(z)[0]
        return np.array([x - nx * d * min(1, max(x, 0) / .25 + .55), lo + g * (hi - lo), z - nz * d])
    def cabin(s, t, v):      # t: way round (0 middle of the screen, 4 middle of the rear window), v: .4 = the roof's edge, on to .5 round the edge
        v = v / .4; b, r = s.base(t), s.roof(t); e = 1e-3; q = s.base(t + e) - s.base(t - e); l = math.hypot(q[0], q[1]) or 1; n = np.array([q[1] / l, 0, -q[0] / l]) if t < 3.999 else np.array([0, 0, 1.]); n = np.array([0, 0, -1.]) if t < .001 else n
        w = min(v, 1); p = np.array([b[0] + (r[0] - b[0]) * w, b[2] + (r[2] - b[2]) * w, b[1] + (r[1] - b[1]) * w]) + n * s.k.get('bulge', .034) * 4 * w * (1 - w)
        if v > 1: f = (v - 1) / .25 * math.pi / 2; p = p - n * .070 * (1 - math.cos(f)) * min(1, abs(p[0]) / .1 + .4) + np.array([0, .020 * math.sin(f), 0]) - n * .020 * math.sin(f)
        return p
    def deck(s, a, u):       # hood and boot: from edge to edge of the band
        e = s.band(a, .96); w = min(1, (s.k["L"] - abs(e[2])) / .55); return np.array([e[0] * u, e[1] + s.k["crown"] * (1 - abs(u) ** 2.2) * w * w * (3 - 2 * w), e[2]])
    def lid(s, t, u): e = s.cabin(t, .5); return np.array([e[0] * u, e[1] + .026 * (1 - abs(u) ** 2.2) * min(1, max(e[0], 0) / .45) ** 1.5, e[2]])
    def normal(s, f, a, b):
        e = 2e-3; p = f(a + e, b) - f(a - e, b); q = f(a, b + e) - f(a, b - e); n = np.cross(p, q); l = np.linalg.norm(n)
        if l < 1e-12: return None
        n = n / l; return n
    def add(s, part, p, n, c, r, m, uv=(-1, 1), both=True):       # one triangle or quad, and its mirror
        for k in ((1, -1) if both else (1,)):
            q = np.array(p, float) * (k, 1, 1); nn = np.array(n, float) * (k, 1, 1); g = np.cross(q[1] - q[0], q[2] - q[0]); u = [uv] * len(q) if not isinstance(uv[0], (tuple, list)) else list(uv)
            if g @ nn.mean(0) < 0: q = q[::-1]; nn = nn[::-1]; u = u[::-1]
            s.out[part].append((q, nn, c, (r, m), u))
    def sheet(s, f, poly, us, vs, c=PAINT, r=.28, m=.0, part="body", back=0.0, rim=0.0, rimc=DARK, gap=.0035, up=None, both=True):
        """A piece of a surface: poly in the surface's own numbers, cut along the grid us, vs. rim: its edges go in by so much."""
        if not s.fine: rim = 0; gap = 0; us = us[::2]; vs = vs[::2] if len(vs) > 4 else vs
        if gap: poly = poly.buffer(-gap, join_style="mitre")
        memo = {}
        def at(a, b):
            k = (round(a, 5), round(b, 5))
            if k not in memo:
                n = s.normal(f, *k); n = np.array([0, 1., 0]) if n is None else n; p = f(*k); n = n * (1 if (up(p, n) if up else n @ (p - [0, .55, 0]) > 0) else -1); memo[k] = (p - n * back, n)
            return memo[k]
        for g in (poly.geoms if hasattr(poly, "geoms") else [poly]):
            if g.is_empty: continue
            x0, y0, x1, y1 = g.bounds; U = [x0] + [q for q in us if x0 < q < x1] + [x1]; V = [y0] + [q for q in vs if y0 < q < y1] + [y1]
            for a0, a1 in zip(U, U[1:]):
                for b0, b1 in zip(V, V[1:]):
                    cell = rect(a0, b0, a1, b1); w = g.intersection(cell)
                    if w.area < 1e-7: continue
                    if w.area > cell.area * .99999: q = [at(a0, b0), at(a1, b0), at(a1, b1), at(a0, b1)]; s.add(part, [p for p, _ in q], [n for _, n in q], c, r, m, both=both); continue
                    for t in shapely.constrained_delaunay_triangles(w).geoms:
                        if t.area > 1e-9: q = [at(*p) for p in t.exterior.coords[:3]]; s.add(part, [p for p, _ in q], [n for _, n in q], c, r, m, both=both)
            if rim:
                for ring in [g.exterior, *g.interiors]:
                    pts = []; co = list(ring.coords)
                    for a, b in zip(co, co[1:]):
                        cut = [0] + sorted({t for q in us if (q - a[0]) * (q - b[0]) < 0 for t in [(q - a[0]) / (b[0] - a[0])]} | {t for q in vs if (q - a[1]) * (q - b[1]) < 0 for t in [(q - a[1]) / (b[1] - a[1])]}); pts += [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for t in cut]
                    for a, b in zip(pts, pts[1:] + pts[:1]):
                        (p, n), (q, o) = at(*a), at(*b); side = np.cross(q - p, n); l = np.linalg.norm(side)
                        if l < 1e-9 or p[0] * q[0] < 0: continue
                        side = side / l * (1 if g.exterior.is_ccw == (ring is g.exterior) or True else -1); s.add(part, [p, q, q - o * rim, p - n * rim], [n * .5 + side * .3, o * .5 + side * .3, o * .3 + side, n * .3 + side], rimc, .8, 0, both=both); s.add(part, [p, q, q - o * rim, p - n * rim], [n * .5 - side * .3, o * .5 - side * .3, o * .3 - side, n * .3 - side], rimc, .8, 0, both=both) if ring is not g.exterior else None
    def box(s, mid, size, c, r=.6, m=0, both=True, cut=.0, turn=(0, 0, 0)):
        from mathutils import Euler
        cut = cut if s.fine else 0; R = np.array(Euler(turn).to_matrix()); h = np.array(size) / 2; k = min(cut, *(h * .9)) if cut else 0
        for ax in range(3):
            a, b = [i for i in range(3) if i != ax]; G = lambda q: [-h[q], -h[q] + k, h[q] - k, h[q]] if k else [-h[q], h[q]]
            for sg in (-1, 1):
                for a0, a1 in zip(G(a), G(a)[1:]):
                    for b0, b1 in zip(G(b), G(b)[1:]):
                        q = []; nn = []
                        for i, j in ((a0, b0), (a1, b0), (a1, b1), (a0, b1)):
                            v = np.zeros(3); v[ax] = sg * h[ax]; v[a] = i; v[b] = j; n = np.zeros(3); n[ax] = sg
                            if k: o = np.clip(v, -h + k, h - k); n = v - o; n = n / np.linalg.norm(n); v = o + n * k      # round edges
                            q.append(R @ v + mid); nn.append(R @ n)
                        s.add("body", q, nn, c, r, m, both=both)
    def turned(s, mid, rows, c, r, m, sides=20, axis=0, both=True, part="body", out=1, floor=-9):
        """rows: (place along the axis, radius); round the x axis or the z axis."""
        sides = sides if s.fine else max(6, sides // 2); mid = np.array(mid, float); e = [np.eye(3)[i] for i in range(3)]; A = e[axis]; B = e[1]; C = e[2 if axis == 0 else 0]
        for i, ((x0, r0), (x1, r1)) in enumerate(zip(rows, rows[1:])):
            n = np.array([r0 - r1, x1 - x0]); n = n / (np.linalg.norm(n) + 1e-9); cc = c[i] if isinstance(c, list) else c; rr = r[i] if isinstance(r, list) else r; mm = m[i] if isinstance(m, list) else m
            for k in range(sides):
                f = [k * math.tau / sides, (k + 1) * math.tau / sides]; d = [B * math.cos(t) + C * math.sin(t) for t in f]; q = [mid + A * x0 + d[0] * r0, mid + A * x0 + d[1] * r0, mid + A * x1 + d[1] * r1, mid + A * x1 + d[0] * r1]; nn = [A * n[0] + d[j] * n[1] for j in (0, 1, 1, 0)]
                if max(v[1] for v in q) < floor: continue
                q = [np.array([v[0], max(v[1], floor), v[2]]) for v in q]
                if out < 0: nn = [-v for v in nn]
                if r0 < 1e-5: q, nn = q[1:], nn[1:]
                elif r1 < 1e-5: q, nn = q[:3], nn[:3]
                s.add(part, q, nn, cc, rr, mm, both=both)
    def wheel(s, z):
        R = s.k["wr"]; w = s.k["wide"]; x = s.k["W"] - .012; f = R * .69; mid = (x - w / 2, R, z); o = w / 2; tread = (.055, .055, .058, 0)
        s.turned(mid, [(-o, f), (-o + .015, R - .03), (-o + .05, R), (o - .05, R), (o - .018, R - .028), (o - .004, R - .065), (o - .010, f + .008)], [tread, tread, tread, RUBBER, RUBBER, RUBBER], .92, 0, 22)
        ALU = (.60, .61, .62, 0); s.turned(mid, [(o - .010, f + .008), (o - .006, f - .006), (o - .034, f - .022), (o - .10, f - .03)], ALU, .32, .75, 22); s.turned(mid, [(o - .10, f - .01), (o - .12, 0)], (.03, .03, .03, 0), .9, 0, 14); s.turned(mid, [(o - .085, f * .72), (o - .084, .05)], (.30, .29, .28, 0), .45, .7, 18)      # brake disc
        c = np.array(mid) + (o - .030, 0, 0)
        for i in range(7):         # spokes
            a = i * math.tau / 7; d = np.array([0, math.cos(a), math.sin(a)]); t = np.array([0, -math.sin(a), math.cos(a)]); p = [(0.022, .035, .032), (.026, .10, .026), (.010, f - .02, .036)]
            for (x0, r0, w0), (x1, r1, w1) in zip(p, p[1:]):
                q = [c + (x0, 0, 0) + d * r0 - t * w0, c + (x0, 0, 0) + d * r0 + t * w0, c + (x1, 0, 0) + d * r1 + t * w1, c + (x1, 0, 0) + d * r1 - t * w1]; s.add("body", q, [np.array([.92, 0, 0]) + t * k * .38 for k in (-1, 1, 1, -1)], ALU, .30, .75)
                for k in (-1, 1): g = [q[0], q[3]] if k < 0 else [q[1], q[2]]; s.add("body", [g[0], g[1], g[1] - (.035, 0, 0), g[0] - (.035, 0, 0)], [t * k] * 4, (.34, .34, .35, 0), .45, .6)
        s.turned(c, [(.020, .062), (.032, .050), (.036, .026), (.036, 0)], [ALU, (.72, .72, .72, 0), (.25, .25, .27, 0)], .28, .8, 12)
def build(kind, roof_light=False, fine=True):
    k = KINDS[kind]; s = Car(k, fine); za = s.za; A = s.A; W = k["wr"] + .045; Y0, Y1 = .2, .96
    corner = [za(z) for z in np.linspace(-k["L"] * .985, -k["L"] * .80, 5)] + [za(z) for z in np.linspace(k["L"] * .80, k["L"] * .985, 5)]
    us = sorted({*np.linspace(0, corner[0], 5), *corner, *np.linspace(za(-k["L"] * .8), za(k["L"] * .8), 17), *np.linspace(corner[-1], A, 5)}); vs = [.25, .32, .44, .58, .69, .74, .82, .89, .93]
    hub = lambda z: (za(z), .2 + (k["wr"] - s.low(z)[0]) / (s.top(z)[0] - s.low(z)[0]) * .76); sc = lambda z: .76 / (s.top(z)[0] - s.low(z)[0]); arches = [affinity.scale(Point(hub(z)).buffer(W, 11), 1, sc(z)) for z in k["wheels"]]; wells = unary_union([a.union(rect(a.bounds[0] + .012, 0, a.bounds[2] - .012, hub(z)[1])) for a, z in zip(arches, k["wheels"])])
    whole = rect(0, Y0, A, Y1).difference(wells); d0, d1, d2 = k["doors"]; R = lambda x0, y0, x1, y1, r=.03: rect(x0 + r, y0 + r, x1 - r, y1 - r).buffer(r, 4); vanish = kind == "van"
    door1 = R(za(d0), .275, za(d1), 1.2, .05).intersection(whole); door2 = R(za(d1), .275, za(d2), 1.2, .05).intersection(whole)
    if vanish: door2 = R(za(d1) + .02, .275, za(d2) + .22, 1.2, .04).intersection(whole)
    lampf = Polygon([(.47, .665), (.80, .640), (1.02, .665), (1.14, .755), (1.06, .845), (.78, .850), (.50, .810)]).buffer(-.02).buffer(.02, 4); grille = R(0 if False else -.4, .660, .40, .815, .03); intake = R(-.60, .315, .60, .435, .035); fog = R(.70, .335, .84, .415, .03)
    if kind != "sedan": lampf = R(.50, .60, .86, .83, .05); grille = R(-.44, .60, .44, .83, .03); fog = R(.68, .30, .82, .40, .03)
    B = lambda p: affinity.scale(affinity.translate(p, 0, 0), -1, 1, origin=(A / 2, 0)); tail = B(Polygon([(.40, .70), (.92, .715), (1.12, .745), (1.10, .870), (.90, .895), (.42, .880)]).buffer(-.02).buffer(.02, 4)) if kind == "sedan" else B(R(.60, .56, .78, .93, .03)); recess = B(R(-.29, .705, .29, .855, .02) if kind == "sedan" else R(-.27, .40, .27, .53, .02))
    if kind == "sedan": lid2 = B(R(-.74, .600, .74, 1.2, .05))
    else: lid2 = B(R(-.90, .42, .90, 1.2, .05))
    bumpf = rect(0, Y0, za(-k["wheels"][0] * 0 + k["wheels"][0] - W - .02), .565 if kind == "sedan" else .53).union(rect(0, Y0, 1.0, .60)).intersection(whole); bumpr = B(rect(0, Y0, A - za(k["wheels"][1] + W + .02), .575 if kind == "sedan" else .45)).intersection(whole)
    holes = unary_union([lampf, grille, intake, fog]); holes_r = unary_union([tail, recess]); rest = whole.difference(unary_union([door1, door2, bumpf, bumpr, lid2]))
    kw = dict(us=us, vs=vs); rim = .014; sill = rest.intersection(rect(za(k["wheels"][0]), 0, za(k["wheels"][1]), .275)); rest = rest.difference(sill)
    bc = dict(c=(.085, .085, .09, 0), r=.75) if vanish else {}; s.sheet(s.band, bumpf.difference(holes), rim=rim, **kw, **bc); s.sheet(s.band, bumpr.difference(holes_r), rim=rim, **kw, **bc); s.sheet(s.band, sill, c=BLACK if kind != "sedan" else PAINT, r=.6 if kind != "sedan" else .3, rim=rim, **kw)
    for d in (door1, door2): s.sheet(s.band, d, rim=.02, **kw)
    s.sheet(s.band, lid2.intersection(whole).difference(holes_r), rim=rim, **kw); s.sheet(s.band, rest.difference(unary_union([holes, holes_r])), rim=rim, **kw)
    near = lambda p: p.intersection(rect(0, 0, A, 2))
    count(s, 'band')
    # lamps: a dark house, a bright bowl, a clear glass over it
    fine = dict(us=sorted({*us, *np.arange(.4, 1.2, .08)}), vs=vs); s.sheet(s.band, lampf, c=(.10, .10, .11, 0), r=.35, m=.3, back=.085, gap=0, **fine); s.sheet(s.band, lampf, rim=.085, rimc=(.20, .20, .21, 0), part="body", gap=.001, c=DARK, back=.086, **fine)
    ring(s, lampf, .085, (.42, .42, .43, 0)); s.sheet(s.band, lampf, part="glass", c=(.9, .94, .96, .12), r=.05, gap=.002, back=.002, **fine)
    spots = [(.62, .735, .066), (.84, .745, .072), (1.02, .752, .045)] if kind == "sedan" else [(.68, .72, .098)]
    for a, y, q in spots:
        p = s.band(a, y); n = np.array([np.sign(p[0]) * .12, 0, -1.0]); n /= np.linalg.norm(n); last = q < .05; mid = p + np.array([-.01, 0, .070 if not last else .05])
        s.turned(mid, [(-.055, q), (-.02, q * .86), (.0, q * .5), (.008, .012)], (.85, .85, .84, 0) if not last else (.95, .45, .08, 0), .12, .9 if not last else 4, 12, axis=2, out=-1); s.turned(mid, [(-.055, q * 1.12), (-.055, q)], CHROME, .2, .8, 12, axis=2); s.turned(mid, [(-.035, 0), (-.030, .020), (-.005, .022)], (1, .95, .85, 0), .2, 2 if not last else 4, 6, axis=2)
    ring(s, near(grille), .05, BLACK); s.sheet(s.band, near(grille), c=DARK, r=.8, back=.05, gap=0, **kw); ring(s, near(intake), .06, BLACK); s.sheet(s.band, near(intake), c=DARK, r=.9, back=.06, gap=0, **kw); ring(s, fog, .04, BLACK); s.sheet(s.band, fog, c=(.75, .76, .78, 0), r=.15, m=.8, back=.035, gap=0, **kw)
    g0, g1 = grille.bounds[1], grille.bounds[3]
    for i in range(1, 5 if kind == "sedan" else 7):      # bars of the grille
        y = g0 + (g1 - g0) * i / (5 if kind == "sedan" else 7); s.sheet(s.band, rect(0, y - .006, grille.bounds[2] - .01, y + .006), c=CHROME if kind == "sedan" else BLACK, r=.25, m=.8 if kind == "sedan" else 0, back=.012, gap=0, **kw)
    s.sheet(s.band, near(grille.buffer(.014, 4).difference(grille)), c=CHROME, r=.18, m=.9, back=-.006, gap=0, rim=.008, rimc=CHROME, **kw)
    for i in range(3): y = .335 + i * .035; s.sheet(s.band, rect(0, y - .005, .58, y + .005), c=BLACK, r=.6, back=.02, gap=0, **kw)
    # tail lamps: three colours, ribs behind
    x0, y0, x1, y1 = tail.bounds; ring(s, tail, .03, (.10, .01, .01, 0)); mid = (y0 + y1) / 2
    for piece, c, m in (((rect(x0, y0, x1, y1), (.62, .035, .02, 0), 3),) if False else ((rect(x0, y0, x1, y0 + (y1 - y0) * .28), (.80, .78, .74, 0), .2), (rect(x0, y0 + (y1 - y0) * .28, x1, y0 + (y1 - y0) * .72), (.60, .03, .018, 0), 3), (rect(x0, y0 + (y1 - y0) * .72, x1, y1), (.66, .07, .015, 0), .0))): s.sheet(s.band, tail.intersection(piece), c=c, r=.14, m=m, back=.006, gap=.002, rim=.012, rimc=(.2, .01, .01, 0), us=sorted({*us, *np.arange(x0, x1, .07)}), vs=vs)
    ring(s, near(recess), .035, BLACK); s.sheet(s.band, B(rect(0, recess.bounds[1], .29, recess.bounds[3])).intersection(recess), c=PAINT, back=.035, gap=0, **kw)
    # plates
    for z, sg in ((A, 1), (0, -1)):
        y = (recess.bounds[1] + recess.bounds[3]) / 2 if sg > 0 else .50; p = s.band(z, y); hw, hh = .20, .10 * .96; zz = p[2] - sg * (.028 if sg > 0 else -.012); u0, v0, u1, v1 = signs["plate_a"]; q = [(-hw * sg, p[1] - hh / 2, zz), (hw * sg, p[1] - hh / 2, zz), (hw * sg, p[1] + hh / 2, zz), (-hw * sg, p[1] + hh / 2, zz)]
        s.add("body", q, [(0, 0, sg)] * 4, (1, 1, 1, 0), .45, 0, [(u0, v1), (u1, v1), (u1, v0), (u0, v0)], both=False); s.box((0, p[1], zz - sg * .006), (hw * 2 + .02, hh + .02, .010), TRIM, .5, both=False)
    count(s, 'lamps')
    # hood and boot
    cowl = za(k["hood"]); front = za(-k["L"] * .955); hu = np.linspace(0, 1, 7); lines = sorted({*[za(z) for z in -k["L"] * np.array([.9999, .9995, .998, .995, .99, .98, .965, .945, .915, .87, .82])], *np.linspace(za(-k["L"] * .82), cowl, 7)}); full = rect(0, 0, cowl, 1); hoodp = Polygon([(front, 0), (front, .60), (front + .10, .76), (za(-k["L"] * .8), .80), (cowl, .86), (cowl, 0)]); up = lambda p, n: n[1] > 0
    if kind != "van": s.sheet(s.deck, hoodp, lines, hu, rim=.012, up=up); s.sheet(s.deck, full.difference(hoodp), lines, hu, rim=.012, up=up)
    else: s.sheet(s.deck, full, lines, hu, gap=0, up=up)
    bz = max(q[2] for q in k["base"]); fz = min(q[2] for q in k["base"]); c2 = za(fz + .55); s.sheet(s.deck, rect(cowl, 0, za(fz + .24), .74), sorted(np.linspace(cowl, c2, 6)), hu, c=BLACK, r=.7, gap=0, back=.010, up=up); s.sheet(s.deck, rect(cowl, 0, c2, 1).difference(rect(cowl, 0, za(fz + .24), .74)), sorted(np.linspace(cowl, c2, 6)), hu, gap=0, up=up)
    if k["trunk"] < k["L"]:
        t0 = za(k["trunk"] - .42); tb = sorted({*[za(z) for z in k["L"] * np.array([.9999, .9995, .998, .995, .99, .98, .965, .94, .9])], *np.linspace(t0, za(k["L"] * .9), 6)}); s.sheet(s.deck, rect(t0, 0, A, .80), tb, hu, rim=.012, up=up); s.sheet(s.deck, rect(t0, .80, A, 1), tb, hu, rim=.012, up=up)
    else: s.sheet(s.deck, rect(za(bz - .15), 0, A, 1), sorted(np.linspace(za(bz - .15), A, 9)), hu, gap=0, up=up)
    # shoulders beside the cabin
    s.sheet(s.deck, rect(c2 - .3, .80, za(bz - .10), 1), sorted(np.linspace(c2 - .3, za(bz - .1), 12)), [.9], gap=0, up=up)
    count(s, 'deck')
    # cabin: pillars, glass, roof
    T = sorted({*np.linspace(0, 1, 5), 1.08, 1.17, 1.25, *np.linspace(1.4, 2.7, 9), 2.8, 2.9, 3.0, 3.15, *np.linspace(3.3, 4, 4)}); V = [.05, .12, .20, .28, .35, .4, .425, .45, .475]; scr = R(-1, .022, k["screen"], .382, .03).intersection(rect(0, 0, 9, 9)); sides = [R(a, .035, b, .372, .035) for a, b in k["side"]]; r0, y0, y1 = k["rear"]; back = R(r0, y0 * .4, 4.6 if kind != 'van' else 3.93, y1 * .4, .03).intersection(rect(0, 0, 4, 9)); panes = [scr, *sides, back]
    if kind == "sedan": sides[1] = Polygon([(1.99, .035), (2.66, .035), (2.60, .25), (2.46, .372), (1.99, .372)]).buffer(-.03).buffer(.03, 4); panes = [scr, *sides, back]
    black = unary_union([rect(k["side"][0][1] - .04, .02, k["side"][1][0] + .04, .386)]) if len(k["side"]) > 1 else Polygon(); seals = unary_union([p.buffer(.014, 3) for p in panes]).intersection(rect(0, 0, 4, 1)); allp = unary_union(panes); shell = rect(0, -.02, 4, .5)
    if vanish:        # pressed panels, the sliding door's gaps and rail, two doors behind
        T = sorted({*T, 3.02, 3.08}); press = unary_union([R(2.07, .05, 2.40, .345, .02), R(2.46, .05, 2.80, .345, .02)]); cuts = unary_union([rect(1.965, -.02, 1.971, .375), rect(2.426, -.02, 2.432, .375), rect(3.991, -.02, 4, .372), rect(3.17, -.02, 3.178, .372)]); s.sheet(s.cabin, press, T, V, gap=0, back=.014); ring(s, press, .014, PAINT, s.cabin, T, V); s.sheet(s.cabin, cuts.buffer(.012).intersection(rect(0, -.05, 4, .40)), T, V, c=DARK, r=.9, gap=0, back=.012); black = black.union(Polygon()); shell = shell.difference(press).difference(cuts); s.sheet(s.cabin, rect(2.44, .012, 2.88, .024), T, V, c=BLACK, r=.6, gap=0, back=-.004)
        rub = rect(za(-1.18), .50, za(1.02), .54).union(rect(za(1.92), .50, za(2.40), .54)); s.sheet(s.band, rub, c=(.07, .07, .075, 0), r=.75, gap=0, back=-.012, rim=.012, rimc=(.05, .05, .05, 0), **kw)
    s.sheet(s.cabin, shell.difference(unary_union([seals, black])), T, V, gap=0); s.sheet(s.cabin, seals.union(black).difference(allp), T, V, c=BLACK, r=.45, gap=0, back=.004)
    for p in panes: ring(s, p, .03, BLACK, s.cabin, T, V); s.sheet(s.cabin, p, T, V, part="glass", c=(.035, .045, .045, .62), r=.04, gap=0, back=.008)
    s.sheet(s.lid, rect(0, 0, 4, 1), sorted({*np.linspace(0, 1, 6), 1.1, 1.25, *np.linspace(1.4, 2.8, 7), 3, 3.15, *np.linspace(3.3, 4, 4)}), np.linspace(0, 1, 6), gap=0, up=up)
    s.sheet(s.cabin, rect(1.30, .012, 2.72 if kind != "van" else 1.9, .024), T, V, c=CHROME, r=.2, m=.9, gap=0, back=-.004, rim=.006, rimc=BLACK)
    count(s, 'cabin')
    # inside
    lo = s.low(0)[0]; belt = s.top(0)[0]; fl = lo + .12; H = k["roof"][0][3]; sx = .37; zf = -.06 if kind != "van" else -.95; s.box((0, fl, .1), (1.5, .05, 3.4 if kind == "van" else 2.6), DARK, .95, both=False); s.box((.76, (fl + belt) / 2, .1), (.03, belt - fl - .06, 2.6), (.05, .045, .04, 0), .9)
    s.box((0, belt - .12, k["base"][0][2] + .52), (1.44, .22, .42), (.05, .05, .052, 0), .85, both=False, cut=.05); s.box((-sx, belt - .02, k["base"][0][2] + .60), (.34, .10, .22), (.045, .045, .047, 0), .85, both=False, cut=.03)
    for z in ((zf, zf + .80) if kind != "van" else (zf,)):
        s.box((sx, fl + .24, z), (.50, .20, .50), SEAT, .9, cut=.06); s.box((sx, fl + .56, z + .30), (.48, .62, .16), SEAT, .9, cut=.06, turn=(.22, 0, 0)); s.box((sx, min(fl + .94, H - .24) if z < .3 else belt + .03, z + .40), (.26, .17, .10), SEAT, .9, cut=.045, turn=(.15, 0, 0))
    if kind == "van": s.box((0, 1.25, -.30), (1.5, 1.6, .04), (.12, .12, .12, 0), .9, both=False)
    c = np.array([-sx, belt + .02, k["base"][0][2] + .82]); n = np.array([0, .45, .9]); n /= np.linalg.norm(n); u = np.array([1., 0, 0]); w = np.cross(n, u)
    for i in range(16):       # steering wheel
        a, b = i * math.tau / 16, (i + 1) * math.tau / 16; d = [u * math.cos(t) + w * math.sin(t) for t in (a, b)]; s.add("body", [c + d[0] * .185, c + d[1] * .185, c + d[1] * .155, c + d[0] * .155], [n] * 4, BLACK, .6, 0, both=False); s.add("body", [c + d[0] * .185, c + d[1] * .185, c + d[1] * .185 - n * .02, c + d[0] * .185 - n * .02], [d[0], d[1], d[1], d[0]], BLACK, .6, 0, both=False)
    s.box(c - n * .03, (.32, .06, .03), BLACK, .6, both=False, turn=(-.46, 0, 0))
    count(s, 'inside')
    # below, wheels and wells
    s.box((0, lo + .06, 0), (1.35, .05, k["L"] * 1.62), DARK, 1, both=False)
    for z in k["wheels"]:
        s.wheel(z); s.turned((k["W"] - .30, k["wr"], z), [(0, 0), (.0, W + .01), (.27, W + .004)], (.012, .012, .013, 0), 1, 0, 18, out=-1, floor=lo + .02)
        pts = [q for q in Point(hub(z)).buffer(1, 11).exterior.coords]; rr = [(math.cos(t), math.sin(t)) for t in np.linspace(-.05, math.pi + .05, 17)]
        for a, b in zip(rr, rr[1:]):     # the arch's folded edge
            p, q = [s.band(hub(z)[0] + W * c0, hub(z)[1] + W * sc(z) * c1) for c0, c1 in (a, b)]; na, nb = [np.array([0, -c1, -c0]) for c0, c1 in (a, b)]; s.add("body", [p, q, q - (.045, 0, 0), p - (.045, 0, 0)], [na, nb, nb, na], (.05, .05, .05, 0), .7, 0)
    count(s, 'wheels')
    # mirrors, handles, wipers, pipe
    y = k["base"][3][3]; m0 = np.array([k["W"] + .055, y + .085, k["base"][3][2] + .22]); s.box(m0, (.19, .125, .085), PAINT, .28, cut=.034); s.box(m0 + (0, 0, .040), (.155, .092, .012), CHROME, .04, 1.0); s.box(m0 + (-.10, -.055, .01), (.12, .035, .05), BLACK, .6, cut=.01)
    for z in (d1 - .12, (d2 if not vanish else d1 + .16) - (.10 if not vanish else 0)):
        p = s.band(za(z), .80); s.box(p + (.014, 0, 0), (.022, .026, .15), CHROME if kind == "sedan" else BLACK, .22, .8 if kind == "sedan" else 0, cut=.008); s.box(p + (.002, -.002, 0), (.006, .05, .17), DARK, .7)
    for x in (-.42, .20): p = s.cabin(abs(x) / .75, .03); q = s.cabin(abs(x + .30) / .75, .09); a = np.array([x, p[1], p[2]]); b = np.array([x + .34, q[1] + .01, q[2]]); wn = np.array([0, .6, -.8]); d = np.cross(b - a, wn); d /= np.linalg.norm(d); s.add("body", [a - d * .008 + wn * .014, b - d * .006 + wn * .014, b + d * .006 + wn * .014, a + d * .008 + wn * .014], [wn] * 4, BLACK, .6, 0, both=False)
    s.turned((-.46, lo + .03, k["L"] - .14), [(0, .026), (.13, .026), (.13, .021), (.02, .020)], (.3, .3, .3, 0), .4, .7, 10, axis=2, both=False)
    p = s.band(0, .84 if kind == "sedan" else .86); s.turned(p + (0, 0, -.004), [(-.014, 0), (-.014, .022), (-.010, .034), (0, .036)], CHROME, .15, .9, 12, axis=2, both=False)       # our own sign: a plain ring
    if roof_light: u0, v0, u1, v1 = signs["taxi"]; cap = H + .115; s.box((0, cap, .35), (.62, .17, .20), (.90, .86, .74, 0), .35, 0, both=False, cut=.03); [s.add("body", [(-.28 * g, cap - .06, .35 + g * .102), (.28 * g, cap - .06, .35 + g * .102), (.28 * g, cap + .06, .35 + g * .102), (-.28 * g, cap + .06, .35 + g * .102)], [(0, 0, g)] * 4, (1, 1, 1, 0), .4, 5, [(u0, v1), (u1, v1), (u1, v0), (u0, v0)], both=False) for g in (-1, 1)]
    return s
def count(s, w):
    n = sum(len(f[0]) - 2 for f in s.out['body']); print('  ', w, n - getattr(s, 'n', 0)); s.n = n
def ring(s, poly, deep, c, f=None, us=None, vs=None):      # the inner edge of a hole
    f = f or s.band
    if not s.fine: return
    for g in (poly.geoms if hasattr(poly, "geoms") else [poly]):
        co = list(g.exterior.segmentize(.09).coords); mid = np.mean([f(*p) for p in co[:-1]], 0)
        for a, b in zip(co, co[1:]):
            if a[0] <= 1e-6 and b[0] <= 1e-6: continue
            p, q = f(*a), f(*b); n, o = s.normal(f, *a), s.normal(f, *b)
            if n is None or o is None: continue
            n, o = [v * (1 if v @ (w - [0, .55, 0]) > 0 else -1) for v, w in ((n, p), (o, q))]; side = np.cross(q - p, n); l = np.linalg.norm(side)
            if l < 1e-9: continue
            side = side / l; side *= 1 if side @ (mid - p) > 0 else -1; s.add("body", [p, q, q - o * deep, p - n * deep], [side] * 4, c, .5, 0)
def bake_open(faces, n=48):
    """How much of the sky each corner sees, by asking the car itself."""
    from mathutils import Vector; from mathutils.bvhtree import BVHTree
    P = []; I = []
    for q, nn, c, r, uv in faces["body"]:
        k = len(P); P += [tuple(v) for v in q]; I += [(k, k + 1, k + 2)] + ([(k, k + 2, k + 3)] if len(q) == 4 else [])
    k = len(P); P += [(-9, 0, -9), (9, 0, -9), (9, 0, 9), (-9, 0, 9)]; I += [(k, k + 1, k + 2), (k, k + 2, k + 3)]; tree = BVHTree.FromPolygons(P, I); g = (1 + 5 ** .5) / 2; D = []
    for i in range(n): z = 1 - (i + .5) / n; t = i / g * math.tau; D.append((math.sqrt(1 - z * z) * math.cos(t), z, math.sqrt(1 - z * z) * math.sin(t)))
    D = np.array(D); D2 = np.vstack([D, D * (1, -1, 1)]); memo = {}; out = []
    for q, nn, c, r, uv in faces["body"]:
        row = []
        for p, m in zip(q, nn):
            m = m / (np.linalg.norm(m) + 1e-9); key = (*np.round(p, 3), *np.round(m, 1))
            if key not in memo:
                w = D2 @ m; use = np.where(w > .05)[0]; o = Vector(p + m * .012); a = b = 0
                for i in use:
                    b += w[i]
                    if tree.ray_cast(o, Vector(D2[i]), 6)[0] is None: a += w[i]
                    elif D2[i][1] < 0: a += w[i] * .22       # the street gives something back
                memo[key] = a / max(b, 1e-6)
            row.append(memo[key])
        out.append(row)
    return out
def lighter(a, aim):
    """The third shape, for far away: Blender makes it lighter and keeps colours, lamps and shade."""
    me = bpy.data.meshes.new("c"); me.from_pydata([(p[0], -p[2], p[1]) for p in a["P"]], [], a["I"].reshape(-1, 3).tolist()); me.validate(); o = bpy.data.objects.new("c", me); bpy.context.scene.collection.objects.link(o); L = np.empty(len(me.loops), "i4"); me.loops.foreach_get("vertex_index", L)
    for n, k in (("U", 2), ("V", 2)): l = me.uv_layers.new(name=n); l.data.foreach_set("uv", a[n][L].astype("f4").ravel())
    c = me.attributes.new("C", "FLOAT_COLOR", "CORNER"); c.data.foreach_set("color", a["C"][L].astype("f4").ravel()); bpy.context.view_layer.objects.active = o
    w = o.modifiers.new("w", "WELD"); w.merge_threshold = .012; d = o.modifiers.new("d", "DECIMATE"); d.ratio = min(1, aim / (len(a["I"]) / 3)); e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles(); T = np.array([t.loops[:] for t in e.loop_triangles]).ravel(); W = np.array([l.vertex_index for l in e.loops]); P = np.array([v.co[:] for v in e.vertices])[W[T]]; P = np.c_[P[:, 0], P[:, 2], -P[:, 1]].astype("f4")
    g = lambda n: np.array([q.uv[:] for q in e.uv_layers[n].data], "f4")[T]; C = np.array([q.color[:] for q in e.attributes["C"].data], "f4")[T]; F = np.cross(P[1::3] - P[::3], P[2::3] - P[::3]); key = np.round(P, 3); _, back = np.unique(key, axis=0, return_inverse=True); back = back.ravel(); U = F / (np.linalg.norm(F, axis=1)[:, None] + 1e-12); N = np.zeros_like(P); around = {}
    for i, k in enumerate(back): around.setdefault(k, []).append(i // 3)
    for i, k in enumerate(back): j = np.array(around[k]); j = j[U[j] @ U[i // 3] > .75]; n = F[j].sum(0); N[i] = n / (np.linalg.norm(n) + 1e-12)
    V = g("V"); V[:, 1] = np.where(V[:, 1] > 1.2, np.round(V[:, 1]), V[:, 1]); C[:, 3] = np.round(C[:, 3]); uv = g("U"); uv[(uv < 0).any(1) | True, 0] = -1; uv[:, 1] = np.clip(uv[:, 1], .15, 1); bpy.data.objects.remove(o); return dict(P=P, N=N, U=uv, V=V, C=C, I=np.arange(len(P), dtype="u4"))
def main(kind, name=None, light=False):
    arr = {}
    for level, fine in (("near", True), ("away", False)):
        s = build(kind, light, fine); op = bake_open(s.out, 48 if fine else 32)
        for part, faces in s.out.items():
            P, N, U, V, C, I, idx = [], [], [], [], [], [], {}
            for f, (q, nn, c, r, uv) in enumerate(faces):
                ids = []
                for j in range(len(q)):
                    u = (uv[j][0], uv[j][1]) if uv[j][0] >= 0 else (-1.0, op[f][j] if part == "body" else 1.0); n = nn[j] / (np.linalg.norm(nn[j]) + 1e-9); key = (*np.round(q[j], 4), *np.round(n, 1 if not fine else 2), *np.round(u, 1 if not fine else 2), *r, *c)
                    if key not in idx: idx[key] = len(P); P.append(q[j]); N.append(n); U.append(u); V.append(r); C.append(c)
                    ids.append(idx[key])
                I += [ids[0], ids[1], ids[2]] + ([ids[0], ids[2], ids[3]] if len(ids) == 4 else [])
            arr[(level, part)] = dict(P=np.array(P, "f4"), N=np.array(N, "f4"), U=np.array(U, "f4"), V=np.array(V, "f4"), C=np.array(C, "f4"), I=np.array(I, "u4"))
    arr[("far", "body")] = lighter(arr[("away", "body")], 1300); far, g = arr[("far", "body")], arr[("away", "glass")]; n = len(g["P"])      # far away the panes are dark paint, that saves a call
    arr[("far", "body")] = {k: np.concatenate([far[k], v]) for k, v in dict(P=g["P"], N=g["N"], U=np.tile([-1, 1.], (n, 1)).astype("f4"), V=np.tile([.10, 0], (n, 1)).astype("f4"), C=np.tile([.20, .23, .26, 0], (n, 1)).astype("f4"), I=g["I"] + len(far["P"])).items()}
    write_glb(f"made/car_{name or kind}.glb", arr); print(name or kind, {p: len(a["I"]) // 3 for p, a in arr.items()})
if __name__ == "__main__":
    for q in (sys.argv[1:] or ["sedan", "wagon", "van", "cab"]): main("sedan" if q == "cab" else q, q, q == "cab")
