extends SceneTree
## Plays a list of moments on the quay and keeps pictures of them.
##   still:  play= name of a still in SHOTS   out=file.png size=1920x1080
##   film:   film=name out=folder size=1280x720 from=0 to=360
var opt := {"out": "", "play": "", "film": "", "size": "1920x1080", "dir": "res://ink/", "stage": "res://stage/", "from": "0", "to": "360", "only": ""}
var view: SubViewport
var stage: InkStage
var eye: Camera3D
var men: Dictionary = {}
var fx: Array[Node3D] = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_go.call_deferred()


func _go() -> void:
	RigClips.add(InkPoses.CLIPS)
	view = SubViewport.new()
	view.size = Vector2i(int(opt.size.get_slice("x", 0)), int(opt.size.get_slice("x", 1)))
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	stage = InkStage.make(opt.stage)
	view.add_child(stage)
	eye = Camera3D.new()
	view.add_child(eye)
	if opt.play.begins_with("face_"):
		await _faces()
	elif opt.play == "strip":
		await _strip()
	elif opt.film != "":
		await _film(opt.film)
	else:
		for id: String in opt.play.split(","):
			await still(id, opt.out if not (opt.play as String).contains(",") else (opt.out as String).replace(".png", "_%s.png" % id))
	quit()


func man(who: String, where: Vector3, side: float) -> RigInk:
	## side +1 looks to the right of the picture, -1 to the left. Bodies look to -z.
	if not men.has(who):
		var path: String = opt.dir + who + ".glb"
		var body := RigBody3.build(RigInk.look(path))
		view.add_child(body)
		men[who] = RigInk.wear(body, path)
	var ink: RigInk = men[who]
	ink.body.position = where
	ink.body.rotation = Vector3(0, -PI / 2.0 * side, 0)
	ink.body.mirrored = side < 0.0
	return ink


## A joint as the clip means it: a mirrored body has left and right changed over.
func at_joint(one: RigInk, id: String) -> Vector3:
	if one.body.mirrored:
		id = id.replace("_l", "_#").replace("_r", "_l").replace("_#", "_r")
	return one.body.joint(id)


## The key light is held to the picture: from the upper left, before the fighters. One for both, so that their shadows agree.
func light(key := Vector3(-0.50, 0.66, 0.56), back := Vector3(0.86, 0.32, -0.40)) -> void:
	for one: RigInk in men.values():
		one.key = key
		one._all("back_key", back.normalized())


func camera(at: Vector3, look: Vector3, fov: float = 36.0) -> void:
	eye.fov = fov
	eye.look_at_from_position(at, look, Vector3.UP)


func burst(at: Vector3, size: float, age: float, way: Vector2, seed_: float = 1.0) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	m.mesh = q
	var p := ShaderMaterial.new()
	p.shader = load("res://kit/rig/ink/ink_burst.gdshader")
	p.set_shader_parameter("age", age)
	p.set_shader_parameter("way", way)
	p.set_shader_parameter("seed", seed_)
	p.render_priority = 20
	m.material_override = p
	view.add_child(m)
	# it lies behind glove and head: pushed away from the eye, and as big as before
	var far: Vector3 = at - eye.global_position
	m.position = at + far.normalized() * 0.42
	m.scale = Vector3.ONE * (far.length() + 0.42) / far.length()
	fx.append(m)


## A brush stroke through the places a fist has been, old ones first; it stands across the eye.
func smear(places: PackedVector3Array, wide: float, colour: Color, seed_: float = 0.0, round_: float = 0.16) -> void:
	if places.size() < 2:
		return
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n: int = places.size()
	places = places.duplicate()
	var bow: float = round_ * places[0].distance_to(places[n - 1])
	for i in n:                                          # drawn rounder than it was
		places[i].y += bow * sin(PI * float(i) / (n - 1))
	for i in n:
		var d: Vector3 = places[mini(i + 1, n - 1)] - places[maxi(i - 1, 0)]
		var side: Vector3 = d.cross(eye.global_position - places[i]).normalized()
		if side.y < 0.0:                                 # its light edge is always the upper one
			side = -side
		var t: float = float(i) / (n - 1)
		var w: float = wide * lerpf(0.30, 1.0, pow(t, 0.7))
		for k in 2:
			im.surface_set_uv(Vector2(t, k))
			im.surface_add_vertex(places[i] + side * w * (0.5 - k) + (places[i] - eye.global_position).normalized() * 0.09)      # behind the fist: the arm itself stays whole
	im.surface_end()
	var m := MeshInstance3D.new()
	m.mesh = im
	var p := ShaderMaterial.new()
	p.shader = load("res://kit/rig/ink/ink_smear.gdshader")
	p.set_shader_parameter("colour", colour)
	p.set_shader_parameter("seed", seed_)
	p.render_priority = 5
	m.material_override = p
	view.add_child(m)
	fx.append(m)


func clean() -> void:
	for m in fx:
		m.queue_free()
	fx.clear()


## Where a joint of this body goes between two moments of a clip.
func path_of(one: RigInk, joint: String, clip: String, phase0: String, t0: float, phase1: String, t1: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var a: float = ["startup", "active", "recovery"].find(phase0) + t0
	var b: float = ["startup", "active", "recovery"].find(phase1) + t1
	for i in 15:
		var x: float = lerpf(a, b, i / 14.0)
		var k: int = mini(int(x), 2)
		one.body.snap(clip, ["startup", "active", "recovery"][k], x - k)
		out.append(at_joint(one, joint))
	return out


func shoot(path: String) -> void:
	for i in 3:
		await process_frame
	var im: Image = view.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	if path.ends_with(".jpg"):
		im.save_jpg(path, 0.95)
	else:
		im.save_png(path)


func still(id: String, out: String) -> void:
	clean()
	for one: RigInk in men.values():
		one.body.visible = false
	var s: Dictionary = InkPoses.STILLS[id]
	for who: String in s.men:
		var w: Dictionary = s.men[who]
		var ink := man(who, w.at, w.side)
		ink.body.visible = true
		if w.has("turn"):
			ink.body.rotation.y += deg_to_rad(w.turn)
		ink.sway = w.get("sway", Vector3.ZERO)
		ink.body.snap(w.clip, w.phase, w.t)
		ink.mood(w.get("mood", "calm"), w.get("mood_much", 1.0))
		ink.gaze = w.get("gaze", Vector2.ZERO)
		if w.has("hand"):
			ink.hand("l", w.hand)
			ink.hand("r", w.hand)
	if s.has("meet"):                                    # the second man stands where the blow lands
		var mt: Dictionary = s.meet
		for i in 2:
			var miss: Vector3 = at_joint(men[mt.a], mt.joint) - at_joint(men[mt.b], mt.on) - mt.off
			men[mt.b].body.position.x += miss.x
	light(s.get("key", Vector3(-0.50, 0.66, 0.56)))
	camera(s.eye, s.look, s.get("fov", 36.0))
	if s.has("smear"):
		var m: Dictionary = s.smear
		var one: RigInk = men[m.who]
		var way := path_of(one, m.joint, m.clip, m.from[0], m.from[1], m.to[0], m.to[1])
		one.body.snap(s.men[m.who].clip, s.men[m.who].phase, s.men[m.who].t)
		smear(way, m.wide, Color(m.colour as String))
	for one: RigInk in men.values():
		one.redraw()
	RigInk.together(men.values().filter(func(x: RigInk) -> bool: return x.body.visible))
	if s.has("burst"):
		var b: Dictionary = s.burst
		burst(b.at if b.has("at") else at_joint(men[b.who], b.joint) + b.get("off", Vector3.ZERO), b.size, b.age, b.way, b.get("seed", 1.0))
	stage.crowd(s.get("crowd", 0))
	stage.swap(s.get("swap", 0.0))
	for one: RigInk in men.values():
		one._all("swap", s.get("swap", 0.0))
	await shoot(out)
	print("saved ", out)


func puff(at: Vector3, size: float, age: float, seed_: float) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	m.mesh = q
	var p := ShaderMaterial.new()
	p.shader = load("res://kit/rig/ink/ink_puff.gdshader")
	p.set_shader_parameter("age", age)
	p.set_shader_parameter("seed", seed_)
	p.render_priority = 6
	m.material_override = p
	view.add_child(m)
	m.position = at + Vector3(0, size * 0.42, 0)
	fx.append(m)


## One blow from start to end, the camera of the game, eight drawings.
func _strip() -> void:
	var list: Array = InkPoses.STRIP
	var a := man("tavita", Vector3(-0.62, 0, 0), 1.0)
	var b := man("ramiro", Vector3(0.62, 0, 0), -1.0)
	light()
	# where the other one has to stand so that the fist lands on his jaw
	a.body.position.x = -0.62 + 0.22
	a.body.snap("ink_swing", "active", 0.0)
	b.body.snap("ink_reel", "stun", 0.0)
	b.body.position.x += at_joint(a, "hand_r").x + 0.15 - at_joint(b, "head").x
	var home: float = b.body.position.x
	var old := Vector3.ZERO
	for i in list.size():
		clean()
		var q: Dictionary = list[i]
		a.body.position.x = -0.62 + q.x
		a.body.snap(q.clip, q.phase, q.t)
		var hips: Vector3 = a.body.joint("hips")
		if i > 0:
			a.sway = (a.body.global_basis.transposed() * (old - hips) * 0.8).limit_length(0.12)
		a.sway += a.body.global_basis.transposed() * Vector3(q.get("swing", 0.0), 0, 0)
		old = hips
		a.mood(q.mood)
		b.body.position.x = home + q.bx
		b.body.snap(q.bclip, q.bphase, q.bt)
		b.mood(q.bmood)
		camera(Vector3(0.16, 1.20, 3.62), Vector3(0.16, 1.03, 0))
		if q.has("smear"):
			var way := path_of(a, "hand_r", "ink_swing", "startup", q.smear, q.phase, q.t)
			a.body.snap(q.clip, q.phase, q.t)
			smear(way, 0.24, Color("c98552"), float(i))
		a.redraw()
		b.redraw()
		RigInk.together([a, b])
		if q.has("age"):
			burst(at_joint(a, "hand_r") + Vector3(0.12, 0.0, 0), 1.25, q.age, Vector2(1, 0.25), 121.0)
		stage.crowd(q.crowd)
		await shoot((opt.out as String).replace(".png", "_%d.png" % i))


## Close pictures: one man, one flat ground.
func _faces() -> void:
	stage.visible = false
	for id: String in opt.play.split(","):
		var s: Dictionary = InkPoses.FACES[id]
		for one: RigInk in men.values():
			one.body.visible = false
		var ink := man(s.who, Vector3.ZERO, s.side)
		ink.body.visible = true
		ink.body.rotation.y = deg_to_rad(s.turn)
		ink.body.snap(s.clip, "loop", 0.0)
		ink.mood(s.mood)
		ink.gaze = s.get("gaze", Vector2.ZERO)
		light(s.key, s.get("back", Vector3(0.86, 0.32, -0.40)))
		var head: Vector3 = ink.body.joint("head")
		camera(head + s.eye, head + s.look, s.fov)
		ink.redraw()
		RigInk.together([ink])
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(5, 5)
		m.mesh = q
		var p := ShaderMaterial.new()
		p.shader = load("res://kit/rig/ink/ink_panel.gdshader")
		p.set_shader_parameter("one", Color(s.one as String))
		p.set_shader_parameter("two", Color(s.two as String))
		p.set_shader_parameter("rays", s.get("rays", 0.0))
		p.render_priority = -5
		m.material_override = p
		view.add_child(m)
		m.global_transform = Transform3D(eye.global_basis, eye.global_position - eye.global_basis.z * 4.0)
		await shoot((opt.out as String).replace(".png", "_%s.png" % id))
		m.queue_free()


# --- a small fight: each man has a list of what he does -------------------------------------------------------------

class Actor:
	var ink: RigInk
	var list: Array
	var x: float = 0.0                       # where he stands
	var shown: int = -99                     # the step of the drawing on show
	var entry: Dictionary = {}
	var trail := PackedVector3Array()
	var hips := Vector3.ZERO
	var colour := Color("d8362c")


## Phase and place of an entry at a step counted from its beginning.
static func moment(e: Dictionary, l: int) -> Array:
	if e.has("loop"):
		return ["loop", fposmod(float(l) / e.loop, 1.0)]
	if e.has("stun"):
		return ["stun", clampf(float(l) / e.stun, 0.0, 1.0)]
	if l < e.in:
		return ["startup", float(l) / e.in]
	if l < e.in + e.on:
		return ["active", float(l - e.in) / e.on]
	return ["recovery", clampf(float(l - e.in - e.on) / e.out, 0.0, 1.0)]


func act(one: Actor, step: int, side: float) -> bool:
	var e: Dictionary = one.list[0]
	for q: Dictionary in one.list:
		if q.at <= step:
			e = q
	var l: int = step - e.at
	var hold: int = e.get("hold", 4 if e.has("loop") else 2)
	var zero: int = e.get("in", 0)
	var fresh: bool = e != one.entry
	var due: bool = fresh or one.shown < -50 or (posmod(l - zero, hold) == 0 and step != one.shown)
	if not due:
		return false
	var from: int = maxi(one.shown + 1, step - 6) if one.shown > -50 else step
	var first: bool = one.entry == {}
	if fresh and (first or e.get("snap", false)):
		from = step
	for s in range(from, step + 1):
		var ls: int = maxi(s - e.at, 0)
		var m: Array = moment(e, ls)
		one.ink.body.position.x = one.x + side * float(e.get("go", 0.0)) * smoothstep(0.0, 1.0, clampf(float(ls) / e.get("over", 12), 0.0, 1.0))
		if (first or e.get("snap", false)) and s == step and fresh:
			one.ink.body.snap(e.clip, m[0], m[1])
		else:
			one.ink.body.pose(e.clip, m[0], m[1])
		if e.has("joint"):
			one.trail.append(at_joint(one.ink, e.joint))
	if not e.has("joint"):
		one.trail.clear()
	while one.trail.size() > 7:
		one.trail.remove_at(0)
	one.entry = e
	one.shown = step
	# the skirt comes after the hips
	var now: Vector3 = one.ink.body.to_local(one.ink.body.joint("hips"))
	var turn: Basis = one.ink.body.global_basis.transposed()
	var world_hips: Vector3 = one.ink.body.joint("hips")
	var gone: Vector3 = turn * (world_hips - one.hips) if one.hips != Vector3.ZERO else Vector3.ZERO
	one.hips = world_hips
	one.ink.sway = one.ink.sway.lerp((-gone * 1.7).limit_length(0.13), 0.55)
	one.ink.sway.y = clampf(one.ink.sway.y, -0.02, 0.08)
	one.ink.mood(e.get("mood", "calm"))
	return true


static func curve_of(p: PackedVector3Array) -> PackedVector3Array:
	if p.size() < 3:
		return p
	var out := PackedVector3Array()
	for i in p.size() - 1:
		var a: Vector3 = p[maxi(i - 1, 0)]
		var d: Vector3 = p[mini(i + 2, p.size() - 1)]
		for k in 4:
			out.append(p[i].cubic_interpolate(p[i + 1], a, d, k / 4.0))
	out.append(p[p.size() - 1])
	return out


func _film(id: String) -> void:
	var f: Dictionary = InkFilm.ALL[id]
	var actors: Array[Actor] = []
	for i in 2:
		var w: Dictionary = f.men[i]
		var a := Actor.new()
		a.ink = man(w.who, Vector3(w.x, 0, 0), w.side)
		a.x = w.x
		a.list = w.list
		a.colour = Color(w.colour as String)
		actors.append(a)
	light()
	var steps: int = 0
	var frame: int = 0
	var mid: float = 0.0
	var far: float = 4.6
	var began: bool = false
	var last: int = f.long
	for step in last:
		# where the men have gone when an act ends stays with them
		for i in 2:
			var a: Actor = actors[i]
			var side: float = f.men[i].side
			var e: Dictionary = a.list[0]
			for q: Dictionary in a.list:
				if q.at <= step:
					e = q
			if a.entry != {} and e != a.entry:
				a.x += side * float(a.entry.get("go", 0.0))
		var changed: bool = false
		for i in 2:
			changed = act(actors[i], step, f.men[i].side) or changed
		var hits: Array = f.hits.filter(func(h: Dictionary) -> bool: return h.at == step)
		var stay: int = 1 + (int(hits[0].stop) if not hits.is_empty() else 0)
		for s in stay:
			clean()
			for a: Actor in actors:
				if changed and s == 0:
					a.ink.redraw()
				if a.trail.size() > 2 and a.entry.has("joint") and s < 3:
					var l: int = step - int(a.entry.at)
					if l >= int(a.entry.in) - 3 and l <= int(a.entry.in) + int(a.entry.get("smear", 4)):
						smear(curve_of(a.trail), a.entry.get("wide", 0.22), a.colour, float(a.shown), 0.03)
			RigInk.together([actors[0].ink, actors[1].ink])
			var shake := Vector3.ZERO
			var dark: float = 0.0
			for h: Dictionary in f.hits:
				var since: int = step - int(h.at) + (s if h.at == step else int(h.stop) * int(step > h.at))
				if since < 0:
					continue
				var place: Vector3 = at_joint(actors[h.by].ink, h.joint) if step == h.at else h.get("_place", Vector3.ZERO)
				if step == h.at:
					h["_place"] = place
				var way := Vector2(f.men[h.by].side, 0.25)
				if since < 2:
					burst(place + Vector3(0.10 * way.x, 0.02, 0), h.size, 0.0, way, float(h.at))
				elif since <= int(h.stop) + 1:
					burst(place + Vector3(0.10 * way.x, 0.02, 0), h.size, 1.0, way, float(h.at + (since / 5)))
				elif since <= int(h.stop) + 5:
					burst(place + Vector3(0.10 * way.x, 0.02, 0), h.size, 2.0, way, float(h.at))
				elif since <= int(h.stop) + 9:
					burst(place + Vector3(0.10 * way.x, 0.02, 0), h.size * 1.12, 3.0, way, float(h.at))
				if h.get("great", false) and since >= 2 and since < 5:
					dark = 1.0
				if since < 14:
					var k: float = (1.0 - since / 14.0) * h.size * 0.035
					shake += Vector3(sin(since * 2.6) * k, cos(since * 3.7) * k * 0.7, 0)
			for d: Dictionary in f.get("dust", []):
				var since: int = step - int(d.at)
				if since >= 0 and since < 16:
					puff(Vector3(d.x, 0, d.get("z", -0.35)), d.size * (0.8 + 0.03 * since), float(since / 4), float(d.at))
			var great: bool = false
			for h: Dictionary in f.hits:
				if step >= h.at and step < int(h.at) + 45 and h.get("cheer", true):
					great = true
			great = great or step >= int(f.get("won", 1 << 20))
			var beat: int = (frame / (9 if great else 22)) % 2
			stage.crowd(2 if great else beat)
			stage.sheets_node["crowd"].position.y = 1.46 + (0.035 * beat if great else 0.0)
			stage.swap(dark)
			for a: Actor in actors:
				a.ink._all("swap", dark)
			# the camera of the arena: between the two, farther when they part; it moves at every step, drawings do not
			var xa: float = actors[0].ink.body.joint("hips").x
			var xb: float = actors[1].ink.body.joint("hips").x
			var want: float = clampf(absf(xa - xb) * 1.15 + 2.55, 3.55, 6.0)
			for z: Array in f.get("zoom", []):
				if step >= z[0] and step < z[1]:
					want = z[2]
			mid = lerpf(mid, (xa + xb) / 2.0, 0.08) if began else (xa + xb) / 2.0
			far = lerpf(far, want, 0.07) if began else want
			began = true
			camera(Vector3(mid, 1.24, far) + shake, Vector3(mid, 1.02, 0) + shake)
			if frame >= int(opt.from) and frame < int(opt.to) and (opt.only == "" or frame % int(opt.only) == 0):
				await shoot("%s/f%04d.jpg" % [opt.out, frame])
			frame += 1
	print("film ", frame, " pictures")
