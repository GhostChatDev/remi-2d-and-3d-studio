"""A low-poly viking, built piece by piece.   python vik.py out.glb"""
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
METAL = {'c9ced2', '8b9096', 'aeb3b8', 'e9edf0'}
SKIN, SKIN2, HAIR, HAIR2, FUR, FUR2 = 'e0a075', 'c8825c', 'b4481c', '96360f', 'e8d6b0', 'c9b08a'
LEA, LEA2, LEA3, CAPE, CAPE2, OLIVE, PANT, WOOD, WOOD2 = '7a3f22', '5a2c18', '9a5a30', '56683c', '42522f', '6e7248', '46322a', '8a5530', '6e3f20'
STEEL, IRON, BLADE, EDGE = 'c9ced2', '8b9096', 'aeb3b8', 'e9edf0'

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

# ---- legs and boots ----
for s in (-1, 1):
    x = .175 * s
    loft(f'thigh{s}', [(x * .9, 0, 1.02, .125, .13), (x * 1.02, 0, .80, .11, .115), (x * 1.1, -.005, .56, .085, .09)], PANT, 8, .006)
    loft(f'shin{s}', [(x * 1.1, -.005, .56, .095, .10), (x * 1.18, .01, .40, .10, .11), (x * 1.22, .005, .20, .07, .08), (x * 1.24, .0, .08, .085, .095)], LEA2, 8, .004)
    loft(f'foot{s}', [(x * 1.25, -.035, .0, .10, .17), (x * 1.25, -.04, .055, .105, .175), (x * 1.25, -.015, .11, .085, .13), (x * 1.24, .0, .14, .07, .085)], LEA2, 8, .003)
    loft(f'sole{s}', [(x * 1.25, -.038, -.012, .108, .18), (x * 1.25, -.038, .018, .108, .18)], LEA2, 8, .0)
    cuff = [(x * 1.14, 0, .40, .115, .125), (x * 1.13, -.004, .475, .15, .16), (x * 1.11, -.005, .545, .135, .14), (x * 1.1, -.005, .57, .095, .10)]
    loft(f'cuff{s}', cuff, FUR2, 9, .016)
    for k, zz in enumerate((.19, .33)): loft(f'strap{s}{k}', [(x * 1.21, .006, zz, .092, .102), (x * 1.20, .006, zz + .035, .098, .108)], LEA3, 8, .002, False)
    box(f'buck{s}', (x * 1.21, -.105, .35), (.045, .018, .045), STEEL, bev=.006)
# ---- hips, tunic skirt, belt ----
loft('hips', [(0, .005, .92, .21, .14), (0, .005, 1.10, .215, .145)], PANT, 10)
def skirt(name, z0, z1, r0, r1, col, a0, a1, n, drop=.05, out=0):
    vs, fs = [], []
    for i in range(n + 1):
        a = a0 + (a1 - a0) * i / n
        vs.append(((r1[0] + out) * math.cos(a), (r1[1] + out) * math.sin(a), z1))
        vs.append(((r0[0] + out) * math.cos(a), (r0[1] + out) * math.sin(a), z0 + (drop if i % 2 else 0)))
    for i in range(n): fs.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
    o = obj(name, vs, fs, col, .006); m = o.modifiers.new('t', 'SOLIDIFY'); m.thickness = .018; m.offset = 0
    return o
skirt('tunic', .70, 1.07, (.31, .22), (.225, .155), OLIVE, 0, math.tau, 16, .055)
skirt('hem', .665, .80, (.315, .225), (.29, .20), FUR2, 0, math.tau, 16, .055, -.012)
for i, (a, w) in enumerate([(-math.pi / 2 - .62, .20), (-math.pi / 2 - .21, .19), (-math.pi / 2 + .21, .19), (-math.pi / 2 + .62, .20), (math.pi / 2, .5)]):
    skirt(f'flap{i}', .66 + .03 * (i % 2), 1.06, (.33, .245), (.235, .165), LEA if i % 2 else LEA3, a - w, a + w, 2, -.06, .012)
loft('belt', [(0, 0, 1.055, .247, .172), (0, 0, 1.085, .257, .182), (0, 0, 1.135, .25, .176)], LEA2, 12, .002, False)
box('buckle', (0, -.186, 1.095), (.135, .03, .12), IRON, bev=.014)
box('buckle2', (0, -.206, 1.095), (.092, .02, .08), STEEL, bev=.012)
loft('knob', [(0, -.218, 1.075, .02, .012), (0, -.228, 1.095, .03, .014), (0, -.218, 1.115, .02, .012)], IRON, 8, 0)
box('pouch', (-.20, -.15, 1.0), (.11, .08, .13), LEA2, (0, .08, .35), .022, taper=1.08)
box('flapp', (-.20, -.196, 1.045), (.115, .022, .055), LEA3, (0, .08, .35), .008)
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
obj('nose', [(-.012, -.115, 1.868), (.012, -.115, 1.868), (0, -.158, 1.815), (-.030, -.112, 1.808), (.030, -.112, 1.808), (0, -.118, 1.800)], [(0, 1, 2), (0, 2, 3), (1, 4, 2), (2, 5, 3), (2, 4, 5), (0, 3, 5, 4, 1)], SKIN2, 0, False)
for s in (-1, 1):
    box(f'socket{s}', (.047 * s, -.111, 1.853), (.05, .014, .03), SKIN2, (0, 0, .18 * s), .005)
    box(f'white{s}', (.047 * s, -.119, 1.851), (.028, .006, .014), 'efe8de', (0, 0, .18 * s))
    box(f'iris{s}', (.043 * s, -.1235, 1.851), (.012, .004, .013), '2e3a28', (0, 0, .18 * s))
    box(f'brow{s}', (.048 * s, -.121, 1.877), (.072, .03, .02), HAIR2, (0, -.24 * s, .2 * s), .006)
    loft(f'ear{s}', [(.12 * s, .012, 1.81, .012, .02), (.127 * s, .012, 1.845, .018, .032), (.12 * s, .012, 1.875, .012, .022)], SKIN2, 6, 0)
# ---- beard and moustache ----
beard = [(0, -.085, 1.445, .016, .012), (0, -.155, 1.52, .062, .032), (0, -.165, 1.61, .108, .05), (0, -.12, 1.69, .128, .062), (0, -.075, 1.745, .128, .075), (0, -.045, 1.775, .128, .07)]
loft('beard', beard, HAIR, 9, .011, phase=.25)
for s in (-1, 1):
    limb(f'mus{s}', [(0, -.125, 1.793), (.05 * s, -.128, 1.785), (.095 * s, -.11, 1.745), (.105 * s, -.108, 1.68)], [.022, .026, .02, .004], HAIR2, 6)
    limb(f'side{s}', [(.112 * s, -.012, 1.87), (.115 * s, -.045, 1.80), (.09 * s, -.085, 1.73)], [.018, .03, .025], HAIR, 6)
    limb(f'braid{s}', [(.045 * s, -.17, 1.60), (.058 * s, -.205, 1.53), (.055 * s, -.20, 1.475), (.052 * s, -.19, 1.44)], [.026, .024, .015, .004], HAIR2, 6)
    loft(f'bead{s}', [(.056 * s, -.202, 1.47, .019, .019), (.056 * s, -.202, 1.493, .019, .019)], STEEL, 6, 0)
box('mouth', (0, -.128, 1.767), (.045, .01, .011), '6e2a20')
# ---- hair ----
cap = [(0, .052, 1.80, .10, .085), (0, .045, 1.86, .134, .115), (0, .035, 1.925, .137, .132), (0, .022, 1.98, .115, .128), (0, .015, 2.015, .065, .085), (0, .012, 2.028, .02, .03)]
loft('cap', cap, HAIR, 11, .009)
for i, x in enumerate((-.085, -.043, 0, .043, .085)):
    limb(f'lock{i}', [(x, -.085, 1.955 + .012 * (i == 2)), (x * 1.1, -.045, 2.03 - abs(x) * .25), (x * 1.15, .06, 2.025 - abs(x) * .3), (x, .15, 1.95)], [.018, .036, .034, .012], HAIR if i % 2 else HAIR2, 6, .006)
limb('tail', [(0, .10, 1.99), (0, .19, 1.985), (0, .225, 1.90), (0, .20, 1.78), (0, .215, 1.68)], [.045, .058, .052, .036, .006], HAIR, 7, .008)
loft('tie', [(0, .15, 1.975, .05, .03), (0, .185, 1.975, .05, .03)], LEA2, 7, 0)
for s in (-1, 1): limb(f'back{s}', [(.105 * s, .05, 1.94), (.125 * s, .09, 1.82), (.11 * s, .12, 1.70), (.09 * s, .13, 1.62)], [.03, .045, .036, .006], HAIR2, 6, .007)
# ---- arms and hands ----
for s in (-1, 1):
    sh, el, wr = V((.335 * s, .01, 1.53)), V((.455 * s, .02, 1.245)), V((.50 * s, -.045, .975))
    limb(f'upper{s}', [sh, sh.lerp(el, .45), el], [.098, .092, .064], SKIN, 8)
    limb(f'sleeve{s}', [sh + V((0, 0, .03)), sh.lerp(el, .28)], [.115, .102], OLIVE, 9, .007)
    limb(f'band{s}', [sh.lerp(el, .50), sh.lerp(el, .66)], [.094, .090], LEA2, 8, .002, False)
    limb(f'fore{s}', [el, el.lerp(wr, .35), wr], [.066, .080, .050], SKIN2, 8)
    limb(f'bracer{s}', [el.lerp(wr, .20), el.lerp(wr, .55), el.lerp(wr, .93)], [.090, .082, .064], LEA, 8, .003)
    for k, t in enumerate((.28, .62, .86)): limb(f'bst{s}{k}', [el.lerp(wr, t), el.lerp(wr, t + .07)], [.095 - .028 * t, .093 - .028 * t], IRON if k == 1 else LEA2, 8, 0, False)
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
for i in range(16):
    a = i / 16 * math.tau; front = math.sin(a) < -.75
    if front: continue
    clump(f'collar{i}', (.215 * math.cos(a), .02 + .15 * math.sin(a), 1.625 + .015 * (i % 2)), .082, FUR if i % 3 else FUR2, (1.1, 1, .8))
for s in (-1, 1):
    for i, (dx, dy, dz, r) in enumerate([(.33, -.03, 1.60, .12), (.42, .0, 1.555, .11), (.30, -.11, 1.56, .085), (.39, .09, 1.56, .10), (.26, .08, 1.625, .09), (.455, -.05, 1.49, .075), (.235, -.13, 1.595, .07), (.44, .07, 1.48, .07)]):
        clump(f'pad{s}{i}', (dx * s, dy, dz), r, FUR if i % 3 else FUR2, (1.05, .95, .78))
    for i, (dx, dy) in enumerate([(.45, -.07), (.50, .01), (.42, .11), (.33, -.14)]):
        limb(f'tuft{s}{i}', [(dx * s, dy, 1.54), ((dx + .045) * s, dy * 1.15, 1.44 - .02 * (i % 2))], [.052, .004], FUR2, 5, .006)
# ---- cape ----
NX, NZ = 12, 8; vs, fs = [], []
for j in range(NZ + 1):
    t = j / NZ; z = 1.60 - t * 1.30; w = .31 + .26 * t
    for i in range(NX + 1):
        u = i / NX * 2 - 1
        fold = (i % 2) * .065 * min(1, t * 2.2)
        y = .135 + .15 * t + fold - .10 * u * u * (1 - t * .6)
        vs.append((u * w, y, z + (.05 * (i % 2) if j == NZ else 0) + .03 * abs(u) * t))
for j in range(NZ):
    for i in range(NX): a = j * (NX + 1) + i; fs.append((a, a + 1, a + NX + 2, a + NX + 1))
c = obj('cape', vs, fs, CAPE, .006); m = c.modifiers.new('t', 'SOLIDIFY'); m.thickness = .022; m.offset = 0
# ---- round shield on the left arm ----
C0 = V((.60, -.17, 1.02)); Rs = Matrix.Rotation(.42, 3, 'Z') @ Matrix.Rotation(-.06, 3, 'X'); NS = 16; R = .335
def sp(r, a, d): return C0 + Rs @ V((r * math.cos(a), d, r * math.sin(a)))
for i in range(NS):
    a0, a1 = i / NS * math.tau, (i + 1) / NS * math.tau; wc = (WOOD, WOOD, WOOD2, '9a6438')[(i // 2) % 4]
    obj(f'plank{i}', [sp(0, a0, -.055), sp(R * .55, a0, -.040), sp(R * .55, a1, -.040), sp(R, a0, -.008), sp(R, a1, -.008), sp(0, a0, .03), sp(R, a0, .045), sp(R, a1, .045)],
        [(0, 1, 2), (1, 3, 4, 2), (5, 7, 6), (3, 6, 7, 4)], wc, .002)
    obj(f'rim{i}', [sp(R - .012, a0, -.032), sp(R - .012, a1, -.032), sp(R + .045, a1, -.012), sp(R + .045, a0, -.012), sp(R + .045, a0, .045), sp(R + .045, a1, .045), sp(R - .012, a0, .05), sp(R - .012, a1, .05)],
        [(0, 1, 2, 3), (3, 2, 5, 4), (0, 3, 4, 6), (1, 7, 5, 2), (4, 5, 7, 6)], FUR2 if i % 2 else 'b89a70', .001)
def disc(name, r0, r1, d0, d1, col, n=8):
    vs = [sp(r0, i / n * math.tau, d0) for i in range(n)] + [sp(r1, i / n * math.tau, d1) for i in range(n)]
    fs = [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)] + [tuple(range(n, 2 * n))]
    return obj(name, vs, fs, col, 0)
disc('boss0', .095, .08, -.05, -.085, IRON); disc('boss1', .06, .025, -.085, -.125, STEEL)
for i in range(6):
    a = i / 6 * math.tau + .3; p = sp(R * .74, a, -.035); box(f'nail{i}', p, (.03, .03, .03), IRON, (0, .78, .42), .007)
# ---- sword in the right hand ----
hand = V((-.506, -.07, .91)); d = V((.56, -.40, -.56)).normalized(); side = d.cross(V((0, -1, 0))).normalized(); thk = d.cross(side).normalized()
def P(t, s=0, k=0): return hand + d * t + side * s + thk * k
limb('grip', [P(-.085), P(.075)], [.026, .026], LEA2, 7, 0)
clump('pommel', P(-.115), .04, IRON, (1, 1, 1), 0)
g = [P(.075, -.115, 0), P(.10, -.03, .032), P(.075, .115, 0), P(.10, -.03, -.032), P(.135, 0, 0), P(.065, 0, 0)]
obj('guard', g, [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (1, 0, 5), (2, 1, 5), (3, 2, 5), (0, 3, 5)], IRON)
prof = [(.11, .048), (.45, .052), (.72, .042), (.88, .0)]
bv, bf = [], []
for t, w in prof[:-1]: bv += [P(t, -w), P(t, 0, .016), P(t, w), P(t, 0, -.016)]
bv.append(P(prof[-1][0]))
for j in range(2):
    for i in range(4): a, b = j * 4 + i, j * 4 + (i + 1) % 4; bf.append((a, b, b + 4, a + 4))
for i in range(4): bf.append((8 + i, 8 + (i + 1) % 4, 12))
bf.append((3, 2, 1, 0))
bl = obj('blade', bv, bf, BLADE, 0)
for p in bl.data.polygons: p.material_index = 2 if p.center.dot(thk) > hand.dot(thk) else 0
for o in sc.objects:
    if o.type == 'MESH':
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)
bpy.ops.export_scene.gltf(filepath=sys.argv[1], export_format='GLB')
print('faces', sum(len(o.data.polygons) for o in sc.objects if o.type == 'MESH'), 'parts', len([o for o in sc.objects if o.type == 'MESH']))
