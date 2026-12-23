extends SceneTree
## l1_shot.gd -- <shots.json>    films what the file says, all shots in one yard:
## [{"out", "size", "eye", "at", "fov", "light": {}, "clock", "hurt", "who": [{"id", "at": [x, z], "yaw", "clip", "phase", "t", "mirror", "face", "hand", "gaze", "sweat", "dust"}]}]
const Yard = preload("res://games/look1/l1_yard.gd")
var view: SubViewport
var yard: Yard
var eye: Camera3D
const Hit = preload("res://games/look1/l1_hit.gd")
var glass: ColorRect
var hit: Hit
var bodies: Dictionary = {}


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var shots: Array = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	RenderingServer.directional_shadow_atlas_set_size(4096, false)
	view = SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(view)
	yard = Yard.new(shots[0].has("bare"))
	view.add_child(yard)
	hit = Hit.new(3)
	view.add_child(hit)
	eye = Camera3D.new()
	eye.near = 0.1
	view.add_child(eye)
	glass = ColorRect.new()
	var grade := ShaderMaterial.new()
	grade.shader = load("res://games/look1/l1_grade.gdshader")
	glass.material = grade
	view.add_child(glass)
	print("at ", Time.get_ticks_msec(), " yard stands")
	for s: Dictionary in shots:
		await _shoot(s)
	quit()


func _body(id: String, n: int) -> RigBody3:
	var key: String = "%s/%d" % [id, n]
	if not bodies.has(key):
		var path: String = "res://try/%s.glb" % id
		var body := RigBody3.build(RigFlesh.look(path))
		view.add_child(body)
		yard.dress(RigFlesh.wear(body, path))
		bodies[key] = body
	return bodies[key]


func _shoot(s: Dictionary) -> void:
	var size := Vector2i(int(s.size[0]), int(s.size[1]))
	view.size = size
	yard.far_view.size = size / 2
	glass.size = Vector2(size)
	var light: Dictionary = {}
	for id: String in s.get("light", {}):
		var v: Variant = s.light[id]
		light[id] = Vector3(v[0], v[1], v[2]) if v is Array else v
	yard.light(light)
	if s.has("bias"):
		yard.sun.shadow_bias = s.bias[0]
		yard.sun.shadow_normal_bias = s.bias[1]
	for b: RigBody3 in bodies.values():
		if b.is_inside_tree():
			view.remove_child(b)
	var used: Dictionary = {}
	var cast: Array[RigBody3] = []
	for w: Dictionary in s.who:
		used[w.id] = used.get(w.id, 0) + 1
		var body := _body(w.id, used[w.id])
		if not body.is_inside_tree():
			view.add_child(body)
		cast.append(body)
		body.hands(Vector3.ZERO, Vector3.ZERO, 0.0)
		var f := RigFlesh.of(body)
		yard.dress(f)
		body.position = Vector3(w.at[0], w.get("up", 0.0), w.at[1])
		body.rotation_degrees.y = w.get("yaw", 0.0)
		body.mirrored = w.get("mirror", false)
		for i in 20:
			body.snap(w.get("clip", "guard_idle"), w.get("phase", "loop"), w.get("t", 0.0))
		for shape: String in RigFlesh.SHAPES:
			RigFlesh.face(body, shape, w.get("face", {}).get(shape, 0.0))
		for side: String in w.get("hand", {}):
			RigFlesh.hand(body, side, w.hand[side])
		f.sweat = w.get("sweat", 0.5)
		f.dust = w.get("dust", 0.1)
		var g: Array = w.get("gaze", [0.0, 0.0])
		f.gaze = Vector2(g[0], g[1])
	if s.has("land"):                                      # the fist goes exactly where the blow lands: [who, "l" or "r", whom, joint, [x, y, z]]
		var a: RigBody3 = cast[int(s.land[0])]
		var b: RigBody3 = cast[int(s.land[2])]
		var aim: Vector3 = b.joint(s.land[3]) + Vector3(s.land[4][0], s.land[4][1], s.land[4][2])
		var fist: Vector3 = a.joint("hand_" + s.land[1])
		a.position.x += aim.x - fist.x
		a.position.z += aim.z - fist.z
		var both: Array[Vector3] = [a.joint("hand_l"), a.joint("hand_r")]
		both[0 if s.land[1] == "l" else 1] = aim
		a.hands(both[0], both[1], 1.0)
		a.snap(a.clip, a.phase, a.at)
	for n in cast.size():                                  # hands moved a little out of the way: [left offset, right offset]
		if (s.who[n] as Dictionary).has("move_hands"):
			var h: Array = s.who[n].move_hands
			var b: RigBody3 = cast[n]
			b.hands(b.joint("hand_l") + Vector3(h[0][0], h[0][1], h[0][2]), b.joint("hand_r") + Vector3(h[1][0], h[1][1], h[1][2]), 1.0)
			b.snap(b.clip, b.phase, b.at)
	hit.visible = false
	if s.has("burst"):                                     # [age, power, way]
		var aim: Vector3 = cast[int(s.land[2])].joint(s.land[3]) + Vector3(s.land[4][0], s.land[4][1], s.land[4][2])
		var feet: Vector3 = cast[int(s.land[2])].joint("foot_r")
		hit.show_at(aim + Vector3(0.03, 0.0, 0.04), Vector3(s.burst[2][0], s.burst[2][1], s.burst[2][2]), s.burst[0], s.burst[1], Vector3(feet.x, 0, feet.z))
	for b in cast:
		RigFlesh.of(b)._process(0.0)
	print("at ", Time.get_ticks_msec(), " people stand")
	eye.fov = s.get("fov", 20.0)
	eye.look_at_from_position(Vector3(s.eye[0], s.eye[1], s.eye[2]), Vector3(s.at[0], s.at[1], s.at[2]))
	yard.clock = s.get("clock", 3.0)
	yard.step(eye, 0.0)
	(glass.material as ShaderMaterial).set_shader_parameter("hurt", s.get("hurt", 0.0))
	yard.far_view.render_target_update_mode = SubViewport.UPDATE_ONCE      # each picture is drawn once: first what lies behind, then the rest
	await RenderingServer.frame_post_draw
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(s.out)
	if s.has("far"):
		yard.far_view.get_texture().get_image().save_png(s.far)
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	print("at ", Time.get_ticks_msec(), " saved ", s.out, " triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
