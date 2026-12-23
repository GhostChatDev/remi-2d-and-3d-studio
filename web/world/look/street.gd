extends Node3D
## The street corner of the look trial. Everything that stands still was built by make/street.py; here come the surfaces, the light, the cars and the air.
const NAMES := ["wall", "ground", "paint", "glass", "far", "sign", "lamp", "leaf", "prop", "shade"]
var time := "day"
var place := "street"
var facts: Dictionary
var mat: Dictionary = {}
var still: Node3D
var cam: Camera3D
func _ready() -> void:
	facts = JSON.parse_string(FileAccess.get_file_as_string("res://made/%s.json" % place))
	_surfaces(); still = _still(place); _cars(); _air(); _folk(); _contact(); _probe(); _life(); _camera()
func picture(n: String) -> Texture: return load("res://made/%s.png" % n) if ResourceLoader.exists("res://made/%s.png" % n) else null
func _surfaces() -> void:
	for n: String in NAMES:
		var m := ShaderMaterial.new(); m.shader = load("res://look/%s.gdshader" % {"paint": "ground", "shade": "sign"}.get(n, n)); mat[n] = m; m.set_shader_parameter("baked_gain", LOOK[time].get("gain", 1.0))
		m.set_shader_parameter("surf_d", picture("surf_d")); m.set_shader_parameter("surf_n", picture("surf_n")); m.set_shader_parameter("signs", picture("signs"))
		var b: Texture = null if OS.has_environment("NOBAKE") else picture("baked_" + time); m.set_shader_parameter("baked", b); m.set_shader_parameter("has_baked", b != null)
	mat.paint.set_shader_parameter("paint", true)
	for k: String in ["props_d", "props_n"]: mat.prop.set_shader_parameter(k, picture(k))
	mat.leaf.set_shader_parameter("leaves", picture("leaves"))
	var r := picture("rooms"); mat.glass.set_shader_parameter("shop_light", 0.85); mat.glass.set_shader_parameter("rooms", r); mat.glass.set_shader_parameter("has_rooms", r != null)
func _still(n: String) -> Node3D:
	var s: Node3D = (load("res://made/%s.glb" % n) as PackedScene).instantiate(); add_child(s)
	for o: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		for i in o.mesh.get_surface_count(): o.set_surface_override_material(i, mat[(o.mesh.surface_get_material(i) as Material).resource_name])
		if o.name in ["ground", "props", "trees", "trees_ends"]: o.layers = 2      # the mirror under the wet road does not see it
		if o.name in ["ground", "far", "rail", "right_row", "right_far", "left_far", "behind", "ends", "quay"]: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if o.name == "shade": o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; o.layers = 4      # plain boxes in place of the fine house rows
	return s
## Cars: one shape for each kind, finely up to 13 metres, simply up to 30, and only as a hint behind that.
func _cars() -> void:
	var paints := {}; var pane := ShaderMaterial.new(); pane.shader = load("res://look/car_glass.gdshader"); var plates := [Vector4(0, 0, 0, 0), Vector4(0.09375, 0, 0, 0), Vector4(0.1875, 0, 0, 0)]; var i := 0
	var light := picture("baked_" + time); var image: Image = light.get_image() if light else null
	if image and image.is_compressed(): image.decompress()
	for c: Array in facts.get("cars", []):
		var body: Node3D = (load("res://made/car_%s.glb" % c[4]) as PackedScene).instantiate(); add_child(body); body.position = Vector3(c[0], c[1], c[2]); body.rotation.y = c[3]; i += 1
		var key := "%s%s" % [c[5], c[6]]
		if not paints.has(key):
			var m := ShaderMaterial.new(); m.shader = load("res://look/car.gdshader"); m.set_shader_parameter("paint", Color(String(c[5]))); m.set_shader_parameter("signs", picture("signs")); m.set_shader_parameter("surf_d", picture("surf_d")); m.set_shader_parameter("dirt", 0.25 + 0.5 * fmod(i * 0.37, 1.0)); m.set_shader_parameter("plate", plates[i % 3]); m.set_shader_parameter("lamps", 1.0 if time == "night" and c[6] else 0.0); m.set_shader_parameter("wet", 1.0 if time == "night" else 0.0); paints[key] = m
		for o: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			if o.name == "away": var near_hint := o.duplicate() as MeshInstance3D; near_hint.visibility_range_end = 13.0; near_hint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; near_hint.layers = 4; body.add_child(near_hint)      # and near the eye the middle one does
			var from: float = {"near": 0.0, "away": 13.0, "far": 30.0}[String(o.name)]; o.visibility_range_begin = maxf(0.0, from - 0.3); o.visibility_range_end = {"near": 13.0, "away": 30.0, "far": 0.0}[String(o.name)]
			if from > 0.0 and o.name == "far" and absf(c[2]) <= 40.0 and absf(c[0]) <= 30.0: var hint := o.duplicate() as MeshInstance3D; hint.visibility_range_begin = 13.0; hint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; hint.layers = 4; body.add_child(hint)      # beyond 13 metres the plain shape throws the shadow
			o.layers = 12; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.set_instance_shader_parameter("soft", _soft(image, facts.car_light[i - 1]))
			for s in o.mesh.get_surface_count(): o.set_surface_override_material(s, paints[key] if (o.mesh.surface_get_material(s) as Material).resource_name == "body" else pane)
## The light that make/light.py found at one place, for things that move.
func _soft(image: Image, at: Array) -> Vector3:
	if image == null: return Vector3(0.3, 0.33, 0.38)
	var c := image.get_pixel(at[0], at[1]); return Vector3(c.r * c.r, c.g * c.g, c.b * c.b) * 4.0 * float(LOOK[time].get("gain", 1.0))
## People come from outside: folk.gd with  static func fill(world, soft)  puts them at facts.people; soft.call(i) is the baked light there.
func _folk() -> void:
	if place == "street" and ResourceLoader.exists("res://folk.gd") and OS.get_environment("EMPTY") == "":
		var light := picture("baked_" + time); var image: Image = light.get_image() if light else null
		if image and image.is_compressed(): image.decompress()
		load("res://folk.gd").fill(self, func(i: int) -> Vector3: return _soft(image, facts.people_light[i]))
## The dark under everything that moves: the baked light knows cars only as boxes, and people not at all.
func _contact() -> void:
	var rows := []; var dark := 0.80 if time == "night" else 0.45
	for c: Array in facts.get("cars", []): rows.append([Transform3D(Basis(Vector3.UP, c[3]).scaled_local(Vector3(2.15, 1, 4.9 if c[4] != "van" else 5.4)), Vector3(c[0], c[1] + 0.012, c[2])), dark])
	if OS.get_environment("EMPTY") == "":
		for q: Array in facts.get("people", []): rows.append([Transform3D(Basis(Vector3.UP, q[3]).scaled_local(Vector3(0.75, 1, 0.95)), Vector3(q[0], q[1] + 0.014, q[2])), dark * 0.75])
	if rows.is_empty(): return
	var card := PlaneMesh.new(); card.size = Vector2.ONE; var many := MultiMesh.new(); many.transform_format = MultiMesh.TRANSFORM_3D; many.use_colors = true; many.mesh = card; many.instance_count = rows.size()
	for i in rows.size(): many.set_instance_transform(i, rows[i][0]); many.set_instance_color(i, Color(0, 0, 0, rows[i][1]))
	var m := ShaderMaterial.new(); m.shader = load("res://look/contact.gdshader"); var o := MultiMeshInstance3D.new(); o.name = "contact"; o.multimesh = many; o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.layers = 4; add_child(o)
func _probe() -> void:
	var p := ReflectionProbe.new(); p.size = Vector3(44, 40, 90); p.position = Vector3(-0.2, 2.2, -8.0); p.origin_offset = Vector3(0, 0, 4); p.update_mode = ReflectionProbe.UPDATE_ONCE; p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; p.max_distance = 300; p.box_projection = false; p.enable_shadows = false; p.cull_mask = 3; add_child(p)
## What moves by itself: steam from the pipes below the street, leaves, scraps of paper, dust in the light.
func _life() -> void:
	if place != "street" or OS.has_environment("EMPTY"): return
	var r := RandomNumberGenerator.new(); r.seed = 7; var spots: Array[Vector3] = []
	for t: Array in facts.trees:
		for i in 22: var a := r.randf() * TAU; var d := 0.4 + 2.6 * sqrt(r.randf()); spots.append(Vector3(t[0] + cos(a) * d, 0, t[2] + sin(a) * d))
	for i in 90: var side := r.randi() % 4; var k := r.randf(); var o := absf(r.randfn(0, 0.16)); spots.append([Vector3(-6.95 + o, 0, -12 - 34 * k), Vector3(6.45 - o, 0, -12 - 34 * k), Vector3(10 + 20 * k, 0, -8.95 + o), Vector3(-10 - 18 * k, 0, -8.95 + o)][side])
	for i in 40: spots.append(Vector3(r.randf_range(-6, 6), 0, r.randf_range(-20, 8)))
	var card := QuadMesh.new(); card.size = Vector2(0.09, 0.11); var many := MultiMesh.new(); many.transform_format = MultiMesh.TRANSFORM_3D; many.use_colors = true; many.mesh = card; many.instance_count = spots.size(); var tones := [Color("8a6a24"), Color("a4862e"), Color("6e4a20"), Color("7c7a2c"), Color("94541e")]
	for i in spots.size():
		var p := spots[i]; var on := (p.x < -7.0 or p.x > 6.5) and (p.z < -9.0 or p.z > 3.0); p.y = (0.15 if on else 0.0) + 0.012 + r.randf() * 0.012; var paper := i % 23 == 0; var k := r.randf_range(0.8, 1.5) * (1.7 if paper else 1.0)
		many.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(-PI / 2 + r.randfn(0, 0.22), r.randf() * TAU, 0)).scaled(Vector3.ONE * k), p)); many.set_instance_color(i, Color(0.62, 0.60, 0.54, 0.0) if paper else tones[i % 5] * Color(1, 1, 1, 1))
	var m := ShaderMaterial.new(); m.shader = load("res://look/leaflet.gdshader"); var o := MultiMeshInstance3D.new(); o.name = "leaves_down"; o.multimesh = many; o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.layers = 2; add_child(o)
	for q: Array in [[Vector3(-2.9, 0.02, -13.0), 26, 1.0], [Vector3(2.2, 0.02, -28.0), 16, 1.2]]: _steam(q[0], q[1], q[2])
	var fall := GPUParticles3D.new(); fall.amount = 14; fall.lifetime = 7.0; fall.preprocess = 7.0; fall.fixed_fps = 30; fall.seed = 3; fall.use_fixed_seed = true; var w := ParticleProcessMaterial.new(); w.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; w.emission_box_extents = Vector3(3, 0.8, 2); w.direction = Vector3(-1, -0.4, 0.3); w.initial_velocity_min = 0.2; w.initial_velocity_max = 0.7; w.gravity = Vector3(-0.08, -0.10, 0.03); w.angular_velocity_min = -90; w.angular_velocity_max = 90; w.turbulence_enabled = true; w.turbulence_noise_strength = 0.5; w.color = tones[1]; fall.process_material = w; fall.draw_pass_1 = card; fall.material_override = m; fall.position = Vector3(11, 4.4, -9.6); fall.visibility_aabb = AABB(Vector3(-9, -6, -5), Vector3(14, 9, 11)); fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(fall)
## Soft cards round everything that shines.
func _halos(rows: Array) -> void:
	var card := QuadMesh.new(); card.size = Vector2(1, 1); var many := MultiMesh.new(); many.transform_format = MultiMesh.TRANSFORM_3D; many.use_colors = true; many.use_custom_data = true; many.mesh = card; many.instance_count = rows.size()
	for i in rows.size(): var d: Vector3 = rows[i][3] if rows[i].size() > 3 else Vector3.ZERO; many.set_instance_custom_data(i, Color(d.x, d.y, d.z)); many.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(rows[i][1])), rows[i][0])); many.set_instance_color(i, rows[i][2])
	var m := ShaderMaterial.new(); m.shader = load("res://look/halo.gdshader"); var o := MultiMeshInstance3D.new(); o.name = "halos"; o.multimesh = many; o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.custom_aabb = AABB(Vector3(-60, -5, -80), Vector3(120, 30, 120)); add_child(o)
func _steam(at: Vector3, n: int, big: float) -> void:
	var g := GPUParticles3D.new(); g.amount = n; g.lifetime = 5.0; g.preprocess = 5.0; g.fixed_fps = 30; g.seed = 5; g.use_fixed_seed = true; var w := ParticleProcessMaterial.new(); w.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; w.emission_sphere_radius = 0.22; w.direction = Vector3(0.12, 1, 0); w.spread = 9; w.initial_velocity_min = 0.5 * big; w.initial_velocity_max = 0.9 * big; w.gravity = Vector3(0.10, 0.02, 0.03); w.scale_min = 0.7; w.scale_max = 1.1
	var grow := Curve.new(); grow.add_point(Vector2(0, 0.35)); grow.add_point(Vector2(1, 1.0)); grow.max_value = 3; grow.set_point_value(1, 2.6 * big); var gt := CurveTexture.new(); gt.curve = grow; w.scale_curve = gt; var fade := Gradient.new(); fade.offsets = PackedFloat32Array([0, 0.12, 0.5, 1]); fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.26), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0)]); var ft := GradientTexture1D.new(); ft.gradient = fade; w.color_ramp = ft
	var q := QuadMesh.new(); q.size = Vector2.ONE; var m := ShaderMaterial.new(); m.shader = load("res://look/puff.gdshader"); m.set_shader_parameter("surf_d", picture("surf_d")); m.set_shader_parameter("light", LOOK[time].get("steam", Vector3(0.75, 0.78, 0.82))); g.process_material = w; g.draw_pass_1 = q; g.material_override = m; g.position = at; g.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(5, 7, 4)); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)
func _view() -> Array: return [Vector3(0.9, 2.3, 10.4), Vector3(0.7, 2.35, -4), 46.0]
func _camera() -> void:
	var v := _view()
	if OS.has_environment("CAM"): var c := OS.get_environment("CAM").split_floats(","); v = [Vector3(c[0], c[1], c[2]), Vector3(c[3], c[4], c[5]), c[6]]
	cam = Camera3D.new(); cam.fov = v[2]; cam.near = 0.1; cam.far = 700; add_child(cam); cam.look_at_from_position(v[0], v[1]); cam.current = true
## How it looks at three times of the day. make/light.json holds the same sun and sky for the baked light.
const LOOK := {
	"day": {"gain": 1.3, "sun": Vector3(-33, 50, 0), "sun_color": "ffe2b8", "sun_energy": 3.2, "sky": 2.2, "sky_turn": 1.47, "soft": "98a4b4", "soft_energy": 0.8, "fog": "b0bfca", "fog_begin": 30.0, "fog_end": 520.0, "fog_most": 0.86, "fog_sky": 0.0, "white": 6.0, "exposure": 1.12, "glow": 0.35, "far_soft": Vector3(0.34, 0.40, 0.50), "low": Vector3(0.62, 0.66, 0.70), "high": Vector3(0.22, 0.36, 0.60), "glint": Vector3(6, 5, 3.6)},
	"sunset": {"sun": Vector3(-6.0, 172.3, 0), "sun_color": "ffa050", "sun_energy": 3.4, "sky": 1.0, "sky_turn": 4.056, "soft": "8a8ca8", "soft_energy": 0.7, "fog": "c88a78", "fog_begin": 60.0, "fog_end": 620.0, "fog_most": 0.60, "fog_sky": 0.0, "white": 6.0, "exposure": 1.0, "glow": 0.4, "far_soft": Vector3(0.24, 0.24, 0.34), "low": Vector3(1.5, 0.75, 0.40), "high": Vector3(0.20, 0.26, 0.44), "glint": Vector3(20, 11, 5)},
	"night": {"gain": 7.0, "steam": Vector3(0.34, 0.24, 0.17), "sun": Vector3(-50, -150, 0), "sun_color": "7c94c8", "sun_energy": 0.10, "sky": 2.0, "sky_turn": 1.885, "soft": "4c5a78", "soft_energy": 0.8, "fog": "1c2230", "fog_begin": 20.0, "fog_end": 420.0, "fog_most": 0.80, "fog_sky": 0.55, "white": 6.0, "exposure": 2.0, "glow": 0.9, "far_soft": Vector3(0.020, 0.024, 0.036), "low": Vector3(0.05, 0.045, 0.05), "high": Vector3(0.012, 0.018, 0.034), "glint": Vector3(0, 0, 0)}}
var env: Environment
var sun: DirectionalLight3D
func _air() -> void:
	var l: Dictionary = LOOK[time]; var off := OS.get_environment("OFF")      # OFF="glow shadow ..." leaves a tool out, to compare
	sun = DirectionalLight3D.new(); sun.rotation_degrees = l.sun; sun.light_color = Color(String(l.sun_color)); sun.light_energy = l.sun_energy; sun.light_angular_distance = 0.6; sun.shadow_enabled = time != "night" and not "shadow" in off; sun.directional_shadow_max_distance = 45.0; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_split_1 = 0.20; sun.directional_shadow_blend_splits = true; sun.shadow_bias = 0.04; sun.shadow_normal_bias = 1.2; sun.shadow_blur = 1.2; add_child(sun)
	env = Environment.new(); env.background_mode = Environment.BG_SKY; env.sky = Sky.new(); var s := PanoramaSkyMaterial.new(); s.panorama = load("res://made/sky_%s.hdr" % time); s.energy_multiplier = l.sky; env.sky.sky_material = s; env.sky.radiance_size = Sky.RADIANCE_SIZE_128; env.sky_rotation = Vector3(0, l.sky_turn, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(String(l.soft)); env.ambient_light_energy = l.soft_energy; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = l.white; env.tonemap_exposure = l.exposure
	if not "fog" in off: env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_depth_begin = l.fog_begin; env.fog_depth_end = l.fog_end; env.fog_depth_curve = 0.8; env.fog_density = l.fog_most; env.fog_light_color = Color(String(l.fog)); env.fog_sky_affect = l.fog_sky; env.fog_sun_scatter = 0.15 if time == "sunset" else 0.0
	if not "glow" in off: env.glow_enabled = true; env.glow_intensity = l.glow; env.glow_bloom = 0.02; env.glow_hdr_threshold = 1.1; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	if "SSAO" in off: env.ssao_enabled = true; env.ssao_radius = 1.2; env.ssao_intensity = 2.5
	if OS.has_environment("LUT"): env.adjustment_enabled = true; env.adjustment_color_correction = load(OS.get_environment("LUT"))
	var w := WorldEnvironment.new(); w.environment = env; add_child(w)
	if place == "street": mat.far.set_shader_parameter("beacon", Vector4(0.5, 76.0, -232.0, 0.0 if time == "day" else 3.2))
	else: mat.far.set_shader_parameter("beacon", Vector4(-24, 78.0, -250.0, 0.55))
	var to := Basis.from_euler(sun.rotation_degrees * PI / 180.0).z
	for k: Array in [["soft", l.far_soft], ["sky_low", l.low], ["sky_high", l.high], ["sun_glint", l.glint], ["sun_to", to]]: mat.far.set_shader_parameter(k[0], k[1])
