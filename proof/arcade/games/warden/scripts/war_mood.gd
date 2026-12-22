class_name WarMood
extends Node3D
## Light, sky and air of the places: morning mist on the shore, the glow of the cave, the storm on the Crown, the dawn at the end.
## A mood is a list of numbers; walking from place to place blends one list into the other, so nothing jumps.

const BLEND: float = 0.022           ## share of the way to the new mood, each step

const MOODS: Dictionary = {
	"shore": {"top": Color("8fa9c4"), "low": Color("f1cfa6"), "cloud": Color("fff0da"), "clouds": 0.42, "sun": Color("ffd9a0"), "sun_power": 1.25, "sun_size": 1.0,
		"ambient": Color("93a5c4"), "ambient_power": 0.72, "fog": Color("cbb9ab"), "fog_thick": 0.0085, "wind": 0.18, "wet": 0.0,
		"air": Color(1.0, 0.95, 0.8, 0.55), "air_amount": 0.5, "rain": 0.0, "lamp": 0.0, "glow": 0.5},
	"cave": {"top": Color("0b1420"), "low": Color("0d1c2a"), "cloud": Color("0b1420"), "clouds": 0.0, "sun": Color("9fc4ff"), "sun_power": 0.0, "sun_size": 0.0,
		"ambient": Color("6c8aa6"), "ambient_power": 0.78, "fog": Color("123444"), "fog_thick": 0.024, "wind": 0.0, "wet": 0.25,
		"air": Color(0.45, 1.0, 0.85, 0.9), "air_amount": 1.0, "rain": 0.0, "lamp": 1.0, "glow": 1.0},
	"crown": {"top": Color("232c3f"), "low": Color("66748a"), "cloud": Color("3a4458"), "clouds": 0.95, "sun": Color("b4caf5"), "sun_power": 0.95, "sun_size": 0.0,
		"ambient": Color("8d97ab"), "ambient_power": 0.98, "fog": Color("55637a"), "fog_thick": 0.013, "wind": 0.95, "wet": 0.75,
		"air": Color(0.8, 0.9, 1.0, 0.3), "air_amount": 0.0, "rain": 1.0, "lamp": 0.55, "glow": 0.6},
	"dawn": {"top": Color("4f7fbe"), "low": Color("ffb377"), "cloud": Color("ffdcc0"), "clouds": 0.5, "sun": Color("ffc879"), "sun_power": 2.1, "sun_size": 1.4,
		"ambient": Color("a9a6c8"), "ambient_power": 0.7, "fog": Color("e8b795"), "fog_thick": 0.0022, "wind": 0.25, "wet": 0.3,
		"air": Color(1.0, 0.85, 0.55, 0.8), "air_amount": 0.8, "rain": 0.0, "lamp": 0.0, "glow": 0.8},
}
const SUN_WAY: Dictionary = {"shore": Vector3(0.75, 0.42, 0.62), "cave": Vector3(0.3, 1.0, 0.2), "crown": Vector3(-0.45, 0.85, 0.5), "dawn": Vector3(0.8, 0.30, -0.35)}

var env := Environment.new()
var sun := DirectionalLight3D.new()
var now: Dictionary = {}
var place: String = "shore"
var way: Vector3 = SUN_WAY["shore"]
var calm: bool = false               ## less motion: no flashes in the sky
var bolt: float = 0.0                ## light of the last lightning, 1 .. 0
var steps: int = 0

var _dome := MeshInstance3D.new()
var _sky := ShaderMaterial.new()
var _air: MultiMeshInstance3D
var _rain: MultiMeshInstance3D
var _next_bolt: int = 240
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 11
	now = (MOODS["shore"] as Dictionary).duplicate()


func _ready() -> void:
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.0
	env.glow_bloom = 0.02
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_split_1 = 0.22
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 3.4
	add_child(sun)
	var ball := SphereMesh.new()
	ball.radius = 180.0
	ball.height = 360.0
	ball.radial_segments = 24
	ball.rings = 12
	_sky.render_priority = -100      # else it is drawn over every glowing thing further away than its own middle
	_sky.shader = preload("res://games/warden/shaders/war_sky.gdshader")
	_dome.mesh = ball
	_dome.material_override = _sky
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dome.extra_cull_margin = 4000.0
	add_child(_dome)
	_air = _quads(220, {"box": Vector3(18, 9, 18), "fall": Vector3(0.25, 0.05, 0.1), "size": Vector2(0.055, 0.055), "sway": 0.7})
	_rain = _quads(700, {"box": Vector3(18, 12, 18), "fall": Vector3(5.0, -21.0, 1.5), "size": Vector2(0.014, 0.8), "color": Color(0.75, 0.85, 1.0, 0.30)})
	_show()


func _quads(count: int, values: Dictionary) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://games/warden/shaders/war_air.gdshader")
	for k: String in values:
		m.set_shader_parameter(k, values[k])
	q.material = m
	mm.mesh = q
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 4000.0
	node.set_meta("mat", m)
	add_child(node)
	return node


## The new mood at once: after a rest, a fall, at the start.
func jump_to(id: String) -> void:
	place = id
	now = (MOODS[id] as Dictionary).duplicate()
	way = SUN_WAY[id]
	_show()


## Once per step.
func step(eye: Vector3, a_place: String) -> void:
	place = a_place
	steps += 1
	var goal: Dictionary = MOODS[place]
	for k: String in goal:
		now[k] = lerp(now[k], goal[k], BLEND)
	way = way.slerp(SUN_WAY[place], BLEND)
	bolt = maxf(bolt - 0.045, 0.0)
	if place == "crown":
		_next_bolt -= 1
		if _next_bolt <= 0:
			_next_bolt = _rng.randi_range(260, 620)
			strike()
	_dome.global_position = eye
	(_air.get_meta("mat") as ShaderMaterial).set_shader_parameter("eye", eye)
	(_rain.get_meta("mat") as ShaderMaterial).set_shader_parameter("eye", eye)
	_show()


func strike() -> void:
	bolt = 0.25 if calm else 1.0
	SndBox.play("war_thunder")


func _show() -> void:
	if not is_inside_tree():
		return
	for pair: Array in [["top", "top"], ["low", "low"], ["cloud_color", "cloud"], ["clouds", "clouds"], ["sun_color", "sun"], ["sun_size", "sun_size"]]:
		_sky.set_shader_parameter(pair[0], now[pair[1]])
	var flash: float = bolt * bolt * (0.6 + 0.4 * sin(bolt * 40.0))
	_sky.set_shader_parameter("spark", flash)
	_sky.set_shader_parameter("sun_way", way)
	env.background_color = now["low"]
	env.ambient_light_color = (now["ambient"] as Color).lerp(Color(0.75, 0.82, 1.0), flash * 0.6)
	env.ambient_light_energy = float(now["ambient_power"]) + flash * 0.9
	env.fog_light_color = now["fog"]
	env.fog_density = now["fog_thick"]
	env.glow_intensity = now["glow"]
	sun.light_color = now["sun"]
	sun.light_energy = now["sun_power"]
	sun.visible = float(now["sun_power"]) > 0.03
	sun.look_at_from_position(Vector3.ZERO, -way, Vector3.UP)
	var air: ShaderMaterial = _air.get_meta("mat")
	air.set_shader_parameter("color", now["air"])
	air.set_shader_parameter("amount", now["air_amount"])
	_air.visible = float(now["air_amount"]) > 0.02
	(_rain.get_meta("mat") as ShaderMaterial).set_shader_parameter("amount", now["rain"])
	_rain.visible = float(now["rain"]) > 0.02
	WarBuild.material().set_shader_parameter("wet", now["wet"])
	WarLand.grass_material().set_shader_parameter("war_wind", now["wind"])
