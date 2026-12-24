class_name NdSparks
extends MeshInstance3D
## All sparks, rings and dust of a match in one mesh, drawn anew every step. They only show, the rules never see them.

const MOST: int = 400

class Bit:
	var at: Vector3
	var speed: Vector3
	var size: float
	var left: int
	var all: int
	var color: Color
	var kind: int                    # 0 streak, 1 star, 2 ring, 3 dust

var _bits: Array[Bit] = []
var _mesh := ImmediateMesh.new()
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 40, 80))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = false
	material_override = m


func add(kind: int, at: Vector3, size: float, steps: int, color: Color, speed := Vector3.ZERO) -> void:
	if _bits.size() >= MOST:
		_bits.pop_front()
	var b := Bit.new()
	b.kind = kind
	b.at = at
	b.size = size
	b.left = steps
	b.all = steps
	b.color = color
	b.speed = speed
	_bits.append(b)


func burst(at: Vector3, count: int, speed: float, size: float, color: Color, steps: int = 16) -> void:
	for i in count:
		var way := Vector3(_rng.randfn(), _rng.randfn() + 0.4, _rng.randfn()).normalized()
		add(0, at, size * _rng.randf_range(0.6, 1.3), int(steps * _rng.randf_range(0.6, 1.2)), color, way * speed * _rng.randf_range(0.4, 1.2))


func dust(at: Vector3, count: int, color := Color(0.75, 0.65, 0.68, 0.35)) -> void:
	for i in count:
		add(3, at + Vector3(_rng.randf_range(-0.2, 0.2), 0.05, _rng.randf_range(-0.2, 0.2)), _rng.randf_range(0.10, 0.22), _rng.randi_range(18, 30), color, Vector3(_rng.randfn() * 0.8, _rng.randf_range(0.1, 0.5), _rng.randfn() * 0.8))


func step(cam: Camera3D) -> void:
	_mesh.clear_surfaces()
	if _bits.is_empty():
		return
	var right := cam.global_basis.x
	var up := cam.global_basis.y
	var eye := cam.global_position
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in _bits:
		b.left -= 1
		b.at += b.speed / 60.0
		b.speed *= 0.90
		if b.kind == 0:
			b.speed.y -= 0.12
		var u: float = 1.0 - float(b.left) / b.all
		var c := b.color
		match b.kind:
			0:
				var way := b.speed * 0.055 + Vector3(0, 0.001, 0)
				var side := way.cross(eye - b.at).normalized() * b.size * (1.0 - u)
				_tri(b.at - way, b.at + side, b.at + way, c)
				_tri(b.at - way, b.at - side, b.at + way, c)
			1:
				c.a *= 1.0 - u * u
				for k in 8:
					var a: float = k * TAU / 8.0 + b.all
					var long: float = b.size * (1.0 if k % 2 == 0 else 0.55) * (0.6 + 0.6 * sqrt(u))
					var tip := b.at + (right * cos(a) + up * sin(a)) * long
					var wide := (right * -sin(a) + up * cos(a)) * b.size * 0.16 * (1.0 - u)
					_tri(b.at + wide, tip, b.at - wide, c)
			2:
				c.a *= 1.0 - u
				var r: float = b.size * (0.25 + 0.9 * sqrt(u))
				for k in 20:
					var a: float = k * TAU / 20.0
					var a2: float = (k + 1) * TAU / 20.0
					var p := right * cos(a) + up * sin(a)
					var q := right * cos(a2) + up * sin(a2)
					var thin: float = r * (0.86 + 0.13 * u)
					_tri(b.at + p * thin, b.at + p * r, b.at + q * r, c)
					_tri(b.at + p * thin, b.at + q * r, b.at + q * thin, c)
			_:
				c.a *= (1.0 - u) * 0.8
				var r: float = b.size * (1.0 + u * 1.6)
				for k in 10:
					var a: float = k * TAU / 10.0
					_soft(b.at, b.at + (right * cos(a) + up * sin(a)) * r, b.at + (right * cos(a + TAU / 10.0) + up * sin(a + TAU / 10.0)) * r, c)
	_mesh.surface_end()
	_bits = _bits.filter(func(b: Bit) -> bool: return b.left > 0)


func _tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	for v: Vector3 in [a, b, c]:
		_mesh.surface_set_color(color)
		_mesh.surface_add_vertex(v)


## Full in the middle, nothing at the rim.
func _soft(middle: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	_mesh.surface_set_color(color)
	_mesh.surface_add_vertex(middle)
	_mesh.surface_set_color(Color(color, 0.0))
	_mesh.surface_add_vertex(b)
	_mesh.surface_set_color(Color(color, 0.0))
	_mesh.surface_add_vertex(c)


func clear() -> void:
	_bits.clear()
	_mesh.clear_surfaces()
