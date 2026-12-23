extends SceneTree
## One person in one picture: front, side and back; the face three times; a fist; a shout. Started by people.py look.
##   godot --path proof/arcade -s tools/people/look.gd -- <person.glb> <out.png> soft|hard

const CELL := Vector2i(480, 640)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var w: PackedStringArray = OS.get_cmdline_user_args()
	var view := SubViewport.new()
	view.size = CELL
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	_light(view, w[2] == "hard")
	var body := RigBody3.build(RigFlesh.look(w[0]))
	view.add_child(body)
	RigFlesh.wear(body, w[0])
	for i in 60:
		body.snap("guard_idle", "loop", 0.0)
	var eye := Camera3D.new()
	eye.fov = 24.0
	view.add_child(eye)
	var sheet := Image.create(CELL.x * 4, CELL.y * 2, false, Image.FORMAT_RGB8)
	var tall: float = 0.9 * body.bones.size
	var shots: Array = [[Vector3(0, tall, 0), 2.25, 0.0], [Vector3(0, tall, 0), 2.25, 90.0], [Vector3(0, tall, 0), 2.25, 180.0], ["hand_r", 0.34, 40.0],
		["head", 0.38, 0.0], ["head", 0.38, 45.0], ["head", 0.38, 90.0], ["shout", 0.38, 25.0]]
	for i in shots.size():
		var at: Variant = shots[i][0]
		var face := Basis.IDENTITY
		if at is String:
			if at == "shout":
				RigFlesh.face(body, "shout", 1.0)
			if at != "hand_r":
				face = body.solved().turn[RigBones.HEAD]
				at = "head"
			at = body.joint(at) + (face * Vector3(0, 0.02, -0.03) if at == "head" else Vector3.ZERO)
		var a: float = deg_to_rad(shots[i][2])
		var way: Vector3 = (face * Vector3(sin(a), 0.04, -cos(a))).normalized()
		eye.look_at_from_position(at + way * (float(shots[i][1]) / 2.0 / tan(deg_to_rad(12.0))), at, Vector3.UP)
		for k in 3:
			await process_frame
		var im: Image = view.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, CELL), Vector2i(i % 4 * CELL.x, i / 4 * CELL.y))
	sheet.save_png(w[1])
	print("saved ", w[1])
	quit()


func _light(view: SubViewport, hard: bool) -> void:
	var world := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("39424f")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("8fa6d8")
	e.ambient_light_energy = 0.15 if hard else 0.40
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = e
	view.add_child(world)
	for i in 2:
		var sun := DirectionalLight3D.new()
		sun.shadow_enabled = i == 0
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 8.0
		sun.rotation_degrees = [Vector3(-38, 215 if hard else 150, 0), Vector3(-25, -20, 0)][i]
		sun.light_color = [Color("fff0dc"), Color("a9c4ff")][i]
		sun.light_energy = [1.3 if hard else 0.55, 0.5 if hard else 0.2][i]
		view.add_child(sun)
