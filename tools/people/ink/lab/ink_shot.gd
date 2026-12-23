extends SceneTree
## look at one person: out= who=a,b clip= phase= t= at=body|bust|face|hands yaw=0,45 cell=600x900 key=x,y,z pose=name
var opt := {"out": "", "who": "", "clip": "guard_idle", "phase": "loop", "t": "0", "at": "body", "yaw": "0,45,180", "cell": "480x720", "zoom": "1", "face": "", "bg": "9fc4bd", "key": "-0.55,0.62,0.55", "dir": "res://ink/", "pose": "", "hand": "", "mood": ""}
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_go.call_deferred()
func _go() -> void:
	RigClips.add(InkPoses.CLIPS)
	var cell := Vector2i(int(opt.cell.get_slice("x", 0)), int(opt.cell.get_slice("x", 1)))
	var yaws: PackedStringArray = opt.yaw.split(",")
	var who: PackedStringArray = opt.who.split(",")
	var sheet := Image.create(cell.x * yaws.size(), cell.y * who.size(), false, Image.FORMAT_RGB8)
	for row in who.size():
		var view := SubViewport.new(); view.size = cell; view.own_world_3d = true; view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		view.msaa_3d = Viewport.MSAA_4X
		root.add_child(view)
		var path: String = opt.dir + who[row] + ".glb"
		var body := RigBody3.build(RigInk.look(path))
		view.add_child(body)
		var ink := RigInk.wear(body, path)
		var world := WorldEnvironment.new(); var e := Environment.new(); world.environment = e
		e.background_mode = Environment.BG_COLOR; e.background_color = Color(opt.bg)
		view.add_child(world)
		var ground := MeshInstance3D.new(); var plane := PlaneMesh.new(); plane.size = Vector2(8, 8); ground.mesh = plane
		var gm := StandardMaterial3D.new(); gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; gm.albedo_color = Color("d8cfae"); ground.material_override = gm; view.add_child(ground)
		for k in 20: body.snap(opt.clip, opt.phase, float(opt.t))
		if opt.hand != "":
			ink.hand("l", opt.hand); ink.hand("r", opt.hand)
		if opt.mood != "":
			ink.mood((opt.mood as String).get_slice(",", row % (opt.mood as String).get_slice_count(",")))
		for s: String in opt.face.split(";", false):
			ink.shape(s.get_slice(":", 0), float(s.get_slice(":", 1)))
		ink.redraw()
		var eye := Camera3D.new(); view.add_child(eye)
		var k3: PackedStringArray = opt.key.split(",")
		for col in yaws.size():
			var a := deg_to_rad(float(yaws[col]))
			var p := Vector3(0, 0.93 * body.bones.size, 0); var high := 2.15
			var face: Basis = body.global_basis
			if opt.at == "face":
				p = body.joint("head") + body.solved().turn[RigBones.HEAD] * Vector3(0, -0.01, -0.03); high = 0.40; face = body.solved().turn[RigBones.HEAD]
			elif opt.at == "bust":
				p = body.joint("head") + Vector3(0, -0.20, 0); high = 0.95
			elif opt.at != "body":
				p = body.joint(opt.at); high = 0.45
			var dir := (face * Vector3(sin(a), 0.03, -cos(a))).normalized()
			eye.fov = 24
			var far: float = high / float(opt.zoom) / 2.0 / tan(deg_to_rad(12.0))
			eye.look_at_from_position(p + dir * far, p, Vector3.UP)
			# the light is held to the eye, as in the game
			var side := eye.global_basis
			ink.key = side.x * float(k3[0]) + Vector3.UP * float(k3[1]) + side.z * float(k3[2])
			ink._all("back_key", (side.x * 0.85 + Vector3.UP * 0.30 - side.z * 0.42).normalized())
			for i in 3: await process_frame
			var im := view.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i(col * cell.x, row * cell.y))
		view.queue_free()
		await process_frame
	sheet.save_png(opt.out)
	print("saved ", opt.out)
	quit()
