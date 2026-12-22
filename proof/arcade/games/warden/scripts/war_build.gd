class_name WarBuild
extends RefCounted
## Builds the ruins: bevelled blocks, pillars, rocks, trees and glowing plants go into one mesh per cell of 28 m, so a hundred
## blocks cost one draw call. Every solid thing also gets a simple collision shape. Colour is in the corners, light comes from the shader.

const CELL: float = 28.0             ## metres; one mesh each, hidden as a whole when far away
const VEIL: float = 1.1              ## metres; what is smaller and not solid may stand before the camera
const SHADER: Shader = preload("res://games/warden/shaders/war_stone.gdshader")

class Batch:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()       ## x = own light, y = masonry lines 0..1


static var _material: ShaderMaterial

var batches: Dictionary[Vector3i, Batch] = {}
var solids: StaticBody3D
var veils: StaticBody3D              ## roofs, tree tops, mushroom caps: nobody walks into them, only the camera must not look through them
var rng := RandomNumberGenerator.new()
var glow: float = 0.0                ## for the next faces
var lines: float = 0.0
var pieces: int = 0                  ## how many things were put in, to compare with the draw calls
var _batch: Batch


func _init(a_solids: StaticBody3D, a_seed: int = 7) -> void:
	solids = a_solids
	if solids != null:
		veils = StaticBody3D.new()
		veils.collision_layer = WarWorld.LAYER_SIGHT
		veils.collision_mask = 0
		solids.add_sibling(veils)
	rng.seed = a_seed


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material


func _open(at: Vector3) -> void:
	var key := Vector3i(floori(at.x / CELL), 0 if at.y < 14.0 else 1, floori(at.z / CELL))
	if not batches.has(key):
		batches[key] = Batch.new()
	_batch = batches[key]
	pieces += 1


## One flat triangle; its front is the side from which a, b, c run clockwise.
func tri(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	var n: Vector3 = (c - a).cross(b - a).normalized()
	for v: Vector3 in [a, b, c]:
		_batch.verts.append(v)
		_batch.normals.append(n)
		_batch.uv.append(Vector2(glow, lines))
	_batch.colors.append(ca)
	_batch.colors.append(cb)
	_batch.colors.append(cc)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, low: Color, high: Color) -> void:
	tri(a, b, c, low, high, high)
	tri(a, c, d, low, high, low)


func shape(form: Shape3D, at: Transform3D, body: StaticBody3D = solids) -> void:
	var s := CollisionShape3D.new()
	s.shape = form
	s.transform = at
	body.add_child(s)


## A block with broken edges. `at` is its middle, `size` its full size. The foot is darker than the head, as if light were caught there.
func box(at: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY, solid: bool = true, bevel: float = 0.07) -> void:
	_open(at)
	var h: Vector3 = size * 0.5
	var e: float = minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.45)
	var tone: Color = color.lightened(rng.randf() * 0.06) if rng.randf() < 0.5 else color.darkened(rng.randf() * 0.10)
	var low: Color = tone.darkened(0.26 if size.y > 0.8 else 0.10)
	low.a = color.a
	var rim: Color = tone.lightened(0.16)
	rim.a = color.a
	var corner := func(s: Vector3, axis: int) -> Vector3:
		var p := Vector3(s.x * (h.x - e), s.y * (h.y - e), s.z * (h.z - e))
		p[axis] = s[axis] * h[axis]
		return at + turn * p
	for axis in 3:
		var u: int = (axis + 1) % 3
		var v: int = (axis + 2) % 3
		for s: float in [-1.0, 1.0]:
			var q: Array[Vector3] = []
			for c: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
				var k := Vector3.ZERO
				k[axis] = s
				k[u] = c.x * s
				k[v] = c.y
				q.append(k)
			var p: Array[Vector3] = []
			var tint: Array[Color] = []
			for k: Vector3 in q:
				p.append(corner.call(k, axis))
				tint.append(low if k.y < 0.0 else tone)
			tri(p[0], p[1], p[2], tint[0], tint[1], tint[2])
			tri(p[0], p[2], p[3], tint[0], tint[2], tint[3])
		# the four edges along this axis
		for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
			var a := Vector3.ZERO
			a[u] = s.x
			a[v] = s.y
			a[axis] = -1.0
			var b: Vector3 = a
			b[axis] = 1.0
			var tone_e: Color = rim if a.y >= 0.0 and b.y > -0.5 else low
			var w: Array[Vector3] = [corner.call(a, u), corner.call(b, u), corner.call(b, v), corner.call(a, v)]
			if s.x * s.y < 0.0:
				w.reverse()
			quad(w[0], w[1], w[2], w[3], tone_e, tone_e)
	for i in 8:
		var s := Vector3(-1.0 if i & 1 else 1.0, -1.0 if i & 2 else 1.0, -1.0 if i & 4 else 1.0)
		var t: Color = rim if s.y > 0.0 else low
		if s.x * s.y * s.z > 0.0:
			tri(corner.call(s, 0), corner.call(s, 2), corner.call(s, 1), t, t, t)
		else:
			tri(corner.call(s, 0), corner.call(s, 1), corner.call(s, 2), t, t, t)
	var veil: bool = veils != null and int(size.x > VEIL) + int(size.y > VEIL) + int(size.z > VEIL) >= 2
	if solid or veil:
		var form := BoxShape3D.new()
		form.size = size
		shape(form, Transform3D(turn, at), solids if solid else veils)


## A block turned about the upright axis, `yaw` in degrees; `at` is the middle of its foot.
func block(at: Vector3, size: Vector3, color: Color, yaw: float = 0.0, solid: bool = true) -> void:
	box(at + Vector3(0, size.y * 0.5, 0), size, color, Basis(Vector3.UP, deg_to_rad(yaw)), solid)


## A pillar, a trunk, a cone: rings of `sides` corners. `rings` are [height above the foot, radius].
func turned(at: Vector3, rings: Array, sides: int, color: Color, solid: bool = true, lean := Vector3.ZERO, light_top: float = 0.1) -> void:
	_open(at)
	var high: float = rings[rings.size() - 1][0]
	var turn_by: float = rng.randf() * TAU
	for n in rings.size():
		var r: Array = rings[n]
		var mid: Vector3 = at + Vector3(0, r[0], 0) + lean * pow(maxf(r[0], 0.0) / maxf(high, 0.01), 1.5)
		var last: bool = n == rings.size() - 1
		for i in sides:
			var a: float = turn_by + TAU * i / sides
			var b: float = turn_by + TAU * (i + 1) / sides
			var da := Vector3(cos(a), 0, sin(a))
			var db := Vector3(cos(b), 0, sin(b))
			var ca: Color = color.darkened(0.28 * (1.0 - float(r[0]) / maxf(high, 0.01)))
			ca.a = color.a
			if last:
				if r[1] > 0.02:
					var top: Color = color.lightened(light_top)
					top.a = color.a
					tri(mid, mid + da * r[1], mid + db * r[1], top, top, top)
			else:
				var up: Array = rings[n + 1]
				var mid2: Vector3 = at + Vector3(0, up[0], 0) + lean * pow(maxf(up[0], 0.0) / maxf(high, 0.01), 1.5)
				var cb: Color = color.darkened(0.28 * (1.0 - float(up[0]) / maxf(high, 0.01)))
				cb.a = color.a
				quad(mid + db * r[1], mid2 + db * up[1], mid2 + da * up[1], mid + da * r[1], ca, cb)
	if solid:
		var form := CylinderShape3D.new()
		form.radius = float(rings[0][1]) * 0.94
		form.height = high
		shape(form, Transform3D(Basis.IDENTITY, at + Vector3(0, high * 0.5, 0)))
	elif veils != null:
		var most: float = 0.0
		for r: Array in rings:
			most = maxf(most, r[1])
		if most * 2.0 > VEIL:
			var points := PackedVector3Array()
			for r: Array in rings:
				for i in 7:
					points.append(Vector3(cos(TAU * i / 7.0) * r[1], r[0], sin(TAU * i / 7.0) * r[1]) + lean * float(r[0]) / maxf(high, 0.01))
			var form := ConvexPolygonShape3D.new()
			form.points = points
			shape(form, Transform3D(Basis.IDENTITY, at), veils)


## A boulder: a ball pushed in and out, with flat faces.
func rock(at: Vector3, size: Vector3, color: Color, solid: bool = true) -> void:
	_open(at)
	const ROWS: int = 4
	const SIDES: int = 7
	var points: Array[Vector3] = []
	var off: float = rng.randf() * TAU
	for n in ROWS + 1:
		var v: float = PI * n / ROWS
		for i in SIDES:
			var a: float = off + TAU * (i + 0.5 * (n % 2)) / SIDES
			var push: float = 1.0 if n == 0 or n == ROWS else rng.randf_range(0.78, 1.14)
			points.append(at + Vector3(cos(a) * sin(v) * push, -cos(v), sin(a) * sin(v) * push) * size * 0.5)
	for n in ROWS:
		var c0: Color = color.darkened(0.30 * (1.0 - float(n) / ROWS))
		var c1: Color = color.darkened(0.30 * (1.0 - float(n + 1) / ROWS)).lightened(0.05)
		c0.a = color.a
		c1.a = color.a
		for i in SIDES:
			var j: int = (i + 1) % SIDES
			var p: Array[Vector3] = [points[n * SIDES + i], points[(n + 1) * SIDES + i], points[(n + 1) * SIDES + j], points[n * SIDES + j]]
			if n < ROWS - 1:
				tri(p[0], p[2], p[1], c0, c1, c1)
			if n > 0:
				tri(p[0], p[3], p[2], c0, c0, c1)
	if solid:
		var form := ConvexPolygonShape3D.new()
		form.points = PackedVector3Array(points)
		shape(form, Transform3D.IDENTITY)


## Steps to look at, a slope to walk on: nobody stumbles on a corner of 25 cm.
func stairs(from: Vector3, to: Vector3, width: float, color: Color) -> void:
	var flat := Vector3(to.x - from.x, 0, to.z - from.z)
	var rise: float = to.y - from.y
	var count: int = maxi(1, roundi(absf(rise) / 0.26))
	var turn := Basis.looking_at(flat.normalized())
	var deep: float = flat.length() / count
	for i in count:
		var y: float = from.y + rise * (i + 1) / count
		var at: Vector3 = from + flat * ((i + 0.5) / count)
		var tall: float = 0.9
		box(Vector3(at.x, y - tall * 0.5, at.z), Vector3(width, tall, deep + 0.06), color, turn, false, 0.04)
	var form := BoxShape3D.new()
	var way: Vector3 = to - from
	form.size = Vector3(width, 0.5, way.length())
	var tilt := Basis.looking_at(way.normalized())
	shape(form, Transform3D(tilt, (from + to) * 0.5 - tilt.y * 0.25 + Vector3(0, 0.06, 0)))


## A round arch between two posts. `at` is the floor in the middle, `yaw` degrees.
func arch(at: Vector3, wide: float, high: float, thick: float, color: Color, yaw: float = 0.0, broken: bool = false) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	for s: float in [-1.0, 1.0]:
		var tall: float = high - wide * 0.35
		var y: float = 0.0
		while y < tall - 0.05:
			var part: float = minf(rng.randf_range(0.6, 0.95), tall - y)
			box(at + turn * Vector3(s * (wide * 0.5 + thick * 0.5), y + part * 0.5, 0), Vector3(thick * rng.randf_range(0.96, 1.06), part, thick * rng.randf_range(0.98, 1.08)), color, turn)
			y += part
	const STONES: int = 7
	for i in STONES:
		if broken and i > 3:
			break
		var a: float = PI * (i + 0.5) / STONES
		var r: float = wide * 0.5 + thick * 0.45
		var p := Vector3(-cos(a) * r, high - wide * 0.35 + sin(a) * r * 0.75, 0)
		box(at + turn * p, Vector3(PI * r / STONES * 0.98, thick * 0.85, thick), color, turn * Basis(Vector3.BACK, PI * 0.5 - a), true)


## A wall of courses of stone with a broken top. `a` and `b` are the floor at its ends.
func wall(a: Vector3, b: Vector3, high: float, thick: float, color: Color, broken: float = 0.35) -> void:
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var long: float = flat.length()
	var yaw: float = atan2(-flat.z, flat.x)
	var turn := Basis(Vector3.UP, yaw)
	var count: int = maxi(1, roundi(long / 2.2))
	for i in count:
		var at: Vector3 = a.lerp(b, (i + 0.5) / count)
		var tall: float = high * (1.0 - rng.randf() * broken)
		var size := Vector3(long / count, tall + 0.6, thick * rng.randf_range(0.94, 1.06))
		lines = 1.0
		box(at + Vector3(0, tall * 0.5 - 0.3, 0), size, color, turn)
		lines = 0.0
		if broken < 0.1 or rng.randf() < 0.45:
			box(at + turn * Vector3(rng.randf_range(-0.4, 0.4), tall + 0.12, 0), Vector3(rng.randf_range(0.6, 1.2), 0.3, thick * 1.12), color.lightened(0.05), turn, false)


## Ends the building: one mesh for each cell that has something in it.
func finish(parent: Node3D, far: float) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for key: Vector3i in batches:
		out.append(WarBuild.mesh_node(batches[key], parent, far))
	return out


static func mesh_node(b: Batch, parent: Node3D, far: float) -> MeshInstance3D:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = b.verts
	a[Mesh.ARRAY_NORMAL] = b.normals
	a[Mesh.ARRAY_COLOR] = b.colors
	a[Mesh.ARRAY_TEX_UV] = b.uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var node := MeshInstance3D.new()
	node.mesh = m
	node.material_override = material()
	node.visibility_range_end = far
	node.visibility_range_end_margin = 4.0
	parent.add_child(node)
	return node
