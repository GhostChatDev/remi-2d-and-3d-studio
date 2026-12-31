"""Sculpt and bake: the flat body of lowpoly.py gets solid hair, thick hems, and one picture with everything pressed into it. Runs in Blender's own Python.
    <blender python> sculpt.py low.glb hair.npz out.glb [size=1024] [locks=260]"""
import sys, math
import bpy, bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
low, hair, out = sys.argv[1:4]; more = dict(a.split('=', 1) for a in sys.argv[4:]); SIZE = int(more.get('size', 1024)); LOCKS = int(more.get('locks', 260))
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=low); C = bpy.context
arm = next(o for o in C.scene.objects if o.type == 'ARMATURE'); arm.data.pose_position = 'REST'; C.view_layer.update()
meshes = [o for o in C.scene.objects if o.type == 'MESH' and o.parent is not None and len(o.data.vertices) > 40]
for o in [o for o in C.scene.objects if o.type == 'MESH' and o not in meshes]: bpy.data.objects.remove(o)
print('IN', [(o.name, len(o.data.polygons)) for o in meshes])


def only(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); C.view_layer.objects.active = o


def use(o, kind, **k):
    only(o); m = o.modifiers.new('m', kind)
    for a, b in k.items(): setattr(m, a, b)
    while o.modifiers.find(m.name) > 0: bpy.ops.object.modifier_move_up(modifier=m.name)
    bpy.ops.object.modifier_apply(modifier=m.name)


# 1. The hair: all strands made thick, melted into one closed body, smoothed, and cut into big planes.
d = np.load(hair); p = np.c_[d['p'][:, 0], -d['p'][:, 2], d['p'][:, 1]]; used, t = np.unique(d['t'], return_inverse=True); t = t.reshape(-1, 3); tall = max(o.dimensions.z for o in meshes) or 1
m = bpy.data.meshes.new('hair'); m.from_pydata(p[used].tolist(), [], t.tolist()); m.update(); h = bpy.data.objects.new('hair', m); C.collection.objects.link(h)
span = float(np.ptp(p[used], 0).max()); print('HAIR', len(t), 'span', round(span, 3))
only(h); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=span * .0004); bpy.ops.object.mode_set(mode='OBJECT')
use(h, 'SOLIDIFY', thickness=span * .055, offset=0.0); use(h, 'REMESH', mode='VOXEL', voxel_size=span * .016)
use(h, 'SMOOTH', factor=.5, iterations=7)
bm = bmesh.new(); bm.from_mesh(h.data); parts, seen = [], set()                      # loose crumbs go
for v in bm.verts:
    if v in seen: continue
    todo, part = [v], []
    seen.add(v)
    while todo:
        a = todo.pop(); part.append(a)
        for e in a.link_edges:
            b = e.other_vert(a)
            if b not in seen: seen.add(b); todo.append(b)
    parts.append(part)
most = max(map(len, parts)); bmesh.ops.delete(bm, geom=[v for q in parts if len(q) < most * .04 for v in q], context='VERTS'); bm.to_mesh(h.data); bm.free()
use(h, 'DECIMATE', decimate_type='COLLAPSE', ratio=min(1, LOCKS / max(len(h.data.polygons) * 2, 1)), use_collapse_triangulate=True)
print('HAIR cut to', len(h.data.polygons)); g = h.vertex_groups.new(name='head'); g.add(range(len(h.data.vertices)), 1.0, 'REPLACE')
from mathutils.kdtree import KDTree
mid = p[d['t']].mean(1); kd = KDTree(len(mid))
for i, q in enumerate(mid): kd.insert(q, i)
kd.balance(); lin = lambda c: tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c)
cols = [np.median(d['c'][[i for _, i, _ in kd.find_n(f.center, 40)]], axis=0) for f in h.data.polygons]; light = np.array([c.mean() for c in cols]); cut = np.quantile(light, [.33, .66]); tone = [np.mean([c for c, l in zip(cols, light) if (l > cut).sum() == k], axis=0) for k in range(3)]
face_col = {'hair': [lin(tone[(l > cut).sum()]) for l in light]}

# 2. One colour for each flat face, as lowpoly.py chose it; the face keeps its drawn picture.
for o in meshes:
    a = o.data.color_attributes[0] if o.data.color_attributes else None; pic = next((n.image for s in o.material_slots if s.material and s.material.node_tree for n in s.material.node_tree.nodes if n.type == 'TEX_IMAGE'), None); o['pic'] = pic.name if pic else ''
    if a is not None and not pic:
        face_col[o.name] = [tuple(a.data[(f.loop_start if a.domain == 'CORNER' else o.data.vertices[o.data.loops[f.loop_start].vertex_index].index)].color[:3]) for f in o.data.polygons]

# 3. Cloth gets thickness: a rim that stands open (hem, sleeve, cuff, collar) is folded in.
for o in meshes:
    if o['pic']: continue
    keep = face_col[o.name]; at = o.data.attributes.new('was', 'INT', 'FACE'); at.data.foreach_set('value', range(len(keep))); only(o)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=tall * .0002); bpy.ops.mesh.select_all(action='DESELECT'); bpy.ops.object.mode_set(mode='OBJECT')
    bm = bmesh.new(); bm.from_mesh(o.data); lay = bm.faces.layers.int['was']; rim = [e for e in bm.edges if e.is_boundary]; n0 = len(bm.faces); bm.normal_update()
    tree = BVHTree.FromBMesh(bm); bm.faces.ensure_lookup_table(); good = []              # a lining close under another cloth gets no hem: it would come through
    for e in rim:
        c = (e.verts[0].co + e.verts[1].co) / 2; near = [i for _, _, i, _ in tree.find_nearest_range(c, tall * .02) if not (set(bm.faces[i].verts) & set(e.verts))]
        if not near and e.calc_length() > tall * .01: good.append(e)
    rim = good; print('HEMS', len(rim))
    r = bmesh.ops.extrude_edge_only(bm, edges=rim); vs = [v for v in r['geom'] if isinstance(v, bmesh.types.BMVert)]; bm.normal_update(); dv = bm.verts.layers.deform.active
    back = {}
    for v in vs:
        old = next((e.other_vert(v) for e in v.link_edges if e.other_vert(v) not in vs), None)
        if old is None: continue
        n = sum((f.normal for f in old.link_faces if f[lay] >= 0 and not any(x in vs for x in f.verts)), Vector())
        up = sum(((e.other_vert(old).co - old.co) for e in old.link_edges if e.other_vert(old) not in vs), Vector())
        if n.length > 0: v.co = old.co - n.normalized() * tall * .008 + (up.normalized() * tall * .004 if up.length > 0 else Vector())
    for f in bm.faces:
        if any(v in vs for v in f.verts): f[lay] = next((g[lay] for e in f.edges for g in e.link_faces if g is not f and not any(v in vs for v in g.verts)), 0)
    bm.to_mesh(o.data); bm.free(); w = [0] * len(o.data.polygons); o.data.attributes['was'].data.foreach_get('value', w); face_col[o.name] = [keep[i] if 0 <= i < len(keep) else keep[0] for i in w]; print('THICK', o.name, n0, '->', len(o.data.polygons))

# 4. Everything becomes one body with one picture, each flat face its own field.
alls = meshes + [h]
for o in alls:
    if o.data.color_attributes.get('flat'): continue
    a = o.data.color_attributes.new('flat', 'FLOAT_COLOR', 'CORNER'); c = face_col.get(o.name)
    for f in o.data.polygons:
        f.use_smooth = False
        for i in f.loop_indices: a.data[i].color = (*c[f.index], 1) if c else (1, 1, 1, 1)
    has = o.data.uv_layers[0].name if o.data.uv_layers else None
    if has: o.data.uv_layers[0].name = 'old'
    new = o.data.uv_layers.new(name='bake'); o.data.uv_layers.active = new
bpy.ops.object.select_all(action='DESELECT')
for o in alls: o.select_set(True)
C.view_layer.objects.active = meshes[0]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(22), island_margin=0.0, area_weight=0.0); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
for o in alls:                                               # a face is looked at from near: it gets more room
    if o.get('pic'):
        for d_ in o.data.uv_layers['bake'].data: d_.uv = d_.uv * 2.6
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(udim_source='CLOSEST_UDIM', rotate=True, scale=True, margin_method='FRACTION', margin=.0025, shape_method='AABB'); bpy.ops.object.mode_set(mode='OBJECT')


def image(name): return bpy.data.images.new(name, SIZE, SIZE, float_buffer=True, is_data=True)


C.scene.render.engine = 'CYCLES'; C.scene.cycles.device = 'CPU'; C.scene.cycles.samples = 24; C.scene.render.bake.margin = 6; C.scene.render.bake.use_selected_to_active = False
world = bpy.data.worlds.new('w'); C.scene.world = world; got = {}


def bake(name, build, kind='EMIT', samples=24):
    im = image(name); C.scene.cycles.samples = samples
    for o in alls:
        mat = bpy.data.materials.new(name + o.name); mat.use_nodes = True; nt = mat.node_tree; nt.nodes.clear(); end = nt.nodes.new('ShaderNodeOutputMaterial'); em = nt.nodes.new('ShaderNodeEmission'); nt.links.new(em.outputs[0], end.inputs[0]); build(o, nt, em); t = nt.nodes.new('ShaderNodeTexImage'); t.image = im; nt.nodes.active = t; o.data.materials.clear(); o.data.materials.append(mat)
        for f in o.data.polygons: f.material_index = 0
    bpy.ops.object.select_all(action='DESELECT')
    for o in alls: o.select_set(True)
    C.view_layer.objects.active = alls[0]; bpy.ops.object.bake(type=kind, use_clear=True); a = np.empty(SIZE * SIZE * 4, np.float32); im.pixels.foreach_get(a); got[name] = a.reshape(SIZE, SIZE, 4)[..., :3].copy()


def colour(o, nt, em):
    if o.get('pic'):
        u = nt.nodes.new('ShaderNodeUVMap'); u.uv_map = 'old'; t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images[o['pic']]; nt.links.new(u.outputs[0], t.inputs[0]); nt.links.new(t.outputs[0], em.inputs[0])
    else:
        a = nt.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'flat'; nt.links.new(a.outputs[0], em.inputs[0])


def hollow(far):
    def build(o, nt, em):
        a = nt.nodes.new('ShaderNodeAmbientOcclusion'); a.samples = 5; a.inputs['Distance'].default_value = far; nt.links.new(a.outputs['AO'], em.inputs[0])
    return build


def edge(o, nt, em):                                          # how much the surface bends right here: an edge that stands out catches light
    b = nt.nodes.new('ShaderNodeBevel'); b.samples = 4; b.inputs['Radius'].default_value = tall * .006; g = nt.nodes.new('ShaderNodeNewGeometry'); dot = nt.nodes.new('ShaderNodeVectorMath'); dot.operation = 'DOT_PRODUCT'; nt.links.new(b.outputs[0], dot.inputs[0]); nt.links.new(g.outputs['True Normal'], dot.inputs[1]); nt.links.new(dot.outputs['Value'], em.inputs[0])


bake('colour', colour, samples=4); bake('near', hollow(tall * .05), samples=12); bake('far', hollow(tall * .22), samples=12); bake('edge', edge, samples=8)
np.savez(out[:-4] + '_bakes.npz', **got); col = got['colour']; near, far, ed = got['near'][..., :1], got['far'][..., :1], np.clip((1 - got['edge'][..., :1]) * 9, 0, 1)
ao = np.clip(near, 0, 1) ** .75 * (.45 + .55 * np.clip(far, 0, 1)); ao = np.clip(ao / .92, 0, 1)
shade = np.concatenate([ao ** .72, ao ** .95, ao ** .92], 2)                      # warm in the hollows, never grey
fin = col * shade; open_ = np.clip((near - .55) / .4, 0, 1); fin = fin + (np.minimum(col * 1.55 + .03, 1) - col) * ed * open_ * .55
im = bpy.data.images.new('skin', SIZE, SIZE); srgb = np.where(fin <= .0031308, fin * 12.92, 1.055 * np.clip(fin, 0, 1) ** (1 / 2.4) - .055); im.pixels.foreach_set(np.concatenate([np.clip(srgb, 0, 1), np.ones((SIZE, SIZE, 1))], 2).astype(np.float32).ravel()); im.filepath_raw = out[:-4] + '.png'; im.file_format = 'PNG'; im.save(); im.pack()
mat = bpy.data.materials.new('low'); mat.use_nodes = True; bs = next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'); t = mat.node_tree.nodes.new('ShaderNodeTexImage'); t.image = im; mat.node_tree.links.new(t.outputs[0], bs.inputs['Base Color']); bs.inputs['Roughness'].default_value = .95; bs.inputs['Metallic'].default_value = 0
for o in alls:
    o.data.materials.clear(); o.data.materials.append(mat)
    for a in list(o.data.color_attributes): o.data.color_attributes.remove(a)
    for l in [l.name for l in o.data.uv_layers if l.name != 'bake']: o.data.uv_layers.remove(o.data.uv_layers[l])
h.parent = arm; x = h.modifiers.new('Armature', 'ARMATURE'); x.object = arm
bpy.ops.object.select_all(action='DESELECT')
for o in alls: o.select_set(True)
C.view_layer.objects.active = meshes[0]; bpy.ops.object.join(); one = C.view_layer.objects.active; only(one); arm.data.pose_position = 'POSE'
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_animations=True, export_animation_mode='ACTIONS', export_yup=True); print('OUT', out, len(one.data.polygons), 'faces')
