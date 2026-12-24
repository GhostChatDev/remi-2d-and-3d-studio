extends SceneTree
## Pictures, films and costs of a living scene. Copy this folder as life/ into the game of the street, then for example:
##   godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 -s life/shoot.gd -- day 1280 a "0:hero"
##   ... -- night 1280 b "12:0.9,2.3,10.4,0.7,2.35,-4,46 20:hero"        after 12 seconds from this place (x,y,z, looks at x,y,z, angle), after 20 from the hero's back
##   FILM=12 WALK="8.7,9,0,0.6;5:0,1" ... -- day 960 film "0:hero"        12 seconds as single pictures in shots/film/
## SETTING=light|middle|high. HERO="x,z,turn" puts the hero somewhere, PUSH="x,y" lets him walk (y forward, longer than 0.8 runs).
var world: Node3D
var life: Node3D
var view: SubViewport


func _initialize() -> void:
	go.call_deferred()


func go() -> void:
	var a := OS.get_cmdline_user_args()
	var wide := int(a[1])
	print("EMPTY TEXMB %.1f" % (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0))
	view = SubViewport.new()
	view.size = Vector2i(wide, wide * 9 / 16)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	world = (load("res://life/street/%s.gd" % a[0]) as Script).new()
	view.add_child(world)
	life = world.get("life")                                 # the pier has none: only ferry, gulls and its own camera ("0:own")
	if life == null:
		view.msaa_3d = Viewport.MSAA_4X
	var r := TextureRect.new()
	r.texture = view.get_texture()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.stretch_mode = TextureRect.STRETCH_SCALE
	var s := ShaderMaterial.new()
	s.shader = load("res://fine.gdshader")
	r.material = s
	root.add_child(r)
	await process_frame
	var h: CharacterBody3D = life.hero if life != null else null
	if OS.has_environment("HERO"):
		put(OS.get_environment("HERO").split_floats(","))
	if OS.has_environment("PUSH"):
		var q := OS.get_environment("PUSH").split_floats(",")
		h.push = Vector2(q[0], q[1])
	var other := Camera3D.new()
	other.near = 0.1
	other.far = 700.0
	other.cull_mask = h.camera.cull_mask if h != null else world.cam.cull_mask
	world.add_child(other)
	var mirror: Node = world.get_node_or_null("mirror")
	var clock := 0.0
	var shots := (a[3] if a.size() > 3 else "0:hero").split(" ")
	for i in shots.size():
		var at := float(shots[i].get_slice(":", 0))
		var where := shots[i].get_slice(":", 1)
		if shots[i].begins_with("train:"):                   # "train:..." waits until the train is on the bridge
			at = clock
			for k in 3000:
				if life.train.riding and absf(life.train.share - 0.5) < 0.05:
					break
				later(1.0 / 30.0)
		while clock < at - 0.4:                              # time passes without pictures
			later(1.0 / 30.0)
			clock += 1.0 / 30.0
		var eye: Camera3D = h.camera if h != null else world.cam
		if where.begins_with("hero@"):
			put(where.trim_prefix("hero@").split_floats(","))
		elif where != "hero" and where != "own":
			var c := where.split_floats(",")
			other.look_at_from_position(Vector3(c[0], c[1], c[2]), Vector3(c[3], c[4], c[5]))
			other.fov = c[6]
			eye = other
		eye.current = true
		if mirror != null:
			mirror.from = eye
		for k in 8 if i == 0 else 5:
			await process_frame
			clock += 1.0 / 30.0
		if OS.has_environment("FILM"):
			await film(a[2], float(OS.get_environment("FILM")))
			break
		if OS.has_environment("STRIP"):
			await strip(a[2])
			break
		var n := "%s_%d" % [a[2], i] if shots.size() > 1 else a[2]
		tell(n)
		root.get_texture().get_image().save_png("res://shots/%s.png" % n)
	if life != null:
		script_time()
	quit()


## Time passes without a picture.
func later(dt: float) -> void:
	if life != null:
		life.run(dt)
		return
	for o: Node in world.get_children():
		if o.get_script() != null and o.get_script().resource_path.begins_with("res://life/"):
			o._process(dt)


## x, z, turn in radians
func put(q: PackedFloat64Array) -> void:
	var h: CharacterBody3D = life.hero
	h.position = Vector3(q[0], 0.2, q[1])
	h.look_turn = q[2]
	h.figure.rotation.y = q[2]
	h._camera(0.0, true)


## Eight pictures of one car that comes from the south, brakes at red, stands and turns to the right.
func strip(n: String) -> void:
	var t: Node3D = life.traffic
	var star: Object = null
	for i in 20000:
		for c: Object in t.cars:
			if c.away < 0.0 and c.lane.id == 0 and c.lane.long - c.s < 24.0 and c.lane.long - c.s > 21.0 and c.v > 5.0 and not c.plan.is_empty() and c.plan[0].bend == 1 and life.signals.state("main") == 0 and life.signals.seconds_left("main") <= 0.0 and c.lane.on.all(func(o: Object) -> bool: return o == c or o.on_lane(c.lane) < c.s - 26.0):
				star = c
		if star != null:
			break
		life.run(1.0 / 30.0)
	if star == null:
		print("ERROR no car came")
		return
	var left := func() -> float: return star.lane.long - star.s if star.lane.id == 0 else -star.s
	var tests: Array[Callable] = [
		func() -> bool: return left.call() < 10.0, func() -> bool: return left.call() < 5.0, func() -> bool: return left.call() < 1.5,
		func() -> bool: return star.v < 0.05 and star.waits > 1.0, func() -> bool: return star.lane.id != 0 and star.s > 1.5,
		func() -> bool: return star.lane.id != 0 and star.s > 5.0, func() -> bool: return star.lane.id != 0 and star.s > 9.0,
		func() -> bool: return star.lane.joint == false and star.lane.id != 0 and star.s > 4.0]
	for i in 8:
		for k in 3000:
			if tests[i].call():
				break
			life.run(1.0 / 30.0)
		var dive: float = star.dive
		for k in 3:
			await process_frame
		print("STRIP %d: %.1f m/s, %.1f m/s2, dive %.3f, steers %.0f degrees, brakes %s, blinks %d, %s" % [i, star.v, star.a, dive, rad_to_deg(star.steer), star.brakes, star.blinks, star.why])
		root.get_texture().get_image().save_png("res://shots/%s_%d.png" % [n, i])


## WALK="0:0,1,0;4.5:0.3,1,0.4" from second 0 push (0, 1), from 4.5 (0.3, 1) and turn the view by 0.4 radians a second.
func film(n: String, seconds: float) -> void:
	var folder := "res://shots/" + n
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var rows := OS.get_environment("WALK").split(";", false)
	for i in int(seconds * 30.0):
		for w in rows:
			if i >= float(w.get_slice(":", 0)) * 30.0:
				var q := w.get_slice(":", 1).split_floats(",")
				life.hero.push = Vector2(q[0], q[1])
				if q.size() > 2 and q[2] != 0.0:
					life.hero._look(Vector2(-q[2] / 30.0, 0))
		await process_frame
		root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [folder, i], 0.95)


## What the picture costs: triangles seen (the mirror's too) and of the shadow, calls, picture memory.
func tell(n: String) -> void:
	var seen := 0
	var shade := 0
	var calls := 0
	var views: Array = [view] + view.find_children("*", "SubViewport", true, false)
	for v: Viewport in views:
		seen += v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		calls += v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		shade += v.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
	if OS.has_environment("PARTS"):
		for v: Viewport in views:
			print("  VIEW %s seen %d calls %d shadow %d" % [v.name, v.get_render_info(0, 1), v.get_render_info(0, 2), v.get_render_info(1, 1)])
	if life == null:
		print("COST %s triangles %d + shadow %d = %d, calls %d" % [n, seen, shade, seen + shade, calls])
		return
	print("COST %s %s triangles %d + shadow %d = %d, calls %d, pictures %.1f MB, shapes %.1f MB, cars %d, people %d" % [n, life.budget.setting, seen, shade, seen + shade, calls, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0, life.traffic.here(), life.walkers.walkers.filter(func(k: Object) -> bool: return not k.hidden).size()])


## Milliseconds of script for one picture, 60 pictures a second.
func script_time() -> void:
	var parts := {"signals": life.signals, "traffic": life.traffic, "people": life.walkers, "drift": life.drift, "birds": life.birds, "train": life.train}
	var out := PackedStringArray()
	var all := 0.0
	for k: String in parts:
		var t := Time.get_ticks_usec()
		for i in 120:
			parts[k]._process(1.0 / 60.0)
		var ms := (Time.get_ticks_usec() - t) / 120000.0
		all += ms
		out.append("%s %.2f" % [k, ms])
	var t := Time.get_ticks_usec()
	for i in 60:
		life.hero._physics_process(1.0 / 60.0)
		life._process(1.0 / 60.0)
	var ms := (Time.get_ticks_usec() - t) / 60000.0
	print("SCRIPT %.2f ms a picture: %s, hero %.2f" % [all + ms, ", ".join(out), ms])
