extends RefCounted
## The people of the earlier trial, only to fill the picture: somebody else makes the new ones. street.gd asks for them when it finds this file.
static func fill(world: Node3D, soft: Callable) -> void:
	var c := func(h: String) -> Color: return Color(h)
	var cloth := func(n: String) -> Texture2D: return load("res://city/%s.png" % n)
	var man := {"name": "a", "height": 1.80, "bulk": 0.92, "shoulders": 0.94, "limb": 0.94, "head": 0.96, "waist": 1.02, "waist_y": 0.94, "hands": 0.92, "skin": c.call("c89a78"), "hair": "short", "hair_color": c.call("2a201a"), "stubble": 0.5, "top": "jacket", "top_color": c.call("8a6a4c"), "top_trim": c.call("3a2c22"), "vee": 0.12, "loose": 0.022, "sleeve": 0.53, "sleeve_loose": 0.026, "cuff": 0.004, "folds": 0.008, "legs_color": c.call("5c6474"), "trouser": 0.80, "trouser_loose": 0.034, "trouser_folds": 0.008, "shoe_color": c.call("6a5844"), "shoe_trim": c.call("d8d0c0"), "belt_color": c.call("201a16")}
	var all := [[man, Vector3(1.4, 0.0, 4.0), 0.0, "walk", 0.12]]; var tops := ["4a5a70", "8a3c30", "c8bca0", "3c4a38", "a88848", "30343c", "7a6a80"]
	for i in 7:
		var p := man.duplicate(); p.merge({"name": str(i), "height": 1.66 + 0.03 * i, "top": ["shirt", "hoodie", "jacket"][i % 3], "top_color": c.call(tops[i]), "hair": ["short", "tail", "bob", "crest", "none", "short", "braid"][i], "hair_color": c.call(["2a1c14", "6a4428", "1c1a1c", "8a7a68", "302018", "4a3020", "181414"][i]), "skin": c.call(["d8ac88", "8a5c40", "e0b898", "5c3c2c", "c09070", "a87854", "d0a080"][i]), "legs_color": c.call(["2c3448", "5a4c3c", "22222a", "4a4a44"][i % 4])}, true)
		all.append([p, [Vector3(8.6, 0.15, -11.2), Vector3(12.4, 0.15, -10.6), Vector3(13.3, 0.15, -10.2), Vector3(-1.6, 0, -7.2), Vector3(-8.6, 0.15, -11.0), Vector3(8.4, 0.15, -20), Vector3(-9.0, 0.15, -19)][i], [0.2, 1.3, -1.9, 1.6, 0.6, 0.1, 0.0][i], ["walk", "talk", "idle", "walk", "idle", "walk", "walk"][i], fmod(i * 0.37, 1.0)])
	var clothes := ShaderMaterial.new(); clothes.shader = load("res://person.gdshader"); clothes.set_shader_parameter("cloth", cloth.call("cloth")); clothes.set_shader_parameter("cloth_n", cloth.call("cloth_n")); clothes.set_shader_parameter("denim", load("res://ph/t/denim_fabric_d.png")); clothes.set_shader_parameter("leather", load("res://ph/t/brown_leather_n.png"))
	for one: Array in all:
		var b := RigBody3.build(one[0]); world.add_child(b); b.position = one[1]; b.rotation.y = one[2]; b.snap(one[3], "loop", one[4]); var me: ArrayMesh = b.skin.mesh; var out := ArrayMesh.new()
		for s in me.get_surface_count():
			var a := me.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var f := PackedFloat32Array(); f.resize(v.size() * 3)
			for i in v.size(): f[i * 3] = v[i].x; f[i * 3 + 1] = v[i].y; f[i * 3 + 2] = v[i].z
			a[Mesh.ARRAY_CUSTOM0] = f; out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (me.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
		b.skin.layers = 5 if one[1].z > -12.0 else 6; b.skin.mesh = out; b.skin.material_override = clothes
