extends "res://street.gd"
## The same corner at night, the rain is just over: the wet road carries the picture of windows, signs and lamps.
func _init() -> void: time = "night"
func _ready() -> void:
	super(); var v := FloorMirror.make(self, cam, 0.0, 512, env)
	for k: String in ["ground", "paint"]: mat[k].set_shader_parameter("mirror", v.get_texture()); mat[k].set_shader_parameter("smeared", v.smeared()); mat[k].set_shader_parameter("has_mirror", true); mat[k].set_shader_parameter("wet", 1.0); mat[k].set_shader_parameter("puddles", 0.42)
	for k: String in ["wall", "prop"]: mat[k].set_shader_parameter("wet", 1.0)
	mat.glass.set_shader_parameter("lit_part", 0.42); mat.glass.set_shader_parameter("home_light", 1.6); mat.glass.set_shader_parameter("shop_light", 2.0); mat.lamp.set_shader_parameter("glow", 14.0); mat.lamp.set_shader_parameter("always", 9.0); mat.sign.set_shader_parameter("glow", 1.6)
	mat.far.set_shader_parameter("lit_part", 0.26); mat.far.set_shader_parameter("home_light", 1.6)
	var rows := []; var warm := Color(1.0, 0.62, 0.30)
	rows.append([Vector3(0.5, 76.5, -228), 46.0, warm * 0.30])
	for l: Array in facts.lamps: rows.append([Vector3(l[0], l[1], l[2]), 5.0, warm * 0.65])
	for l: Array in facts.get("sign_lamps", []): rows.append([Vector3(l[0], l[1], l[2]), 0.9, warm * 0.35])
	for l: Array in facts.get("signals", []): rows.append([Vector3(l[0], l[1], l[2]), 1.3, [Color(1.0, 0.10, 0.04), Color(1.0, 0.5, 0.05), Color(0.08, 1.0, 0.5)][int(l[3])] * 0.55])
	for c: Array in facts.cars:
		if c[6]:
			var b := Basis(Vector3.UP, c[3]); var p := Vector3(c[0], 0, c[2])
			for e: float in [-0.62, 0.62]: rows.append([p + b * Vector3(e, 0.63, -2.08), 1.3, Color(1.0, 0.90, 0.72) * 0.8, b * Vector3(0, 0, -1)]); rows.append([p + b * Vector3(e, 0.82, 2.12), 0.9, Color(1.0, 0.06, 0.02) * 0.5, b * Vector3(0, 0, 1)])
	_halos(rows)
	# a few true lamps for what moves: people and cars. All light on what stands still is baked.
	for l: Array in [[Vector3(7.2, 6.4, -20.6), 40.0], [Vector3(-7.7, 6.4, -16.6), 40.0], [Vector3(13.6, 6.4, -7.8), 40.0], [Vector3(4.4, 7.0, 7.4), 60.0], [Vector3(-3.4, 6.5, -6.6), 40.0]]:
		var s := SpotLight3D.new(); s.position = l[0]; s.rotation_degrees.x = -90; s.spot_angle = 72; s.spot_range = 15; s.light_energy = l[1]; s.light_color = Color("ffc684"); s.spot_attenuation = 1.0; s.light_cull_mask = 4; add_child(s)
