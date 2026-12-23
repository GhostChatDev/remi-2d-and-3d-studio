extends "lgt_seen.gd"
## The end of the picture and the shadows: form in the brightest light at every level, a back that is not burnt by glow, a shade with the colour it was given.

const BODY: String = "res://kit/rig/rig_body.gdshader"


func unseen() -> void:
	var e := LgtEnd.make({})
	check(e.glow_enabled and e.glow_intensity == 0.0, "glow 0 is not glow off: the bright end stays")
	check(e.tonemap_mode == Environment.TONE_MAPPER_AGX and LgtEnd.make({"curve": "filmic"}).tonemap_mode == Environment.TONE_MAPPER_FILMIC, "the curve is taken by its name")
	check(LgtEnd.make({"back": ["203040", "101020"]}).background_mode == Environment.BG_SKY, "the back is a sky, never a plain colour")
	var game := Node3D.new()
	root.add_child(game)
	var l := LgtPlace.make(game, {"sun": ["ffffff", 1.0], "haze": ["c9d6ee", 14, 60]})
	l.end({})
	l.tell()
	check(l.env.fog_enabled and l.env.fog_depth_end == 60.0 and l.env.fog_density == l.haze_way.z, "what does not wear the light has the same haze")
	for level: String in LgtShadow.LEVELS:
		LgtShadow.set_level(level)
		check(LgtShadow.level == level, "level %s is set" % level)
	check(LgtShadow.LEVELS.phone.looks > RenderingServer.SHADOW_QUALITY_HARD, "a phone has no hard shadows")
	game.free()


func seen() -> void:
	await _bright()
	await _back()
	if ResourceLoader.exists(BODY):
		await _shade()
	else:
		print("NOT CHECKED: no kit rig here, so the shade of its bodies was not looked at")


## Sun 5 on a white ball: how many steps of brightness are left on its lit side?
func _bright() -> void:
	for level: String in LgtShadow.LEVELS:
		LgtShadow.set_level(level)
		fresh(Vector3(0, 0.5, 3.0), Vector3(0, 0.5, 0))
		thing(SphereMesh.new(), Vector3(0, 0.5, 0), Color(0.8, 0.8, 0.8))
		var l := LgtPlace.make(world, {"sun": ["ffffff", 5.0, [-30, 60]], "sky": "8fa6d8", "floor": "a8653f"})
		l.end({})
		l.wear(world)
		var im := await shot()
		var found := {}
		for y in range(0, SIZE.y, 2):
			for x in range(0, SIZE.x, 2):
				var c := im.get_pixel(x, y)
				if c.get_luminance() > 0.6 and c.r > c.b - 0.08:
					found[c.g8] = true
		check(found.size() >= 12, "%s: a ball in sun 5 keeps its form: %d steps of brightness" % [level, found.size()])


## The back under a strong glow is as bright as without. (A post pass of this renderer makes dark colours a few steps darker, that is its own rounding.)
func _back() -> void:
	var seen_: Array[Color] = []
	for glow: float in [0.0, 1.0]:
		fresh(Vector3(0, 1, 5), Vector3(0, 2, 0))
		var w := WorldEnvironment.new()
		w.environment = LgtEnd.make({"curve": "linear", "glow": glow, "back": "191926"})
		world.add_child(w)
		seen_.append((await shot()).get_pixel(160, 20))
	check(apart(seen_[0], seen_[1]) <= 2 and apart(seen_[0], Color("191926")) <= 9, "a dark back stays dark under glow: %s, %s" % [seen_[0].to_html(false), seen_[1].to_html(false)])


## A slab above a floor of skin: its cast shadow has the hue of shadow_tint, with the shader of the kit alone and in the light of a place.
func _shade() -> void:
	for ours: bool in [false, true]:
		fresh(Vector3(0, 4, 4), Vector3.ZERO)
		var plane := PlaneMesh.new()
		plane.size = Vector2(9, 9)
		var a: Array = plane.get_mesh_arrays()
		var white := PackedColorArray()
		white.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		white.fill(Color.WHITE)
		a[Mesh.ARRAY_COLOR] = white
		var open := PackedVector2Array()
		open.resize(white.size())
		open.fill(Vector2(0, 1))
		a[Mesh.ARRAY_TEX_UV] = open
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var ground := thing(mesh, Vector3.ZERO, Color.WHITE)
		var m := ShaderMaterial.new()
		m.shader = load(BODY)
		m.set_shader_parameter("shadow_tint", Color(0.7, 0.2, 0.2))
		m.set_shader_parameter("rim", 0.0)
		ground.material_override = m
		var slab := BoxMesh.new()
		slab.size = Vector3(2, 0.2, 2)
		thing(slab, Vector3(0, 2.5, 0), Color.WHITE)
		var l := LgtPlace.make(world, {"sun": ["ffffff", 1.0, [-89, 0]], "sky": "202020", "floor": "202020"})
		if ours:
			l.wear(world)
		var c := colour_at(await shot(), Vector3(0.6, 0, 0.8))
		check(c.r > c.g * 1.5, "%s: a cast shadow has the colour it was given: %s" % ["in the place" if ours else "alone", c.to_html(false)])
