"""Studio photo of a .glb: soft sun + fill, pale ground.  python shoot.py in.glb out.png [turn degrees ...]"""
import bpy, sys, math
from mathutils import Vector
src, out = sys.argv[1:3]; turns = [float(a) for a in sys.argv[3:]] or [-25.0, 0.0, -90.0, 180.0]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=src); C = bpy.context; sc = C.scene
arm = [o for o in sc.objects if o.type == 'ARMATURE']
C.view_layer.update()
pts = [o.matrix_world @ Vector(c) for o in sc.objects if o.type == 'MESH' and o.dimensions.length > 0.05 for c in o.bound_box]
lo = Vector((min(p[i] for p in pts) for i in range(3))); hi = Vector((max(p[i] for p in pts) for i in range(3))); mid = (lo + hi) / 2; h = hi.z - lo.z
root = bpy.data.objects.new('r', None); sc.collection.objects.link(root)
for o in [o for o in sc.objects if o.parent is None and o != root]: o.parent = root
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; bg = w.node_tree.nodes['Background']; bg.inputs[0].default_value = (0.80, 0.86, 0.95, 1); bg.inputs[1].default_value = 0.75
def sun(rx, rz, e, col, ang=25):
    l = bpy.data.lights.new('s', 'SUN'); l.energy = e; l.color = col; l.angle = math.radians(ang); o = bpy.data.objects.new('s', l); sc.collection.objects.link(o); o.rotation_euler = (math.radians(rx), 0, math.radians(rz))
sun(48, -38, 3.2, (1.0, 0.93, 0.83)); sun(62, 115, 1.4, (0.7, 0.82, 1.0))
g = bpy.data.meshes.new('g'); g.from_pydata([(-9, -9, lo.z), (9, -9, lo.z), (9, 9, lo.z), (-9, 9, lo.z)], [], [(0, 1, 2, 3)]); floor = bpy.data.objects.new('floor', g); sc.collection.objects.link(floor); floor.is_shadow_catcher = True
cam = bpy.data.cameras.new('c'); cam.type = 'PERSP'; cam.lens = 110; co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
dist = h * 1.18 * 110 / 36; co.location = (mid.x, mid.y - dist, lo.z + h * 0.62); co.rotation_euler = (math.radians(90 - math.degrees(math.atan((h * 0.12) / dist))), 0, 0)
sc.render.engine = 'CYCLES'; sc.cycles.samples = 16; sc.cycles.use_denoising = True; sc.render.film_transparent = True
sc.render.resolution_x, sc.render.resolution_y = 560, 800; sc.view_settings.view_transform = 'Standard'
for i, t in enumerate(turns):
    root.rotation_euler = (0, 0, math.radians(t)); sc.render.filepath = f'{out[:-4]}_{i}.png'; bpy.ops.render.render(write_still=True)
