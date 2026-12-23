extends SceneTree
## The bench of this kit: one room, two bodies, a chest of the shelf, on the left as the engine lights it, on the right in the one sum. Noon, night with
## three lamps, noon at the level of a phone. Needs a screen:  godot --rendering-driver opengl3 --resolution 800x450 -s kit/light/tools/board.gd [-- out.png]

const SIZE := Vector2i(800, 450)
const TIMES: Array[Dictionary] = [
	{"name": "noon", "level": "high", "place": {"sun": ["fff0c8", 2.6, [-47, 38]], "sky": ["86a6e4", 0.55], "floor": ["b0704a", 0.40], "haze": ["cfe0f4", 9.0, 40.0, 0.35]}, "end": {"curve": "agx", "white": 6.0, "glow": 0.3, "bright": 1.55, "steep": 1.45, "colourful": 1.12, "back": ["a9cdf0", "3f78c8"]}, "lamps": []},
	{"name": "night", "level": "high", "place": {"sun": ["7fa4ff", 0.50, [-52, -40]], "sky": ["34509c", 0.50], "floor": ["20264a", 0.5], "haze": ["14204a", 9.0, 34.0, 0.6]}, "end": {"curve": "agx", "white": 6.0, "glow": 0.9, "bright": 1.6, "steep": 1.4, "colourful": 1.08, "back": ["2c3c78", "0a1030"]},
		"lamps": [[Vector3(-2.35, 1.95, -2.3), "ff9430", 3.0, 5.0], [Vector3(2.35, 1.95, -2.3), "ff9430", 3.0, 5.0], [Vector3(0.3, 2.6, 2.6), "ffc48a", 2.0, 5.6]]},
	{"name": "phone", "level": "phone", "place": {"sun": ["fff0c8", 2.6, [-47, 38]], "sky": ["86a6e4", 0.55], "floor": ["b0704a", 0.40], "haze": ["cfe0f4", 9.0, 40.0, 0.35]}, "end": {"curve": "agx", "white": 6.0, "glow": 0.3, "bright": 1.55, "steep": 1.45, "colourful": 1.12, "back": ["a9cdf0", "3f78c8"]}, "lamps": []},
]

var view: SubViewport
var world: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if not a.is_empty() else "res://kit/light/tests/board.png"
	var board := Image.create_empty(SIZE.x * 2 + 10, SIZE.y * TIMES.size() + 10 * (TIMES.size() - 1), false, Image.FORMAT_RGB8)
	for i in TIMES.size():
		for ours: bool in [false, true]:
			var im := await _take(TIMES[i], ours)
			im.convert(Image.FORMAT_RGB8)
			board.blit_rect(im, Rect2i(Vector2i.ZERO, SIZE), Vector2i((SIZE.x + 10) if ours else 0, i * (SIZE.y + 10)))
			print(TIMES[i].name, " ours" if ours else " engine")
	board.save_png(ProjectSettings.globalize_path(out))
	quit()


func _take(t: Dictionary, ours: bool) -> Image:
	if view != null:
		view.free()
	view = SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	world = Node3D.new()
	view.add_child(world)
	var cam := Camera3D.new()
	cam.fov = 34.0
	world.add_child(cam)
	cam.look_at_from_position(Vector3(1.0, 1.65, 6.4), Vector3(0.0, 0.98, 0.0))
	_room()
	LgtShadow.set_level(t.level)
	if ours:
		var l := LgtPlace.make(world, t.place)
		l.sun.directional_shadow_max_distance = 16.0
		l.end(t.end)
		for v: Array in t.lamps:
			l.lamp(v[0], v[1], v[2], v[3])
		l.wear(world)
	else:
		_engine(t)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	return view.get_texture().get_image()


## The same sun, sky and lamps as they are usually set with nodes of the engine.
func _engine(t: Dictionary) -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(t.place.sun[0])
	sun.light_energy = t.place.sun[1] * 0.55
	sun.rotation_degrees = Vector3(t.place.sun[2][0], t.place.sun[2][1], 0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 16.0
	world.add_child(sun)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(t.place.haze[0])
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(t.place.sky[0])
	e.ambient_light_energy = t.place.sky[1]
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = t.end.glow
	var w := WorldEnvironment.new()
	w.environment = e
	world.add_child(w)
	for v: Array in t.lamps:
		var o := OmniLight3D.new()
		o.position = v[0]
		o.light_color = Color(v[1])
		o.light_energy = v[2]
		o.omni_range = v[3]
		world.add_child(o)


func _box(at: Vector3, size: Vector3, colour: Color, rough: float = 0.9, glow: float = 0.0) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = colour
		m.emission_energy_multiplier = glow
	var b := BoxMesh.new()
	b.size = size
	var n := MeshInstance3D.new()
	n.mesh = b
	n.position = at
	n.material_override = m
	world.add_child(n)


func _room() -> void:
	var chance := RandomNumberGenerator.new()
	chance.seed = 4
	for x in range(-6, 7):                                   # a floor of slabs, no two the same
		for z in range(-3, 7):
			var c := Color("b9a58a").darkened(chance.randf() * 0.16)
			_box(Vector3(x + 0.5 * (z % 2), -0.1 - chance.randf() * 0.012, z), Vector3(0.985, 0.2, 0.985), c, 0.75)
	for y in 9:                                              # the wall behind, with two niches
		for x in range(-9, 10):
			var at := Vector3(x * 0.72 + 0.36 * (y % 2), 0.17 + y * 0.34, -3.6)
			_box(at, Vector3(0.70, 0.32, 0.4 + chance.randf() * 0.05), Color("a4938c").darkened(chance.randf() * 0.22), 0.9)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 2.35, 1.45, -3.05), Vector3(0.42, 2.9, 0.42), Color("8c7f86"))
		_box(Vector3(side * 2.35, 0.12, -3.05), Vector3(0.62, 0.24, 0.62), Color("8c7f86"))
		_box(Vector3(side * 2.35, 2.95, -3.05), Vector3(0.62, 0.20, 0.62), Color("8c7f86"))
		_box(Vector3(side * 2.35, 1.95, -2.72), Vector3(0.16, 0.24, 0.16), Color("ffb35c"), 0.9, 2.2)
	_box(Vector3(0.0, 1.55, -3.32), Vector3(1.3, 2.3, 0.05), Color("a62f2a"), 1.0)
	_box(Vector3(0.0, 1.55, -3.29), Vector3(0.34, 0.34, 0.05), Color("d9a441"), 0.35)
	for b: Array in [["ren_hale", Vector3(-0.95, 0, 0.3), -PI / 2.0, "guard_idle"], ["bruno_kaz", Vector3(0.95, 0, 0.1), PI / 2.0, "guard_idle"]]:
		_person(b[0], b[1], b[2], b[3])
	_model("chest_gold", Vector3(2.35, 0.0, -0.9), -0.5, 1.0)
	_model("barrel_large", Vector3(-2.55, 0.0, -0.8), 0.3, 0.8)


## A body of kit rig, if this project has it; else a pillar of skin and cloth.
func _person(id: String, at: Vector3, turn: float, clip: String) -> void:
	if not ResourceLoader.exists("res://kit/rig/rig_body3.gd"):
		_box(at + Vector3(0, 0.45, 0), Vector3(0.4, 0.9, 0.3), Color("2b4f8d"))
		_box(at + Vector3(0, 1.25, 0), Vector3(0.45, 0.7, 0.3), Color("d9a07c"))
		return
	var looks: Dictionary = (load("res://kit/rig/rig_looks.gd") as GDScript).get("ALL")
	var body: Node3D = (load("res://kit/rig/rig_body3.gd") as GDScript).call("build", looks[id])
	world.add_child(body)
	body.position = at
	body.rotation.y = turn
	body.call("snap", clip, "loop", 0.2)


## A model of the shelf, if the shelf is there.
func _model(id: String, at: Vector3, turn: float, size: float) -> void:
	var shelf := ProjectSettings.globalize_path("res://").path_join("../../shelf/art/shelf/dungeon")
	var path := OS.get_user_data_dir().path_join("lgt_board/%s.glb" % id)     # a copy: beside the shelf the engine would look for imported pictures
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if DirAccess.copy_absolute(shelf.path_join(id + ".glb"), path) != OK or DirAccess.copy_absolute(shelf.path_join("dungeon_texture.png"), path.get_base_dir().path_join("dungeon_texture.png")) != OK:
		_box(at + Vector3(0, 0.35, 0), Vector3(0.9, 0.7, 0.6), Color("7a5230"))
		return
	var state := GLTFState.new()
	var doc := GLTFDocument.new()
	doc.append_from_file(path, state)
	var node: Node3D = doc.generate_scene(state)
	world.add_child(node)
	node.position = at
	node.rotation.y = turn
	node.scale = Vector3.ONE * size
