"""A low-poly viking, built piece by piece.   python viking.py out.glb"""
import bpy, bmesh, sys, math, random
from mathutils import Vector, Matrix
random.seed(7); V = Vector
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
MATS = {}
def mat(hexc, k):
    key = (hexc, k)
    if key not in MATS:
        f = (0.90, 1.0, 1.10)[k]; c = [min(1, int(hexc[i:i+2], 16) / 255 * f) for i in (0, 2, 4)]
        c = [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c]
        m = bpy.data.materials.new(f'{hexc}_{k}'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
        b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = .72
        if hexc in METAL: b.inputs['Metallic'].default_value = .55; b.inputs['Roughness'].default_value = .38
        MATS[key] = m
    return MATS[key]
METAL = {'c9ced2', '8b9096', 'aeb3b8', 'd3d9de'}
SKIN, SKIN2, HAIR, HAIR2, FUR, FUR2 = 'e0a075', 'c8825c', 'a5431d', '853213', 'e8d6b0', 'c9b08a'
LEA, LEA2, LEA3, CAPE, CAPE2, OLIVE, PANT, WOOD, WOOD2 = '7a3f22', '5a2c18', '9a5a30', '56683c', '42522f', '6e7248', '46322a', '8a5530', '6e3f20'
STEEL, IRON, BLADE, EDGE = 'c9ced2', '8b9096', 'aeb3b8', 'd3d9de'

def obj(name, verts, faces, col, jit=0.0, tri=True, cols=None):
    bm = bmesh.new(); vs = [bm.verts.new(V(v) + V((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-1, 1))) * jit) for v in verts]
    for f in faces:
        try: bm.faces.new([vs[i] for i in f])
        except ValueError: pass
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if tri: bmesh.ops.triangulate(bm, faces=bm.faces, quad_method='SHORT_EDGE')
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(name, me); sc.collection.objects.link(o)
    names = [mat(col, k) for k in range(3)]
    for m in names: me.materials.append(m)
    for p in me.polygons: p.material_index = random.choice((0, 1, 1, 1, 2)); p.use_smooth = False
    return o

def loft(name, rings, col, n=8, jit=0.004, caps=True, tri=True, phase=0.5):
    """rings: (x, y, z, rx, ry) - level rings. A sixth value tips the ring around X."""
    vs, fs = [], []
    for r in rings:
        x, y, z, rx, ry = r[:5]; tip = r[5] if len(r) > 5 else 0
        for i in range(n):
            a = (i + phase) / n * math.tau
            vs.append((x + rx * math.cos(a), y + ry * math.sin(a), z + ry * math.sin(a) * tip))
    for j in range(len(rings) - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n; fs.append((a, b, b + n, a + n))
    if caps: fs.append(tuple(range(n))[::-1]); fs.append(tuple(range((len(rings) - 1) * n, len(rings) * n)))
    return obj(name, vs, fs, col, jit, tri)

def limb(name, pts, radii, col, n=7, jit=0.004, caps=True):
    """a tube along points; radii is one number per point"""
    pts = [V(p) for p in pts]; vs, fs = [], []
    ref = V((0, -1, 0))
    for j, (p, r) in enumerate(zip(pts, radii)):
        d = (pts[min(j + 1, len(pts) - 1)] - pts[max(j - 1, 0)]).normalized(); u = d.cross(ref).normalized(); w = d.cross(u).normalized()
        for i in range(n):
            a = (i + .5) / n * math.tau; vs.append(p + u * math.cos(a) * r + w * math.sin(a) * r)
    for j in range(len(pts) - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n; fs.append((a, b, b + n, a + n))
    if caps: fs.append(tuple(range(n))[::-1]); fs.append(tuple(range((len(pts) - 1) * n, len(pts) * n)))
    return obj(name, vs, fs, col, jit)

def box(name, c, size, col, rot=(0, 0, 0), bev=0.0, jit=0.0, taper=1.0):
    sx, sy, sz = (s / 2 for s in size); R = Matrix.Rotation(rot[2], 3, 'Z') @ Matrix.Rotation(rot[1], 3, 'Y') @ Matrix.Rotation(rot[0], 3, 'X')
    vs = [V(c) + R @ V((x * sx * (taper if z < 0 else 1), y * sy * (taper if z < 0 else 1), z * sz)) for z in (-1, 1) for y in (-1, 1) for x in (-1, 1)]
    fs = [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)]
    o = obj(name, vs, fs, col, jit, tri=False)
    if bev:
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bev, segments=1, profile=.5, affect='EDGES'); bm.to_mesh(o.data); bm.free()
        for p in o.data.polygons: p.use_smooth = False
    return o

def prism(name, outline, y0, y1, col, jit=0.0):
    """a flat shape drawn from the front (x, z), given depth from y0 to y1"""
    n = len(outline); vs = [(x, y0, z) for x, z in outline] + [(x, y1, z) for x, z in outline]
    fs = [tuple(range(n)), tuple(range(n, 2 * n))[::-1]] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    return obj(name, vs, fs, col, jit)

def leaf(name, root, way, out, L, w, col, h=.35, droop=.25):
    """one lock of fur or hair: broad at the root, a ridge in the middle, a point at the end that bends back to the body"""
    d = V(way).normalized(); n = V(out); n = (n - d * n.dot(d)).normalized(); s = d.cross(n); q = V(root); L *= random.uniform(.88, 1.14); w *= random.uniform(.9, 1.12); t = w * h; m = q + d * L * .42
    vs = [q - s * w * .42, q + s * w * .42, q + n * t * .8, m - s * w * .55, m + s * w * .55, m + n * t * 1.15, q + d * L - n * L * droop * .5 + s * w * random.uniform(-.22, .22)]
    return obj(name, vs, [(0, 2, 5, 3), (2, 1, 4, 5), (3, 5, 6), (5, 4, 6), (0, 3, 4, 1), (3, 6, 4), (0, 1, 2)], col, 0)

# ---- legs and boots ----
for s in (-1, 1):
    x = .175 * s
    loft(f'thigh{s}', [(x * .84, 0, 1.02, .105, .115), (x * 1.02, 0, .80, .11, .115), (x * 1.1, -.005, .56, .085, .09)], PANT, 8, .006)
    loft(f'shin{s}', [(x * 1.1, -.005, .56, .095, .10), (x * 1.18, .01, .40, .10, .11), (x * 1.22, .005, .20, .07, .08), (x * 1.24, .0, .08, .085, .095)], LEA2, 8, .004)
    loft(f'foot{s}', [(x * 1.25, -.035, .0, .10, .17), (x * 1.25, -.04, .055, .105, .175), (x * 1.25, -.015, .11, .085, .13), (x * 1.24, .0, .14, .07, .085)], LEA2, 8, .003)
    loft(f'sole{s}', [(x * 1.25, -.038, -.012, .108, .18), (x * 1.25, -.038, .018, .108, .18)], LEA2, 8, .0)
    loft(f'cuff{s}', [(x * 1.14, 0, .41, .108, .118), (x * 1.12, -.004, .50, .118, .128), (x * 1.1, -.005, .575, .098, .104)], FUR2, 9, .004)
    for k, (zz, rr, m) in enumerate(((.505, .116, 10), (.578, .100, 9))):
        for i in range(m):
            a = (i + .5 * k) / m * math.tau; o = V((math.cos(a), math.sin(a) * 1.07, 0))
            leaf(f'cuff{s}_{k}_{i}', V((x * 1.12, -.003, zz)) + o * rr, o * .34 + V((0, 0, -1)), o + V((0, 0, .3)), .125, .085, FUR if (i + k) % 3 else FUR2)
    for k, zz in enumerate((.19, .33)): loft(f'strap{s}{k}', [(x * 1.21, .006, zz, .092, .102), (x * 1.20, .006, zz + .035, .098, .108)], LEA3, 8, .002, False)
    box(f'buck{s}', (x * 1.21, -.092, .35), (.045, .018, .045), STEEL, bev=.006)
# ---- hips, tunic skirt, belt ----
loft('hips', [(0, .005, .92, .21, .14), (0, .005, 1.10, .215, .145)], PANT, 10)
def skirt(name, rows, col, a0, a1, n, drop=.05, out=0):
    """rows: (z, rx, ry) from the belt down; the lowest row is cut in points"""
    vs, fs = [], []; m = len(rows)
    for i in range(n + 1):
        a = a0 + (a1 - a0) * i / n
        for j, (z, rx, ry) in enumerate(rows): vs.append(((rx + out) * math.cos(a), (ry + out) * math.sin(a), z + (drop if i % 2 and j == m - 1 else 0)))
    for i in range(n):
        for j in range(m - 1): fs.append((m * i + j, m * i + j + 1, m * i + m + j + 1, m * i + m + j))
    o = obj(name, vs, fs, col, .003); k = o.modifiers.new('t', 'SOLIDIFY'); k.thickness = .018; k.offset = 0
    return o
skirt('tunic', [(1.08, .228, .158), (.96, .290, .200), (.70, .335, .240)], OLIVE, 0, math.tau, 20, .045)
skirt('hem', [(.79, .322, .230), (.665, .343, .247)], FUR2, 0, math.tau, 20, .045, .012)
for i, (a, w) in enumerate([(-math.pi / 2 - .66, .21), (-math.pi / 2 - .22, .20), (-math.pi / 2 + .22, .20), (-math.pi / 2 + .66, .21), (-.36, .26), (math.pi + .36, .26), (math.pi / 2 - .3, .27), (math.pi / 2 + .3, .27)]):
    z0 = (.66, .69, .66, .69, .78, .78, .74, .74)[i]
    skirt(f'flap{i}', [(1.07, .240, .170), (.95, .300, .212), (z0 + .05, .345, .254)], LEA if i % 2 else LEA3, a - w, a + w, 2, -.06, .024)
    c = V(((.352 + .024) * math.cos(a), (.262 + .024) * math.sin(a), z0 + .075)); box(f'flap_stud{i}', c, (.034, .034, .034), IRON, (0, .78, a + math.pi / 2), .007)
loft('belt', [(0, 0, 1.055, .247, .172), (0, 0, 1.085, .257, .182), (0, 0, 1.135, .25, .176)], LEA2, 12, .002, False)
box('buckle', (0, -.186, 1.095), (.135, .03, .12), IRON, bev=.014)
box('buckle2', (0, -.206, 1.095), (.092, .02, .08), STEEL, bev=.012)
loft('knob', [(0, -.218, 1.075, .02, .012), (0, -.228, 1.095, .03, .014), (0, -.218, 1.115, .02, .012)], IRON, 8, 0)
box('pouch', (-.215, -.205, 1.0), (.11, .08, .13), LEA2, (0, .08, .35), .022, taper=1.08)
box('flapp', (-.232, -.249, 1.042), (.115, .022, .055), LEA3, (0, .08, .35), .008)
# ---- chest ----
torso = [(0, .005, 1.08, .222, .15), (0, .0, 1.22, .235, .162), (0, -.012, 1.38, .30, .19), (0, -.01, 1.50, .345, .19), (0, .01, 1.59, .30, .16), (0, .015, 1.66, .15, .12)]
loft('torso', torso, LEA, 12, .006)
def strap(name, pts, col, w=.05):
    for k, (a, b) in enumerate(zip(pts, pts[1:])):
        a, b = V(a), V(b); d = b - a; L = d.length; c = (a + b) / 2
        ang = math.atan2(d.x, d.z); tip = math.asin(max(-1, min(1, -d.y / L)))
        box(f'{name}{k}', c, (w, .02, L * 1.1), col, (tip, ang, 0), .005)
strap('sa', [(-.23, -.14, 1.56), (-.11, -.213, 1.42), (.02, -.198, 1.29), (.16, -.17, 1.16)], LEA2, .062)
strap('sb', [(.23, -.14, 1.56), (.11, -.215, 1.42), (-.02, -.202, 1.29), (-.16, -.17, 1.16)], LEA3, .062)
for i, p in enumerate([(-.11, -.228, 1.42), (.11, -.23, 1.42), (0, -.216, 1.305)]): box(f'stud{i}', p, (.032, .016, .032), STEEL, (0, .78, 0), .006)
for s in (-1, 1):
    box(f'clasp{s}', (.135 * s, -.215, 1.565), (.09, .03, .075), '6f7a5a', (.1, -.2 * s, 0), .01)
    box(f'clasp2{s}', (.135 * s, -.236, 1.565), (.04, .012, .032), STEEL, (.1, -.2 * s, 0), .004)
# ---- neck, head, face ----
loft('neck', [(0, .01, 1.62, .095, .09), (0, -.005, 1.74, .078, .08)], SKIN2, 8)
head = [(0, -.022, 1.715, .048, .05), (0, -.018, 1.74, .085, .088), (0, -.008, 1.775, .105, .105), (0, -.003, 1.83, .118, .118), (0, .002, 1.875, .121, .122), (0, .01, 1.925, .118, .128), (0, .018, 1.965, .09, .108), (0, .022, 1.99, .045, .055)]
loft('head', head, SKIN, 10, .002)
obj('nose', [(-.013, -.114, 1.872), (.013, -.114, 1.872), (-.017, -.140, 1.835), (.017, -.140, 1.835), (0, -.168, 1.812), (-.034, -.112, 1.803), (.034, -.112, 1.803), (0, -.122, 1.796)],
    [(0, 1, 3, 2), (2, 3, 4), (0, 2, 5), (1, 6, 3), (2, 4, 5), (3, 6, 4), (5, 4, 7), (4, 6, 7), (0, 5, 7, 6, 1)], SKIN2, 0)
for s in (-1, 1):
    box(f'socket{s}', (.049 * s, -.109, 1.852), (.064, .016, .040), 'a8623f', (0, 0, .24 * s), .005)
    box(f'white{s}', (.049 * s, -.1185, 1.851), (.046, .006, .023), 'f4eee2', (0, 0, .24 * s))
    box(f'iris{s}', (.045 * s, -.1235, 1.851), (.021, .004, .023), '3f7f8c', (0, 0, .24 * s))
    box(f'iris_p{s}', (.045 * s, -.1262, 1.851), (.010, .003, .013), '14181c', (0, 0, .24 * s))
    box(f'socket_lid{s}', (.049 * s, -.121, 1.8655), (.060, .014, .010), SKIN2, (0, -.14 * s, .24 * s), .003)
    obj(f'socket_cheek{s}', [V((x_ * s, y_, z_)) for x_, y_, z_ in ((.030, -.112, 1.826), (.098, -.070, 1.842), (.066, -.126, 1.822), (.040, -.112, 1.796), (.096, -.066, 1.800))], [(0, 2, 1), (0, 3, 2), (2, 3, 4), (1, 2, 4), (0, 1, 4, 3)], SKIN, 0)
    box(f'brow{s}', (.050 * s, -.124, 1.884), (.080, .030, .022), HAIR2, (0, -.24 * s, .22 * s), .006)
    loft(f'ear{s}', [(.12 * s, .012, 1.81, .012, .02), (.127 * s, .012, 1.845, .018, .032), (.12 * s, .012, 1.875, .012, .022)], SKIN2, 6, 0)
# ---- beard and moustache ----
beard = [(0, -.085, 1.445, .016, .012), (0, -.155, 1.52, .062, .032), (0, -.165, 1.61, .108, .05), (0, -.12, 1.69, .128, .062), (0, -.075, 1.745, .128, .075), (0, -.045, 1.775, .128, .07)]
loft('beard', beard, HAIR2, 9, .006, phase=.25)
def on_rings(rings, z):
    r0, r1 = next((p, q) for p, q in zip(rings, rings[1:]) if p[2] <= z <= q[2]); t = (z - r0[2]) / (r1[2] - r0[2]); return [u + (v - u) * t for u, v in zip(r0, r1)]
for k, (zz, m) in enumerate(((1.545, 3), (1.60, 6), (1.665, 7), (1.735, 8))):
    for i in range(m):
        u = (i + .5) / m * 2 - 1; a = -math.pi / 2 + u * 1.25; z_ = zz + (.026 if i % 2 else -.012) + random.uniform(-.008, .008); x_, y_, _, rx, ry = on_rings(beard, z_); o = V((math.cos(a), math.sin(a), 0))
        leaf(f'beard_{k}_{i}', (x_ + rx * o.x * .95, y_ + ry * o.y * .95, z_), V((-.42 * u, (-.30, -.10, .12, .30)[3 - k] * 1.0, -1)), o + V((0, 0, .15)), (.13, .16, .17, .15)[k], .054, (HAIR, HAIR, HAIR2, 'bc5722')[(i * 2 + k) % 4], .42, .1)
for s in (-1, 1):
    limb(f'mus{s}', [(0, -.125, 1.793), (.05 * s, -.128, 1.785), (.095 * s, -.11, 1.745), (.105 * s, -.108, 1.68)], [.022, .026, .02, .004], HAIR2, 6)
    limb(f'side{s}', [(.112 * s, -.012, 1.87), (.115 * s, -.045, 1.80), (.09 * s, -.085, 1.73)], [.018, .03, .025], HAIR, 6)
    limb(f'braid{s}', [(.045 * s, -.17, 1.60), (.058 * s, -.205, 1.53), (.055 * s, -.20, 1.475), (.052 * s, -.19, 1.44)], [.026, .024, .015, .004], HAIR2, 6)
    loft(f'bead{s}', [(.056 * s, -.202, 1.47, .019, .019), (.056 * s, -.202, 1.493, .019, .019)], STEEL, 6, 0)
box('mouth', (0, -.128, 1.767), (.045, .01, .011), '6e2a20')
# ---- hair ----
cap = [(0, .052, 1.80, .10, .085), (0, .045, 1.86, .134, .115), (0, .035, 1.925, .137, .132), (0, .022, 1.98, .115, .128), (0, .015, 2.015, .065, .085), (0, .012, 2.028, .02, .03)]
loft('cap', cap, HAIR2, 11, .006)
for s in (-1, 1):
    for k, (y0, zz, L, w) in enumerate(((-.075, 1.955, .20, .058), (-.045, 1.915, .20, .058), (-.005, 1.875, .17, .055), (.060, 1.945, .19, .06), (.070, 1.885, .20, .06))):
        x_, y_, _, rx, ry = on_rings(cap, zz); yy = max(-1, min(1, (y0 - y_) / ry)); xx = rx * math.sqrt(max(.05, 1 - yy * yy)); o = V((s, yy * .7, .3))
        leaf(f'cap_{s}{k}', (xx * s * .98, y0, zz), V((s * .04, 1, .22 - .1 * k)) if k < 3 else V((-s * .75, .55, -1)), o, L, w, (HAIR, 'bc5722', HAIR)[k % 3], .36 if k < 3 else .24, .3)
for i, x in enumerate((-.085, -.043, 0, .043, .085)):
    limb(f'lock{i}', [(x, -.085, 1.955 + .012 * (i == 2)), (x * 1.1, -.045, 2.03 - abs(x) * .25), (x * 1.15, .06, 2.025 - abs(x) * .3), (x, .15, 1.95)], [.018, .036, .034, .012], HAIR if i % 2 else HAIR2, 6, .006)
limb('tail', [(0, .10, 1.99), (0, .19, 1.985), (0, .225, 1.90), (0, .20, 1.78), (0, .215, 1.68)], [.045, .058, .052, .036, .006], HAIR, 7, .008)
loft('tie', [(0, .15, 1.975, .05, .03), (0, .185, 1.975, .05, .03)], LEA2, 7, 0)
for s in (-1, 1): limb(f'back{s}', [(.105 * s, .05, 1.94), (.125 * s, .09, 1.82), (.11 * s, .12, 1.70), (.09 * s, .13, 1.62)], [.03, .045, .036, .006], HAIR2, 6, .007)
# ---- arms and hands ----
for s in (-1, 1):
    sh, el, wr = V((.335 * s, .01, 1.53)), V((.455 * s, .02, 1.245)), V((.50 * s, -.045, .975))
    limb(f'upper{s}', [sh, sh.lerp(el, .45), el], [.098, .092, .064], SKIN, 8)
    limb(f'sleeve{s}', [sh + V((0, 0, .005)), sh.lerp(el, .28)], [.092, .100], OLIVE, 9, .007)
    limb(f'band{s}', [sh.lerp(el, .50), sh.lerp(el, .66)], [.094, .090], LEA2, 8, .002, False)
    limb(f'fore{s}', [el, el.lerp(wr, .35), wr], [.066, .080, .050], SKIN2, 8)
    limb(f'bracer{s}', [el.lerp(wr, .20), el.lerp(wr, .55), el.lerp(wr, .93)], [.090, .082, .064], LEA, 8, .003)
    for k, t in enumerate((.28, .62, .86)): limb(f'bst{s}{k}', [el.lerp(wr, t), el.lerp(wr, t + .07)], [.0965 - .021 * t - .012 * max(0, t - .55), .0950 - .021 * t - .012 * max(0, t - .55)], IRON if k == 1 else LEA2, 8, 0, False)
    h = wr + V((.006 * s, -.012, -.065))
    box(f'palm{s}', h, (.085, .10, .105), SKIN, (0, -.12 * s, 0), .024)
    for k in range(4): box(f'fing{s}{k}', h + V((-.008 * s, -.055, .034 - k * .024)), (.075, .03, .022), SKIN2 if k % 2 else SKIN, (0, -.12 * s, 0), .007)
    box(f'thumb{s}', h + V((-.045 * s, -.035, .035)), (.032, .038, .062), SKIN2, (.3, .4 * s, 0), .01)
# ---- fur mantle and shoulders ----
def clump(name, c, r, col, squash=(1, 1, 1), jit=.02):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r)
    for v in bm.verts:
        v.co = V((v.co.x * squash[0], v.co.y * squash[1], v.co.z * squash[2])) * random.uniform(.82, 1.22) + V(c)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(name, me); sc.collection.objects.link(o)
    for k in range(3): me.materials.append(mat(col, k))
    for p in me.polygons: p.material_index = random.choice((0, 1, 1, 2)); p.use_smooth = False
    return o
for k, (rx, ry, zz, m, L, tilt) in enumerate(((.265, .195, 1.600, 20, .15, .75), (.205, .160, 1.640, 17, .14, .60), (.150, .125, 1.668, 14, .12, .35))):    # three rows of locks round the neck, the lowest first
    for i in range(m):
        a = (i + .5 * (k % 2)) / m * math.tau
        if math.sin(a) < -.80 + .04 * k: continue
        o = V((math.cos(a), math.sin(a), 0)); leaf(f'collar{k}_{i}', (rx * o.x, .02 + ry * o.y, zz), o - V((0, 0, tilt)), o + V((0, 0, 1.2)), L, .098, (FUR, FUR, FUR2, 'efe0bd')[(i * 3 + k) % 4], .45)
loft('collar', [(0, .02, 1.56, .28, .185), (0, .02, 1.625, .24, .17), (0, .02, 1.672, .135, .115)], FUR2, 12, .006)
for s in (-1, 1):
    C = V((.355 * s, -.005, 1.485)); E = V((.138, .140, .112))
    vs = [C + V((E.x * math.sin(t) * math.cos(a), E.y * math.sin(t) * math.sin(a), E.z * math.cos(t))) for t in (1.75, 1.2, .6) for a in [i / 9 * math.tau for i in range(9)]] + [C + V((0, 0, E.z))]
    obj(f'pad{s}', vs, [(j * 9 + i, j * 9 + (i + 1) % 9, j * 9 + 9 + (i + 1) % 9, j * 9 + 9 + i) for j in range(2) for i in range(9)] + [(18 + i, 18 + (i + 1) % 9, 27) for i in range(9)] + [tuple(range(9))[::-1]], FUR2, .004)
    for k, (t, m, L) in enumerate(((1.50, 13, .150), (1.05, 12, .135), (.60, 8, .120), (.18, 5, .11))):                     # four rows down over the shoulder
        for i in range(m):
            a = (i + .5 * (k % 2)) / m * math.tau; o = V((math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t)))
            if o.x * s < -.62: continue
            down = V((math.cos(t) * math.cos(a), math.cos(t) * math.sin(a), -math.sin(t)))
            leaf(f'tuft{s}_{k}_{i}', C + V((o.x * E.x, o.y * E.y, o.z * E.z)), down + o * .22, o, L, .092, (FUR, FUR, 'efe0bd', FUR2)[(i + k * 2) % 4], .42)
# ---- cape ----
NX, NZ = 12, 8; vs, fs = [], []
for j in range(NZ + 1):
    t = j / NZ; z = 1.60 - t * 1.30; w = .31 + .26 * t
    for i in range(NX + 1):
        u = i / NX * 2 - 1
        fold = (i % 2) * (.060 + .022 * math.sin(i * 1.7)) * min(1, t * 2.2)
        y = .165 + .065 * min(1, t * 6) + .17 * t + fold - .10 * u * u * (1 - t * .6)
        vs.append((u * w + random.uniform(-.006, .006), y, z + (.05 * (i % 2) if j == NZ else 0) + .03 * abs(u) * t))
for j in range(NZ):
    for i in range(NX): a = j * (NX + 1) + i; fs.append((a, a + 1, a + NX + 2, a + NX + 1))
hem = [f for f in fs if f[0] >= (NZ - 1) * (NX + 1)]; fs = fs[:-NX]
b = obj('cape_hem', vs, hem, 'b98a3e', 0); m = b.modifiers.new('t', 'SOLIDIFY'); m.thickness = .030; m.offset = 0
bm = bmesh.new(); bm.from_mesh(b.data); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS'); bm.to_mesh(b.data); bm.free()
c = obj('cape', vs, fs, CAPE, 0)
bm = bmesh.new(); bm.from_mesh(c.data); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS'); bm.to_mesh(c.data); bm.free(); m = c.modifiers.new('t', 'SOLIDIFY'); m.thickness = .022; m.offset = 0
# ---- round shield on the left arm ----
C0 = V((.60, -.17, 1.02)); Rs = Matrix.Rotation(.42, 3, 'Z') @ Matrix.Rotation(-.06, 3, 'X'); NS = 16; R = .335
def sp(r, a, d): return C0 + Rs @ V((r * math.cos(a), d, r * math.sin(a)))
def dome(r): return -.055 + .047 * (r / R) ** 2
def slab(name, pts, front, thick, col):
    """a flat piece in the shield's own plane: pts (x, z), its face bent like the shield"""
    n = len(pts); vs = []
    for off in (0, thick):
        for x, z in pts: r = math.hypot(x, z); vs.append(sp(r, math.atan2(z, x), dome(r) + front + off))
    return obj(name, vs, [tuple(range(n)), tuple(range(n, 2 * n))[::-1]] + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)], col, 0)
NB = 7; edge = [(-1 + 2 * i / NB) * R * .985 for i in range(NB + 1)]
for i in range(NB):
    x0, x1 = edge[i] + .0025, edge[i + 1] - .0025; xm = (x0 + x1) / 2; top = lambda x: math.sqrt(max(0, R * R - x * x))
    for up in (1, -1):
        paint_ = (up > 0) == (xm < -.001); col = ('4f6b3f', '587546')[i % 2] if paint_ else (WOOD, '9a6438', WOOD2)[(i + (up < 0)) % 3]
        if i == NB // 2: col = '9a6438'
        slab(f'plank{i}_{up}', [(x0, up * .0012), (x1, up * .0012), (x1, up * top(x1) * .55), (x1, up * top(x1)), (xm, up * top(xm)), (x0, up * top(x0)), (x0, up * top(x0) * .55)], (.004, -.003, .002)[i % 3], .032, col)
for i in range(NS):
    a0, a1 = i / NS * math.tau, (i + 1) / NS * math.tau
    obj(f'rim{i}', [sp(R - .020, a0, -.030), sp(R - .020, a1, -.030), sp(R + .045, a1, -.014), sp(R + .045, a0, -.014), sp(R + .045, a0, .045), sp(R + .045, a1, .045), sp(R - .020, a0, .05), sp(R - .020, a1, .05)],
        [(0, 1, 2, 3), (3, 2, 5, 4), (0, 3, 4, 6), (1, 7, 5, 2), (4, 5, 7, 6)], FUR2 if i % 2 else 'b89a70', .001)
def bar(name, x0, z0, x1, z1, w, d0, d1, col):
    e = V((x1 - x0, z1 - z0)).normalized() * (w / 2); q = [(x0 + e.y, z0 - e.x), (x1 + e.y, z1 - e.x), (x1 - e.y, z1 + e.x), (x0 - e.y, z0 + e.x)]
    return obj(name, [sp(math.hypot(x, z), math.atan2(z, x), d) for d in (d0, d1) for x, z in q], [(0, 1, 2, 3), (7, 6, 5, 4)] + [(i, (i + 1) % 4, (i + 1) % 4 + 4, i + 4) for i in range(4)], col, 0)
bar('plank_b0', -.27, .17, .27, .17, .05, .0, .042, WOOD2); bar('plank_b1', -.27, -.17, .27, -.17, .05, .0, .042, WOOD2)    # behind: two battens, a grip
bar('plank_grip', 0, -.19, 0, .19, .036, .042, .068, LEA2)
def disc(name, r0, r1, d0, d1, col, n=8):
    vs = [sp(r0, i / n * math.tau, d0) for i in range(n)] + [sp(r1, i / n * math.tau, d1) for i in range(n)]
    fs = [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)] + [tuple(range(n, 2 * n))]
    return obj(name, vs, fs, col, 0)
disc('boss_ring', .135, .125, -.045, -.066, IRON, 12); disc('boss0', .100, .080, -.064, -.100, STEEL, 10); disc('boss1', .080, .030, -.099, -.135, STEEL, 10)
for i in range(8):
    a = i / 8 * math.tau + .39; p = sp(R * .80, a, dome(R * .80) - .006); box(f'nail{i}', p, (.03, .03, .03), IRON, (0, .78, .42), .007)
# ---- sword in the right hand ----
hand = V((-.506, -.07, .91)); d = V((.56, -.40, -.56)).normalized(); side = d.cross(V((0, -1, 0))).normalized(); thk = d.cross(side).normalized()
def P(t, s=0, k=0): return hand + d * t + side * s + thk * k
limb('grip', [P(-.085), P(.075)], [.026, .026], LEA2, 7, 0)
def across(name, t0, t1, pts, k0, k1, col):
    """a piece that lies across the sword: pts are (along, side), k its half thickness at both ends of the outline"""
    n = len(pts); vs = [P(t, x, k * (k0 if abs(x) < .03 else k1)) for k in (-1, 1) for t, x in pts]
    return obj(name, vs, [tuple(range(n)), tuple(range(n, 2 * n))[::-1]] + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)], col, 0)
across('pommel', 0, 0, [(-.080, -.050), (-.080, .050), (-.105, .052), (-.128, .030), (-.146, 0), (-.128, -.030), (-.105, -.052)], .026, .016, IRON)
across('guard', 0, 0, [(.074, -.098), (.070, 0), (.074, .098), (.106, .092), (.110, 0), (.106, -.092)], .030, .018, IRON)
for k in range(3): limb(f'grip_w{k}', [P(-.055 + k * .05), P(-.040 + k * .05)], [.030, .030], LEA3, 7, 0, False)
prof = [(.105, .052), (.42, .049), (.70, .041), (.80, .030), (.88, .0)]; bv, bf = [], []
for t, w in prof[:-1]: bv += [P(t, -w), P(t, -w * .42, .013), P(t, 0, .006), P(t, w * .42, .013), P(t, w), P(t, w * .42, -.013), P(t, 0, -.006), P(t, -w * .42, -.013)]
bv.append(P(prof[-1][0])); m = len(prof) - 1
for j in range(m - 1):
    for i in range(8): a, b = j * 8 + i, j * 8 + (i + 1) % 8; bf.append((a, b, b + 8, a + 8))
for i in range(8): bf.append(((m - 1) * 8 + i, (m - 1) * 8 + (i + 1) % 8, m * 8))
bf.append(tuple(range(8))[::-1]); bl = obj('blade', bv, bf, BLADE, 0)
bl.data.materials.append(mat(IRON, 0)); bl.data.materials.append(mat(EDGE, 2))
for p in bl.data.polygons:
    off = abs((p.center - hand).dot(side)); p.material_index = 3 if off < .013 else 4 if off > .026 else 1
for o in sc.objects:
    if o.type == 'MESH':
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)
bpy.ops.export_scene.gltf(filepath=sys.argv[1], export_format='GLB')
print('faces', sum(len(o.data.polygons) for o in sc.objects if o.type == 'MESH'), 'parts', len([o for o in sc.objects if o.type == 'MESH']))
