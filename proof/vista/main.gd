extends Node3D
var rnd := RandomNumberGenerator.new()
var sun_way := Vector3(0.52, -0.62, 0.58).normalized()
var cam := Camera3D.new()
var lens: ShaderMaterial
var hero: Sprite3D

func pbr(name: String, scale_: float, metallic := 0.0, bump := 1.0, tri := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://tex/%s_colour.png" % name)
	m.normal_enabled = true
	m.normal_texture = load("res://tex/%s_normal.png" % name)
	m.normal_scale = bump
	var orm: Texture2D = load("res://tex/%s_orm.png" % name)
	m.ao_enabled = true; m.ao_texture = orm; m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED; m.ao_light_affect = 0.5
	m.roughness_texture = orm; m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; m.roughness = 1.0
	m.metallic_texture = orm; m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE; m.metallic = metallic
	m.uv1_triplanar = tri; m.uv1_world_triplanar = tri; m.uv1_scale = Vector3.ONE * scale_
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

func add(mesh: Mesh, mat: Material, at: Vector3, turn := Vector3.ZERO, big := Vector3.ONE, layer := 1) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = mat; n.position = at; n.rotation = turn; n.scale = big; n.layers = layer; add_child(n); return n

func hill(x: float, z: float) -> float:
	var shore := 1.6 * sin(x * 0.21 + 1.0) + 0.8 * sin(x * 0.53)
	var land := smoothstep(-5.0 + shore, -1.5 + shore, z)                  # near the camera land, then water
	var isle := smoothstep(-34.0, -44.0, z + 3.0 * sin(x * 0.07)) * (1.0 + 0.8 * sin(x * 0.11 + 2.0))
	var left := smoothstep(-7.0, -11.0, x + 1.3 * sin(z * 0.3)) * 1.4 * smoothstep(-32.0, -10.0, z)
	return -1.6 + 1.95 * maxf(maxf(land, isle), left) + 0.12 * sin(x * 1.7) * cos(z * 1.3) + 0.5 * maxf(isle - 1.0, 0.0)

func ground() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var s := 0.6
	for i in range(-70, 70):
		for j in range(-110, 22):
			var p := func(a: int, b: int) -> Vector3: return Vector3(a * s, hill(a * s, b * s), b * s)
			for q: Vector3 in [p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j), p.call(i + 1, j + 1), p.call(i, j + 1)]:
				st.set_uv(Vector2(q.x, q.z) * 0.3); st.add_vertex(q)
	st.index(); st.generate_normals(); st.generate_tangents()
	add(st.commit(), pbr("ground", 0.62, 0.0, 1.2), Vector3.ZERO)

func trunk(at: Vector3, thick: float, high: float) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 20; var m := 26; var lean := Vector2(rnd.randf_range(-1, 1), rnd.randf_range(-1, 1)) * 0.6; var ph := rnd.randf() * 6.0
	var p := func(i: int, j: int) -> Vector3:
		var v := j / float(m); var a := TAU * i / n
		var r := thick * (1.0 - 0.55 * v) * (1.0 + 1.3 * exp(-v * 16.0) * (0.6 + 0.4 * sin(a * 5.0 + ph))) * (1.0 + 0.07 * sin(a * 7.0 + v * 9.0 + ph))
		return Vector3(cos(a) * r + lean.x * v * v * 1.5 + 0.12 * sin(v * 5.0 + ph), v * high - 0.2, sin(a) * r + lean.y * v * v * 1.5)
	for j in m:
		for i in n:
			for q: Array in [[i, j], [i + 1, j + 1], [i + 1, j], [i, j], [i, j + 1], [i + 1, j + 1]]:
				st.set_uv(Vector2(q[0] / float(n) * 2.0, q[1] / float(m) * high * 0.4)); st.set_smooth_group(0); st.add_vertex(p.call(q[0], q[1]))
	st.index(); st.generate_normals(); st.generate_tangents()
	add(st.commit(), pbr("bark", 0.35, 0.0, 1.4), at)
	for k in 5:
		var a := rnd.randf() * TAU; var b := CylinderMesh.new(); b.top_radius = 0.03; b.bottom_radius = thick * 0.26; b.height = 3.2
		add(b, pbr("bark", 0.6), at + Vector3(cos(a) * 1.2, high * rnd.randf_range(0.62, 0.95), sin(a) * 1.2), Vector3(sin(a) * 0.95, 0, -cos(a) * 0.95))

var leaf_at: Array[Transform3D] = []
func crown(at: Vector3, wide: float, n: int) -> void:
	for i in n:
		var d := Vector3(rnd.randfn(), rnd.randfn() * 0.55, rnd.randfn()).normalized() * wide * pow(rnd.randf(), 0.45) * Vector3(1, 0.6, 1)
		leaf_at.append(Transform3D(Basis.from_euler(Vector3(rnd.randf_range(-1.2, 1.2), rnd.randf() * TAU, rnd.randf() * TAU)).scaled(Vector3.ONE * rnd.randf_range(0.7, 1.4)), at + d))

func leaves() -> void:
	var q := QuadMesh.new(); q.size = Vector2(1.05, 1.05)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = q; mm.instance_count = leaf_at.size()
	for i in leaf_at.size(): mm.set_instance_transform(i, leaf_at[i]); mm.set_instance_color(i, Color.from_hsv(rnd.randf_range(0.18, 0.29), rnd.randf_range(0.15, 0.5), rnd.randf_range(0.6, 1.0)))
	var m := StandardMaterial3D.new(); m.albedo_texture = load("res://tex/leaves.png"); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.4; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true; m.roughness = 0.55; m.backlight_enabled = true; m.backlight = Color(0.55, 0.62, 0.18)
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = m; add_child(n)

func grass() -> void:
	var at: Array[Transform3D] = []
	for i in 5200:
		var x := rnd.randf_range(-13, 13); var z := rnd.randf_range(-6.5, 4.6); var h := hill(x, z)
		if h < -0.5 or sin(x * 1.1 + 2.0 * sin(z * 0.8)) + 0.7 * sin(z * 2.1 + x) < -0.25 and rnd.randf() < 0.88: continue
		at.append(Transform3D(Basis.from_euler(Vector3(rnd.randf_range(-0.2, 0.2), rnd.randf() * TAU, 0)).scaled(Vector3(1.0, rnd.randf_range(0.5, 1.25), 1.0)), Vector3(x, h + 0.10, z)))
	var q := QuadMesh.new(); q.size = Vector2(0.34, 0.30); q.center_offset = Vector3(0, 0.03, 0)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = q; mm.instance_count = at.size()
	for i in at.size(): mm.set_instance_transform(i, at[i]); mm.set_instance_color(i, Color.from_hsv(rnd.randf_range(0.17, 0.27), rnd.randf_range(0.05, 0.4), rnd.randf_range(0.7, 1.0)))
	var m := StandardMaterial3D.new(); m.albedo_texture = load("res://tex/blade.png"); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.4; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.vertex_color_use_as_albedo = true; m.roughness = 0.6; m.backlight_enabled = true; m.backlight = Color(0.5, 0.55, 0.15)
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)

func city() -> void:
	var m := pbr("tower", 0.07, 0.6, 0.6); m.emission_enabled = true; m.emission_texture = load("res://tex/tower_light.png"); m.emission_energy_multiplier = 0.8
	for i in 130:
		var z := -rnd.randf_range(110.0, 520.0); var x := rnd.randf_range(-0.62, 0.62) * (absf(z) + 25.0); var w := rnd.randf_range(5, 13); var h := rnd.randf_range(8, 24) + 30.0 * exp(-pow(x / (absf(z) * 0.28), 2.0)) * rnd.randf()  + absf(z) * 0.06
		for k in rnd.randi_range(1, 4):
			var b := BoxMesh.new(); var f := 1.0 - 0.24 * k; b.size = Vector3(w * f, h * (1.0 + 0.28 * k), w * f); add(b, m, Vector3(x, b.size.y * 0.5 - 1.5, z), Vector3(0, rnd.randi_range(-1, 1) * 0.12, 0))
		if rnd.randf() < 0.3:
			var c := CylinderMesh.new(); c.top_radius = 0.05; c.bottom_radius = 0.25; c.height = h * 0.5; add(c, pbr("metal", 0.4, 1.0), Vector3(x, h * 2.1, z))

func arch() -> void:                                                # a gate of stone in the water
	var m := pbr("stone", 0.55, 0.0, 1.3)
	for s: float in [-1.0, 1.0]:
		var b := BoxMesh.new(); b.size = Vector3(1.3, 6.4, 1.5); add(b, m, Vector3(4.2 + s * 2.3, 1.6, -15.0), Vector3(0, 0.25, 0.01 * s))
		var foot := BoxMesh.new(); foot.size = Vector3(1.9, 1.5, 2.1); add(foot, m, Vector3(4.2 + s * 2.3, -0.6, -15.0), Vector3(0, 0.25, 0))
	for i in 13:
		var a := PI * i / 12.0; var b := BoxMesh.new(); b.size = Vector3(1.15, 0.78, 1.45); add(b, m, Vector3(4.2 - cos(a) * 2.3 * cos(0.25), 4.9 + sin(a) * 2.2, -15.0 + cos(a) * 2.3 * sin(0.25)), Vector3(0, 0.25, PI * 0.5 - a if false else -(a - PI * 0.5)))
	var ball := SphereMesh.new(); ball.radius = 0.55; ball.height = 1.1
	add(ball, pbr("metal", 0.8, 1.0, 1.2), Vector3(2.35, 0.95, -0.9))
	var post := CylinderMesh.new(); post.top_radius = 0.22; post.bottom_radius = 0.34; post.height = 0.9; add(post, pbr("stone", 0.9), Vector3(2.35, 0.10, -0.9))

func rays() -> void:
	var up := -sun_way; var q := QuadMesh.new(); q.size = Vector2(1, 1)
	for i in 26:
		var m := ShaderMaterial.new(); m.shader = load("res://ray.gdshader"); m.set_shader_parameter("seed", i * 1.7); m.set_shader_parameter("strength", rnd.randf_range(0.16, 0.42)); m.render_priority = 20
		var foot := Vector3(rnd.randf_range(-9, 8), -0.4, rnd.randf_range(-13, 1.0)); var long := rnd.randf_range(11, 15)
		var side := up.cross(Vector3.FORWARD).normalized()
		var n := add(q, m, foot + up * long * 0.5, Vector3.ZERO, Vector3.ONE, 2); n.transform.basis = Basis(side * rnd.randf_range(0.5, 1.9), up * long, side.cross(up)); n.extra_cull_margin = 20.0; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _ready() -> void:
	rnd.seed = 21
	var sun := DirectionalLight3D.new(); sun.look_at_from_position(-sun_way * 10, Vector3.ZERO); sun.light_color = Color("ffdca6"); sun.light_energy = 2.1; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 60.0; sun.shadow_blur = 1.4; add_child(sun)
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; var sky := Sky.new(); var s := ProceduralSkyMaterial.new(); s.sky_top_color = Color("4f86bd"); s.sky_horizon_color = Color("d9dccf"); s.ground_horizon_color = Color("b9c4c4"); s.ground_bottom_color = Color("3c4a40"); s.sun_angle_max = 24.0; s.sky_curve = 0.18; sky.sky_material = s; e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.55; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_exposure = 1.05
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	ground(); rnd.seed = 26; city(); arch(); rnd.seed = 21
	for t: Array in [[-3.6, -3.0, 0.52], [-7.5, 1.0, 0.7], [5.8, -1.2, 0.6], [-9.5, -9.0, 0.55], [9.5, 0.5, 0.8], [-12.5, -15.0, 0.6], [8.6, -3.4, 0.42]]:
		var at := Vector3(t[0], hill(t[0], t[1]), t[1]); var h := rnd.randf_range(9.0, 11.0); trunk(at, t[2], h); crown(at + Vector3(0, h, 0), 4.0, 300)
	for i in 70: crown(Vector3(rnd.randf_range(-16, 16), 0, 0) * 1.0 + Vector3(0, hill(0, -40) + 1.2, -41 - rnd.randf() * 8), 1.8, 14)
	for k: Array in [[-3.3, 5.6, -4.0, 1.2, 44], [-1.7, 6.2, -5.5, 1.1, 30], [0.9, 6.9, -6.5, 1.1, 26], [5.3, 5.7, -5.0, 1.3, 44], [6.6, 4.7, -3.6, 1.2, 40], [-5.6, 5.1, -5.2, 1.3, 40], [3.4, 6.9, -6.5, 1.0, 22]]: crown(Vector3(k[0], k[1], k[2]), k[3], k[4])
	leaves(); grass(); rays()
	var plane := PlaneMesh.new(); plane.size = Vector2(700, 700); var w := ShaderMaterial.new(); w.shader = load("res://water.gdshader"); var mir := Mirror.new(-0.55); add_child(mir); w.set_shader_parameter("mirror", mir.get_texture()); w.set_shader_parameter("ripple", load("res://tex/ripple.png")); w.set_shader_parameter("sun_way", sun_way)
	add(plane, w, Vector3(0, -0.55, -300), Vector3.ZERO, Vector3.ONE, 2)
	hero = Sprite3D.new(); hero.texture = load("res://tex/rook.png"); hero.pixel_size = 1.78 / 205.0; hero.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; hero.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; hero.shaded = false; hero.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED; hero.modulate = Color(1.0, 0.96, 0.90); add_child(hero)
	var hx := -0.55; var hz := 0.2; hero.position = Vector3(hx, hill(hx, hz) + hero.texture.get_height() * hero.pixel_size * 0.5 - 0.05, hz)
	cam.fov = 46; cam.near = 0.1; cam.far = 600.0; add_child(cam); cam.look_at_from_position(Vector3(0.35, 1.45, 5.4), Vector3(0.15, 1.62, -3.0)); cam.make_current()
	var full := QuadMesh.new(); full.size = Vector2(2, 2); full.flip_faces = true; lens = ShaderMaterial.new(); lens.shader = load("res://lens.gdshader"); lens.render_priority = 10; var l := add(full, lens, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 2); l.extra_cull_margin = 16384.0; l.reparent.call_deferred(cam)
	lens.set_shader_parameter("focus", cam.global_position.distance_to(hero.position + Vector3(0, 0.75, 0)))
	var off := OS.get_environment("OFF").split(",")
	if "lens" in off: l.hide()
	if "all" in off:
		l.hide()
		for n in find_children("*", "MeshInstance3D", true, false):
			var mm := (n as MeshInstance3D).material_override
			if mm is ShaderMaterial and mm.shader.resource_path.ends_with("ray.gdshader"): n.hide()
			elif mm is ShaderMaterial and mm.shader.resource_path.ends_with("water.gdshader"): var flat := StandardMaterial3D.new(); flat.albedo_color = Color("3d6b74"); n.material_override = flat
			elif mm is StandardMaterial3D: mm.normal_enabled = false; mm.ao_enabled = false; mm.roughness_texture = null; mm.metallic_texture = null; mm.metallic = 0.0
	if "dof" in off: lens.set_shader_parameter("wide", 0.0)
	if "haze" in off: lens.set_shader_parameter("haze_most", 0.0)
	for i in int(OS.get_environment("N") if OS.get_environment("N") else "4"): await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT")); get_tree().quit()
