extends "res://city2.gd"
## The street with photographed surfaces and models (all CC0, polyhaven.com).
const PH := {"line": ["asphalt_02", 3.4], "road": ["asphalt_02", 3.4], "walk": ["concrete_pavement_02", 3.6], "brickr": ["brick_wall_006", 3.0], "brickb": ["brick_wall_09", 2.4], "brickd": ["brick_wall_10", 1.9], "stone": ["concrete_wall_008", 2.7], "plain": ["painted_plaster_wall", 2.4], "shutter": ["painted_metal_shutter", 2.0], "bark": ["bark_brown_02", 1.6]}
const TINT := {"stone": Color(1.12, 1.06, 1.06), "plain": Color(1.25, 1.25, 1.22), "walk": Color(1.12, 1.08, 1.02), "road": Color(0.92, 0.90, 0.86), "brickr": Color(0.92, 0.82, 0.76), "line": Color(2.3, 2.25, 2.1), "shutter": Color(1.3, 1.25, 1.15)}
var kit: Dictionary = {}           # window meshes of the front kit
var sets: Dictionary = {}          # mesh name -> transforms
func mm(id: String, pic_name: String, per: float, rough := 0.95, bump := 0.7) -> void:
	super(id, pic_name, per, rough, bump)
	if not PH.has(id): return
	var o: StandardMaterial3D = mt[id]; var n: String = PH[id][0]; o.albedo_texture = load("res://ph/t/%s_d.png" % n); o.normal_texture = load("res://ph/t/%s_n.png" % n); o.roughness_texture = load("res://ph/t/%s_r.png" % n); o.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; o.roughness = 1.0; o.ao_enabled = true; o.ao_texture = o.roughness_texture; o.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED; o.ao_light_affect = 0.4
	o.uv1_scale = Vector3.ONE / float(PH[id][1]); o.normal_scale = 1.0; o.albedo_color = TINT.get(id, Color.WHITE)
	o.detail_enabled = false
func model(n: String, at: Vector3, turn := 0.0, k := 1.0, only := "") -> Node3D:
	var s: Node3D = load("res://ph/m/%s/%s.gltf" % [n, n]).instantiate()
	if only != "":
		for c: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			if only.split(",").has(String(c.name)): c.position = Vector3.ZERO
			else: c.free()
	s.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * k), at); add_child(s); return s
func escape(at: Vector3, turn: float, floors: int) -> void:
	var b := Basis(Vector3.UP, turn)
	for f in floors:
		var y := 4.6 + f * 3.4; var P := "modular_fire_escape_"
		model("modular_fire_escape", at + b * Vector3(0, y, 0.72), turn, 0.86, P + ("platform_bottom" if f == 0 else "platform_middle")); model("modular_fire_escape", at + b * Vector3(0, y + 0.1, 0.72), turn, 0.86, P + ("railing_bottom" if f == 0 else "railing_middle"))
		if f < floors - 1: model("modular_fire_escape", at + b * Vector3(0.1, y + 1.78, 0.72), turn, 0.86, P + "stairs")
func house(at: Vector3, turn: float, w: float, floors: int, deep: float, wall: String, trim: String, shop := "", awn := Color("2a5a7a"), tint := Color.WHITE) -> void:
	var near := at.z > -26.0 and absf(at.x) < 20.0
	var had: int = cards["window"].get_meta("n", 0) if cards.has("window") else 0
	near_house = near; super(at, turn, w, floors, deep, wall, trim, shop, awn, tint)
var near_house := false
func card(id: String, p: Array, uv: Rect2, c := Color.WHITE) -> void:
	super("inside" if id == "window" and near_house else id, p, uv, c)
	if id == "window" and near_house:
		var out: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized(); var right: Vector3 = (p[3] - p[0]).normalized(); var mid: Vector3 = (p[0] + p[3]) / 2
		for n: String in ["frame"]: 
			if not sets.has(n): sets[n] = []
			sets[n].append(Transform3D(Basis(right, Vector3.UP, right.cross(Vector3.UP)), mid + out * 0.16))
func _folk() -> void:
	super(); clothes.set_shader_parameter("denim", load("res://ph/t/denim_fabric_d.png")); clothes.set_shader_parameter("leather", load("res://ph/t/brown_leather_n.png"))
func _ready() -> void:
	super()
	model("fire_hydrant", Vector3(-8.35, 0.15, -9.5), 0.4, 1.0, "fire_hydrant,fire_hydrant_clean"); model("covered_car", Vector3(5.05, 0, -18.4), PI)
	model("modular_street_seating", Vector3(16.6, 0.15, -9.8), PI, 1.0, "legs_double,seat,seat_back,back_support_l,back_support_r,legs_single,arm_rest_01"); model("outdoor_table_chair_set_01", Vector3(14.4, 0.15, -10.0), 0.3); model("planter_box_01", Vector3(12.9, 0.15, -10.4), 0.0); model("planter_box_01", Vector3(15.7, 0.15, -10.5), 0.0)
	model("utility_box_02", Vector3(-9.6, 0.15, -10.6), 0.0, 1.1); model("utility_box_01", Vector3(6.85, 0.15, -12.6), -PI / 2, 1.0)
	for q: Array in [[-7.0, -16.4, 0.4], [-6.9, -15.9, 2.0], [-7.4, -16.1, 3.1], [6.7, -19.6, 1.0], [6.9, -20.1, 2.6]]: model("trashbag", Vector3(q[0], 0.15, q[1]), q[2], 1.35)
	model("cardboard_box_01", Vector3(-7.3, 0.15, -15.3), 0.5); model("metal_trash_can", Vector3(6.75, 0.15, -14.2), 0.2, 1.0); model("water_manhole_cover", Vector3(2.4, -0.055, -2.4)); model("water_manhole_cover", Vector3(-3.0, -0.055, -14))
	_frames()
	# a true cornice on the near houses
	for h: Array in [[Vector3(14.1, 14.65, -11.0), 0.0, 12.6], [Vector3(-15.4, 18.05, -11.0), 0.0, 13.8], [Vector3(-7.8, 18.05, -17.6), PI / 2, 11.8], [Vector3(7.1, 14.65, -17.3), -PI / 2, 11.2]]:
		var n := roundi(h[2] / 3.0); var k: float = h[2] / (n * 3.0); var b := Basis(Vector3.UP, h[1])
		for i in n: model("modular_urban_apartments_facade", h[0] + b * Vector3(-h[2] / 2 + (i + 1) * 3.0 * k, 0, 0.12), h[1], k, "crown_standard_standard_01")
## All the window frames of the near houses, drawn together.
func _frames() -> void:
	if not sets.has("frame"): return
	var src: Node3D = load("res://ph/m/modular_urban_apartments_facade/modular_urban_apartments_facade.gltf").instantiate(); var m: MeshInstance3D = src.find_child(FRAME, true, false)
	if m == null: print("NO FRAME"); return
	var b := m.mesh.get_aabb(); print("FRAME ", b)
	for s in m.mesh.get_surface_count(): print("  mat ", (m.mesh.surface_get_material(s) as Material).resource_name)
	var glass := StandardMaterial3D.new(); glass.albedo_color = Color(0.05, 0.07, 0.08, 0.28); glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; glass.roughness = 0.04; glass.metallic_specular = 0.75
	for s in m.mesh.get_surface_count(): if (m.mesh.surface_get_material(s) as Material).resource_name.ends_with("glass"): m.mesh.surface_set_material(s, glass)
	var mu := MultiMesh.new(); mu.transform_format = MultiMesh.TRANSFORM_3D; mu.mesh = m.mesh; mu.instance_count = sets.frame.size(); var fit := Vector3(1.62 / b.size.x, 2.62 / b.size.y, 1.0)
	for i in mu.instance_count: var t: Transform3D = sets.frame[i]; mu.set_instance_transform(i, t * Transform3D(Basis.from_scale(fit), Vector3(-(b.position.x + b.size.x / 2) * fit.x, -0.22 - b.position.y * fit.y, 0)))
	var o := MultiMeshInstance3D.new(); o.multimesh = mu; add_child(o); src.free()
const FRAME := "window_centered_small_02"
func _air() -> void:
	super()
	var e: Environment = (get_children().filter(func(n: Node) -> bool: return n is WorldEnvironment)[0] as WorldEnvironment).environment
	(e.sky.sky_material as PanoramaSkyMaterial).panorama = load("res://ph/h/%s.hdr" % SKY); (e.sky.sky_material as PanoramaSkyMaterial).energy_multiplier = 2.6; e.sky_rotation = Vector3(0, float(OS.get_environment("ROT") if OS.has_environment("ROT") else "2.4"), 0); e.ambient_light_energy = 1.15; e.sky.radiance_size = Sky.RADIANCE_SIZE_256
const SKY := "kloofendal_48d_partly_cloudy_puresky"
