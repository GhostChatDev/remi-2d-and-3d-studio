"""Hand-painted look for a low-poly body: its plain colours become one picture full of brush strokes, with shade in the
hollows and light on the edges, painted in 3D so no seam shows. Shape, bones and moves stay.
    python paint.py in.glb out.glb [size=2048] [strokes=1.0] [seed=4]
or, with Blender alone: blender -b --python tools/pictures/lowpoly/blender.py -- paint.py in.glb out.glb"""
import bpy, bmesh, sys, math, os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from near import Near, spread
from mathutils import Vector
src, out = sys.argv[1:3]; opt = dict(a.split('=') for a in sys.argv[3:]); SIZE = int(opt.get('size', 2048)); AMOUNT = float(opt.get('strokes', 1.0))
rng = np.random.default_rng(int(opt.get('seed', 4)))
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=src); sc = bpy.context.scene
for o in [o for o in sc.objects if o.type == 'MESH' and not o.data.materials]: bpy.data.objects.remove(o)
rigs = [o for o in sc.objects if o.type == 'ARMATURE']
for r in rigs: r.data.pose_position = 'REST'
objs = [o for o in sc.objects if o.type == 'MESH']
bpy.ops.object.select_all(action='DESELECT')
for o in objs: o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]
if len(objs) > 1: bpy.ops.object.join()
ob = bpy.context.view_layer.objects.active; me = ob.data
bpy.ops.mesh.customdata_custom_splitnormals_clear()
# ---- the plain colour of every face, and which faces are metal ----
pal = {}
def picture(m):
    for n in m.node_tree.nodes:
        if n.type == 'TEX_IMAGE' and n.image:
            im = n.image
            if im.name not in pal: a = np.empty(im.size[0] * im.size[1] * 4, np.float32); im.pixels.foreach_get(a); pal[im.name] = a.reshape(im.size[1], im.size[0], 4)
            return pal[im.name]
old = me.uv_layers[0].data if me.uv_layers else None
def srgb(x): return np.where(x <= .0031308, x * 12.92, 1.055 * np.power(np.maximum(x, 0), 1 / 2.4) - .055)
col, metal = [], []
for p in me.polygons:
    m = me.materials[p.material_index]; im = picture(m); b = m.node_tree.nodes.get('Principled BSDF')
    if im is not None and old:
        u, v = old[p.loop_start].uv; col.append(im[int(v % 1 * im.shape[0]), int(u % 1 * im.shape[1]), :3].copy())
    else: col.append(srgb(np.array(b.inputs['Base Color'].default_value[:3], np.float32)))
    metal.append('metal' in m.name or b.inputs['Metallic'].default_value > .3)
for p, mm in zip(me.polygons, metal): p.material_index = 1 if mm else 0; p.use_smooth = False
bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bm.to_mesh(me); bm.free(); me.update()
col = np.array(col, np.float32); metal = np.array(metal)
assert len(col) == len(me.polygons), 'faces changed while joining points'
# ---- which piece each face belongs to, and which way the piece runs ----
root = list(range(len(me.vertices)))
def find(a):
    while root[a] != a: root[a] = root[root[a]]; a = root[a]
    return a
for p in me.polygons:
    for v in p.vertices[1:]: root[find(v)] = find(p.vertices[0])
piece = np.array([find(p.vertices[0]) for p in me.polygons]); _, piece = np.unique(piece, return_inverse=True); NP = piece.max() + 1
V = np.array([v.co for v in me.vertices], np.float32)
axis = np.zeros((NP, 3)); span = np.zeros(NP); low = np.zeros(NP); high = np.zeros(NP)
for k in range(NP):
    pts = V[sorted({v for i in np.flatnonzero(piece == k) for v in me.polygons[i].vertices})]; c = pts - pts.mean(0)
    _, sv, vt = np.linalg.svd(c, full_matrices=False); axis[k] = vt[0] if sv[0] > 1.25 * sv[1] else (0, 0, 1)
    span[k] = np.ptp(pts, axis=0).max(); low[k] = pts[:, 2].min(); high[k] = pts[:, 2].max()
# ---- unwrap ----
for l in list(me.uv_layers): me.uv_layers.remove(l)
me.uv_layers.new(name='paint')
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0015); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True, margin=0.0015); bpy.ops.object.mode_set(mode='OBJECT')
# ---- where on the body every dot of the picture lies ----
me.calc_loop_triangles(); uv = np.array([d.uv for d in me.uv_layers[0].data], np.float32) * SIZE
T = me.loop_triangles; tid = np.full((SIZE, SIZE), -1, np.int32); P = np.zeros((SIZE, SIZE, 3), np.float32)
for i, t in enumerate(T):
    a, b, c = uv[list(t.loops)]; lo = np.floor(np.minimum(np.minimum(a, b), c) - 1).astype(int).clip(0, SIZE - 1); hi = np.ceil(np.maximum(np.maximum(a, b), c) + 1).astype(int).clip(0, SIZE - 1)
    d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
    if abs(d) < 1e-9: continue
    x, y = np.meshgrid(np.arange(lo[0], hi[0] + 1) + .5, np.arange(lo[1], hi[1] + 1) + .5)
    w0 = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (y - c[1])) / d; w1 = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (y - c[1])) / d; w2 = 1 - w0 - w1
    inside = (w0 > -.02) & (w1 > -.02) & (w2 > -.02)
    if not inside.any(): continue
    ix, iy = x[inside].astype(int), y[inside].astype(int); w = np.stack([w0[inside], w1[inside], w2[inside]], 1)
    tid[iy, ix] = i; P[iy, ix] = w @ V[list(t.vertices)]
on = tid >= 0; pos = P[on]; tri = tid[on]; face = np.array([t.polygon_index for t in T])[tri]; N = len(pos)
normal = np.array([p.normal for p in me.polygons], np.float32)
# ---- shade in the hollows, asked from Blender ----
sc.render.engine = 'CYCLES'; sc.cycles.samples = int(opt.get('ao', 64)); w = bpy.data.worlds.new('w'); sc.world = w; w.light_settings.distance = 0.22
aoimg = bpy.data.images.new('ao', SIZE, SIZE, float_buffer=True)
keep = list(me.materials); tmp = bpy.data.materials.new('bake'); tmp.use_nodes = True; node = tmp.node_tree.nodes.new('ShaderNodeTexImage'); node.image = aoimg; tmp.node_tree.nodes.active = node
for k in range(len(me.materials)): me.materials[k] = tmp
if rigs: 
    for md in [m for m in ob.modifiers if m.type == 'ARMATURE']: md.show_render = False
bpy.ops.object.bake(type='AO', margin=4)
a = np.empty(SIZE * SIZE * 4, np.float32); aoimg.pixels.foreach_get(a); ao = a.reshape(SIZE, SIZE, 4)[..., 0][on]
for k, m in enumerate(keep): me.materials[k] = m
# ---- paint ----
base = col[face]
def hsv_shift(c, dv, warm):
    """lighter or darker, and warmer (+) or cooler (-)"""
    return np.clip(c * (1 + dv) + warm * np.array([.06, .012, -.055]), 0, 1)
skin = (base[:, 0] > .65) & (base[:, 0] - base[:, 2] > .2) & (base[:, 0] - base[:, 1] > .14) & (base[:, 1] < .75)
canvas = base.copy()
fp = piece[face]; fn = normal[face]
by_piece = np.argsort(fp, kind='stable'); part = np.split(by_piece, np.searchsorted(fp[by_piece], np.arange(1, NP))); trees = {}
def around(k, p, r):
    """the dots of one piece near a place: a stroke never leaves its piece, so nothing else is searched"""
    if k not in trees: trees[k] = Near(pos[part[k]])
    return part[k][trees[k].query_ball_point(p, r)]
def strokes(count, length, width, spread, alpha, value, hue, lit=False):
    """brush strokes: a long ragged oval along the piece, with the streaks of the bristles"""
    pick = rng.integers(0, N, int(count * AMOUNT))
    for i in pick:
        k = fp[i]
        if span[k] < .06: continue                                        # eyes and studs stay clean
        n = fn[i]; d = axis[k] - n * np.dot(axis[k], n)
        if np.linalg.norm(d) < .2: d = np.array([0, 0, 1.0]) - n * n[2]
        if np.linalg.norm(d) < .2: d = np.array([1.0, 0, 0]) - n * n[0]
        d = d / np.linalg.norm(d); ang = rng.normal(0, spread); d = d * math.cos(ang) + np.cross(n, d) * math.sin(ang); s = np.cross(n, d)
        L = length * rng.uniform(.6, 1.35); W = width * rng.uniform(.7, 1.3)
        near = around(k, pos[i], L / 2)
        if not len(near): continue
        near = near[fn[near] @ n > .45]
        r = pos[near] - pos[i]; u = r @ d / (L / 2); v = r @ s / (W / 2)
        hit = (np.abs(u) < 1.1) & (np.abs(v) < 1.1); near, u, v = near[hit], u[hit], v[hit]    # further out the stroke is always empty
        ph = rng.uniform(0, 6.28, 3)
        ragged = .22 * np.sin(v * 7.0 + ph[0]) + .12 * np.sin(u * 9.0 + v * 4.0 + ph[1])
        m = np.clip((1 - (u * u * (1 + .4 * (u > 0)) + v * v) + ragged * .6) * 5.0, 0, 1)
        bristle = .72 + .28 * np.sin(v * 11.0 + ph[2] + .6 * np.sin(u * 3.0))
        a_ = (m * bristle * alpha * (.55 if skin[i] else 1.0) * np.clip(1.1 - .5 * np.maximum(u, 0), 0, 1))[:, None]
        dv = rng.uniform(*value) * (.45 if skin[i] else 1.0); warm = rng.uniform(*hue) * (.5 if skin[i] else 1.0)
        canvas[near] = canvas[near] * (1 - a_) + hsv_shift(base[near], dv, warm) * a_
import time; clock = time.time()
strokes(5200, .15, .045, .22, .85, (-.20, .18), (-.6, .7))          # broad first layer
strokes(8500, .090, .017, .24, .90, (-.27, .27), (-.6, .9))         # middle
strokes(6000, .060, .0065, .26, .85, (.16, .46), (.2, 1.0))         # thin light touches
strokes(4500, .065, .0065, .26, .75, (-.42, -.22), (-.8, .1))       # thin dark touches
print('strokes', round(time.time() - clock), 's')
# light from above, cool from below; each piece darker towards its foot
up = fn[:, 2]; z = np.clip((pos[:, 2] - low[fp]) / np.maximum(high[fp] - low[fp], 1e-4), 0, 1)
canvas = hsv_shift(canvas, (.16 * np.maximum(up, 0))[:, None], (.55 * np.maximum(up, 0))[:, None])
canvas = hsv_shift(canvas, (-.20 * np.maximum(-up, 0))[:, None], (-.6 * np.maximum(-up, 0))[:, None])
canvas = hsv_shift(canvas, (-.17 * (1 - z) ** 1.4 + .09 * z ** 2)[:, None], (-.25 * (1 - z) + .2 * z)[:, None])
canvas = hsv_shift(canvas, (.04 * pos[:, 2] - .04)[:, None], 0)     # the face and shoulders lead the eye
dark = np.clip((.92 - ao) / .6, 0, 1)[:, None]                       # hollows: deep and warm, never grey
canvas = canvas * (1 - dark * np.array([.42, .55, .52]))
# light on the edges that stick out
edges = {}
for p in me.polygons:
    for e in p.edge_keys: edges.setdefault(e, []).append(p.index)
sharp = [[] for _ in me.polygons]
for (a_, b_), f in edges.items():
    if len(f) != 2: continue
    n0, n1 = normal[f[0]], normal[f[1]]
    if np.dot(n0, n1) > .84: continue
    if np.dot(n0, V[list(me.polygons[f[1]].vertices)].mean(0) - V[a_]) > 0: continue   # a hollow, not an edge
    for fi in f: sharp[fi].append((V[a_], V[b_]))
order = np.argsort(face, kind='stable'); starts = np.searchsorted(face[order], np.arange(len(me.polygons) + 1))
glow = np.zeros(N, np.float32); wob = .65 + .35 * np.sin(pos @ np.array([91.0, 67.0, 53.0])) * np.sin(pos @ np.array([-37.0, 81.0, 45.0]))
for fi, es in enumerate(sharp):
    ids = order[starts[fi]:starts[fi + 1]]
    if not es or not len(ids): continue
    for a_, b_ in es:
        ab = b_ - a_; t = np.clip((pos[ids] - a_) @ ab / max(ab @ ab, 1e-9), 0, 1); dist = np.linalg.norm(pos[ids] - (a_ + t[:, None] * ab), axis=1)
        glow[ids] = np.maximum(glow[ids], np.clip(1 - dist / (.0075 * wob[ids]), 0, 1))
g = (glow * np.clip(wob, 0, 1) * np.where(skin, .25, 1.0) * (1 - dark[:, 0]))[:, None]
canvas = canvas * (1 - .6 * g) + np.clip(canvas * 1.38 + np.array([.09, .065, .02]), 0, 1) * .6 * g
# metal: a bright slanted gleam
mm = metal[face]
gleam = np.clip(np.sin(pos[:, 2] * 38 + pos[:, 0] * 27) - .35, 0, 1) * mm
canvas = canvas * (1 - .5 * gleam[:, None]) + .5 * gleam[:, None]
# ---- into the picture, edges spread so no seam shows ----
pic = np.zeros((SIZE, SIZE, 3), np.float32); pic[on] = canvas
pic = spread(pic, on)
png = out.rsplit('.', 1)[0] + '.png'
img = bpy.data.images.new('paint', SIZE, SIZE, alpha=False); img.pixels.foreach_set(np.dstack([pic, np.ones((SIZE, SIZE), np.float32)]).astype(np.float32).ravel())
img.filepath_raw = png; img.file_format = 'PNG'; img.save(); img.pack()
for k, name in enumerate(('painted', 'painted_metal')[:len(me.materials)]):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']; t = nt.nodes.new('ShaderNodeTexImage'); t.image = img
    nt.links.new(t.outputs['Color'], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .46 if k else .88; b.inputs['Metallic'].default_value = .35 if k else 0.0
    me.materials[k] = m
for r in rigs:
    r.data.pose_position = 'POSE'
    for md in ob.modifiers:
        if md.type == 'ARMATURE': md.show_render = True
for p in me.polygons: p.use_smooth = False
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_animations=True, export_animation_mode='ACTIONS', export_yup=True)
print('OK faces', len(me.polygons), 'pieces', NP, 'painted dots', N, 'ao', round(float(ao.mean()), 2))
