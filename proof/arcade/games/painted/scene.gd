extends SceneTree
## One picture of the painted look:  godot -s res://games/painted/scene.gd -- shot=fight out=/tmp/x.png [eye=yaw,height,far,fov,lookx,looky] [t=0.5] [who=ramiro,bohdan]
## Shots are lists of people: who, clip, phase, t, x and z on the ground, turn in degrees, face, look (gaze).

const SHOTS := {
	"fight": {"eye": [8.0, 0.92, 3.75, 36.0, 0.02, 1.03], "people": [
		{"who": "ramiro", "clip": "pnt_cross", "phase": "active", "t": 0.25, "x": 0.55, "z": 0.05, "turn": 84.0, "face": {"brow_down": 1.0}},
		{"who": "bohdan", "clip": "pnt_struck", "phase": "stun", "t": 0.04, "x": -0.42, "z": 0.0, "turn": -84.0, "mirror": true, "hands": ["claw", "claw"], "look": [0.0, -0.5], "face": {"pain": 1.0, "blink_l": 0.75}},
	]},
	"stance": {"eye": [4.0, 1.0, 4.45, 36.0, 0.05, 1.0], "people": [
		{"who": "ramiro", "clip": "pnt_boxer", "phase": "loop", "t": 0.2, "x": 1.30, "z": 0.0, "turn": 74.0, "face": {"brow_down": 0.4}},
		{"who": "bohdan", "clip": "pnt_bear", "phase": "loop", "t": 0.3, "x": 0.08, "z": 0.45, "turn": 4.0, "face": {"brow_down": 0.7}, "hands": ["claw", "claw"]},
		{"who": "tavita", "clip": "pnt_call", "phase": "loop", "t": 0.5, "x": -1.20, "z": 0.0, "turn": -30.0, "hands": ["fist", "claw"], "face": {"shout": 1.0, "brow_down": 1.0}},
	]},
	"faces": {"heads": [[0, -24.0, 0.02, 1.02, 0.012, 0.022], [1, 10.0, -0.06, 0.98, -0.004, 0.020], [2, 26.0, 0.10, 0.98, 0.0, 0.0]], "people": [
		{"who": "ramiro", "clip": "pnt_boxer", "phase": "loop", "t": 0.2, "x": 1.7, "z": 0.0, "turn": 0.0, "face": {"brow_down": 0.8}},
		{"who": "tavita", "clip": "pnt_call", "phase": "loop", "t": 0.4, "x": 0.0, "z": 0.0, "turn": 8.0, "face": {"shout": 1.0, "brow_down": 1.0}},
		{"who": "bohdan", "clip": "pnt_struck", "phase": "stun", "t": 0.0, "x": -1.5, "z": 0.0, "turn": 0.0, "mirror": true, "look": [0.0, -0.5], "face": {"pain": 1.0, "blink_l": 0.75}},
	]},
}
var opt := {"shot": "fight", "out": "/tmp/fight.png", "eye": "", "who": "", "t": "", "size": "", "phase": "", "set": "", "varnish": "1"}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	_go.call_deferred()


## Faces side by side, each seen by an eye of its own. heads: [person, eye turned by, up, how near]
func _heads(plan: Dictionary, bodies: Array) -> void:
	var wide := 1920 / (plan.heads as Array).size()
	var out := Image.create(1920, 1080, false, Image.FORMAT_RGB8)
	var col := 0
	for h: Array in plan.heads:
		var view := SubViewport.new()
		view.size = Vector2i(wide, 1080)
		view.msaa_3d = Viewport.MSAA_4X
		view.world_3d = root.world_3d
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		if opt.varnish != "0":
			view.add_child(PaintedStage.varnish())
		var body: RigBody3 = bodies[h[0]]
		var eye := Camera3D.new()
		view.add_child(eye)
		eye.fov = 26
		var look: Vector3 = body.global_basis * body.solved().turn[RigBones.HEAD] * Vector3(0, 0, -1)
		body.rotation.y += deg_to_rad(h[1]) - atan2(-look.x, -look.z)      # the face turned off the eye by h[1]; behind it lies the harbour
		RigPaint.of(body).follow()
		var head: Basis = body.global_basis * body.solved().turn[RigBones.HEAD]
		var p: Vector3 = body.joint("head") + Vector3(h[4], h[5], 0) + head * Vector3(0, 0, -0.04)
		eye.look_at_from_position(p + Vector3(0.0, h[2], -1).normalized() * 1.12 / float(h[3]), p, Vector3.UP)
		eye.make_current()
		for i in 4:
			await process_frame
		var im := view.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		out.blit_rect(im, Rect2i(0, 0, wide, 1080), Vector2i(col * wide, 0))
		col += 1
		view.queue_free()
	out.save_png(opt.out)
	print("saved ", opt.out)


func _go() -> void:
	root.msaa_3d = Viewport.MSAA_4X
	PaintedPoses.add()
	var plan: Dictionary = (SHOTS[opt.shot] as Dictionary).duplicate(true)
	if opt.set != "":                                       # set={"0":{"t":0.3}}
		var change: Dictionary = JSON.parse_string(opt.set)
		for i: String in change:
			(plan.people[int(i)] as Dictionary).merge(change[i], true)
	if opt.who != "":
		var names: PackedStringArray = opt.who.split(",")
		for i in names.size():
			plan.people[i].who = names[i]
	var stage := PaintedStage.new()
	root.add_child(stage)
	if opt.varnish != "0":
		root.add_child(PaintedStage.varnish())
	var bodies: Array = []
	for p: Dictionary in plan.people:
		var path: String = "res://made/%s.glb" % p.who
		if not FileAccess.file_exists(path):
			path = "res://games/painted/made/%s.glb" % p.who
		var body := RigBody3.build(RigPaint.look(path))
		root.add_child(body)
		body.position = Vector3(p.x, 0, p.z)
		body.rotation_degrees.y = p.turn
		if p.get("mirror", false):
			body.mirrored = true
		var paint := RigPaint.wear(body, path)
		PaintedStage.dress(paint)
		for f: String in p.face:
			RigPaint.face(body, f, p.face[f])
		if p.has("hands"):
			RigPaint.hand(body, "l", p.hands[0])
			RigPaint.hand(body, "r", p.hands[1])
		if p.has("look"):
			paint.gaze = Vector2(p.look[0], p.look[1])
		for k in 90:
			body.snap(p.clip, p.phase, float(p.t))
			paint.follow()
		bodies.append(body)
	stage.ground_under(bodies)
	if plan.has("heads"):
		await _heads(plan, bodies)
		quit()
		return
	var e: Array = plan.eye
	if opt.eye != "":
		e = Array(opt.eye.split_floats(","))
	var eye := Camera3D.new()
	root.add_child(eye)
	eye.fov = e[3]
	eye.near = 0.1
	eye.far = 60.0
	var at := Vector3(e[4], e[5], 0)
	var a := deg_to_rad(e[0])
	eye.look_at_from_position(Vector3(at.x + sin(a) * float(e[2]), e[1], -cos(a) * float(e[2])), at, Vector3.UP)
	eye.make_current()
	if opt.shot == "fight":
		var dabs := PaintDabs.new("res://games/painted/made/brush.webp")
		root.add_child(dabs)
		var hit: Vector3 = (bodies[1].joint("head") + Vector3(0, 0.08, 0)).lerp(bodies[0].joint("hand_l"), 0.45)
		dabs.blow(hit, Vector3(-1, 0.15, 0), eye.position, 1.0)
		dabs.dust(bodies[0].joint("ankle_l") * Vector3(1, 0, 1), Vector3(-1, 0, 0), 0.7)
		dabs.dust(bodies[1].joint("ankle_r") * Vector3(1, 0, 1), Vector3(-1, 0, 0), 1.0)
		for i in 4:
			dabs.step()
	for i in 4:
		await process_frame
	var im := root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_png(opt.out)
	print("saved ", opt.out, " ", im.get_size(), "  triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), "  calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
