extends TestKit
## The two looks. "toon" is the one of the start and stays as it is. "finished": a model keeps its own pictures, a simple body gets what its pieces are made of.

const PICTURES: Array[int] = [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_NORMAL, BaseMaterial3D.TEXTURE_ROUGHNESS, BaseMaterial3D.TEXTURE_METALLIC, BaseMaterial3D.TEXTURE_AMBIENT_OCCLUSION]


func run() -> void:
	check(GameData.LOOK == "toon" and not GameFinish.on(), "a new game is drawn as ever")
	var toon := _body()
	var mesh: MeshInstance3D = toon.find_child("body", true, false)
	check(mesh != null and (mesh.material_override as ShaderMaterial).shader == GameToon.MANY and mesh.material_override.next_pass != null, "toon: one mesh, flat tones, a dark line")
	var corners := _corners(toon)
	toon.free()
	GameData.LOOK = "finished"
	_own_pictures()
	_simple(corners)
	await _light()
	GameData.LOOK = "toon"
	await frames(2)


func _body(paint: Dictionary = {}) -> Node3D:
	var who: Node3D = (load(GameData.BODY) as PackedScene).instantiate()
	root.add_child(who)
	GameToon.dress(who, true, paint)
	return who


func _shown(who: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	out.assign(who.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.mesh != null and not m.is_queued_for_deletion()))
	return out


func _corners(who: Node) -> int:
	var n := 0
	for m in _shown(who):
		for i in m.mesh.get_surface_count():
			n += m.mesh.surface_get_array_len(i)
	return n


## A model with pictures: every one of them is still there, and so are its numbers.
func _own_pictures() -> void:
	var spot := ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGBA8))
	for name_: String in ["guard", "skin"]:
		var was := StandardMaterial3D.new()
		was.resource_name = name_
		was.normal_enabled = true
		was.ao_enabled = true
		was.roughness = 0.7
		was.metallic = 0.6
		was.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		for slot in PICTURES:
			was.set_texture(slot, spot)
		var model := Node3D.new()
		var m := MeshInstance3D.new()
		m.mesh = BoxMesh.new()
		m.mesh.surface_set_material(0, was)
		model.add_child(m)
		root.add_child(model)
		GameToon.dress(model)
		var now := m.get_active_material(0) as BaseMaterial3D
		check(now != null and PICTURES.all(func(slot: int) -> bool: return now.get_texture(slot) == spot), "%s: colour, normal, roughness, metal and shade are still its own" % name_)
		check(now.normal_enabled and now.ao_enabled and is_equal_approx(now.roughness, 0.7) and is_equal_approx(now.metallic, 0.6) and now.transparency == was.transparency, "%s: and so are its numbers and its cut-out edges" % name_)
		check((now == was) == (name_ == "guard") and now.backlight_enabled == (name_ == "skin"), "%s: %s" % [name_, "light comes through it" if name_ == "skin" else "nothing of it was changed"])
		check(m.layers & GameFinish.BODY != 0, "%s: rim and fill reach it" % name_)
		GameToon.dress(model, true, {name_: Color.RED})
		check((m.get_active_material(0) as BaseMaterial3D).albedo_color == Color.RED and was.albedo_color == Color.WHITE, "%s: another colour over its picture, and the model itself stays clean" % name_)
		model.free()


func _simple(corners: int) -> void:
	var who := _body()
	var all := _shown(who)
	check(all.size() <= 3 and _corners(who) == corners, "a body of 25 pieces is drawn in %d, and no corner is lost" % all.size())
	check(all.all(func(m: MeshInstance3D) -> bool: return m.skin != null and not m.material_override is ShaderMaterial), "on its bones, with real materials and no line")
	check(GameFinish.made_of("arm_steel").y == 1.0 and GameFinish.made_of("coat").y == 0.0 and GameFinish.made_of("belt").x < GameFinish.made_of("coat").x, "steel is metal, a coat is not, leather shines more than cloth")
	check(GameFinish.made_of("arm_steel", Vector2(0.5, 0.2)) == Vector2(0.5, 0.2), "a model that says it itself is believed")
	var skin: StandardMaterial3D = all.filter(func(m: MeshInstance3D) -> bool: return m.get_meta("kind") == "skin")[0].material_override
	check(skin.backlight_enabled and skin.backlight.r > skin.backlight.b * 3.0, "the shade of skin is warm")
	var before := all.map(func(m: MeshInstance3D) -> Material: return m.material_override)
	GameToon.dress(who, true, {"hair": Color.BLUE})
	check(all.map(func(m: MeshInstance3D) -> Material: return m.material_override) != before and _shown(who).size() == all.size(), "dressed again: other colours, the same meshes")
	who.free()


func _light() -> void:
	GameMain.comfort_file = "user://test_finish.cfg"
	var game: GameMain = load("res://game/main.tscn").instantiate()
	game.no_stop = true
	root.add_child(game)
	await frames(5)
	var rim: DirectionalLight3D = game.find_child("studio_rim", true, false)
	var fill: DirectionalLight3D = game.find_child("studio_fill", true, false)
	check(rim != null and fill != null and not rim.shadow_enabled and not fill.shadow_enabled, "rim and fill are there and cost no shadow")
	check(rim.light_cull_mask == GameFinish.BODY and rim.light_color.b > rim.light_color.r and game._sun.light_color.r >= game._sun.light_color.b, "a warm key, a cool rim, and the rim leaves the land alone")
	GameCamera.yaw = 1.0
	await frames(2)
	var eye := root.get_camera_3d().global_transform.basis.z
	check(rim.global_transform.basis.z.dot(eye * Vector3(1, 0, 1)) < 0.0 and fill.global_transform.basis.z.dot(eye) > 0.0, "wherever one looks from, the rim comes from behind and the fill from the front")
	check(game._sky.environment.ambient_light_energy > 0.0 and game._sky.environment.tonemap_mode != Environment.TONE_MAPPER_LINEAR, "no shade is black, no light is burnt")
	game.build()
	await frames(2)
	check(game.find_children("studio_*", "DirectionalLight3D", true, false).size() == 2, "built again: still two lamps")
	game.free()
