"""Pictures of the rooms behind the shop windows, made with Blender from CC0 models of polyhaven.com.
   Each is seen from 5 m before the window; glass.gdshader folds it back into a room that is 5 m deep.
   python3 make/rooms.py [name ...]     writes made/room_<name>.png, then rooms.py pack puts them into made/rooms.png"""
import json, math, os, random, sys, bpy
from mathutils import Vector
W, H, D = 6.4, 3.2, 5.0; NAMES = ["noodles", "tables", "wash", "pawn", "bakery", "books", "lobby", "radio"]; R = random.Random(3); store = {}
def mat(col, rough=.6, metal=0, glow=0, picture=None, per=1.0):
    m = bpy.data.materials.new("m"); m.use_nodes = True; t = m.node_tree; b = t.nodes["Principled BSDF"]; c = tuple(((int(col[i:i + 2], 16) / 255) ** 2.2) for i in (0, 2, 4)); b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    if glow: b.inputs["Emission Color"].default_value = (*c, 1); b.inputs["Emission Strength"].default_value = glow
    if picture:
        i = t.nodes.new("ShaderNodeTexImage"); i.image = bpy.data.images.load(os.path.abspath(f"raw/surfaces/{picture}_d.jpg")); i.projection = "BOX"; g = t.nodes.new("ShaderNodeNewGeometry"); v = t.nodes.new("ShaderNodeVectorMath"); v.operation = "SCALE"; v.inputs["Scale"].default_value = 1 / per; t.links.new(g.outputs["Position"], v.inputs[0]); t.links.new(v.outputs[0], i.inputs["Vector"])
        x = t.nodes.new("ShaderNodeMix"); x.data_type = "RGBA"; x.blend_type = "MULTIPLY"; x.inputs[0].default_value = 1; x.inputs[7].default_value = (*[min(q * 1.6, 4) for q in c], 1); t.links.new(i.outputs[0], x.inputs[6]); t.links.new(x.outputs[2], b.inputs["Base Color"])
    return m
def box(x, y, z, w, d, h, m, bevel=0.01):      # x across, y into the room, z up; middle of the foot
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z + h / 2)); o = bpy.context.object; o.scale = (w, d, h); bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); o.data.materials.append(m)
    if bevel: b = o.modifiers.new("b", "BEVEL"); b.width = min(bevel, w / 3, d / 3, h / 3); b.segments = 2
    return o
def disc(x, y, z, r, h, m, turn=None, n=32): bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=h, vertices=n, location=(x, y, z), rotation=turn or (0, 0, 0)); o = bpy.context.object; o.data.materials.append(m); return o
def load(n, only=None):
    k = (n, only)
    if k not in store:
        had = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.abspath(f"raw/models/{n}/{n}.gltf")); new = [o for o in bpy.data.objects if o not in had]; keep = [o for o in new if o.type == "MESH" and (not only or only in o.name)]; bpy.context.view_layer.update(); mats = [(o.data, o.matrix_world.copy()) for o in keep]
        pts = [m @ Vector(c) for o, (d, m) in zip(keep, mats) for c in o.bound_box]; lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)])
        for o in new: bpy.data.objects.remove(o)
        store[k] = (mats, lo, hi)
    return store[k]
def put(n, x, y, z, turn=0, high=None, only=None, k=1.0):
    from mathutils import Matrix
    mats, lo, hi = load(n, only); s = k if high is None else high / (hi.z - lo.z); mid = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z)); T = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Scale(s, 4) @ Matrix.Translation(-mid)
    for d, m in mats: o = bpy.data.objects.new(n, d); o.matrix_world = T @ m; bpy.context.scene.collection.objects.link(o)
    return (hi - lo) * s
def row(goods, x0, x1, y, z, gap=.03, turn=0, most=.4):
    x = x0
    for _ in range(60):
        n, h, only = R.choice(goods); mats, lo, hi = load(n, only); s = h / (hi.z - lo.z); w = (hi.x - lo.x) * s if turn % 180 == 0 else (hi.y - lo.y) * s; w = max(w, .04)
        if x + w > x1: break
        put(n, x + w / 2, y, z, turn + R.uniform(-9, 9), h, only); x += w + gap * R.uniform(.6, 2.2)
def shelf(x0, x1, y, deep, levels, m, goods, top=2.5, back=None):
    for z in levels: box((x0 + x1) / 2, y, z - .03, x1 - x0, deep, .03, m); row(goods, x0 + .05, x1 - .05, y - deep * .05, z + .001)
    for x in (x0, x1): box(x, y, 0, .04, deep, top, m)
    if back: box((x0 + x1) / 2, y + deep / 2, 0, x1 - x0, .02, top, back)
def lamp(x, y, z, col, power, size=.5, wide=None):
    l = bpy.data.lights.new("l", "AREA"); l.color = [((int(col[i:i + 2], 16) / 255) ** 2.2) for i in (0, 2, 4)]; l.energy = power; l.size = size
    if wide: l.shape = "RECTANGLE"; l.size = wide; l.size_y = size
    o = bpy.data.objects.new("l", l); o.location = (x, y, z); bpy.context.scene.collection.objects.link(o); return o
def card(x, y, z, w, h, name, turn=0, lean=0, glow=0, frame=True):
    """One of our own prints from made/signs.png (posters, menu, covers) as a flat picture; its middle, looking to the window; turn 90 = on the left wall, -90 = on the right."""
    a, b, c, d = json.load(open("made/signs.json"))[name]; bpy.ops.mesh.primitive_plane_add(size=1, location=(x, y, z), rotation=(math.radians(90 - lean), 0, math.radians(turn))); o = bpy.context.object; o.scale = (w, h, 1); u = o.data.uv_layers[0].data
    for l, q in zip(u, ((a, 1 - d), (c, 1 - d), (c, 1 - b), (a, 1 - b))): l.uv = q
    k = "print%g" % glow; m = bpy.data.materials.get(k)
    if not m: m = mat("ffffff", .5); m.name = k; i = m.node_tree.nodes.new("ShaderNodeTexImage"); i.image = bpy.data.images.load(os.path.abspath("made/signs.png")); i.image.alpha_mode = "NONE"; q = m.node_tree.nodes["Principled BSDF"]; m.node_tree.links.new(i.outputs[0], q.inputs["Base Color"]); glow and (m.node_tree.links.new(i.outputs[0], q.inputs["Emission Color"]), setattr(q.inputs["Emission Strength"], "default_value", glow))
    o.data.materials.append(m)
    if frame: f = box(0, 0, 0, w + .06, .03, h + .06, mat("2a1a10", .4), .004); r = math.radians(turn); f.rotation_euler = (0, 0, r); f.location = (x - math.sin(r) * .022, y + math.cos(r) * .022, z)
def tube(x, y, z, wide, col, glow=9): box(x, y, z, wide, .05, .05, mat(col, glow=glow), 0)
def shell(wall, floor, ceil, low=None, fp=None, per=1.5, wp=None):
    f = mat(floor, .35, picture=fp, per=per); w = mat(wall, .8, picture=wp, per=2); c = mat(ceil, .9); box(0, D / 2, -.1, W, D, .1, f, 0); box(0, D / 2, H, W, D, .1, c, 0); box(0, D + .05, 0, W, .1, H, w, 0); box(-W / 2 - .05, D / 2, 0, .1, D, H, w, 0); box(W / 2 + .05, D / 2, 0, .1, D, H, w, 0)
    if low: m = mat(low, .4); box(0, D - .02, 0, W, .05, 1.05, m); box(-W / 2 + .02, D / 2, 0, .05, D, 1.05, m, 0); box(W / 2 - .02, D / 2, 0, .05, D, 1.05, m, 0)
def tiles(a, b, n=.4):
    ma, mb = mat(a, .25), mat(b, .25)
    for i in range(int(W / n)):
        for j in range(int(D / n)): box(-W / 2 + (i + .5) * n, (j + .5) * n, .0, n, n, .004, ma if (i + j) % 2 else mb, 0)
def noodles():
    shell("b9462f", "4a4038", "d8d0c0", "2c4a50"); tiles("2e2a28", "b8aa90"); wood = mat("6a4426", .4); top = mat("e0d6c0", .2)
    box(.6, 2.6, 0, 4.6, .6, 1.0, mat("23525c", .4)); box(.6, 2.5, 1.0, 4.8, .8, .05, top); [put("bar_chair_round_01", -1.3 + i * .85, 1.85, 0, i * 40) for i in range(5)]
    shelf(-1.6, 2.9, 4.78, .3, [1.35, 1.75, 2.15], wood, [("wooden_bowl_02", .10, None), ("brass_pot_01", .22, None), ("tea_set_01", .16, "teapot_01"), ("wine_bottles_01", .30, "burgundy"), ("tea_set_01", .07, "cup_small_01")], 2.2); box(.6, 4.3, 0, 4.2, .6, .95, mat("9a9c9a", .3, .8))
    for x in (-.9, .4, 1.8): put("hanging_industrial_lamp", x, 2.5, 2.05, 0, 1.0); lamp(x, 2.5, 2.0, "ffc078", 45, .3)
    [put("wooden_bowl_02", x, 2.42, 1.05, 0, .10) for x in (-.8, .3, 1.5)]; [put("wine_bottles_01", x, 2.6, 1.05, 0, .26, "alsace") for x in (-.3, .9, 2.2)]
    put("round_wooden_table_01", -2.2, 1.3, 0); put("metal_stool_01", -2.7, .9, 0, 30); put("tea_set_01", -2.2, 1.3, .76, 20, .16, "teapot"); put("potted_plant_04", -2.75, .45, 0, 0, .55); put("standing_chalkboard_01", 2.7, .5, 0, 20)
    card(-2.4, 4.9, 1.95, .95, 1.25, "menu", glow=.5); [card(-3.12, 1.2 + i * 1.05, 1.95, .62, .95, f"poster{i}", 90) for i in range(3)]; [card(3.12, 1.5 + i * 1.15, 1.95, .62, .95, f"poster{5 - i}", -90) for i in range(3)]; card(.6, 4.6, 2.62, 1.9, .47, "noodle_tube", glow=2.5)
    for i in range(7): box(-1.1 + i * .62, 2.72, 1.05, .07, .07, .12, mat(("b8301c", "e0b040", "2e6a4a")[i % 3], .3)); disc(-1.0 + i * .62, 2.70, 1.10, .028, .16, mat("d8c8a0", .3))
    lamp(0, 2.2, 3.1, "ffd8a8", 90, 1.5)
def tables():
    shell("d8c49c", "6a4a30", "e8e0d0", "6a241c", "weathered_planks", 2.2); red = mat("8c2018", .35)
    for x in (-2.35, 2.35):
        for y in (1.1, 3.0): box(x, y - .72, 0, 1.4, .18, 1.2, red, .05); box(x, y - .5, 0, 1.4, .45, .45, red, .05); box(x, y + .72, 0, 1.4, .18, 1.2, red, .05); box(x, y + .5, 0, 1.4, .45, .45, red, .05); box(x, y, .74, 1.25, .62, .04, mat("e8e0cc", .2)); disc(x, y, .37, .05, .74, mat("a0a0a0", .3, .9)); put("tea_set_01", x + .2, y, .78, 30, .07, "cup_small_01"); put("wine_bottles_01", x - .3, y + .1, .78, 0, .24, "alsace"); put("hanging_industrial_lamp", x, y, 1.95, 0, 1.15); lamp(x, y, 1.9, "ffb868", 34, .3)
    box(0, 4.3, 0, 2.6, .5, 1.05, red); box(0, 4.2, 1.05, 2.8, .7, .05, mat("d8d8d4", .15, .6)); [put("bar_chair_round_01", x, 3.6, 0, 20 * x) for x in (-.9, 0, .9)]; put("CashRegister_01", 1.0, 4.2, 1.1, 180, .4); put("carrot_cake", -.3, 4.15, 1.1, 0, .13); put("wall_clock", 0, 4.93, 2.3, 0, .55)
    [put("fancy_picture_frame_01", x, 4.93, 1.6, 0, .6) for x in (-1.9, 1.9)]; [card(e * 3.12, .8 + i * 1.3, 1.95, .7, 1.06, f"poster{(i + (e > 0) * 3) % 6}", -90 * e) for e in (-1, 1) for i in range(3)]; card(0, 4.92, 1.75, .62, .95, "menu", glow=.4); tube(0, 4.9, 2.95, 5, "ff6a50", 5); lamp(0, 2, 3.1, "ffe0b0", 80, 1.8); put("potted_plant_04", 0, .5, 0, 0, .6)
def wash():
    shell("c8d8d4", "8a9090", "f0f0ec"); tiles("d8d8d0", "7aa0a0"); white = mat("e4e4de", .25); steel = mat("b8bcc0", .25, .9); dark = mat("16181a", .05); drum = mat("5a6066", .3, .8)
    def machine(x, y, z, turn=0):
        box(x, y, z, .68, .66, .88, white, .02); s = -1; disc(x, y + s * .345, z + .42, .25, .04, steel, (math.pi / 2, 0, 0)); disc(x, y + s * .36, z + .42, .20, .04, dark, (math.pi / 2, 0, 0)); box(x, y + s * .335, z + .74, .60, .02, .09, mat("3a5a72", .4)); disc(x + .2, y + s * .35, z + .785, .025, .03, steel, (math.pi / 2, 0, 0)); box(x - .15, y + s * .348, z + .765, .14, .006, .035, mat("ffb040", glow=2), 0)
    for i in range(8): [machine(-2.7 + i * .72, 4.6, z) for z in (.05, .98)]
    for s in (-1, 1): [box(s * 2.85, 1.0 + i * .75, 0, .68, .70, .95, white, .02) for i in range(4)]
    box(0, 2.3, 0, 2.0, .8, .85, mat("5a7a80", .5)); box(0, 2.3, .85, 2.2, .95, .04, mat("e8e4d8", .3)); put("wicker_basket_01", -.5, 2.3, .89, 10, .36); put("plastic_crate_02", .5, 2.3, .89, 30, .28); [box(.05 + i * .02, 2.2, .89 + i * .055, .36, .28, .05, mat(c, .9), .02) for i, c in enumerate(("c84838", "e8e0d0", "3a6a9a", "e0b050"))]
    [put("plastic_monobloc_chair_01", x, .75, 0, 180 + x * 10) for x in (-1.7, -.9, .9, 1.7)]; [put("multi_cleaner_5_litre", x, 4.6, 1.90, 0, .3) for x in (-2, -.4, 1.3)]; [put("bleach_bottle", x, 4.6, 1.90, 0, .28) for x in (-1.6, .2, 2.1)]
    for y in (1.2, 3.2): tube(0, y, 3.1, 4.6, "f4ffff", 7); lamp(0, y, 3.05, "eef8ff", 170, .3, 4.6)
def pawn():
    shell("6a5a70", "4a3a30", "b8b0a0", None, "weathered_planks", 2); wood = mat("5a3a22", .5); g = [("Television_01", .42, None), ("television_02", .40, None), ("boombox", .28, None), ("Camera_01", .16, None), ("vintage_radio_transceiver", .3, None), ("mantel_clock_01", .34, None), ("ClassicConsole_01", .12, None), ("alarm_clock_01", .18, None), ("vintage_suitcase", .38, "_01"), ("cassette_player", .08, None), ("football", .22, "inflated")]
    shelf(-3.1, -.1, 4.72, .45, [.5, 1.05, 1.6, 2.15], wood, g, 2.6, mat("3a2c3c")); shelf(.1, 3.1, 4.72, .45, [.5, 1.05, 1.6, 2.15], wood, g, 2.6, mat("3a2c3c"))
    for i in range(5): put("Ukulele_01", -3.05, 1.2 + i * .6, 1.5, 90, .9)
    case = mat("3a2618", .4); box(1.0, 2.6, 0, 3.6, .6, .55, case); box(1.0, 2.6, .55, 3.6, .6, .5, mat("9ab0b0", .1)); row(g[3:5] + g[6:8], -.7, 2.7, 2.55, 1.06); box(0, .45, 0, 6.2, .8, .62, case); row(g, -3.0, 3.0, .45, .625); put("Ukulele_01", 1.4, .75, .62, 0, .95); put("Ukulele_01", -1.6, .75, .62, 0, .95)
    for x in (-2, 0, 2): lamp(x, .7, 3.0, "ffd090", 40, .25); lamp(x, 3.2, 3.05, "ffd8a0", 80, .5)
def bakery():
    shell("e4c898", "7a5434", "f4ecd8", "8a5a30", "weathered_planks", 2.4); wood = mat("8a5a30", .5); g = [("croissant", .08, None), ("hamburger_buns", .10, "_01"), ("hamburger_buns", .09, "_02"), ("carrot_cake", .14, None), ("croissant", .09, None), ("strawberry_chocolate_cake", .15, None)]
    card(-2.95, 4.9, 1.9, .55, .85, "menu"); card(2.95, 4.9, 1.9, .5, .77, "poster4"); [card(e * 3.12, 1.3 + i * 1.3, 1.95, .6, .92, f"poster{(i + (e > 0) * 2) % 6}", -90 * e) for e in (-1, 1) for i in range(2)]
    shelf(-2.6, 2.6, 4.75, .42, [1.1, 1.5, 1.9, 2.3], wood, g, 2.7, mat("c89a60")); box(0, 3.0, 0, 5.0, .7, .9, mat("5a3018", .4)); box(0, 3.0, .9, 5.0, .7, .04, mat("f0e8d8", .2)); row(g, -2.3, 1.4, 2.95, .945, .05); put("CashRegister_01", 1.9, 3.0, .94, 180, .42); put("CheeseBox_01", 1.4, 2.9, .94, 20, .1)
    for z, y in ((.55, .75), (.80, .48)): box(0, y, z - .04, 5.6, .30, .04, wood); row(g, -2.7, 2.7, y, z, .05)
    put("wicker_basket_02", -2.8, 1.5, 0, 30, .5); [put("wicker_basket_01", x, 4.7, 2.72, 0, .3) for x in (-1.8, 0, 1.8)]
    for x in (-2, 0, 2): lamp(x, 3.0, 2.8, "ffcc88", 70, .4); lamp(x, .7, 3.0, "ffd49a", 34, .3); put("hanging_industrial_lamp", x, 3.0, 2.3, 0, .8)
def books():
    shell("cdb890", "5a3c26", "e8e0cc", None, "weathered_planks", 2); wood = mat("5a3820", .5); g = [("book_encyclopedia_set_01", .28, None), ("book_encyclopedia_set_01", .24, None)]
    tone = ["7a2c22", "2a4660", "c8a860", "3c5a40", "d8d0bc", "4a3450", "a85a2c", "22262c", "b8b0a0"]; heap = {c: [] for c in tone}
    def books_(x0, x1, y, z, turn=0):
        x = x0
        while x < x1: w = R.uniform(.018, .05); h = R.uniform(.20, .30); q = (w * .46, .095); a, b = q[::-1] if turn else q; c = (y, x + w / 2) if turn else (x + w / 2, y); heap[R.choice(tone)].append((c[0], c[1], z, a, b, h)); x += w if R.random() > .04 else w + .12
    for z in (.1, .48, .86, 1.24, 1.62, 2.0, 2.38): box(0, 4.8, z - .03, 6.3, .32, .03, wood, 0); books_(-3.1, 3.1, 4.78, z); [box(s * 3.02, 3.0, z - .03, .32, 3.2, .03, wood, 0) for s in (-1, 1)]; [books_(1.5, 4.5, s * 3.0, z, 1) for s in (-1, 1)]
    for c, rows in heap.items():        # all books of one colour are one body
        v = [(x + a * i, y + b * j, z + h * k) for x, y, z, a, b, h in rows for i in (-1, 1) for j in (-1, 1) for k in (0, 1)]; f = [tuple(n * 8 + q for q in g) for n in range(len(rows)) for g in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (1, 5, 7, 3), (0, 2, 6, 4))]; me = bpy.data.meshes.new("b"); me.from_pydata(v, [], f); me.materials.append(mat(c, .7)); bpy.context.scene.collection.objects.link(bpy.data.objects.new("b", me))
    [box(x, 4.8, 0, .05, .32, 2.75, wood) for x in (-3.1, -1.55, 0, 1.55, 3.1)]; box(0, 2.6, 0, 2.4, 1.0, .75, wood)
    for i in range(26): box(R.uniform(-1, 1), R.uniform(2.3, 2.95), .75 + (i % 3) * .035, .16, .23, .032, mat(R.choice(["7a2c22", "2a4660", "c8a860", "3c5a40", "e0d8c4"]), .6), .003)
    put("modern_arm_chair_01", -2.0, 1.5, 0, 200); put("desk_lamp_arm_01", .8, 2.6, .8, 0, .5); put("potted_plant_04", 2.6, .7, 0, 0, .6); box(0, .5, 0, 5.8, .6, .6, wood); [(card(-2.62 + i * .37, .40, .765, .22, .33, f"poster{(i * 5 + i // 6) % 6}", lean=12, frame=False), box(-2.62 + i * .37, .45, .6, .21, .03, .30, mat(R.choice(["a83a24", "2a4660", "e0b850", "3c5a40"]), .5), .003)) for i in range(15)]; [card(-.95 + i * .48, 2.08, .92, .24, .36, f"poster{(i * 3 + 1) % 6}", lean=15, frame=False) for i in range(5)]
    for x in (-1.8, 1.8): lamp(x, 2.8, 3.05, "ffd8a0", 110, .6); lamp(x, .6, 3.05, "ffd8a0", 36, .3)
def lobby():
    shell("a8946c", "8a7a64", "ece4d0", "5a3a24"); tiles("d8ccb0", "5a4632", .8); put("Sofa_01", -1.6, 3.6, 0, 0); put("ArmChair_01", 1.0, 3.4, 0, -30); put("ArmChair_01", -2.6, 1.8, 0, 100); put("CoffeeTable_01", -1.2, 2.4, 0); put("potted_plant_01", 2.75, 4.3, 0, 0, 1.5); put("potted_plant_04", -2.8, .6, 0, 0, .7); put("vintage_grandfather_clock_01", 1.9, 4.75, 0); put("Chandelier_03", 0, 2.6, 2.1, 0, 1.0); put("vintage_suitcase", 2.2, 1.6, 0, 40, .5, "_01")
    [put("hanging_picture_frame_01", x, 4.95, 1.6, 0, .8) for x in (-2.4, -.8, .8)]; box(-1.4, 2.7, .0, 3.6, 2.6, .012, mat("7a2420", .95)); [lamp(x, y, 3.1, "ffd090", 80, .8) for x in (-1.8, 1.8) for y in (1.3, 3.6)]
def radio():
    shell("8a9490", "5a5048", "e0dcd0", None, "weathered_planks", 2); wood = mat("3a3430", .5); g = [("Television_01", .5, None), ("television_02", .46, None), ("Television_01", .42, None), ("boombox", .3, None), ("vintage_radio_transceiver", .32, None), ("cassette_player", .1, None), ("vintage_microwave", .32, None)]
    shelf(-3.0, 3.0, 4.7, .5, [.45, 1.1, 1.75, 2.35], wood, g, 2.4, mat("2a2a2c")); box(0, .6, 0, 5.8, .7, .5, wood); row(g[:4], -2.8, 2.8, .6, .505, .08); box(.8, 2.7, 0, 3.2, .6, 1.0, mat("c89a30", .4)); row(g[3:6], -.7, 2.3, 2.7, 1.0)
    for i in range(5): box(-2.3 + i * 1.15, 4.44, 1.92, .30, .01, .24, mat("80b8e8", glow=2.0), 0)
    for x in (-1.7, 1.7): tube(x, 2.2, 3.1, 1.6, "f8f4e8", 6); lamp(x, 2.2, 3.05, "fff0d8", 150, .3, 1.6); lamp(x, .7, 3.05, "ffe8c8", 40, .3)
def render(n):
    global store; store = {}; bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = "CYCLES"; c = sc.cycles; c.device = "CPU"; c.samples = 40; c.use_denoising = True; c.max_bounces = 5; sc.render.resolution_x = 1024; sc.render.resolution_y = 512; sc.render.threads_mode = "FIXED"; sc.render.threads = 4; R.seed(n)
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.12, .14, .17, 1); globals()[n]()
    cam = bpy.data.cameras.new("c"); cam.sensor_width = 36; cam.lens = 36 * D / W; cam.clip_start = 4.9; o = bpy.data.objects.new("c", cam); o.location = (0, -D, H / 2); o.rotation_euler = (math.pi / 2, 0, 0); sc.collection.objects.link(o); sc.camera = o; sc.view_settings.view_transform = "Standard"; sc.view_settings.exposure = -.35; sc.render.filepath = os.path.abspath(f"made/room_{n}.png"); bpy.ops.render.render(write_still=True); print("room", n, flush=True)
if __name__ == "__main__":
    if sys.argv[1:] == ["pack"]:
        from PIL import Image
        s = Image.new("RGB", (1024, 512 * len(NAMES))); [s.paste(Image.open(f"made/room_{n}.png").convert("RGB"), (0, 512 * i)) for i, n in enumerate(NAMES)]; s.save("made/rooms.png")
        open("made/rooms.png.import", "w").write(f'[remap]\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n[deps]\nsource_file="res://made/rooms.png"\n[params]\ncompress/mode=2\nmipmaps/generate=true\nslices/horizontal=1\nslices/vertical={len(NAMES)}\n')
    else: [render(n) for n in (sys.argv[1:] or NAMES)]
