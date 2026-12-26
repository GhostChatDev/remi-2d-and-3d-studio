class_name RoomYard
extends RefCounted
## The yard: walls, an arch, pillars, steps, a tree, a lamp. Everything that stands still becomes ONE mesh, so it costs one draw call and one more in the shadow.

const HALF: float = 11.0             ## metres from the middle to the wall
const STONE := Color("9a958c")
const DARK := Color("6f6d72")
const MOSS := Color("7c8f58")
const WOOD := Color("7d5a3c")
const LEAF := Color("c9803a")
const FLAME := Color("ffc566")

var _tool := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()


static func build() -> MeshInstance3D:
	var y := RoomYard.new()
	y._rng.seed = 5
	y._tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	y._floor()
	y._walls()
	y._things()
	y._tool.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = y._tool.commit()
	var stuff := ShaderMaterial.new()
	stuff.shader = preload("res://stone.gdshader")
	m.material_override = stuff
	return m


## A block, `at` is the middle of its foot. The foot is darker than the head.
func block(at: Vector3, size: Vector3, color: Color, yaw: float = 0.0, glow: float = 0.0, top: float = 1.0) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var tone: Color = color.lightened(_rng.randf() * 0.10) if _rng.randf() < 0.5 else color.darkened(_rng.randf() * 0.12)
	var p: Array[Vector3] = []
	for up: float in [0.0, 1.0]:
		var k: float = top if up > 0.0 else 1.0
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append(at + turn * Vector3(c.x * size.x * 0.5 * k, up * size.y, c.y * size.z * 0.5 * k))
	var low: Color = tone.darkened(0.25 if size.y > 0.8 else 0.08)
	for i in 4:
		var n: int = (i + 1) % 4
		_quad(p[i], p[i + 4], p[n + 4], p[n], low, tone, glow)
	_quad(p[4], p[7], p[6], p[5], tone.lightened(0.08), tone.lightened(0.08), glow)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, low: Color, high: Color, glow: float) -> void:
	_tool.set_smooth_group(-1)
	for k: int in [0, 2, 1, 0, 3, 2]:         # seen from its front the corners run clockwise
		_tool.set_color([low, high, high, low][k])
		_tool.set_uv(Vector2(glow, 0))
		_tool.add_vertex([a, b, c, d][k])


func _floor() -> void:
	for x in range(-8, 8):
		for z in range(-8, 8):
			var at := Vector3(x + 0.5, 0, z + 0.5) * 1.5
			var green: bool = at.length() > 8.0 and _rng.randf() < 0.6
			block(at + Vector3(0, -0.3, 0), Vector3(1.47, 0.3 - _rng.randf() * 0.03, 1.47), MOSS if green else STONE.darkened(0.12))
	block(Vector3(0, -0.9, 0), Vector3(60, 0.55, 60), MOSS.darkened(0.2))


func _walls() -> void:
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		for i in 15:
			var x: float = (i - 7) * 1.55
			if side == 0 and absf(x) < 2.0:
				continue                                    # here stands the arch
			for row in 3:
				if row == 2 and _rng.randf() < 0.45:
					continue
				block(turn * Vector3(x + (0.4 if row == 1 else 0.0), row * 0.95, -HALF), Vector3(1.5, 0.93, 0.9), STONE if row < 2 else DARK, rad_to_deg(side * PI * 0.5) + _rng.randf_range(-2, 2))
	for s: float in [-1.0, 1.0]:
		for row in 5:
			block(Vector3(s * 2.1, row * 0.9, -HALF), Vector3(1.1, 0.88, 1.2), STONE.lightened(0.05))
	for i in 9:                                             # the arch itself
		var a: float = PI * (i + 0.5) / 9.0
		block(Vector3(cos(a) * 2.1, 4.5 + sin(a) * 1.5 - 0.3, -HALF), Vector3(0.85, 0.75, 1.1), STONE.lightened(0.10))


func _things() -> void:
	for i in 8:                                             # a ring of pillars, some of them broken
		var a: float = TAU * (i + 0.5) / 8.0
		var at := Vector3(cos(a), 0, sin(a)) * 7.6
		block(at, Vector3(1.3, 0.35, 1.3), DARK, rad_to_deg(-a))
		for row in ([5, 2, 5, 4, 1, 5, 3, 5][i] as int):
			block(at + Vector3(0, 0.35 + row * 0.8, 0), Vector3(0.85, 0.78, 0.85), STONE.lightened(0.06), rad_to_deg(-a) + _rng.randf_range(-4, 4))
	for i in 4:                                             # steps to the gate
		block(Vector3(0, 0, -HALF + 3.0 - i * 0.6), Vector3(4.2, 0.16 * (i + 1), 0.6), STONE)
	for i in 5:                                             # a tree with leaves the colour of autumn
		block(Vector3(8.6 + i * 0.05, i * 0.8, 8.2), Vector3(0.6 - i * 0.07, 0.82, 0.6 - i * 0.07), WOOD, i * 17.0)
	for i in 40:
		var d := Vector3(_rng.randfn(), _rng.randfn() * 0.6, _rng.randfn()).limit_length(1.9)
		block(Vector3(8.8, 4.4, 8.2) + d, Vector3.ONE * _rng.randf_range(0.6, 1.1), LEAF if i % 3 else LEAF.lightened(0.2), _rng.randf() * 90.0, 0.0, 0.6)
	for i in 60:                                            # stones and tufts
		var a: float = _rng.randf() * TAU
		block(Vector3(cos(a), 0, sin(a)) * _rng.randf_range(8.4, 10.2), Vector3(0.12, _rng.randf_range(0.2, 0.5), 0.12), MOSS.lightened(0.15), _rng.randf() * 90.0, 0.0, 0.2)
	block(Vector3(-3.4, 0, -7.2), Vector3(0.2, 2.2, 0.2), WOOD)      # the lamp
	block(Vector3(-3.4, 2.2, -7.2), Vector3(0.42, 0.5, 0.42), FLAME, 0.0, 2.5)
