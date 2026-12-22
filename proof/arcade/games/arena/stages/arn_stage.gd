class_name ArnStage
extends Node3D
## What all places of the tournament share: four walls that step aside for the camera, a floor with a mirror, cracks,
## moving things, light that can go dark for a super. Each place builds itself in its own file with ArnBuild.

const HALF: float = 5.35             ## metres from the middle to the face of a wall; the rules stop a body at 5.0
const OUT: Array[Vector3] = [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]
const WORLD: Shader = preload("res://games/arena/shaders/arn_world.gdshader")
const FLOOR: Shader = preload("res://games/arena/shaders/arn_floor.gdshader")
const SKY: Shader = preload("res://games/arena/shaders/arn_sky.gdshader")
const CRACK: Shader = preload("res://games/arena/shaders/arn_crack.gdshader")
const CRACKS: int = 10
const FLOOR_LAYER: int = 2           ## the floor is on its own layer, the mirror camera does not see it

var id: String = ""
var title: String = ""
var tune: String = "fight_1"
var rim := Color(0.7, 0.8, 1.0)      ## edge light on the bodies
var shade := Color(0.30, 0.26, 0.38) ## colour of the dark side of the bodies
var dust := Color(0.5, 0.5, 0.5)
var wet: bool = false                ## feet splash instead of raising dust
var night: bool = false              ## the last fight: lamps out
var clock: float = 0.0               ## seconds of the fight; stands still when the fight does
var sides: Array[Node3D] = []
var env: Environment
var sun: DirectionalLight3D
var crack_height: float = 1.0          ## metres: where the wall is solid behind a back
var cracked: int = 0

var _materials: Array[ShaderMaterial] = []
var _lights: Dictionary = {}         ## light -> its usual strength
var _cracks: Array[MeshInstance3D] = []
var _next_crack: int = 0
var _mirror: SubViewport
var _mirror_camera: Camera3D
var _floor: ShaderMaterial
var _dim: float = 0.0
var _bright: float = 1.0


static func make(which: String, dark: bool = false) -> ArnStage:
	var s: ArnStage
	match which:
		"foundry": s = ArnFoundry.new()
		"temple": s = ArnTemple.new()
		_: s = ArnGarden.new()
	s.night = dark
	for i in 4:
		var side := Node3D.new()
		side.name = "Side%d" % i
		s.sides.append(side)
		s.add_child(side)
	s.build()
	s._make_cracks()
	return s


static func ids() -> Array[String]:
	return ["garden", "foundry", "temple"]


static func name_of(which: String) -> String:
	return {"garden": "THE RAIN GARDEN", "foundry": "THE LOW FURNACE", "temple": "THE TIDE TEMPLE"}[which]


static func line_of(which: String) -> String:
	return {"garden": "A roof above the wet city, where someone still waters the trees.", "foundry": "Iron over fire. The lanterns of the city were poured here.",
		"temple": "The sea has the stairs. It wants the rest."}[which]


## Overridden: makes everything.
func build() -> void:
	pass


## Overridden: moves what moves. `clock` has gone on.
func moving() -> void:
	pass


func material(is_wet: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WORLD
	m.set_shader_parameter("wet", is_wet)
	_materials.append(m)
	return m


func watch(m: ShaderMaterial) -> ShaderMaterial:
	_materials.append(m)
	return m


func light(l: Light3D) -> Light3D:
	_lights[l] = l.light_energy
	add_child(l)
	return l


func lamp(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.3
	return light(l) as OmniLight3D


func make_sun(turn: Vector3, color: Color, energy: float) -> void:
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = turn
	sun.light_color = color
	sun.light_energy = energy
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.85
	sun.shadow_blur = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 16.0
	light(sun)


## Fog, light from all sides, glow and the colours of the picture.
func make_air(fog: Color, fog_from: float, fog_to: float, ambient: Color, ambient_energy: float, contrast: float = 1.03, colourful: float = 1.0) -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = fog
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = ambient_energy
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = fog
	env.fog_depth_begin = fog_from
	env.fog_depth_end = fog_to
	env.fog_density = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.85
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled = true
	env.adjustment_contrast = contrast
	env.adjustment_saturation = colourful
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)


func make_sky(kind: int, low: Color, high: Color, glow: Color) -> void:
	var dome := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 90.0
	ball.height = 180.0
	ball.radial_segments = 32
	ball.rings = 16
	dome.mesh = ball
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = SKY
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("low", low)
	m.set_shader_parameter("high", high)
	m.set_shader_parameter("glow", glow)
	dome.material_override = watch(m)
	add_child(dome)


func make_floor(kind: int) -> void:
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(HALF * 2.0, HALF * 2.0)
	plane.mesh = mesh
	plane.layers = 1 << (FLOOR_LAYER - 1)
	_floor = ShaderMaterial.new()
	_floor.shader = FLOOR
	_floor.set_shader_parameter("kind", kind)
	_floor.set_shader_parameter("half_size", HALF)
	plane.material_override = watch(_floor)
	add_child(plane)


## A second, smaller picture from under the floor. Costs the draw calls of the stage once more, so it can be switched off.
func set_mirror(on: bool) -> void:
	if on and _mirror == null:
		_mirror = SubViewport.new()
		_mirror.size = Vector2i(640, 360)
		_mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_mirror.positional_shadow_atlas_size = 0
		add_child(_mirror)
		_mirror_camera = Camera3D.new()
		_mirror_camera.cull_mask = 0xFFFFF ^ (1 << (FLOOR_LAYER - 1)) ^ (1 << 2)
		_mirror.add_child(_mirror_camera)
		_mirror_camera.current = true
		_floor.set_shader_parameter("mirror", _mirror.get_texture())
	elif not on and _mirror != null:
		_mirror.queue_free()
		_mirror = null
	if _floor != null:
		_floor.set_shader_parameter("mirror_on", 1.0 if on else 0.0)


## Once per drawn picture: the mirror follows the camera, and the wall between it and the fight is not drawn.
func look_from(camera: Camera3D) -> void:
	var at: Vector3 = camera.global_position
	for i in 4:
		sides[i].visible = at.dot(OUT[i]) < HALF - 0.25
	for i in _cracks.size():
		var side: int = _cracks[i].get_meta("side", -1)
		_cracks[i].visible = _cracks[i].has_meta("side") and (side < 0 or sides[side].visible)
	if _mirror != null:
		var b: Basis = camera.global_basis
		var turned := Basis(b.x * Vector3(1, -1, 1), -(b.y * Vector3(1, -1, 1)), b.z * Vector3(1, -1, 1))
		_mirror_camera.global_transform = Transform3D(turned, at * Vector3(1, -1, 1))
		_mirror_camera.fov = camera.fov
		_mirror_camera.near = 0.05
		var window: Vector2 = get_viewport().get_visible_rect().size
		var wanted := Vector2i(roundi(360.0 * window.x / maxf(window.y, 1.0)), 360)
		if _mirror.size != wanted:
			_mirror.size = wanted


## Goes on by a part of a second.
func step(seconds: float) -> void:
	clock += seconds
	for m in _materials:
		m.set_shader_parameter("clock", clock)
	moving()


## 0 = as usual, 1 = everything but the fighters goes dark.
func set_dim(amount: float) -> void:
	if is_equal_approx(amount, _dim):
		return
	_dim = amount
	for m in _materials:
		m.set_shader_parameter("dim", amount)
	for l: Light3D in _lights:
		if l != sun:
			l.light_energy = _lights[l] * (1.0 - amount * 0.8)
	env.background_color = env.fog_light_color * (1.0 - amount * 0.8)


func _make_cracks() -> void:
	var plane := QuadMesh.new()
	plane.size = Vector2(1, 1)
	for i in CRACKS:
		var m := MeshInstance3D.new()
		m.mesh = plane
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		var mat := ShaderMaterial.new()
		mat.shader = CRACK
		m.material_override = mat
		add_child(m)
		_cracks.append(m)


## A body hit the wall (or the floor): lines run out from there, wider for a harder blow, and they stay for the match.
func crack(at: Vector3, hard: float, on_floor: bool = false) -> void:
	var m: MeshInstance3D = _cracks[_next_crack]
	_next_crack = (_next_crack + 1) % CRACKS
	var side: int = -1
	if on_floor:
		m.position = Vector3(at.x, 0.012 + 0.001 * _next_crack, at.z)
		m.basis = Basis(Vector3.RIGHT, -PI / 2.0)
	else:
		for i in 4:
			if side < 0 or at.dot(OUT[i]) > at.dot(OUT[side]):
				side = i
		var flat: Vector3 = at - OUT[side] * at.dot(OUT[side])
		m.position = flat + OUT[side] * (HALF - 0.03 - 0.001 * _next_crack) + Vector3(0, 0, 0)
		m.position.y = clampf(at.y, 0.6, 1.5)
		m.basis = Basis.looking_at(OUT[side], Vector3.UP)
	m.scale = Vector3.ONE * hard
	m.set_meta("side", side)
	var mat: ShaderMaterial = m.material_override
	mat.set_shader_parameter("number", float(cracked) * 1.37 + 0.4)
	mat.set_shader_parameter("fire", 1.0 if id == "foundry" else 0.0)
	cracked += 1


## Fresh walls for a new match.
func mend() -> void:
	cracked = 0
	for m in _cracks:
		m.remove_meta("side")
		m.visible = false


## Rain or embers: one draw call.
func make_drops(count: int, settings: Dictionary) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	many.mesh = quad
	many.instance_count = count
	var chance := RandomNumberGenerator.new()
	chance.seed = 5
	for i in count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(chance.randf(), chance.randf(), chance.randf(), chance.randf()))
	var m := ShaderMaterial.new()
	m.shader = preload("res://games/arena/shaders/arn_rain.gdshader")
	for key: String in settings:
		m.set_shader_parameter(key, settings[key])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = watch(m)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 25, 40))
	node.layers = 1 << 2
	add_child(node)


## Sea, molten metal, steam.
func flowing(kind: int, mesh: Mesh, at: Vector3, settings: Dictionary = {}) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = preload("res://games/arena/shaders/arn_flow.gdshader")
	m.set_shader_parameter("kind", kind)
	for key: String in settings:
		m.set_shader_parameter(key, settings[key])
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = watch(m)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


static func plane(size: Vector2) -> PlaneMesh:
	var p := PlaneMesh.new()
	p.size = size
	return p


static func card(size: Vector2) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = size
	return q
