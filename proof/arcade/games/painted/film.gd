extends SceneTree
## Six seconds of a fight, or one punch in pictures.
##   film:  godot --write-movie x.avi --fixed-fps 60 --resolution 1280x720 -s res://games/painted/film.gd
##   strip: godot --resolution 1280x720 -s res://games/painted/film.gd -- strip=/tmp/strip.png
##   cost:  godot --resolution 1920x1080 -s res://games/painted/film.gd -- cost=300
## The fight is a script of blows; the feel is that of a game: the picture stands still for a few steps when a blow lands, the eye is shaken, the hit one gives ground.

class One:
	var body: RigBody3
	var paint: RigPaint
	var x := 0.0
	var y := 0.0
	var turn := 1.0                  ## 1: in profile to the other one, 0: to us
	var way := -1.0                  ## the side it looks to, in x
	var speed := 0.0
	var clip := "guard_idle"
	var phase := "loop"
	var at := 0.0
	var face := {}
	var want := {}
	var flash := 0.0

const LEN := {"jab_l": [6, 4, 12], "jab_r": [8, 4, 14], "hook": [11, 5, 18], "body_blow": [10, 5, 18], "uppercut": [11, 6, 22], "pnt_cross": [13, 5, 24], "overhead": [15, 5, 20], "backfist": [10, 5, 18],
	"mid_kick": [12, 6, 20], "front_kick": [11, 5, 18], "high_kick": [12, 6, 20], "spin_kick": [18, 7, 24], "low_kick": [9, 5, 15], "elbow": [8, 5, 14]}
## step, who, what: a move with its reach, or a walk. hit: what the other does, how long it lasts, how far it is pushed, how hard
const PLAN := [
	[0, 0, "walk", 30], [0, 1, "walk", 20],
	[28, 0, "jab_l", {"hit": "block_high", "long": 12, "push": 0.012, "force": 0.15}],
	[50, 1, "hook", {"hit": "hit_high", "long": 26, "push": 0.026, "force": 0.55}],
	[88, 0, "mid_kick", {"hit": "hit_mid", "long": 28, "push": 0.030, "force": 0.7}],
	[126, 1, "overhead", {"hit": "block_high", "long": 20, "push": 0.022, "force": 0.15}],
	[156, 0, "jab_r", {"hit": "hit_high", "long": 26, "push": 0.012, "force": 0.4}],
	[176, 0, "spin_kick", {"hit": "launched", "long": 34, "push": 0.0, "force": 1.0}],
	[238, 0, "call", 200],
]
var opt := {"strip": "", "who": "", "cost": "", "steps": "360", "sheet": "", "every": "8", "from": "0", "big": ""}
var stage: PaintedStage
var dabs: PaintDabs
var eye: Camera3D
var men: Array[One] = []
var step := 0
var still := 0
var shake := 0.0
var middle := 0.0
var far := 3.9
var _move: Array = [{}, {}]          ## what each one is doing: {"id", "n", "how", "landed"}
var _seen: Array = [Vector3.ZERO, Vector3.ZERO]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	_go.call_deferred()


func _go() -> void:
	root.msaa_3d = Viewport.MSAA_4X
	PaintedPoses.add()
	stage = PaintedStage.new()
	root.add_child(stage)
	dabs = PaintDabs.new("res://games/painted/made/brush.webp")
	root.add_child(dabs)
	root.add_child(PaintedStage.varnish())
	eye = Camera3D.new()
	eye.fov = 36
	eye.near = 0.1
	eye.far = 60
	root.add_child(eye)
	eye.make_current()
	if opt.who == "":
		opt.who = "ramiro,bohdan" if opt.strip != "" else "tavita,bohdan"
	var names: PackedStringArray = opt.who.split(",")
	for i in 2:
		var m := One.new()
		var path: String = "res://made/%s.glb" % names[i]
		if not FileAccess.file_exists(path):
			path = "res://games/painted/made/%s.glb" % names[i]
		m.body = RigBody3.build(RigPaint.look(path))
		root.add_child(m.body)
		m.paint = RigPaint.wear(m.body, path)
		m.paint.set_process(false)
		PaintedStage.dress(m.paint)
		m.way = -1.0 if i == 0 else 1.0
		m.x = 1.05 if i == 0 else -1.05
		m.body.mirrored = i == 1
		men.append(m)
	for m in men:
		_place(m)
		for k in 60:
			m.body.snap(m.clip, m.phase, 0.0)
			m.paint.follow()
	if opt.strip != "":
		await _strip()
	elif opt.cost != "":
		await _cost(int(opt.cost))
	elif opt.sheet != "":
		await _sheet(opt.sheet, int(opt.every), int(opt.from), int(opt.steps))
	else:
		for i in int(opt.steps):
			_step()
			await process_frame
	quit()


func _place(m: One) -> void:
	m.body.position = Vector3(m.x, m.y, 0.0)
	m.body.rotation_degrees.y = (84.0 if m.way < 0.0 else -84.0) * m.turn


func _step() -> void:
	if still > 0:
		still -= 1
		dabs.draw()
		_look()
		return
	for e: Array in PLAN:
		if e[0] == step:
			_move[e[1]] = {"id": e[2], "n": 0, "how": e[3], "landed": false}
	for i in 2:
		_act(i)
	for i in 2:
		var m := men[i]
		m.x += m.speed
		m.speed *= 0.86
		var gap: float = men[0].x - men[1].x
		if gap < 0.86:                                      # two bodies are not in one place
			men[0].x += (0.86 - gap) * 0.5
			men[1].x -= (0.86 - gap) * 0.5
	for m in men:
		_place(m)
		m.body.pose(m.clip, m.phase, m.at)
		m.paint.follow()
		for shape: String in m.want:
			m.face[shape] = lerpf(m.face.get(shape, 0.0), m.want[shape], 0.35)
			RigPaint.face(m.body, shape, m.face[shape])
	stage.ground_under([men[0].body, men[1].body])
	_blows()
	dabs.step()
	_look()
	step += 1


func _act(i: int) -> void:
	var m := men[i]
	var d: Dictionary = _move[i]
	if d.is_empty():
		m.clip = "guard_idle"
		m.phase = "loop"
		m.at = fmod(step / 74.0 + i * 0.4, 1.0)
		m.want = {"brow_down": 0.6, "grit": 0.0, "pain": 0.0, "shout": 0.0}
		return
	d.n += 1
	var n: int = d.n
	if d.id == "walk" or d.id == "back":
		var way: float = m.way if d.id == "walk" else -m.way
		m.clip = "walk_f" if d.id == "walk" else "walk_b"
		m.phase = "loop"
		m.at = fmod(n / 34.0, 1.0)
		m.x += way * 0.013
		if n >= int(d.how):
			_move[i] = {}
		return
	if d.id == "hurt":
		m.clip = d.how.hit
		m.phase = "stun" if RigClips.kind(m.clip) == "stun" else "loop"
		m.at = float(n) / d.how.long
		var pain: float = 1.0 if n < int(d.how.long) * 0.6 and not String(m.clip).begins_with("block") else 0.0
		m.want = {"pain": pain, "brow_down": 0.0, "shout": 0.0}
		if m.clip == "launched":                             # off its feet: a flat throw, away from the blow
			m.y = 1.5 * m.at * (1.0 - m.at)
			m.x -= m.way * 0.030
			if n >= int(d.how.long):
				m.y = 0.0
				dabs.dust(Vector3(m.x, 0, 0), Vector3(-m.way, 0, 0), 1.0)
				shake = 0.03
				_move[i] = {"id": "down", "n": 0, "how": {}}
		elif n >= int(d.how.long):
			_move[i] = {}
		return
	if d.id == "down":
		m.clip = "knockdown"
		m.phase = "stun"
		m.at = minf(n / 40.0, 1.0)
		m.x -= m.way * 0.012 * maxf(0.0, 1.0 - n / 14.0)
		return
	if d.id == "call":
		m.clip = "pnt_call"
		m.phase = "loop"
		m.at = fmod(n / 90.0, 1.0)
		m.turn = lerpf(1.0, 0.30, smoothstep(0.0, 14.0, n))
		m.want = {"brow_down": 0.5, "shout": 1.0 if n > 8 and n < 60 else 0.2, "pain": 0.0}
		return
	var long: Array = LEN[d.id]
	m.clip = d.id
	if n <= long[0] and d.how.hit != "":                    # it steps in, so that the fist arrives
		var reach: float = -RigClips.strike_point(d.id, m.body.bones).z + (0.16 if d.how.hit == "hit_mid" else 0.27)
		var goal: float = men[1 - i].x - m.way * reach
		if (goal - m.x) * m.way > 0.0:
			m.x += (goal - m.x) * smoothstep(0.35, 1.0, float(n) / long[0])
	m.want = {"brow_down": 1.0, "grit": 0.0 if d.how.force > 0.8 else 0.8, "shout": 0.7 if d.how.force > 0.8 else 0.0, "pain": 0.0}
	if n <= long[0]:
		m.phase = "startup"
		m.at = float(n) / long[0]
	elif n <= long[0] + long[1]:
		m.phase = "active"
		m.at = float(n - long[0]) / long[1]
	elif n <= long[0] + long[1] + long[2]:
		m.phase = "recovery"
		m.at = float(n - long[0] - long[1]) / long[2]
	else:
		_move[i] = {}


func _blows() -> void:
	for i in 2:
		var d: Dictionary = _move[i]
		if d.is_empty() or not LEN.has(d.id):
			continue
		var m := men[i]
		var o := men[1 - i]
		var fist: Vector3 = m.body.joint(RigClips.striker(d.id))
		var first: int = LEN[d.id][0]
		if d.n >= first - 2 and d.n <= first + 3 and d.n > 1:
			dabs.trail(_seen[i], fist, Color("ffe2b4"), 0.10 + 0.05 * float(d.how.force))
		_seen[i] = fist
		if d.n == first and not d.landed and d.how.hit != "":
			d.landed = true
			var at: Vector3 = fist.lerp(o.body.joint("head") + Vector3(0, 0.05, 0), 0.4) if d.how.hit != "hit_mid" else fist + Vector3(-m.way * 0.12, 0, 0) + (eye.position - fist).normalized() * 0.30
			var force: float = d.how.force
			if d.how.hit == "block_high":
				dabs.blow(fist, Vector3(m.way, 0.2, 0), eye.position, 0.0)
				still = 3
			else:
				dabs.blow(at, Vector3(m.way, 0.5 if d.id == "uppercut" else 0.15, 0), eye.position, force)
				dabs.dust(Vector3(o.x, 0, 0), Vector3(m.way, 0, 0), force)
				still = int(4 + 7 * force)
				shake = 0.012 + 0.035 * force
			o.speed = m.way * float(d.how.push) * 1.4
			_move[1 - i] = {"id": "hurt", "n": 0, "how": d.how}
			_act(1 - i)
			o.body.pose(o.clip, o.phase, o.at)
			o.paint.follow()
			if force > 0.3:
				RigPaint.face(o.body, "pain", 1.0)
				o.face["pain"] = 1.0


func _look() -> void:
	middle = lerpf(middle, (men[0].x + men[1].x) * 0.5, 0.10)
	var want: float = clampf(2.80 + absf(men[0].x - men[1].x) * 0.66, 3.5, 4.7)
	far = lerpf(far, want, 0.08)
	var a := deg_to_rad(8.0)
	var s := shake * Vector3(sin(step * 2.7 + still * 2.1), cos(step * 3.1 + still * 2.6), 0)
	shake *= 0.86
	eye.look_at_from_position(Vector3(middle + sin(a) * far, 0.98, -cos(a) * far) + s, Vector3(middle, 1.02, 0) + s, Vector3.UP)


## One cross from the first step to the last, eight pictures in two rows at the size of the game.
func _strip() -> void:
	men[0].x = 0.62
	men[1].x = -0.50
	middle = 0.05
	far = 4.4
	for m in men:
		_place(m)
	_move[0] = {"id": "pnt_cross", "n": 0, "how": {"hit": "pnt_struck", "long": 44, "push": 0.022, "force": 1.0}, "landed": false}
	step = 1000
	var out := Image.create(480 * 4, 540 * 2, false, Image.FORMAT_RGB8)
	var shown := 0
	var take := [1, 7, 10, 12, 13, 20, 30, 42]
	var n := 0
	while shown < 8:
		_step()
		if still > 0 and n + 1 not in take:
			while still > 5:
				still -= 1
		n += 1
		if n in take:
			await process_frame
			await process_frame
			var im := root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var h: int = im.get_height()
			var mid: float = eye.unproject_position((men[0].body.joint("chest") + men[1].body.joint("chest")) * 0.5).x * im.get_width() / root.get_visible_rect().size.x
			im = im.get_region(Rect2i(clampi(int(mid) - h * 4 / 9, 0, im.get_width() - h * 8 / 9), 0, h * 8 / 9, h))
			im.resize(480, 540, Image.INTERPOLATE_LANCZOS)
			out.blit_rect(im, Rect2i(0, 0, 480, 540), Vector2i(480 * (shown % 4), 540 * (shown / 4)))
			shown += 1
	out.save_png(opt.strip)
	print("saved ", opt.strip)


## Small pictures of the film, to look it over quickly.
func _sheet(to: String, every: int, first: int, many: int) -> void:
	var out := Image.create(320 * 6, 180 * ceili(float(many - first) / every / 6.0), false, Image.FORMAT_RGB8)
	var k := 0
	for i in many:
		_step()
		if i >= first and (i - first) % every == 0:
			await process_frame
			await process_frame
			var im := root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			if opt.big != "":                                # and each one large
				im.save_png("%s_%03d.png" % [to.get_basename(), i])
			im.resize(320, 180, Image.INTERPOLATE_LANCZOS)
			out.blit_rect(im, Rect2i(0, 0, 320, 180), Vector2i(320 * (k % 6), 180 * (k / 6)))
			k += 1
	out.save_png(to)
	print("saved ", to)


func _cost(many: int) -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var script := 0.0
	var cpu := 0.0
	var gpu := 0.0
	var t0 := Time.get_ticks_usec()
	for i in many:
		var a := Time.get_ticks_usec()
		_step()
		script += Time.get_ticks_usec() - a
		await process_frame
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid())
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
	print("frame %.2f ms, poses and cloth of two people %.2f ms, drawing cpu %.2f ms, gpu %.2f ms, triangles %d, calls %d" % [(Time.get_ticks_usec() - t0) / 1000.0 / many, script / 1000.0 / many, cpu / many, gpu / many,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
