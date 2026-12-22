class_name ArnFx
extends Node3D
## Every spark, ring, drop and puff of dust, in two draw calls. It has its own clock: the fight steps it, slowly while a blow
## freezes both fighters, so a burst hangs in the air and then flies. Nothing here is asked by the rules.

const MOST: int = 420
const PAUSE_PACE: float = 0.22        ## how fast sparks go on in a hit pause
enum { SOFT, SPARK, STAR, RING, DUST, DROP, PLATE, HALF, SPLINTER, SHADE }
enum { FACE, ALONG, FLAT, FIXED }     ## toward the camera, along its way, on the floor, as given


class Bit:
	var at: Vector3
	var way: Vector3
	var pull: float = 0.0             ## metres per step per step downward
	var drag: float = 1.0
	var age: float = 0.0
	var life: float = 20.0
	var from: float = 0.1             ## size, metres
	var to: float = 0.1
	var long: float = 1.0
	var color: Color
	var fade: float = 1.0             ## power of the fading
	var shape: int
	var number: float
	var turn: float = 0.0
	var spin: float = 0.0
	var how: int = FACE
	var basis: Basis
	var floor_y: float = -99.0        ## bounces there


var calm: bool = false                ## less motion: fewer sparks, no big flashes
var dust_color := Color(0.5, 0.5, 0.5)
var wet: bool = false
var bits: Array[Bit] = []
var shades: Array[Array] = []         ## [place, radius, alpha] of this picture, from the bodies
var chance := RandomNumberGenerator.new()

var _glow: MultiMeshInstance3D
var _matter: MultiMeshInstance3D
var _light: OmniLight3D
var _light_age: float = 99.0
var _light_life: float = 1.0
var _light_power: float = 0.0


func _init() -> void:
	chance.seed = 7
	_glow = _layer(preload("res://games/arena/shaders/arn_glow.gdshader"), 2)
	_matter = _layer(preload("res://games/arena/shaders/arn_matter.gdshader"), 1)
	_light = OmniLight3D.new()
	_light.omni_range = 5.0
	_light.light_energy = 0.0
	_light.visible = false
	add_child(_light)


func _layer(shader: Shader, order: int) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	many.mesh = quad
	many.instance_count = MOST
	many.visible_instance_count = 0
	var m := ShaderMaterial.new()
	m.shader = shader
	m.render_priority = order
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-15, -5, -15), Vector3(30, 20, 30))
	node.layers = 1 << 2
	add_child(node)
	return node


func clear() -> void:
	bits.clear()
	_light_power = 0.0
	_light.visible = false


func put(shape: int, at: Vector3, way: Vector3, life: float, from: float, to: float, color: Color) -> Bit:
	var b := Bit.new()
	b.shape = shape
	b.at = at
	b.way = way
	b.life = life
	b.from = from
	b.to = to
	b.color = color
	b.number = chance.randf()
	if bits.size() >= MOST - 20:
		bits.pop_front()
	bits.append(b)
	return b


func _any(spread: float) -> Vector3:
	return Vector3(chance.randf_range(-1, 1), chance.randf_range(-1, 1), chance.randf_range(-1, 1)) * spread


func flash_light(at: Vector3, color: Color, power: float, life: float) -> void:
	if calm:
		power *= 0.4
	_light.position = at
	_light.light_color = color
	_light_power = power
	_light_life = life
	_light_age = 0.0
	_light.visible = true


## `way` is the direction of the blow, `level` 1 to 4. A counter hit is half as big again and has a second ring.
func hit(at: Vector3, way: Vector3, level: int, color: Color, counter: bool, lit: bool) -> void:
	var big: float = (0.24 + 0.10 * level) * (1.45 if counter else 1.0)
	var hot: Color = Color("#ff4d6a") if counter else color.lerp(Color("#ffd9a0"), 0.35)
	put(SOFT, at, Vector3.ZERO, 5.0 + level, big * 1.2, big * 1.7, Color(hot, 0.42)).fade = 1.4
	var star: Bit = put(STAR, at, Vector3.ZERO, 5.0 + level * 1.5, big * 0.9, big * 1.55, Color(hot, 1.0))
	star.turn = chance.randf() * TAU
	star.fade = 0.8
	if level >= 2 or counter:
		put(RING, at, Vector3.ZERO, 9.0 + level * 2, big * 0.5, big * 2.6, Color(hot, 0.9))
	if counter:
		put(RING, at, Vector3.ZERO, 16.0 + level * 2, big * 0.3, big * 3.8, Color(Color("#ffb0c0"), 0.7))
	var count: int = (7 + level * 7) * (3 if counter else 2) / 2
	if calm:
		count /= 3
	for i in count:
		var d: Vector3 = (way * chance.randf_range(0.2, 1.4) + _any(0.75) + Vector3(0, 0.25, 0)).normalized()
		var s: Bit = put(SPARK, at + d * 0.08, d * chance.randf_range(0.05, 0.11 + 0.035 * level), chance.randf_range(10, 17 + level * 4), 0.020 + 0.006 * level, 0.006, Color(hot.lerp(Color("#fff2c8"), chance.randf()), 1.0))
		s.how = ALONG
		s.long = chance.randf_range(5, 10)
		s.drag = 0.90
		s.pull = 0.0022
		s.floor_y = 0.02
	if level >= 2:                                     # sweat, or embers when the lantern burns
		for i in (3 + level * 3) / (2 if calm else 1):
			var d: Vector3 = way * chance.randf_range(0.01, 0.06) + _any(0.035) + Vector3(0, chance.randf_range(0.01, 0.055), 0)
			if lit:
				ember(at, d)
			else:
				var s: Bit = put(DROP, at, d, chance.randf_range(18, 34), 0.018, 0.008, Color(0.86, 0.94, 1.0, 0.75))
				s.pull = 0.0035
				s.how = ALONG
				s.long = 1.7
	flash_light(at + Vector3(0, 0.2, 0), hot, 0.8 + level * 0.55, 7.0 + level * 3)


## A guarded blow is cold and flat: a plate with six edges across the way of the blow, a half ring, few sparks that slide off.
func block(at: Vector3, way: Vector3, level: int, chip: bool) -> void:
	var c: Color = Color("#ffcf6a") if chip else Color("#7fd0ff")
	var big: float = 0.17 + 0.05 * level
	var plate: Bit = put(PLATE, at, Vector3.ZERO, 10.0 + level * 2, big, big * 1.35, Color(c, 0.65))
	plate.how = FACE
	plate.turn = 0.2 * chance.randf()
	put(SOFT, at, Vector3.ZERO, 5.0, big * 0.9, big * 1.3, Color(c, 0.5))
	var half: Bit = put(HALF, at, -way * 0.01, 11.0, big * 0.7, big * 1.8, Color(c, 0.7))
	half.turn = PI
	for i in (3 + level * 2) / (2 if calm else 1):
		var side: Vector3 = way.cross(Vector3.UP) * (1.0 if i % 2 == 0 else -1.0)
		var s: Bit = put(SPARK, at, (side * 0.6 - way * 0.4 + Vector3(0, chance.randf_range(-0.2, 0.9), 0) + _any(0.3)).normalized() * chance.randf_range(0.04, 0.09), chance.randf_range(8, 15), 0.018, 0.006, Color(c, 1.0))
		s.how = ALONG
		s.long = 6.0
		s.drag = 0.88
	flash_light(at, c, 0.5 + level * 0.3, 7.0)


func ember(at: Vector3, way: Vector3) -> void:
	var s: Bit = put(SOFT, at, way, chance.randf_range(26, 50), 0.030, 0.008, Color(Color("#ffb03a").lerp(Color("#ff6a2a"), chance.randf()), 1.0))
	s.pull = -0.0004
	s.drag = 0.95
	s.fade = 0.7


## Dust or water around a place on the floor.
func puff(at: Vector3, count: int, power: float, way := Vector3.ZERO) -> void:
	if calm:
		count = (count + 1) / 2
	at.y = 0.04
	if wet:
		var ring: Bit = put(RING, at + Vector3(0, 0.01, 0), Vector3.ZERO, 20.0, 0.12, 0.35 + power * 7.0, Color(dust_color, 0.35))
		ring.how = FLAT
	for i in count:
		var a: float = TAU * (i + chance.randf()) / count
		var d := Vector3(cos(a), 0, sin(a))
		if wet:
			var s: Bit = put(DROP, at, d * power * chance.randf_range(0.3, 0.9) + way * 0.5 + Vector3(0, power * chance.randf_range(0.5, 1.4), 0), chance.randf_range(14, 24), 0.016, 0.007, Color(dust_color, 0.7))
			s.pull = 0.0045
			s.how = ALONG
			s.long = 2.0
			if i % 3 != 0:
				continue
		var p: Bit = put(DUST, at + d * 0.08, d * power * chance.randf_range(0.5, 1.0) + way + Vector3(0, power * 0.25, 0), chance.randf_range(22, 40), 0.10, 0.28 + power * 3.0, Color(dust_color, 0.20 if wet else 0.42))
		p.drag = 0.90
		p.spin = chance.randf_range(-0.03, 0.03)


## Pieces that fly off a wall or the floor.
func splinters(at: Vector3, away: Vector3, count: int, color: Color) -> void:
	for i in count / (2 if calm else 1):
		var s: Bit = put(SPLINTER, at + _any(0.25), away * chance.randf_range(0.02, 0.07) + _any(0.03) + Vector3(0, chance.randf_range(0.0, 0.07), 0), chance.randf_range(34, 60), chance.randf_range(0.02, 0.055), 0.02, Color(color.lightened(chance.randf() * 0.25), 1.0))
		s.pull = 0.0042
		s.spin = chance.randf_range(-0.4, 0.4)
		s.fade = 0.15
		s.floor_y = 0.03


func ring_on_floor(at: Vector3, big: float, color: Color, life: float = 18.0) -> void:
	var r: Bit = put(RING, Vector3(at.x, 0.03, at.z), Vector3.ZERO, life, big * 0.2, big, Color(color, 0.8))
	r.how = FLAT


## Light runs together at a place: a super begins, a lantern is lit.
func gather(at: Vector3, color: Color, count: int, wide: float) -> void:
	for i in count:
		var d: Vector3 = _any(1.0).normalized()
		var time: float = chance.randf_range(12, 26)
		var s: Bit = put(SPARK, at + d * wide, -d * wide / time, time, 0.016, 0.030, Color(color, 0.9))
		s.how = ALONG
		s.long = 7.0
		s.fade = 0.3


## `amount` steps go by; less than one in a hit pause.
func step(amount: float) -> void:
	var left: Array[Bit] = []
	for b in bits:
		b.age += amount
		if b.age >= b.life:
			continue
		b.at += b.way * amount
		b.way *= 1.0 - (1.0 - b.drag) * amount
		b.way.y -= b.pull * amount
		b.turn += b.spin * amount
		if b.at.y < b.floor_y and b.way.y < 0.0:
			b.at.y = b.floor_y
			b.way = Vector3(b.way.x * 0.6, -b.way.y * 0.35, b.way.z * 0.6)
		left.append(b)
	bits = left
	if _light.visible:
		_light_age += amount
		var k: float = 1.0 - _light_age / _light_life
		_light.visible = k > 0.0
		_light.light_energy = _light_power * maxf(k, 0.0)


## Writes everything into the two meshes. Once per drawn picture.
func show_from(eye: Basis) -> void:
	var glow := PackedFloat32Array()
	var matter := PackedFloat32Array()
	for s in shades:
		_write(matter, Basis(Vector3(s[1], 0, 0), Vector3(0, 0, -s[1]), Vector3(0, 1, 0)), s[0], Color(0.01, 0.01, 0.02, s[2]), SHADE, 0.0, 0.0)
	for b in bits:
		var k: float = b.age / b.life
		var size: float = lerpf(b.from, b.to, 1.0 - (1.0 - k) * (1.0 - k))
		var way: Basis
		match b.how:
			ALONG:
				var x: Vector3 = b.way.normalized() if b.way.length_squared() > 1e-9 else eye.x
				var y: Vector3 = eye.z.cross(x).normalized()
				way = Basis(x * size * b.long, y * size, eye.z)
			FLAT:
				way = Basis(Vector3(size, 0, 0), Vector3(0, 0, -size), Vector3.UP)
			FIXED:
				way = Basis(b.basis.x * size, b.basis.y * size, b.basis.z)
			_:
				var c: float = cos(b.turn) * size
				var s: float = sin(b.turn) * size
				way = Basis(eye.x * c + eye.y * s, eye.y * c - eye.x * s, eye.z)
		var paint := Color(b.color, b.color.a * pow(1.0 - k, b.fade))
		_write(matter if b.shape in [DUST, DROP, SPLINTER] else glow, way, b.at, paint, b.shape, b.number, k)
	_send(_glow.multimesh, glow)
	_send(_matter.multimesh, matter)


static func _write(out: PackedFloat32Array, way: Basis, at: Vector3, c: Color, shape: int, number: float, k: float) -> void:
	out.append_array([way.x.x, way.y.x, way.z.x, at.x, way.x.y, way.y.y, way.z.y, at.y, way.x.z, way.y.z, way.z.z, at.z, c.r, c.g, c.b, c.a, shape, number, k, 0.0])


static func _send(many: MultiMesh, numbers: PackedFloat32Array) -> void:
	@warning_ignore("integer_division")
	var count: int = mini(numbers.size() / 20, MOST)
	many.visible_instance_count = count
	if count > 0:
		numbers.resize(MOST * 20)
		many.buffer = numbers
