class_name CityBirds
extends Node3D
## Birds, all in one call: some circle over the roofs, some walk about on the ground and fly up when somebody comes.
##   var b := CityBirds.new(); add_child(b)
##   b.add_ring(Vector3(0, 24, -40), 14.0, 9)          # nine circle round this place, 14 metres wide
##   b.add_ground(Vector3(-13, 0.15, -11), 2.0, 7)     # seven look for crumbs here
##   b.shy_of = [hero]                                  # who makes them fly up; b.busy_places = walkers.on_road for more
##   b.tint = Color("8a9098"); b.size = 1.0             # doves; a gull is Color("e8e8e4") and 1.7

const SHY: float = 2.6                 ## metres at which they fly up
const LANDS: float = 4.5               ## metres somebody must be away from the place where they come down
const FLIES: float = 6.5               ## metres a second

var shy_of: Array = []
var busy_places: Callable
var tint := Color("7e858e")
var size: float = 1.0
var layers: int = 1
var light := Color(1, 1, 1)            ## how bright they are, for night and evening
var much: float = 1.0                  ## share of them that is there (see CityBudget)
var birds: Array[Bird] = []

var _spots: Array[Vector4] = []
var _shape: MultiMeshInstance3D
var _dice := RandomNumberGenerator.new()
var _clock: float = 0.0


class Bird:
	var at := Vector3.ZERO
	var goes := Vector3(0, 0, 1)
	var flap: float = 0.0
	var open: float = 1.0              ## wings: 0 folded, 1 spread
	var ring := Vector4.ZERO           ## circles round x, y, z with this radius
	var turn: float = 0.0
	var pace: float = 1.0
	var home: int = -1                 ## number of its spot on the ground
	var fly: float = -1.0              ## share of the flight from one spot to another; below 0 it sits
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var high: float = 4.0
	var due: float = 0.0
	var step_to := Vector3.ZERO
	var peck: float = 0.0


func add_ring(middle: Vector3, radius: float, count: int) -> void:
	_dice.seed = 11 + birds.size()
	var start := _dice.randf() * TAU
	for i in count:
		var b := Bird.new()
		b.ring = Vector4(middle.x, middle.y + _dice.randf_range(-1.4, 1.4), middle.z, radius * _dice.randf_range(0.75, 1.15))
		b.turn = start + _dice.randf_range(-0.7, 0.7)
		b.pace = _dice.randf_range(0.94, 1.06)
		b.flap = _dice.randf()
		birds.append(b)
		_circle(b, 0.0)


func add_ground(place: Vector3, radius: float, count: int) -> void:
	_dice.seed = 5 + birds.size()
	_spots.append(Vector4(place.x, place.y, place.z, radius))
	for i in count:
		var b := Bird.new()
		b.home = _spots.size() - 1
		b.at = _somewhere(b.home)
		b.step_to = b.at
		b.open = 0.0
		b.goes = Vector3(sin(i * 2.4), 0, cos(i * 2.4))
		b.due = _dice.randf_range(0.0, 3.0)
		birds.append(b)


func _somewhere(spot: int) -> Vector3:
	var s := _spots[spot]
	var a := _dice.randf() * TAU
	var r := s.w * sqrt(_dice.randf())
	return Vector3(s.x + cos(a) * r, s.y, s.z + sin(a) * r)


func _process(dt: float) -> void:
	run(minf(dt, 0.1))
	_draw_all()


func run(dt: float) -> void:
	_clock += dt
	var them := PackedVector3Array()
	for n: Node3D in shy_of:
		if n != null:
			them.append(n.global_position if n.is_inside_tree() else n.position)
	if busy_places.is_valid():
		them.append_array(busy_places.call())
	for b in birds:
		if b.home < 0:
			_circle(b, dt)
		elif b.fly >= 0.0:
			_cross(b, dt)
		else:
			_sit(b, dt, them)


func _circle(b: Bird, dt: float) -> void:
	b.turn += dt * FLIES * b.pace / b.ring.w
	var was := b.at
	var r := b.ring.w * (1.0 + 0.18 * sin(b.turn * 0.63 + b.pace * 40.0))
	b.at = Vector3(b.ring.x + cos(b.turn) * r, b.ring.y + sin(b.turn * 0.9 + b.pace * 70.0) * 1.1, b.ring.z + sin(b.turn) * r)
	if dt > 0.0:
		b.goes = (b.at - was).normalized()
	var glides := fposmod(_clock * 0.31 + b.pace * 9.0, 1.0) < 0.35
	b.flap += dt * (0.0 if glides else 3.1)
	b.open = 1.0


func _sit(b: Bird, dt: float, them: PackedVector3Array) -> void:
	for p in them:
		if absf(p.x - b.at.x) < SHY and absf(p.z - b.at.z) < SHY and Vector2(p.x - b.at.x, p.z - b.at.z).length() < SHY * (0.8 + 0.4 * fmod(b.due * 7.7, 1.0)):
			_take_off(b, them)
			return
	b.due -= dt
	b.peck = move_toward(b.peck, 0.0, dt * 3.0)
	b.open = move_toward(b.open, 0.0, dt * 4.0)
	if b.due <= 0.0:
		b.due = _dice.randf_range(0.5, 2.6)
		if _dice.randf() < 0.55:
			b.peck = 1.0
		else:
			b.step_to = b.at.lerp(_somewhere(b.home), 0.3)
	var to := b.step_to - b.at
	if to.length() > 0.02:
		b.goes = (b.goes + to.normalized() * dt * 9.0).normalized()
		b.at = b.at.move_toward(b.step_to, dt * 0.35)


func _take_off(b: Bird, them: PackedVector3Array) -> void:
	var best := b.home
	var least := -1.0
	for i in _spots.size():
		var away := 99.0
		for p in them:
			away = minf(away, Vector2(p.x - _spots[i].x, p.z - _spots[i].z).length())
		away += _dice.randf() * 6.0 - (12.0 if i == b.home else 0.0)
		if away > least:
			least = away
			best = i
	b.home = best
	b.a = b.at
	b.b = _somewhere(best)
	b.high = clampf(b.a.distance_to(b.b) * 0.22, 3.0, 8.0) * _dice.randf_range(0.85, 1.15)
	b.fly = 0.0


func _cross(b: Bird, dt: float) -> void:
	b.fly += dt * FLIES / (b.a.distance_to(b.b) + b.high * 1.6)
	var s := b.fly
	var was := b.at
	b.at = b.a.lerp(b.b, s * s * (3.0 - 2.0 * s) * 0.55 + s * 0.45) + Vector3.UP * b.high * sin(PI * pow(clampf(s, 0.0, 1.0), 0.75))
	b.goes = (b.at - was).normalized() if b.at != was else b.goes
	b.flap += dt * 6.0
	b.open = minf(1.0, b.open + dt * 8.0)
	if s >= 1.0:
		b.fly = -1.0
		b.at = b.b
		b.step_to = b.b
		b.goes = Vector3(b.goes.x, 0, b.goes.z).normalized()
		b.due = _dice.randf_range(0.5, 2.0)


func _draw_all() -> void:
	if birds.is_empty():
		return
	if _shape == null:
		_make()
	var m := _shape.multimesh
	var n := roundi(birds.size() * much)
	for i in n:
		var b := birds[i * birds.size() / n]
		var f := Vector3(b.goes.x, clampf(b.goes.y, -0.6, 0.6) if b.open > 0.1 else -0.55 * b.peck, b.goes.z)
		m.set_instance_transform(i, Transform3D(Basis.looking_at(f if f.length() > 0.01 else Vector3.FORWARD).scaled(Vector3.ONE * size), b.at))
		m.set_instance_custom_data(i, Color(fposmod(b.flap, 1.0), b.open, 0, 0))
	m.visible_instance_count = n
	(_shape.material_override as ShaderMaterial).set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b) * Vector3(light.r, light.g, light.b))
	_shape.layers = layers


## A small bird of 20 triangles, looking to -Z: a body like a spindle, a fan for the tail, two wings of two parts.
func _make() -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := [Vector3(0, 0.115, -0.15), Vector3(0.042, 0.10, -0.03), Vector3(0, 0.055, -0.02), Vector3(-0.042, 0.10, -0.03), Vector3(0, 0.135, -0.03), Vector3(0, 0.10, 0.12)]
	for q: Array in [[0, 4, 1], [0, 1, 2], [0, 2, 3], [0, 3, 4], [5, 1, 4], [5, 2, 1], [5, 3, 2], [5, 4, 3]]:
		for k: int in q:
			s.set_color(Color(1, 1, 1, 0))
			s.add_vertex(ring[k])
	for v: Vector3 in [Vector3(0, 0.10, 0.09), Vector3(0.05, 0.10, 0.20), Vector3(-0.05, 0.10, 0.20)]:
		s.set_color(Color(0.6, 0.6, 0.6, 0))
		s.add_vertex(v)
	for e: float in [-1.0, 1.0]:
		var w := [Vector3(e * 0.03, 0.118, -0.07), Vector3(e * 0.17, 0.118, -0.09), Vector3(e * 0.16, 0.118, 0.03), Vector3(e * 0.03, 0.118, 0.07), Vector3(e * 0.34, 0.118, 0.01)]
		for q: Array in [[0, 1, 2], [0, 2, 3], [1, 4, 2]]:
			for k: int in q:
				s.set_color(Color(0.8, 0.8, 0.8, 1) if k != 4 else Color(0.25, 0.25, 0.27, 1))
				s.add_vertex(w[k])
	s.generate_normals()
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = s.commit()
	m.instance_count = birds.size()
	_shape = MultiMeshInstance3D.new()
	_shape.multimesh = m
	var p := ShaderMaterial.new()
	p.shader = load((get_script() as Script).resource_path.get_base_dir() + "/bird.gdshader")
	_shape.material_override = p
	_shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shape.custom_aabb = AABB(Vector3(-300, -10, -300), Vector3(600, 120, 600))
	add_child(_shape)
