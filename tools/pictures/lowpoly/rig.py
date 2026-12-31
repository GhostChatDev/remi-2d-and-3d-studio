"""Bones and moves for the low-poly viking.   python rig.py out.glb   (runs beside viking.py and builds him first)"""
import sys, os, math, re
HERE = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(HERE, 'viking.py')).read().split("bpy.ops.export_scene")[0])
from mathutils import Quaternion
FPS = 30; sc.render.fps = FPS
# ---- the skeleton: name -> (head, tail, parent) ----
J = {'root': ((0, 0, 0), (0, 0, .2), None), 'hips': ((0, .005, 1.02), (0, .005, 1.14), 'root'), 'spine': ((0, .005, 1.14), (0, -.005, 1.32), 'hips'),
     'chest': ((0, -.005, 1.32), (0, .01, 1.62), 'spine'), 'neck': ((0, .01, 1.62), (0, .0, 1.74), 'chest'), 'head': ((0, .0, 1.74), (0, .0, 2.02), 'neck'),
     'beard': ((0, -.11, 1.74), (0, -.16, 1.48), 'head'), 'tail': ((0, .16, 1.98), (0, .21, 1.68), 'head'),
     'cape1': ((0, .14, 1.60), (0, .19, 1.20), 'chest'), 'cape2': ((0, .19, 1.20), (0, .24, .75), 'cape1'), 'cape3': ((0, .24, .75), (0, .29, .30), 'cape2')}
for s, n in ((1, 'L'), (-1, 'R')):
    J['clav.' + n] = ((.08 * s, .01, 1.55), (.30 * s, .01, 1.54), 'chest')
    J['upper.' + n] = ((.335 * s, .01, 1.53), (.455 * s, .02, 1.245), 'clav.' + n)
    J['fore.' + n] = ((.455 * s, .02, 1.245), (.50 * s, -.045, .975), 'upper.' + n)
    J['hand.' + n] = ((.50 * s, -.045, .975), (.506 * s, -.06, .87), 'fore.' + n)
    J['thigh.' + n] = ((.17 * s, 0, 1.0), (.19 * s, -.005, .56), 'hips')
    J['shin.' + n] = ((.19 * s, -.005, .56), (.215 * s, .005, .13), 'thigh.' + n)
    J['foot.' + n] = ((.215 * s, .005, .13), (.22 * s, -.14, .03), 'shin.' + n)
ad = bpy.data.armatures.new('rig'); rig = bpy.data.objects.new('rig', ad); sc.collection.objects.link(rig); bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
for n, (h, t, p) in J.items():
    b = ad.edit_bones.new(n); b.head = h; b.tail = t
    if p: b.parent = ad.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
# ---- knees and elbows get a joint so no gap opens ----
extra = []
for s in (-1, 1):
    extra.append((clump(f'knee{s}', (.19 * s, -.005, .56), .083, PANT, (1, 1, 1), 0), 'shin', 'thigh'))
    extra.append((clump(f'elbow{s}', (.455 * s, .02, 1.245), .064, SKIN2, (1, 1, 1), 0), 'fore', 'upper'))
    extra.append((clump(f'ankle{s}', (.215 * s, .005, .14), .072, LEA2, (1, 1, 1), 0), 'foot', 'shin'))
# ---- which part hangs on which bone ----
def smooth(t): t = max(0, min(1, t)); return t * t * (3 - 2 * t)
def weights(name, co):
    side = 'L' if co.x > 0 else 'R'
    def one(b): return {b: 1.0}
    base = re.match(r'[a-z]+', name).group(0)
    if base in ('foot', 'sole', 'ankle'): return one('foot.' + side)
    if base in ('shin', 'strap', 'buck', 'cuff'): return one('shin.' + side)
    if base == 'knee': return {'shin.' + side: .5, 'thigh.' + side: .5}
    if base == 'thigh':
        w = smooth((co.z - .92) / .14) * .5; return {'thigh.' + side: 1 - w, 'hips': w}
    if base in ('tunic', 'hem', 'flap'):
        down = smooth((1.05 - co.z) / .36); across = smooth((co.x + .09) / .18)
        front_back = .80 * down
        return {'hips': 1 - front_back, 'thigh.L': front_back * across, 'thigh.R': front_back * (1 - across)}
    if base in ('hips', 'belt', 'buckle', 'knob', 'pouch', 'flapp'): return one('hips')
    if base in ('torso', 'sa', 'sb', 'stud'):
        a = smooth((co.z - 1.10) / .14); b = smooth((co.z - 1.26) / .14)
        return {'hips': 1 - a, 'spine': a * (1 - b), 'chest': a * b}
    if base in ('clasp', 'collar'): return one('chest')
    if base in ('pad', 'tuft'): return {'chest': .55, 'clav.' + side: .45}
    if base == 'neck': return one('neck')
    if base in ('beard', 'braid', 'bead'):
        w = smooth((1.74 - co.z) / .2); return {'head': 1 - w, 'beard': w}
    if base == 'tail':
        w = smooth((1.99 - co.z) / .2); return {'head': 1 - w, 'tail': w}
    if base in ('head', 'nose', 'socket', 'white', 'iris', 'brow', 'ear', 'mus', 'side', 'mouth', 'cap', 'lock', 'tie', 'back'): return one('head')
    if base == 'sleeve' or base == 'band': return one('upper.' + side)
    if base == 'upper':
        w = smooth((co.z - 1.46) / .12) * .5; return {'upper.' + side: 1 - w, 'clav.' + side: w}
    if base == 'elbow': return {'fore.' + side: .5, 'upper.' + side: .5}
    if base in ('fore', 'bracer', 'bst'): return one('fore.' + side)
    if base in ('palm', 'fing', 'thumb'): return one('hand.' + side)
    if base in ('grip', 'pommel', 'guard', 'blade'): return one('hand.R')
    if base in ('plank', 'rim', 'boss', 'nail'): return one('fore.L')
    if base == 'cape':
        a = smooth((1.45 - co.z) / .35); b = smooth((1.05 - co.z) / .35); c = smooth((.68 - co.z) / .3)
        return {'chest': 1 - a, 'cape1': a * (1 - b), 'cape2': b * (1 - c), 'cape3': b * c}
    raise SystemExit('no bone for ' + name)
parts = [o for o in sc.objects if o.type == 'MESH']
for o in parts:
    mw = o.matrix_world
    for v in o.data.vertices:
        for b, w in weights(o.name, mw @ v.co).items():
            if w > .001: (o.vertex_groups.get(b) or o.vertex_groups.new(name=b)).add([v.index], w, 'REPLACE')
# ---- one mesh, one small palette picture instead of dozens of materials ----
cols = []
for o in parts:
    for p in o.data.polygons:
        m = o.data.materials[p.material_index]
        if m.name not in cols: cols.append(m.name)
SW, N = 8, 16
img = bpy.data.images.new('palette', SW * N, SW * N, alpha=True); px = [0.0] * (SW * N * SW * N * 4)
def srgb(x): return x * 12.92 if x <= .0031308 else 1.055 * x ** (1 / 2.4) - .055
assert len(cols) <= N * N
for i, name in enumerate(cols):
    c = bpy.data.materials[name].node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value
    for y in range(SW):
        for x in range(SW):
            k = ((i // N * SW + y) * SW * N + i % N * SW + x) * 4; px[k:k + 4] = [srgb(c[0]), srgb(c[1]), srgb(c[2]), 1.0]
img.pixels = px; img.pack()
def pal(name, metal):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']; t = nt.nodes.new('ShaderNodeTexImage'); t.image = img; t.interpolation = 'Closest'
    nt.links.new(t.outputs['Color'], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .38 if metal else .72; b.inputs['Metallic'].default_value = .55 if metal else 0.0
    return m
cloth_m, metal_m = pal('viking', False), pal('viking_metal', True)
for o in parts:
    uv = o.data.uv_layers.new(name='uv') if not o.data.uv_layers else o.data.uv_layers[0]
    idx = []
    for p in o.data.polygons:
        name = o.data.materials[p.material_index].name; i = cols.index(name); idx.append(1 if name.split('_')[0] in METAL else 0)
        for li in p.loop_indices: uv.data[li].uv = ((i % N + .5) / N, (i // N + .5) / N)
    o.data.materials.clear(); o.data.materials.append(cloth_m); o.data.materials.append(metal_m)
    for p, m in zip(o.data.polygons, idx): p.material_index = m
bpy.ops.object.select_all(action='DESELECT')
for o in parts: o.select_set(True)
bpy.context.view_layer.objects.active = parts[0]; bpy.ops.object.join(); body = bpy.context.view_layer.objects.active; body.name = 'viking'
body.parent = rig; body.modifiers.new('bones', 'ARMATURE').object = rig
# ---- moves. Angles are degrees about the world's axes, on top of the parent's: x<0 swings forward (legs, arms), x>0 bends a knee or leans the body forward; z>0 brings the right shoulder forward; y>0 lifts the right arm out, y<0 the left ----
rest = {b.name: b.matrix_local.to_quaternion() for b in ad.bones}
for pb in rig.pose.bones: pb.rotation_mode = 'QUATERNION'
def world_rot(rx=0, ry=0, rz=0): return Quaternion((0, 0, 1), math.radians(rz)) @ Quaternion((0, 1, 0), math.radians(ry)) @ Quaternion((1, 0, 0), math.radians(rx))
def q_of(v): return v if isinstance(v, Quaternion) else world_rot(*v)
def pose(frame, P, lift=0.0, step=(0, 0)):
    for pb in rig.pose.bones:
        R = rest[pb.name]; q = R.inverted() @ q_of(P.get(pb.name, (0, 0, 0))) @ R
        if pb.name in LAST: q.make_compatible(LAST[pb.name])
        LAST[pb.name] = q.copy(); pb.rotation_quaternion = q; pb.keyframe_insert('rotation_quaternion', frame=frame)
    h = rig.pose.bones['hips']; h.location = rest['hips'].inverted() @ V((step[0], step[1], lift)); h.keyframe_insert('location', frame=frame)
def move(name, frames):
    """frames: list of (frame, pose dict, lift, (x, y) step)"""
    LAST.clear()
    act = bpy.data.actions.new(name); rig.animation_data_create(); rig.animation_data.action = act
    for f in frames: pose(f[0], f[1], f[2] if len(f) > 2 else 0.0, f[3] if len(f) > 3 else (0, 0))
    tr = rig.animation_data.nla_tracks.new(); tr.name = name; tr.strips.new(name, int(frames[0][0]), act); rig.animation_data.action = None
def add(*ds):
    out = {}
    for d in ds:
        for k, v in d.items(): out[k] = tuple(a + b for a, b in zip(out.get(k, (0, 0, 0)), v))
    return out
LAST = {}
def fk(P, bone):
    """how far a bone has turned from rest, and where it begins (before the hips are moved)"""
    h, t, par = J[bone]
    if not par: return q_of(P.get(bone, (0, 0, 0))), V(h)
    pq, ph = fk(P, par)
    return pq @ q_of(P.get(bone, (0, 0, 0))), ph + pq @ (V(h) - V(J[par][0]))
def rest_dir(b): return (V(J[b][1]) - V(J[b][0])).normalized()
def length(b): return (V(J[b][1]) - V(J[b][0])).length
def sword_arm(P, wrist, blade, pole=(-1, .2, -.4)):
    """the right wrist goes to a place and the blade points a way; the elbow bends towards pole"""
    P = dict(P); cq, _ = fk(P, 'clav.R'); S = fk(P, 'upper.R')[1]; a, b = length('upper.R'), length('fore.R')
    d = V(wrist) - S; L = max(.08, min(d.length, (a + b) * .995)); d.normalize(); W = S + d * L
    along = (a * a - b * b + L * L) / (2 * L); off = math.sqrt(max(0, a * a - along * along)); p = V(pole); p = (p - d * p.dot(d)).normalized(); E = S + d * along + p * off
    uw = rest_dir('upper.R').rotation_difference((E - S).normalized()); fw = rest_dir('fore.R').rotation_difference((W - E).normalized())
    hw = V((.56, -.40, -.56)).normalized().rotation_difference(V(blade).normalized())
    P['upper.R'] = cq.inverted() @ uw; P['fore.R'] = uw.inverted() @ fw; P['hand.R'] = fw.inverted() @ hw
    return P
C0_, E0_ = V((.60, -.17, 1.02)), V(J['fore.L'][0])
def shield_arm(P, centre, yaw=-20, roll=55):
    """the middle of the shield goes to a place, its face turned yaw from the front"""
    P = dict(P); cq, _ = fk(P, 'clav.L'); S = fk(P, 'upper.L')[1]; a = length('upper.L')
    rs = world_rot(0, 0, yaw) @ world_rot(0, roll, 0); E = V(centre) - rs @ (C0_ - E0_); E = S + (E - S).normalized() * a
    uw = rest_dir('upper.L').rotation_difference((E - S).normalized())
    P['upper.L'] = cq.inverted() @ uw; P['fore.L'] = uw.inverted() @ rs; P['hand.L'] = (0, 0, 0)
    return P
GUARD = {'upper.L': (-8, -12, 0), 'fore.L': (-28, 0, 0), 'upper.R': (-4, 9, 0), 'fore.R': (-14, 0, 0), 'thigh.L': (-4, -3, 0), 'thigh.R': (5, 3, 0), 'shin.L': (5, 0, 0), 'shin.R': (4, 0, 0), 'foot.R': (-8, -2, 0), 'foot.L': (0, 2, 0)}
# idle: breathing
fr = []
for i in range(0, 61, 5):
    a = math.sin(i / 60 * math.tau); b = math.sin(i / 60 * math.tau - .8)
    fr.append((i, add(GUARD, {'spine': (1.0 * a, 0, 0), 'chest': (1.8 * a, 0, 0), 'head': (-1.5 * a, 0, 2 * b), 'clav.L': (0, -2 * a, 0), 'clav.R': (0, 2 * a, 0), 'upper.R': (-1.5 * a, 1.5 * a, 0), 'beard': (1.5 * b, 0, 0), 'cape1': (2 * b, 0, 0), 'cape2': (2 * b, 0, 0), 'tail': (2 * b, 0, 0)}), -.006 * (1 - a) / 2))
move('idle', fr)
# walk: 32 frames a stride, on the spot
fr = []
for i in range(0, 33, 2):
    t = i / 32 * math.tau; s = math.sin(t); c = math.cos(t)
    def leg(ph):
        sw = math.sin(t + ph); lift_ = max(0.0, math.cos(t + ph))
        th = -30 * sw; kn = 8 + 52 * lift_ ** 1.5 + 6 * max(0, -math.sin(t + ph + .5))
        ft = -(th + kn) * .65 + 12 * max(0.0, math.sin(t + ph - 2.4))
        return th, kn, ft
    tl, kl, fl = leg(0); tr_, kr, fr_ = leg(math.pi)
    P = {'hips': (0, 2.5 * c, -6 * s), 'spine': (3, -1.2 * c, 4 * s), 'chest': (3, -1.2 * c, 5 * s), 'head': (-4, 0, -3 * s), 'neck': (-1, 0, 0),
         'thigh.L': (tl, -2, 0), 'shin.L': (kl, 0, 0), 'foot.L': (fl, 0, 0), 'thigh.R': (tr_, 2, 0), 'shin.R': (kr, 0, 0), 'foot.R': (fr_, 0, 0),
         'upper.L': (-6 + 10 * s, -13, 0), 'fore.L': (-30 + 5 * s, 0, 0), 'upper.R': (-4 - 22 * s, 10, 0), 'fore.R': (-20 - 12 * max(0, s), 0, 0), 'hand.R': (0, 24, 0),
         'beard': (-3 * abs(c), 0, 3 * s), 'tail': (8 - 6 * abs(c), 0, -6 * s), 'cape1': (10 + 3 * math.sin(2 * t), 0, 0), 'cape2': (8 + 5 * math.sin(2 * t - 1), 0, 0), 'cape3': (6 + 8 * math.sin(2 * t - 2), 0, 0)}
    fr.append((i, P, -.035 + .045 * abs(c)))
move('walk', fr)
def torso_pose(tw, lean, legs, cape=1.0):
    """torso twist and lean, the legs, a head that stays on the foe and a cape that swings out clear of the back leg"""
    P = {'hips': (lean * .25, 0, tw * .3), 'spine': (lean * .35, 0, tw * .3), 'chest': (lean * .4, 0, tw * .4), 'head': (-lean * .7, 0, -tw * .85),
         'cape1': ((8 - lean * .2) * cape, 0, -tw * .55), 'cape2': (15 * cape, 0, -tw * .15), 'cape3': (4 * cape, 0, 0), 'beard': (-lean * .3, 0, 0), 'tail': (lean * .4, 0, -tw * .3)}
    P.update(legs); return P
def legs(front, back, kf, kb, spread=6):
    return {'thigh.L': (-front, -spread, 0), 'shin.L': (kf, 0, 0), 'foot.L': (front - kf, 3, 0), 'thigh.R': (back, spread, 0), 'shin.R': (kb, 0, 0), 'foot.R': (-back - kb, -3, 0)}
ready = shield_arm(sword_arm(GUARD, (-.52, -.10, .99), (.45, -.55, -.70)), (.56, -.24, 1.08), 18, 8)
wind = shield_arm(sword_arm(torso_pose(-44, -10, legs(16, 12, 24, 22)), (-.55, .14, 1.90), (.30, .75, .58), (-1, -.2, -.3)), (.40, -.52, 1.20), -5, 45)
mid = shield_arm(sword_arm(torso_pose(-8, 4, legs(30, 22, 34, 20)), (-.56, -.34, 1.90), (.05, -.15, 1.0), (-1, .3, -.2)), (.50, -.40, 1.18), 8, 35)
hit = shield_arm(sword_arm(torso_pose(34, 28, legs(46, 30, 46, 10)), (-.16, -.56, 1.22), (.20, -.95, -.22)), (.64, .02, 1.16), 45, 10)
through = shield_arm(sword_arm(torso_pose(46, 34, legs(46, 30, 50, 12)), (.10, -.46, .90), (.78, -.30, -.55)), (.66, .06, 1.14), 50, 8)
move('attack', [(0, ready), (7, wind, -.04, (0, .05)), (10, wind, -.045, (0, .06)), (12, mid, -.06, (0, -.08)), (14, hit, -.14, (0, -.22)), (18, through, -.17, (0, -.25)), (23, through, -.16, (0, -.24)), (34, ready, 0, (0, 0))])
guard_legs = legs(30, 14, 46, 40, 8)
up = shield_arm(sword_arm(torso_pose(16, 14, guard_legs), (-.54, .16, 1.10), (.25, -.70, -.45), (-1, .6, -.2)), (.14, -.50, 1.30), -6, 55)
push = shield_arm(sword_arm(torso_pose(22, 20, guard_legs), (-.54, .20, 1.10), (.25, -.70, -.45), (-1, .6, -.2)), (.10, -.64, 1.30), -4, 60)
move('block', [(0, ready), (6, up, -.13, (0, -.03)), (12, up, -.13, (0, -.03)), (15, push, -.14, (0, -.12)), (20, up, -.13, (0, -.03)), (30, ready)])
for pb in rig.pose.bones: pb.rotation_quaternion = (1, 0, 0, 0); pb.location = (0, 0, 0)
bpy.ops.export_scene.gltf(filepath=sys.argv[1], export_format='GLB', export_animations=True, export_animation_mode='NLA_TRACKS', export_force_sampling=True, export_yup=True)
print('OK faces', len(body.data.polygons), 'bones', len(ad.bones), 'colours', len(cols))
