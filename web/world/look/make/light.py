"""Bakes all light that does not come straight from the sun: sky, light thrown back by walls, and at night every lamp and window. Blender's Cycles, on the processor.
   python3 make/light.py street day|night [samples]      writes made/baked_<time>.png (root of the light, 1 = 4)"""
import json, math, sys, time, numpy as np, bpy
from PIL import Image
from mathutils import Vector
name, when = sys.argv[1], sys.argv[2]; samples = int(sys.argv[3]) if len(sys.argv) > 3 else 48
data = np.load(f"made/{name}.npz"); meta = json.load(open(f"made/{name}.json")); SIZE = meta.get("light_size", 2048); light = json.load(open("make/light.json"))[when]
LAYER = np.array([.22, .22, .06, .10, .34, .85, .90, .28, .08, .10, .10, .07, .22, .16, .95, .3])     # how bright each surface is, in the mean
lin = lambda c: np.where(c <= .04045, c / 12.92, ((np.maximum(c, 0) + .055) / 1.055) ** 2.4); hexa = lambda h: lin(np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]))
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = "CYCLES"; cy = sc.cycles; cy.device = "CPU"; cy.samples = samples; cy.use_adaptive_sampling = False; cy.max_bounces = 5; cy.diffuse_bounces = 4; cy.sample_clamp_indirect = 6; cy.use_light_tree = True; sc.render.threads_mode = "FIXED"; sc.render.threads = 4
def turn(p): return np.stack([p[:, 0], -p[:, 2], p[:, 1]], 1)
def material(n, emit=False, image=None):
    m = bpy.data.materials.new(n); m.use_nodes = True; t = m.node_tree; t.nodes.clear(); out = t.nodes.new("ShaderNodeOutputMaterial"); a = t.nodes.new("ShaderNodeAttribute"); a.attribute_name = "col"
    s = t.nodes.new("ShaderNodeEmission" if emit else "ShaderNodeBsdfDiffuse"); t.links.new(a.outputs["Color"], s.inputs["Color"]); t.links.new(s.outputs[0], out.inputs["Surface"])
    if image: i = t.nodes.new("ShaderNodeTexImage"); i.image = image; t.nodes.active = i
    return m
def body(n, keys, colour, mat, uv=True):
    P, I, V, C = [], [], [], []; k = 0
    for q in keys:
        g = lambda f: data[f"{q}|{f}"]; p = g("P"); P.append(turn(p)); I.append(g("I").reshape(-1, 3) + k); V.append(g("V")); C.append(colour(q.split("|")[1], g("C"), g("U"))); k += len(p)
    P, I, V, C = map(np.concatenate, (P, I, V, C)); me = bpy.data.meshes.new(n); me.vertices.add(len(P)); me.vertices.foreach_set("co", P.astype("f4").ravel()); me.loops.add(len(I) * 3); me.loops.foreach_set("vertex_index", I.astype("i4").ravel()); me.polygons.add(len(I)); me.polygons.foreach_set("loop_start", np.arange(0, len(I) * 3, 3, dtype="i4"))
    if uv: l = me.uv_layers.new(name="light"); w = V[I.ravel()].copy(); w[:, 1] = 1 - w[:, 1]; l.data.foreach_set("uv", w.astype("f4").ravel())
    a = me.attributes.new("col", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.c_[C, np.ones(len(C))].astype("f4").ravel()); me.update(calc_edges=True); me.materials.append(mat); o = bpy.data.objects.new(n, me); sc.collection.objects.link(o); return o
keys = sorted({k.rsplit("|", 1)[0] for k in data.files}); kind = lambda k: k.split("|")[1]
def surface(m, C, U):
    if m == "probe": return np.full((len(C), 3), .3)
    if m == "sign": return np.full((len(C), 3), .25)
    if m == "paint": return np.full((len(C), 3), .25)
    layer = np.clip((C[:, 3] * 16).astype(int), 0, 15); c = lin(C[:, :3]).copy()
    if m == "ground": c[layer == 10] = 1
    return c * LAYER[layer][:, None]
target = bpy.data.images.new("light", SIZE, SIZE, float_buffer=True, alpha=False); target.colorspace_settings.name = "Non-Color"
main = body("still", [k for k in keys if kind(k) in ("wall", "ground", "paint", "sign", "probe")], surface, material("still", image=target))
ROOM = [hexa(h) for h in ("ffb868", "ffc890", "d8e8f0", "ffc070", "ffc878", "ffce90", "ffb870", "e8d8c0")]
def shine(m, C, U):
    if m == "glass":
        room = (C[:, 0] * 16).astype(int); e = np.zeros((len(C), 3))
        for i, c in enumerate(ROOM): e[room == i + 1] = c * light["shops"]
        # a flat upstairs: the same chance as in glass.gdshader
        s = (np.floor(C[:, 1] * 255 + .5) / 255).astype("f4"); on = (np.modf(np.sin(s * 91.7 + 2 * 47.3) * 43758.5453)[0] % 1) < light["lit_part"]; e[(room == 0) & on] = hexa("ffc080") * light["homes"]; return e
    if m == "lamp": return lin(C[:, :3]) * np.where(C[:, 3] > .85, light["signals"], 0)[:, None]
    return np.full((len(C), 3), .0)
other = body("panes", [k for k in keys if kind(k) in ("glass", "lamp")], shine, material("panes", True), False)
if any(kind(k) == "prop" for k in keys): body("props", [k for k in keys if kind(k) == "prop"], lambda m, C, U: np.full((len(C), 3), .15), material("props"), False)
far = [k for k in keys if kind(k) == "far"]
if far: body("far", far, lambda m, C, U: lin(C[:, :3]) * .7, material("far"), False)
def block(at, size, turn_, z0=0.0):       # cars and trees only throw their shade here
    bpy.ops.mesh.primitive_cube_add(size=1, location=(at[0], -at[2], at[1] + z0 + size[1] / 2), rotation=(0, 0, turn_)); bpy.context.object.scale = (size[0], size[2], size[1])
for c in meta.get("cars", []): block(c[:3], (1.74, .52, 4.3), c[3], .26); block(c[:3], (1.3, .5, 2.2), c[3], .80)
def leaf_ball(at):
    m = bpy.data.materials.get("leaf") or bpy.data.materials.new("leaf"); m.use_nodes = True; t = m.node_tree; t.nodes.clear(); o = t.nodes.new("ShaderNodeOutputMaterial"); x = t.nodes.new("ShaderNodeMixShader"); x.inputs[0].default_value = .45; a = t.nodes.new("ShaderNodeBsdfDiffuse"); a.inputs[0].default_value = (.12, .14, .04, 1); t.links.new(a.outputs[0], x.inputs[1]); t.links.new(t.nodes.new("ShaderNodeBsdfTransparent").outputs[0], x.inputs[2]); t.links.new(x.outputs[0], o.inputs[0])
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1, location=(at[0], -at[2], at[1] + at[3] * .68)); q = bpy.context.object; q.scale = (at[3] * .28, at[3] * .28, at[3] * .26); q.data.materials.append(m)
for q in meta.get("trees", []): leaf_ball(q)
# the sky, turned as in the game
w = bpy.data.worlds.new("sky"); sc.world = w; w.use_nodes = True; bg = w.node_tree.nodes["Background"]
sky = np.asarray(light["flat_sky"], "f4") if "flat_sky" in light else None
if sky is None:
    im = bpy.data.images.load(bpy.path.abspath(f"//made/sky_{when}.hdr") if False else __import__("os").path.abspath(f"made/sky_{when}.hdr")); W, H = im.size; a = np.array(im.pixels[:], "f4").reshape(H, W, 4)[::-1, :, :3]; a = np.minimum(a * light["sky_gain"], light.get("sky_most", 5.0))
    v, u = np.mgrid[0:H, 0:W]; az = ((u + .5) / W - .5) * math.tau; el = ((v + .5) / H - .5) * math.pi; x, y, z = -np.cos(el) * np.cos(az), np.cos(el) * np.sin(az) * 1.0, np.sin(el); gx, gy, gz = x, z, -y       # Blender's own picture of the sky -> our axes
    r = math.pi - light["sky_turn"]; qx = gx * math.cos(r) + gz * math.sin(r); qz = -gx * math.sin(r) + gz * math.cos(r); uu = ((np.arctan2(qx, -qz) / math.tau + .5) * W).astype(int) % W; vv = np.clip(np.arccos(np.clip(gy, -1, 1)) / math.pi * H, 0, H - 1).astype(int); b = a[vv, uu]; b[gy < 0] = np.asarray(light["ground"])
    e = bpy.data.images.new("sky", W, H, float_buffer=True); e.colorspace_settings.name = "Non-Color"; e.pixels.foreach_set(np.dstack([b, np.ones((H, W))]).astype("f4").ravel()); n = w.node_tree.nodes.new("ShaderNodeTexEnvironment"); n.image = e; w.node_tree.links.new(n.outputs[0], bg.inputs[0])
else: bg.inputs[0].default_value = (*sky, 1)
def lamp(kind_, at, col, power, **k):
    l = bpy.data.lights.new("l", kind_); l.color = tuple(col); l.energy = power; [setattr(l, a, b) for a, b in k.items()]; o = bpy.data.objects.new("l", l); o.location = (at[0], -at[2], at[1]); sc.collection.objects.link(o); return o
sun = None
if light.get("sun"):
    s = light["sun"]; sun = lamp("SUN", (0, 50, 0), hexa(s["color"]), math.pi * s["energy"], angle=.01); ex, ey = map(math.radians, s["turn"]); d = np.array([-math.sin(ey) * math.cos(ex), math.sin(ex), -math.cos(ey) * math.cos(ex)])  # -Z of the lamp in our axes
    pass
    sun.rotation_mode = "QUATERNION"; sun.rotation_quaternion = Vector((d[0], -d[2], d[1])).to_track_quat("-Z", "Y")
if light.get("lamps"):
    for q in meta.get("lamps", []): lamp("SPOT", q, hexa("ffc684"), light["lamps"], spot_size=math.radians(150), spot_blend=.9, shadow_soft_size=.14)
    for q in meta.get("sign_lamps", []): lamp("SPOT", (q[0], q[1] - .05, q[2]), hexa("ffcf90"), light["lamps"] * .05, spot_size=math.radians(150), spot_blend=.8, shadow_soft_size=.08)
    for q in meta.get("doors", []): lamp("POINT", q, hexa("ffd9a0"), light["lamps"] * .03, shadow_soft_size=.08)
    for q in meta.get("signals", []): lamp("POINT", q, hexa(("ff3010", "", "20ff70")[int(q[3])]), light["lamps"] * .02, shadow_soft_size=.1)
    for q in meta.get("glows", []): lamp("AREA" if len(q) > 5 else "POINT", q, hexa(q[4]), q[3] * light["lamps"], shadow_soft_size=.3)
    for c in meta.get("cars", []):      # head lamps and tail lamps of those with the light on
        if len(c) > 6 and c[6]:
            f = np.array([-math.sin(c[3]), 0, -math.cos(c[3])]); s = np.array([math.cos(c[3]), 0, -math.sin(c[3])])
            for e in (-1, 1): p = np.array(c[:3]) + f * 2.5 + s * e * .6 + (0, .65, 0); o = lamp("SPOT", p, hexa("fff0d0"), light["lamps"] * .9, spot_size=math.radians(64), spot_blend=.7, shadow_soft_size=.08); from_ = Vector((f[0], -f[2], -.10)); o.rotation_mode = "QUATERNION"; o.rotation_quaternion = from_.to_track_quat("-Z", "Y"); p = np.array(c[:3]) - f * 2.6 + s * e * .6 + (0, .8, 0); lamp("POINT", p, hexa("ff2010"), light["lamps"] * .03, shadow_soft_size=.1)
bpy.ops.object.select_all(action="DESELECT"); main.select_set(True); bpy.context.view_layer.objects.active = main
def bake(what):
    t0 = time.time(); bpy.ops.object.bake(type="DIFFUSE", pass_filter=what, use_clear=True, margin=2, margin_type="EXTEND", target="IMAGE_TEXTURES"); a = np.empty(SIZE * SIZE * 4, "f4"); target.pixels.foreach_get(a); print(what, round(time.time() - t0), "s", a.reshape(-1, 4)[:, :3].mean(0), flush=True); return a.reshape(SIZE, SIZE, 4)[::-1, :, :3].copy()
if sun: sun.hide_render = True
total = bake({"DIRECT", "INDIRECT"})
if sun: sun.hide_render = False; bg.inputs[1].default_value = 0; total += bake({"INDIRECT"})
np.save(f"made/raw_{when}.npy", total.astype("f2"))
