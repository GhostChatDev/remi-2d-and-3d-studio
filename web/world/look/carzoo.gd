extends Node3D
func _ready() -> void:
	var i := 0
	for q: Array in [[Vector3(-1.4, 0, 0.3), 0.75, "20406c"], [Vector3(2.1, 0, -1.2), 2.7, "7c2018"]]:
		var kind: String = (OS.get_environment("KIND") if OS.has_environment("KIND") else "sedan,sedan").split(",")[i]; i += 1
		var c: Node3D = load("res://made/car_%s.glb" % kind).instantiate(); add_child(c); c.position = q[0]; c.rotation.y = q[1]
		for o: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false): for s in o.mesh.get_surface_count():
			var m := ShaderMaterial.new(); m.shader = load("res://look/%s.gdshader" % ("car" if (o.mesh.surface_get_material(s) as Material).resource_name == "body" else "car_glass")); m.set_shader_parameter("paint", Color(q[2])); m.set_shader_parameter("signs", load("res://made/signs.png")); m.set_shader_parameter("surf_d", load("res://made/surf_d.png")); o.set_surface_override_material(s, m); o.visible = o.name == ("away" if OS.has_environment("AWAY") else "near")
	var g := MeshInstance3D.new(); g.mesh = PlaneMesh.new(); (g.mesh as PlaneMesh).size = Vector2(60, 60); var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.25, 0.25, 0.25); g.material_override = gm; add_child(g)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, -30, 0); sun.light_energy = 2.6; sun.light_color = Color("ffe2b8"); sun.shadow_enabled = true; add_child(sun)
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = Sky.new(); var s := PanoramaSkyMaterial.new(); s.panorama = load("res://made/sky_day.hdr"); s.energy_multiplier = 2.0; e.sky.sky_material = s; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 6.0; var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var cam := Camera3D.new(); cam.fov = 38; add_child(cam); cam.look_at_from_position(Vector3(0.2, 1.7, -7.2), Vector3(0.2, 0.6, 0)); cam.current = true
	if OS.has_environment("CAM"): var c := OS.get_environment("CAM").split_floats(","); cam.look_at_from_position(Vector3(c[0], c[1], c[2]), Vector3(c[3], c[4], c[5])); cam.fov = c[6]
