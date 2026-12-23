class_name L1Hit
extends Node3D
## What flies when a blow lands: a flash, sweat in long drops, a breath of dust. Everything is a rule of its age, so a still and a film show the same.
##   hit.show_at(place, way, age_seconds, power)

const DROPS: int = 90
const PUFFS: int = 10
var drops: MultiMesh
var puffs: MultiMesh
var flash: MeshInstance3D
var _mats: Array[ShaderMaterial] = []
var _own: PackedVector3Array = []


func _init(seed_: int = 1) -> void:
	var chance := RandomNumberGenerator.new()
	chance.seed = seed_
	for i in DROPS + PUFFS:
		_own.append(Vector3(chance.randf(), chance.randf(), chance.randf()))
	puffs = _many(PUFFS, 0.0)
	drops = _many(DROPS, 3.0)
	flash = MeshInstance3D.new()
	flash.mesh = QuadMesh.new()
	flash.material_override = _mat(4.0)
	add_child(flash)
	visible = false


func _mat(kind: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://games/look1/l1_air.gdshader")
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("paint", Color.WHITE)
	_mats.append(m)
	return m


func _many(n: int, kind: float) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = n
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.material_override = _mat(kind)
	o.custom_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
	add_child(o)
	return mm


## way: where the blow goes. feet: the place on the ground where dust rises.
func show_at(at: Vector3, way: Vector3, age: float, power: float = 1.0, feet: Vector3 = Vector3.INF) -> void:
	visible = age >= 0.0 and age < 1.6
	if not visible:
		return
	var ahead: Vector3 = way.normalized()
	for i in DROPS:
		var o: Vector3 = _own[i]
		var a: float = o.x * TAU
		var side := Vector3(0, cos(a), sin(a))
		side = (side - ahead * side.dot(ahead)).normalized()
		var fast: float = lerpf(1.2, 6.0, o.y * o.y) * power
		var v: Vector3 = (ahead * lerpf(0.25, 1.0, o.z) + side * lerpf(0.15, 0.85, fposmod(o.z * 7.3, 1.0)) + Vector3.UP * 0.25).normalized() * fast
		var drag: float = 2.2
		var run: float = (1.0 - exp(-age * drag)) / drag
		var p: Vector3 = at + side * 0.05 + v * run + Vector3.DOWN * 4.9 * age * age * 0.9
		var now: Vector3 = v * exp(-age * drag) + Vector3.DOWN * 9.8 * age * 0.9
		var size: float = lerpf(0.0035, 0.011, pow(fposmod(o.x * 13.1, 1.0), 4.0))
		var long: float = clampf(Vector2(now.x, now.y).length() * 0.020, size, 0.11)
		var turn: float = atan2(now.y, now.x)
		var t := Transform3D(Basis(Vector3.BACK, turn) * Basis.from_scale(Vector3(long, size, 1)), p)
		drops.set_instance_transform(i, t)
		var there: float = clampf(1.0 - (age - 0.25 - 0.5 * o.z) * 4.0, 0.0, 1.0) * (1.0 if p.y > 0.0 else 0.0)
		drops.set_instance_color(i, Color(1.0, 0.90, 0.78, 0.92 * there))
		drops.set_instance_custom_data(i, Color(o.x, o.y, o.z))
	for i in PUFFS:
		var o: Vector3 = _own[DROPS + i]
		var ground: bool = feet != Vector3.INF
		var base: Vector3 = feet + Vector3((o.x - 0.5) * 0.7, 0.05, (o.y - 0.5) * 0.3) if ground else at
		var s: float = lerpf(0.22, 0.85, 1.0 - exp(-age * 3.0)) * lerpf(0.7, 1.3, o.z)
		var p: Vector3 = base + Vector3((o.x - 0.5) * age * 1.1, age * 0.16 * (0.4 + o.y), 0.06)
		puffs.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s * 1.5, s * 0.8, 1)), p))
		puffs.set_instance_color(i, Color(0.52, 0.36, 0.25, 0.30 * power * exp(-age * 2.6) * smoothstep(0.0, 0.06, age + 0.02) * (1.0 if ground else 0.0)))
		puffs.set_instance_custom_data(i, Color(o.x, o.y, o.z))
	flash.position = at + Vector3(0, 0, 0.16)
	var f: float = clampf(1.0 - age / 0.10, 0.0, 1.0)
	flash.scale = Vector3.ONE * lerpf(0.75, 0.40, f) * power
	flash.visible = f > 0.0
	(flash.material_override as ShaderMaterial).set_shader_parameter("paint", Color(1.0, 0.88, 0.66, f * 0.75))


func clock(t: float) -> void:
	for m in _mats:
		m.set_shader_parameter("clock", t)
