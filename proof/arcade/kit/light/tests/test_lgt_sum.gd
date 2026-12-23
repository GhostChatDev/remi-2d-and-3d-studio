extends "lgt_seen.gd"
## The one sum of light: with a shadow the lit side has the colour it has without one, a second sun is refused, lamps and dark places are right.

const BALLS: Array = [[Vector3(-1.1, 0.5, 0), Color(0.75, 0.20, 0.15)], [Vector3(0.2, 0.5, 0.5), Color(0.8, 0.6, 0.5)], [Vector3(1.4, 0.5, -0.2), Color(0.2, 0.45, 0.25)]]
const SPOTS: Array[Vector3] = [Vector3(-0.2, 0, 1.6), Vector3(-1.45, 0.80, 0.2), Vector3(-0.15, 0.80, 0.7), Vector3(1.05, 0.80, 0.0)]


func unseen() -> void:
	var game := Node3D.new()
	root.add_child(game)
	var l := LgtPlace.make(game, {"sun": ["fff0b8", 1.1, [-38, 52]], "sky": "8fa6d8", "floor": ["a8653f", 0.5], "haze": ["c9d6ee", 14, 60]})
	check(is_equal_approx(l.sun.light_energy, 1.1) and l.sun.shadow_enabled and l.haze_way.is_equal_approx(Vector4(14, 60, 0.9, 0)) and is_equal_approx(l.ground_power, 0.5), "the words are understood")
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.02
	game.add_child(fill)
	await process_frame
	await process_frame
	check(not fill.visible and l.refused.size() == 1 and "second sun" in l.refused[0], "a second sun is refused, and the place says why")
	for i in 12:
		l.lamp(Vector3(i, 1, 0), "ffb35c", 1.0, 4.0)
	l.lamps[3].off()
	l.tell()
	await process_frame
	check(l.lamps.size() == 11, "a lamp that is off is gone")
	check(l._near(false).size() == LgtPlace.LAMPS and l._near(false)[0].at.x == 0.0, "of many lamps the 8 nearest count")
	var a := thing_of(game)
	var b := thing_of(game)
	b.material_override = a.material_override
	var glass := thing_of(game)
	(glass.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	l.wear(game)
	check(a.material_override is ShaderMaterial and a.material_override == b.material_override, "what shared a material still shares one")
	check(glass.material_override is StandardMaterial3D, "what is not lit stays as it is")
	l.follow(game)
	var late := thing_of(game)
	await process_frame
	await process_frame
	check(late.material_override is ShaderMaterial, "what comes later is in the light too")
	game.free()


func thing_of(parent: Node) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = BoxMesh.new()
	n.material_override = StandardMaterial3D.new()
	parent.add_child(n)
	return n


func seen() -> void:
	var truth := await _scene(false, false)
	var burnt := await _scene(false, true)
	var ours := await _scene(true, true)
	var worst := 0
	var before := 0
	for s in SPOTS:
		print("  %s without a shadow %s, engine with a shadow %s, ours %s" % [s, colour_at(truth, s).to_html(false), colour_at(burnt, s).to_html(false), colour_at(ours, s).to_html(false)])
		worst = maxi(worst, apart(colour_at(truth, s), colour_at(ours, s)))
		before = maxi(before, apart(colour_at(truth, s), colour_at(burnt, s)))
	check(before > 25, "the fault of the engine is still there: %d of 255 too bright" % before)
	check(worst <= 3, "with a shadow the lit side keeps its colour: %d of 255 away from the truth" % worst)
	await _dark()
	await _lamps()


func _scene(ours: bool, shadow: bool) -> Image:
	fresh()
	var plane := PlaneMesh.new()
	plane.size = Vector2(12, 12)
	thing(plane, Vector3.ZERO, Color(0.55, 0.42, 0.30))
	for b: Array in BALLS:
		thing(SphereMesh.new(), b[0], b[1])
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8fa6d8")
	env.ambient_light_energy = 0.8
	var w := WorldEnvironment.new()
	w.environment = env
	world.add_child(w)
	var l := LgtPlace.make(world, {"sun": [Color(1, 0.75, 0.45), 1.1, [-40, -60]], "sky": ["8fa6d8", 0.8], "floor": ["8fa6d8", 0.8]})
	l.sun.shadow_enabled = shadow
	if ours:
		l.wear(world)
	return await shot()


## The sun goes down to nothing: no jump, and never black.
func _dark() -> void:
	fresh()
	var ball := thing(SphereMesh.new(), Vector3(0, 0.5, 0), Color(0.6, 0.5, 0.4))
	var l := LgtPlace.make(world, {"sun": ["ffffff", 0.002, [-40, -60]], "sky": "8fa6d8", "floor": "a8653f"})
	l.wear(world)
	var lit := colour_at(await shot(), Vector3(0, 0.9, 0.3))
	l.sun.light_energy = 0.0
	var alone := colour_at(await shot(), Vector3(0, 0.9, 0.3))
	check(alone.get_luminance() > 0.15 and apart(lit, alone) <= 2, "without a sun a thing is lit by the sky, without a jump: %s, %s" % [lit.to_html(false), alone.to_html(false)])
	ball.free()


## A lamp of the engine that is followed gives the same light with a sun of nothing and without a sun; our lamp has no hot spot.
func _lamps() -> void:
	fresh(Vector3(0, 3, 4), Vector3.ZERO)
	var plane := PlaneMesh.new()
	plane.size = Vector2(8, 8)
	thing(plane, Vector3.ZERO, Color(0.5, 0.5, 0.5))
	var l := LgtPlace.make(world, {"sun": ["ffffff", 0.002, [-40, -60]], "sky": "202020", "floor": "202020"})
	var o := OmniLight3D.new()
	o.position = Vector3(0, 0.8, 0)
	o.light_color = Color("ffb35c")
	o.omni_range = 4.0
	world.add_child(o)
	l.follow(world)
	var summed := await shot()
	l.sun.light_energy = 0.0
	var engine := await shot()
	for s: Vector3 in [Vector3.ZERO, Vector3(1.2, 0, 0.5), Vector3(-2, 0, 0)]:
		check(apart(colour_at(summed, s), colour_at(engine, s)) <= 4, "lamp %s: in the sum %s, by the engine %s" % [s, colour_at(summed, s).to_html(false), colour_at(engine, s).to_html(false)])
	o.free()
	l.lamp(Vector3(0, 0.8, 0), "ffb35c", 1.0, 4.0)
	var own := await shot()
	check(colour_at(own, Vector3.ZERO).r > colour_at(own, Vector3(1.5, 0, 0)).r + 0.05 and colour_at(own, Vector3.ZERO).r < 0.9, "our lamp falls off and does not burn: %s, %s" % [colour_at(own, Vector3.ZERO).to_html(false), colour_at(own, Vector3(1.5, 0, 0)).to_html(false)])
