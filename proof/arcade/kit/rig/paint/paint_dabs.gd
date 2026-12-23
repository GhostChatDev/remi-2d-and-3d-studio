class_name PaintDabs
extends MeshInstance3D
## Blows, sweat, dust and splinters as dabs of a brush: all of them are one net and one draw call. step() once for every step of the game.

const MOST := 220

class Dab:
	var at := Vector3.ZERO
	var speed := Vector3.ZERO
	var fall := 0.0
	var drag := 0.92
	var long := 0.2
	var wide := 0.04
	var angle := NAN               ## NAN: along its way
	var grow := 1.0
	var colour := Color.WHITE
	var life := 12
	var age := 0
	var kind := 0
	var thin := 1.0                ## how wide its beginning is against its end

var dabs: Array[Dab] = []
var _net := ImmediateMesh.new()
var _r := RandomNumberGenerator.new()


func _init(picture: String) -> void:
	mesh = _net
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 20, 40))
	var m := ShaderMaterial.new()
	m.shader = load("res://kit/rig/paint/paint_dabs.gdshader")
	m.set_shader_parameter("brush", RigFlesh._picture(picture))
	material_override = m
	_r.seed = 7


func dab(at: Vector3, speed: Vector3, long: float, wide: float, colour: Color, life: int) -> Dab:
	var d := Dab.new()
	d.at = at
	d.speed = speed
	d.long = long
	d.wide = wide
	d.colour = colour
	d.life = life
	d.kind = _r.randi() % 8
	if dabs.size() < MOST:
		dabs.append(d)
	return d


## A blow that lands: a flat star of strokes behind the head that is hit, so that fist and face stand dark and clear before it; then drops that fly on.
## way: where the blow goes. force 0..1
func blow(at: Vector3, way: Vector3, eye: Vector3, force: float) -> void:
	var to_eye := (eye - at).normalized()
	at -= to_eye * 0.24
	var side := way.normalized()
	var up := to_eye.cross(side).normalized()
	side = up.cross(to_eye).normalized()
	var n := int(9 + 7 * force)
	for i in n:
		var a := TAU * (i + _r.randf_range(-0.3, 0.3)) / n
		var d := side * cos(a) + up * sin(a)
		var lean := 0.65 + 0.55 * maxf(cos(a), -0.2)
		var long := (0.20 + 0.30 * force) * _r.randf_range(0.6, 1.25) * lean
		var hot: Color = [Color("fff4d8"), Color("ffd692"), Color("ff9c4e")][i % 3]
		dab(at + d * (0.09 + long * 0.45), d * 0.020 * lean, long, 0.030 + 0.030 * force, hot, 9 + i % 3).drag = 0.80
		dabs[-1].thin = 0.30
	for i in 2:
		var a := _r.randf() * TAU
		var b := dab(at - to_eye * 0.02, Vector3.ZERO, 0.20 + 0.16 * force, 0.10 + 0.07 * force, Color("fff1d2"), 3 + i)
		b.angle = a
	for i in int(8 + 16 * force):
		var d := (side * _r.randf_range(0.3, 1.3) + up * _r.randf_range(-0.35, 0.9) + to_eye * _r.randf_range(-0.4, 0.4))
		var w := dab(at + to_eye * 0.30 + side * 0.10 + d * 0.16, d * _r.randf_range(0.02, 0.055), _r.randf_range(0.035, 0.09), _r.randf_range(0.010, 0.020), Color("e9f2ee") if i % 3 else Color("ffcf9a"), 22 + _r.randi() % 14)
		w.fall = 0.0024
		w.drag = 0.965


## Dust from under a foot.
func dust(at: Vector3, way: Vector3, much: float) -> void:
	for i in int(5 + 8 * much):
		var d := way * _r.randf_range(0.2, 1.0) + Vector3(_r.randf_range(-0.6, 0.6), _r.randf_range(0.1, 0.5), _r.randf_range(-0.5, 0.5))
		var p := dab(at + Vector3(d.x * 0.10, 0.03 + _r.randf() * 0.04, d.z * 0.1), d * 0.012, _r.randf_range(0.08, 0.18), _r.randf_range(0.035, 0.07), Color("c9ae90").lerp(Color("8f8078"), _r.randf()), 24 + _r.randi() % 14)
		p.colour.a = 0.34
		p.drag = 0.93
		p.grow = 1.03
		p.angle = _r.randf_range(-0.5, 0.5)


## An arc that a fast fist leaves behind: call it every step of the active phase with the last and the new place.
func trail(from: Vector3, to: Vector3, colour: Color, wide: float) -> void:
	var d := to - from
	if d.length() < 0.05:
		return
	for i in 3:                                             # three thin strokes, not a ribbon
		var t := dab(from + d * 0.5 + Vector3(0, (i - 1) * wide * 0.55, 0), d * 0.02, d.length() * (1.5 - 0.25 * absf(i - 1)), wide * (0.42 if i == 1 else 0.20), colour, 5 + (1 if i == 1 else 0))
		t.colour.a = 0.42 if i == 1 else 0.30
		t.drag = 0.7
		t.thin = 0.2


func step() -> void:
	for d in dabs:
		d.age += 1
		d.at += d.speed
		d.speed = d.speed * d.drag + Vector3(0, -d.fall, 0)
		d.long *= d.grow
		d.wide *= d.grow
		if d.at.y < 0.02:
			d.at.y = 0.02
			d.speed = Vector3.ZERO
	dabs = dabs.filter(func(d: Dab) -> bool: return d.age < d.life)
	draw()


func draw() -> void:
	_net.clear_surfaces()
	var eye := get_viewport().get_camera_3d() if is_inside_tree() else null
	if dabs.is_empty() or eye == null:
		return
	_net.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for d in dabs:
		var look := (eye.global_position - d.at).normalized()
		var x := eye.global_basis.x
		var y := eye.global_basis.y
		var a: Vector3
		if is_nan(d.angle):
			a = d.speed if d.speed.length() > 0.0005 else x
			a = (a - look * a.dot(look)).normalized()
		else:
			a = x * cos(d.angle) + y * sin(d.angle)
		var b := look.cross(a).normalized()
		var t := float(d.age) / d.life
		var p := a * d.long * 0.5
		var q := b * d.wide * 0.5
		var c := d.colour
		for k: Array in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
			_net.surface_set_color(c)
			_net.surface_set_uv(Vector2(k[0] * 0.5 + 0.5, (d.kind + k[1] * 0.46 + 0.5) / 8.0))
			_net.surface_set_uv2(Vector2(t, 0))
			_net.surface_add_vertex(d.at + p * k[0] + q * k[1] * (d.thin if k[0] < 0 else 1.0))
	_net.surface_end()
