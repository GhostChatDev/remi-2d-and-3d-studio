extends SceneTree
## l1_film.gd -- <folder> [first] [last] [every] [height]     a small fight as pictures, 30 a second. Bohdan against Tavita: a kick, a straight, a wild swing that misses, and what comes then.
## The people are posed 60 times a second by the clips of the kit, as in a game; hit stop, slow motion, shake and camera are rules of the clock.

const Yard = preload("res://games/look1/l1_yard.gd")
const Hit = preload("res://games/look1/l1_hit.gd")
const FRAMES: int = 180

class Actor:
	var body: RigBody3
	var flesh: RigFlesh
	var way: float = 1.0                                    ## +1 looks to the right
	var x: float = 0.0
	var from_x: float = 0.0
	var to_x: float = 0.0
	var go_at: float = 0.0
	var go_long: float = 1.0
	var clip: String = "guard_idle"
	var long: Vector3 = Vector3(60, 0, 0)                   ## startup, active, recovery; or loop / stun in x
	var kind: String = "loop"
	var since: float = 0.0
	var mirror: bool = false
	var own: bool = false                                   ## stands the other way round, so the chest looks to the camera
	var up: float = 0.0
	var pain: float = 0.0
	var rage: float = 0.0
	var aim: Array = []                                     ## [side, whom, joint]: the fist goes there while it is out

	func start(a_clip: String, a_kind: String, a_long: Vector3, now: float, a_turned: bool = false) -> void:
		clip = a_clip
		kind = a_kind
		long = a_long
		since = now
		mirror = own != a_turned

	func move(to: float, now: float, ticks: float) -> void:
		from_x = x
		to_x = to
		go_at = now
		go_long = maxf(ticks, 1.0)

	func pose(now: float) -> void:
		var k: float = clampf((now - go_at) / go_long, 0.0, 1.0)
		x = lerpf(from_x, to_x, 1.0 - (1.0 - k) * (1.0 - k))
		body.position = Vector3(x, up, 0.0)
		body.mirrored = mirror
		var t: float = now - since
		var phase: String = kind
		if kind == "move":
			if t < long.x:
				phase = "startup"
				t = t / long.x
			elif t < long.x + long.y:
				phase = "active"
				t = (t - long.x) / long.y
			elif t < long.x + long.y + long.z:
				phase = "recovery"
				t = (t - long.x - long.y) / long.z
			else:
				start("guard_idle", "loop", Vector3(70, 0, 0), now)
				phase = "loop"
				t = 0.0
		elif kind == "stun":
			t = minf(t / long.x, 1.0)
			if t >= 1.0 and clip != "launched" and clip != "knockdown":
				start("guard_idle", "loop", Vector3(70, 0, 0), now)
				phase = "loop"
				t = 0.0
		else:
			t = fposmod(t / long.x, 1.0)
		var pull: float = 0.0
		if not aim.is_empty() and phase == "active":
			pull = 1.0
		if pull > 0.0:
			var both: Array[Vector3] = [body.joint("hand_l"), body.joint("hand_r")]
			both[0 if aim[0] == "l" else 1] = (aim[1] as Actor).body.joint(aim[2]) + Vector3(-0.11 * way, -0.03, 0.02)
			body.hands(both[0], both[1], 0.85)
		else:
			body.hands(Vector3.ZERO, Vector3.ZERO, 0.0)
		body.pose(clip, phase, t)
		var hurt: bool = kind == "stun"
		pain = move_toward(pain, 1.0 if hurt else 0.0, 0.25 if hurt else 0.05)
		rage = move_toward(rage, 1.0 if kind == "move" else 0.0, 0.12)
		RigFlesh.face(body, "pain", pain)
		RigFlesh.face(body, "jaw_open", pain * 0.35)
		RigFlesh.face(body, "grit", rage * (1.0 - pain))
		RigFlesh.face(body, "brow_down", 0.45 + 0.55 * rage - 0.4 * pain)
		var blink: float = 1.0 if fposmod(now + 40.0 * way, 170.0) < 6.0 else 0.0
		RigFlesh.face(body, "blink_l", blink)
		RigFlesh.face(body, "blink_r", blink)


var SIZE := Vector2i(1280, 720)
var view: SubViewport
var yard: Yard
var eye: Camera3D
var grade: ShaderMaterial
var a: Actor
var b: Actor
var hits: Array = []                                        ## [node, place, way, born, power, feet]
var tick: float = 0.0
var clock: float = 0.0                                      ## real seconds
var stop: float = 0.0                                       ## ticks that stand still
var slow: float = 1.0
var shake: float = 0.0
var tear: float = 0.0
var cam_x: float = 0.0
var cam_fov: float = 14.0
var done: int = 0
var plan: Array = []


func _initialize() -> void:
	_go.call_deferred()


func _actor(id: String, x: float, way: float) -> Actor:
	var o := Actor.new()
	var path: String = "res://try/%s.glb" % id
	o.body = RigBody3.build(RigFlesh.look(path))
	view.add_child(o.body)
	o.flesh = RigFlesh.wear(o.body, path)
	o.flesh.sweat = 0.75
	o.flesh.dust = 0.12
	yard.dress(o.flesh)
	o.way = way
	o.x = x
	o.from_x = x
	o.to_x = x
	o.body.rotation_degrees.y = -90.0 * way
	o.body.position.x = x
	o.body.snap("guard_idle", "loop", 0.0)
	return o


## How far a hand or foot is ahead of the body when this move is out.
func _reach(who: Actor, clip: String, joint: String, mirror: bool, t: float = 0.3) -> float:
	who.body.mirrored = mirror
	who.body.snap(clip, "active", t)
	var r: float = (who.body.joint(joint).x - who.body.position.x) * who.way
	who.body.mirrored = false
	who.body.snap("guard_idle", "loop", 0.0)
	return r


func _go() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var every: int = int(args[3]) if args.size() > 3 else 1
	if args.size() > 4:
		SIZE = Vector2i(int(args[4]) * 16 / 9, int(args[4]))
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	RenderingServer.directional_shadow_atlas_set_size(4096, false)
	view = SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(view)
	yard = Yard.new()
	view.add_child(yard)
	yard.far_view.size = SIZE / 2
	yard.far_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	eye = Camera3D.new()
	eye.near = 0.1
	view.add_child(eye)
	var glass := ColorRect.new()
	glass.size = Vector2(SIZE)
	grade = ShaderMaterial.new()
	grade.shader = load("res://games/look1/l1_grade.gdshader")
	glass.material = grade
	view.add_child(glass)
	a = _actor("bohdan", -1.55, 1.0)
	b = _actor("tavita", 1.55, -1.0)
	b.own = true
	b.mirror = true
	_write()
	var first: int = int(args[1]) if args.size() > 1 else 0
	var last: int = int(args[2]) if args.size() > 2 else FRAMES - 1
	for f in FRAMES:
		_advance()
		if f >= first and f <= last and f % every == 0 and not FileAccess.file_exists("%s/%04d.png" % [args[0], f]):
			await _draw_one("%s/%04d.png" % [args[0], f])
	quit()


func _draw_one(path: String) -> void:
	yard.step(eye, 0.0)
	yard.far_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(path)
	print("saved ", path)


## The fight, written down: [tick, what to do].
func _write() -> void:
	var kick: float = _reach(b, "front_kick", "foot_l", true)
	var jab: float = _reach(a, "jab_r", "hand_l", true)
	var upper: float = _reach(b, "uppercut", "hand_l", true)
	plan = [
		[0, func() -> void:
			a.start("walk_f", "loop", Vector3(34, 0, 0), 0)
			b.start("walk_f", "loop", Vector3(32, 0, 0), 6)
			a.move(-0.80, 0, 44)
			b.move(0.95, 0, 40)],
		[42, func() -> void:
			b.start("front_kick", "move", Vector3(13, 5, 20), 42)
			a.start("guard_idle", "loop", Vector3(70, 0, 0), 42)
			b.move(-0.80 + 0.16 + kick, 42, 13)],
		[55, func() -> void:
			_land(a, b, "foot_l", "chest", "hit_mid", 24, 0.34, 0.9, 6)],
		[88, func() -> void:
			a.start("jab_r", "move", Vector3(9, 4, 14), 88, true)
			a.aim = ["l", b, "head"]
			a.move(b.x - jab - 0.10, 88, 9)],
		[97, func() -> void:
			_land(b, a, "hand_l", "head", "hit_high", 20, 0.22, 1.0, 7)],
		[122, func() -> void:
			a.aim = []
			a.start("overhead", "move", Vector3(19, 5, 26), 122, true)
			a.move(b.x - 0.86, 122, 19)],
		[131, func() -> void:
			b.start("crouch", "loop", Vector3(60, 0, 0), 131)],
		[152, func() -> void:
			b.start("uppercut", "move", Vector3(9, 5, 30), 152)
			b.aim = ["l", a, "head"]
			b.move(a.x + maxf(upper + 0.10, 0.62), 152, 9)],
		[161, func() -> void:
			_land(a, b, "hand_l", "head", "launched", 40, 1.05, 1.5, 12)
			slow = 0.32],
		[176, func() -> void:
			slow = 1.0
			b.aim = []],
		[201, func() -> void:
			a.up = 0.0
			a.start("knockdown", "stun", Vector3(34, 0, 0), 201)],
	]


func _land(who: Actor, by: Actor, with_: String, joint: String, clip: String, ticks: float, push: float, power: float, freeze: float) -> void:
	who.start(clip, "stun", Vector3(ticks, 0, 0), tick, who == a)
	who.move(who.x + push * by.way, tick, ticks * 0.8)
	var place: Vector3 = who.body.joint(joint).lerp(by.body.joint(with_), 0.6)
	var node := Hit.new(int(tick))
	view.add_child(node)
	hits.append([node, place + Vector3(0, 0, 0.05), Vector3(by.way, 0.75 if clip == "launched" else 0.25, 0.3), tick, power, Vector3(who.x, 0, 0.05)])
	stop = freeze
	shake = power
	tear = power


func _advance() -> void:
	clock += 1.0 / 30.0
	var left: float = 2.0
	if stop > 0.0:
		var eaten: float = minf(stop, left)
		stop -= eaten
		left -= eaten
	left *= slow
	while left > 0.0001:
		var step: float = minf(left, 1.0)
		tick += step
		left -= step
		while done < plan.size() and tick >= plan[done][0]:
			(plan[done][1] as Callable).call()
			done += 1
		a.pose(tick)
		b.pose(tick)
	a.flesh._process(1.0 / 30.0)
	b.flesh._process(1.0 / 30.0)
	yard.clock = clock
	for h: Array in hits:
		var age: float = (tick - float(h[3])) / 60.0 + 0.035
		(h[0] as Hit).show_at(h[1], h[2], age, h[4], h[5])
		(h[0] as Hit).clock(clock)
	shake = move_toward(shake, 0.0, 0.11)
	tear = move_toward(tear, 0.0, 0.16)
	grade.set_shader_parameter("hurt", tear * 0.5)
	grade.set_shader_parameter("clock", clock)
	var mid: float = (a.x + b.x) * 0.5
	var apart: float = absf(a.x - b.x)
	cam_x = lerpf(cam_x, mid, 0.16)
	var want: float = clampf(11.4 + apart * 2.6, 13.4, 18.5) - (2.4 if slow < 1.0 else 0.0)
	cam_fov = lerpf(cam_fov, want, 0.16 if slow < 1.0 else 0.08)
	eye.fov = cam_fov
	var s := Vector3(sin(clock * 91.0), cos(clock * 77.0), 0) * shake * shake * 0.022
	eye.look_at_from_position(Vector3(cam_x * 0.8 - 0.15, 0.98, 8.2) + s, Vector3(cam_x, 1.02, 0) + s * 1.5)
