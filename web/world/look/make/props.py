"""Takes street things of polyhaven.com (CC0), makes them light and puts their pictures on one sheet.
   python3 make/props.py    writes made/props.npz (the shapes) and made/props_d.png, props_n.png (colour; relief, roughness, metal)"""
import json, math, os, bpy, numpy as np
from mathutils import Vector, Matrix
from PIL import Image
S = 512
WANT = [("hydrant", "fire_hydrant", 800, lambda n: "aged" not in n), ("bag", "trashbag", 300, None), ("box_a", "utility_box_01", 260, None), ("box_b", "utility_box_02", 320, None),
        ("can", "metal_trash_can", 560, lambda n: "rust" not in n), ("planter", "planter_box_01", 420, None), ("carton", "cardboard_box_01", 260, None), ("cover", "water_manhole_cover", 150, None), ("crate", "wooden_crate_02", 420, lambda n: "lid" not in n), ("plant", "potted_plant_04", 330, None), ("buoy", "lifebuoy", 420, None), ("chair", "outdoor_table_chair_set_01", 500, lambda n: n.endswith("chair_01")), ("board", "standing_chalkboard_01", 300, None), ("table", "outdoor_table_chair_set_01", 420, lambda n: n.endswith("table"))]
sheet_d = Image.new("RGB", (S * 4, S * 4)); sheet_n = Image.new("RGBA", (S * 4, S * 4)); out = {}
for i, (name, model, aim, ok) in enumerate(WANT):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.abspath(f"raw/models/{model}/{model}.gltf")); bpy.context.view_layer.update()
    keep = [o for o in bpy.data.objects if o.type == "MESH" and (ok is None or ok(o.name))]; bpy.ops.object.select_all(action="DESELECT")
    # which picture: the material of the biggest piece
    m = max(keep, key=lambda o: len(o.data.polygons)).data.materials[0]; same = [o for o in keep if o.data.materials[0] == m] if name != "plant" else keep
    j = json.load(open(f"raw/models/{model}/{model}.gltf")); jm = next(q for q in j["materials"] if q["name"].split(".")[0] == m.name.split(".")[0]); img = lambda k: Image.open(f"raw/models/{model}/" + j["images"][j["textures"][k]["source"]]["uri"]); p = jm["pbrMetallicRoughness"]
    d = img(p["baseColorTexture"]["index"]); n = img(jm["normalTexture"]["index"]).convert("RGB"); r = img(p["metallicRoughnessTexture"]["index"]).convert("RGB") if "metallicRoughnessTexture" in p else Image.new("RGB", d.size, (255, 200, 0)); f = lambda im: im.resize((S, S), Image.LANCZOS)
    nn, rr = f(n).split(), f(r).split(); at = ((i % 4) * S, (i // 4) * S); sheet_d.paste(f(d.convert("RGB")), at); sheet_n.paste(Image.merge("RGBA", (nn[0], nn[1], rr[1], rr[2].point(lambda v: 255 - v))), at)
    for o in same: o.select_set(True)
    bpy.context.view_layer.objects.active = same[0]; bpy.ops.object.join() if len(same) > 1 else None; o = bpy.context.object; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.remove_doubles(threshold=.0004); bpy.ops.object.mode_set(mode="OBJECT")
    n0 = sum(len(q.vertices) - 2 for q in o.data.polygons); x = o.modifiers.new("d", "DECIMATE"); x.ratio = min(1, aim / n0); x.use_collapse_triangulate = True; bpy.ops.object.modifier_apply(modifier="d"); me = o.data; me.calc_loop_triangles(); uv = me.uv_layers[0].data; P, N, U = [], [], []
    for t in me.loop_triangles:
        for k, l in enumerate(t.loops): v = me.vertices[me.loops[l].vertex_index]; P.append((v.co.x, v.co.z, -v.co.y)); q = me.corner_normals[l].vector; N.append((q.x, q.z, -q.y)); w = uv[l].uv; U.append(((min(max(w.x % 1.0 if w.x not in (0., 1.) else w.x, .002), .998) + i % 4) / 4, (min(max(1 - (w.y % 1.0 if w.y not in (0., 1.) else w.y), .002), .998) + i // 4) / 4))
    P = np.array(P, "f4"); lo, hi = P.min(0), P.max(0); P -= ((lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2); key = np.round(np.c_[P, np.array(N), np.array(U)], 4); _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True)
    out[name + "|P"] = P[first]; out[name + "|N"] = np.array(N, "f4")[first]; out[name + "|U"] = np.array(U, "f4")[first]; out[name + "|I"] = back.reshape(-1, 3).astype("u4"); print(name, n0, "->", len(back.reshape(-1, 3)), (hi - lo).round(2), "corners", len(first), flush=True)
sheet_d.save("made/props_d.png"); sheet_n.save("made/props_n.png"); np.savez("made/props.npz", **out)
for n in "dn": open(f"made/props_{n}.png.import", "w").write(f'[remap]\nimporter="texture"\ntype="CompressedTexture2D"\n[deps]\nsource_file="res://made/props_{n}.png"\n[params]\ncompress/mode=2\ncompress/high_quality={"true" if n == "n" else "false"}\nmipmaps/generate=true\nmipmaps/limit=5\nprocess/fix_alpha_border=false\n')
