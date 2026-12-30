extends SceneTree
## Bakes the hero sheet of Ice Blade: one painted figure of the studio's kit in every pose the game shows.
## Run it in a Godot project that holds kit/paint, kit/action and kit/test (README.md here), then pack.py.
##   godot --rendering-driver opengl3 -s <this file> -- figure=res://kit/paint/cast/kesra out=/tmp/frames
## Words: only=idle,run (some clips). The figure's own weapon is hidden: the game draws the blade itself.

const TALL := 450.0      # three times the sheet: pack.py makes it smaller

var words := {}
var view: SubViewport
var m: PntMoves
var fig: PntFigure


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		words[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	_go.call_deferred()


## A pose of the kit's books.
func g(n: String) -> PackedFloat32Array:
	if not m.has(n):
		push_error("the kit has no pose " + n)
	return m.get_pose(n)


func mx(a: PackedFloat32Array, b: PackedFloat32Array, k: float) -> PackedFloat32Array:
	return PntPose.mix(a, b, k)


## The pose with some of its words said again (PntPose.WORDS).
func w(p: PackedFloat32Array, d: Dictionary) -> PackedFloat32Array:
	var q := p.duplicate()
	for k: String in d:
		var i: int = PntPose.at[k]
		if d[k] is Array:
			for j in d[k].size():
				q[i + j] = d[k][j]
		else:
			q[i] = d[k]
	return q


## One picture of a clip: the pose, the face, how many steps the cloth gets to reach it.
func f(p: PackedFloat32Array, face := "calm", steps := 4) -> Dictionary:
	return {"p": p, "face": face, "steps": steps}


func clip_of(frames: Array, vel := Vector2.ZERO, from: Variant = null, loop := false) -> Dictionary:
	return {"frames": frames, "vel": vel, "from": from, "loop": loop}


## A cut of three drawn poses in six pictures: two of the wind-up, contact, two after it, and home.
func cut3(name: String, stand: PackedFloat32Array, from: PackedFloat32Array) -> Dictionary:
	var wind := g(name + ".wind")
	var hit := g(name + ".hit")
	var after := g(name + ".end")
	return clip_of([f(mx(stand, wind, 0.65), "effort", 3), f(wind, "effort", 4), f(hit, "angry", 3),
		f(mx(hit, after, 0.55), "angry", 3), f(after, "effort", 3), f(mx(after, stand, 0.6), "calm", 4)], Vector2.ZERO, from)


func clips() -> Dictionary:
	var c := {}
	var stand := w(g("stand"), {"hips": [0.0, 0.487, 0.0], "lean": 4})

	var idle := []
	for i in 6:
		var a := TAU * i / 6.0
		var p := stand.duplicate()
		p[PntPose.HIPS + 1] += 0.007 * sin(a)
		p[PntPose.BEND] += 2.5 * sin(a - 0.6)
		p[PntPose.NOD] += 2.0 * sin(a - 1.2)
		p[PntPose.HAND_R + 1] += 0.012 * sin(a - 0.9)
		idle.append(f(p, "calm", 9))
	c.idle = clip_of(idle, Vector2.ZERO, null, true)

	var run := []
	for i in 10:
		var p: PackedFloat32Array = m._run(i / 10.0).duplicate()
		p[PntPose.LEAN] += 9.0       # low and forward: a runner with a blade, not a walker
		p[PntPose.NOD] -= 6.0
		run.append(f(p, "effort", 4))
	c.run = clip_of(run, Vector2(0.028, 0), null, true)

	c.jump = clip_of([f(g("spring"), "effort", 3), f(g("jump"), "effort", 6)], Vector2(0.008, -0.026))
	c.apex = clip_of([f(g("apex"), "calm", 8)], Vector2(0.008, -0.002), g("jump"))
	var fall := g("fall")
	c.fall = clip_of([f(fall, "calm", 6), f(w(fall, {"hand_l": [0.22, 0.12, -0.12], "foot_r": [-0.11, 0.10, 0.06, 52, 34], "foot_l": [0.15, 0.07, -0.05, 0, 10]}), "calm", 6)], Vector2(0.004, 0.012))
	var land := g("land")
	c.land = clip_of([f(land, "effort", 3), f(mx(land, stand, 0.55), "calm", 4)], Vector2.ZERO, fall)

	# one long low line, the blade behind, the far hand reaching ahead
	var dash := w(g("pole.hit"), {"hips": [0.10, 0.34, 0.0], "lean": 50, "bend": 4, "nod": -34, "look": 14, "yaw": 36, "twist": 0,
		"both": 0, "hand_r": [-0.30, -0.04, 0.18], "aim": 184, "deep": 10, "hand_l": [0.30, -0.02, -0.10], "fist_l": 0.3,
		"foot_l": [0.32, 0.0, -0.05, 0, 8], "foot_r": [-0.40, 0.06, 0.07, 70, 38]})
	c.dash = clip_of([f(dash, "effort", 4), f(w(dash, {"hips": [0.12, 0.32, 0.0], "lean": 55, "foot_r": [-0.46, 0.11, 0.07, 78, 40]}), "effort", 4)], Vector2(0.055, 0))

	# holding to a wall ahead: the far palm on it, one foot braced, the blade hanging behind
	var wall := w(g("jump"), {"yaw": 36, "lean": -8, "bend": -4, "look": 44, "nod": 6, "both": 0, "hips": [-0.02, 0.52, 0.0],
		"hand_l": [0.26, 0.18, -0.06], "elbow_l": [0.0, -1.0, -0.6], "fist_l": 0.0, "press": [1.0, 180.0],
		"hand_r": [-0.12, -0.14, 0.22], "aim": 232, "foot_l": [0.20, 0.20, -0.05, -30, 8], "foot_r": [0.10, 0.04, 0.07, 40, 30]})
	c.wall = clip_of([f(wall, "effort", 10)], Vector2(0, 0.012))

	c.slash1 = cut3("reed_1", stand, stand)
	c.slash2 = cut3("reed_2", stand, g("reed_1.end"))

	var r3w := g("reed_3.wind")
	var r3h := g("reed_3.hit")
	var r3e := g("reed_3.end")
	c.slash3 = clip_of([f(g("wheel.wind"), "effort", 4), f(r3w, "effort", 4), f(mx(r3w, r3h, 0.5), "angry", 2), f(r3h, "angry", 2),
		f(mx(r3h, r3e, 0.55), "angry", 3), f(r3e, "effort", 3), f(mx(r3e, stand, 0.6), "calm", 5)], Vector2.ZERO, g("reed_2.end"))

	var aw := g("wing_1.wind")
	var ah := g("wing_1.hit")
	var ae := g("wing_1.end")
	c.air = clip_of([f(aw, "effort", 4), f(mx(aw, ah, 0.45), "angry", 3), f(ah, "angry", 3), f(ae, "angry", 3), f(mx(ae, fall, 0.6), "calm", 4)], Vector2(0.005, 0.0), g("apex"))

	var uw := g("rise.wind")
	var uh := g("rise.hit")
	var ue := g("rise.end")
	c.up = clip_of([f(uw, "effort", 4), f(mx(uw, uh, 0.5), "angry", 3), f(uh, "angry", 3), f(ue, "effort", 3), f(mx(ue, stand, 0.6), "calm", 4)], Vector2.ZERO, stand)

	var gw := g("anchor.wind")
	var ge := g("anchor.end")
	c.great = clip_of([f(mx(stand, gw, 0.6), "effort", 7), f(gw, "effort", 8), f(w(gw, {"lean": gw[PntPose.LEAN] - 6.0, "bend": gw[PntPose.BEND] - 6.0}), "effort", 8),
		f(g("ferry.mid"), "angry", 2), f(g("ferry.hit"), "angry", 2), f(w(g("reed_3.hit"), {"hips": [0.10, 0.30, 0.0], "lean": 30}), "angry", 2), f(ge, "effort", 8), f(mx(ge, stand, 0.55), "calm", 5)], Vector2.ZERO, stand)

	var h0 := g("pole.wind")
	var h1 := w(g("pole.hit"), {"both": 0, "hand_l": [-0.22, -0.06, -0.14]})
	c.shoot = clip_of([f(h0, "effort", 5), f(h1, "angry", 3), f(g("pole.end"), "effort", 4), f(mx(g("pole.end"), stand, 0.6), "calm", 5)], Vector2.ZERO, stand)

	var hu := g("hurt")
	c.hurt = clip_of([f(hu, "hurt", 4), f(g("hurt_b"), "hurt", 5)], Vector2(-0.012, 0), stand)
	var kn := g("knees")
	var li := w(g("lies"), {"rest": 1.0})
	c.ko = clip_of([f(hu, "hurt", 4), f(kn, "hurt", 9), f(mx(kn, li, 0.55), "hurt", 7), f(li, "sleep", 20)], Vector2.ZERO, stand)

	var v2 := g("win.2")
	c.win = clip_of([f(g("win.1"), "glad", 8), f(v2, "glad", 8), f(w(v2, {"hips": [0.0, 0.47, 0.0], "lean": -6, "nod": -8}), "glad", 6), f(g("win.3"), "glad", 8)], Vector2.ZERO, stand)
	return c


## The game sees the hero from the side: what the poses turn towards us is turned a part of the way back.
func turned(p: PackedFloat32Array) -> PackedFloat32Array:
	var q := p.duplicate()
	q[PntPose.YAW] = clampf(30.0 + (q[PntPose.YAW] - 44.0) * 0.6, 6.0, 52.0)
	q[PntPose.LOOK] = clampf(24.0 + (q[PntPose.LOOK] - 30.0) * 0.6, 10.0, 46.0)
	return q


func _go() -> void:
	fig = PntFigure.open(words.get("figure", "res://kit/paint/cast/kesra"))
	if not fig.is_whole():
		print(fig.problems[0])
		quit(1)
		return
	m = PntMoves.new(fig)
	var out: String = words.get("out", "res://frames")
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(64, 64)
	view = SubViewport.new()
	view.size = Vector2i(1400, 1000)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var all := clips()
	var only: PackedStringArray = String(words.get("only", "")).split(",", false)
	for name: String in all:
		if only.is_empty() or name in only:
			await clip(name, all[name], out)
	quit()


## The figure's own weapon, and the ribbon that hangs on it, are put far out of the picture after every change of pose.
func bare(b: PntBody) -> void:
	if not fig.id.has("weapon"):
		return
	for i in fig.names.size():
		var at := i
		while at >= 0 and at != fig.id.weapon:
			at = fig.parent[at]
		if at >= 0:
			b._skeleton.set_bone_pose(i, Transform3D(Basis(), Vector3(0, -100, 0)))


func step(b: PntBody, p: PackedFloat32Array, face: String, feet: Array, vel: Vector2) -> void:
	feet[0] += vel * TALL
	b.show_pose(p, face, 0.5)
	b.live(feet[0], Vector2(-0.0006, 0))


func clip(name: String, c: Dictionary, out: String) -> void:
	var b := PntBody.new()
	b.blinks = false
	b.cut = Rect2(-1.2, -1.55, 2.4, 1.85)
	b.position = Vector2(700, 750)
	view.add_child(b)
	b.dress(fig, TALL)
	b.light(Color(1.0, 0.97, 0.90), Color(1.0, 0.85, 0.6), Vector2(-0.8, -0.45), Color(0.62, 0.60, 0.74))
	var frames: Array = c.frames
	var vel: Vector2 = c.vel
	var feet := [b.position]
	var start: PackedFloat32Array = c.from if c.from != null else frames[frames.size() - 1 if c.loop else 0].p
	var prev := turned(start)
	for k in 40:                                     # the cloth comes to hang
		step(b, prev, frames[0].face, feet, vel)
	if c.loop:
		for turn in 2:
			for fr in frames:
				var goal := turned(fr.p)
				for k in fr.steps:
					step(b, PntPose.mix(prev, goal, float(k + 1) / fr.steps), fr.face, feet, vel)
				prev = goal
	var meta := []
	var i := 0
	for fr in frames:
		var goal := turned(fr.p)
		for k in fr.steps:
			step(b, PntPose.mix(prev, goal, float(k + 1) / fr.steps), fr.face, feet, vel)
		prev = goal
		b.show_pose(goal, fr.face, 1.0)
		bare(b)
		for k in 2:
			await process_frame
			bare(b)
		await RenderingServer.frame_post_draw
		var img := view.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		var used := img.get_used_rect()
		var hand := b.world_of("hand_r") - b.position
		img.get_region(used).save_png("%s/%s_%d.png" % [out, name, i])
		var way := b.solve.weapon_way
		meta.append({"ox": b.position.x - used.position.x, "oy": b.position.y - used.position.y, "hand": [hand.x, hand.y], "dir": rad_to_deg(atan2(-way.y, way.x))})
		i += 1
	var fh := FileAccess.open("%s/%s.json" % [out, name], FileAccess.WRITE)
	fh.store_string(JSON.stringify(meta))
	fh.close()
	print("done ", name, " ", meta.size())
	b.queue_free()
	await process_frame
