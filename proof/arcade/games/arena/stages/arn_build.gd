class_name ArnBuild
extends RefCounted
## Many simple solids in one mesh, so a whole wall of a stage is one draw call.
##   var b := ArnBuild.new();  b.box(at, size, color, ArnBuild.BRICK);  side.add_child(b.node(material))
## Every point carries its colour, in UV.x the pattern the shader draws on it, in UV.y how much it shines by itself.

enum { PLAIN, PLANKS, BRICK, SLAB, PLATE, LEAF, WINDOWS, CLOTH }

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var place := Transform3D.IDENTITY      ## put before every solid, to build a group somewhere else


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, pattern: int = PLAIN, glow: float = 0.0) -> void:
	a = place * a
	b = place * b
	c = place * c
	d = place * d
	var n: Vector3 = (c - a).cross(b - a).normalized()
	var mark := Vector2(pattern, glow)
	for p: Vector3 in [a, b, c, a, c, d]:
		_v.append(p)
		_n.append(n)
		_c.append(color)
		_uv.append(mark)


## A block; `edge` cuts its upper and side edges so that light catches them.
func box(at: Vector3, size: Vector3, color: Color, pattern: int = PLAIN, glow: float = 0.0, turn := Basis.IDENTITY, edge: float = 0.0) -> void:
	var h: Vector3 = size * 0.5
	var e: float = minf(edge, minf(h.x, minf(h.y, h.z)) * 0.8)
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var u: int = (axis + 1) % 3
			var w: int = (axis + 2) % 3
			var p: Array[Vector3] = []
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var q := Vector3.ZERO
				q[axis] = h[axis] * side
				q[u] = (h[u] - e) * corner.x
				q[w] = (h[w] - e) * corner.y
				p.append(at + turn * q)
			if side > 0.0:
				quad(p[0], p[3], p[2], p[1], color, pattern, glow)
			else:
				quad(p[0], p[1], p[2], p[3], color, pattern, glow)
	if e <= 0.0:
		return
	var light: Color = color.lightened(0.18)
	for axis in 3:                       # the cut along each of the twelve edges
		var u: int = (axis + 1) % 3
		var w: int = (axis + 2) % 3
		for su: float in [-1.0, 1.0]:
			for sw: float in [-1.0, 1.0]:
				var p: Array[Vector3] = []
				for row: Array in [[-1.0, 0], [1.0, 0], [1.0, 1], [-1.0, 1]]:
					var q := Vector3.ZERO
					q[axis] = (h[axis] - e) * row[0]
					q[u] = (h[u] - (e if row[1] == 1 else 0.0)) * su
					q[w] = (h[w] - (0.0 if row[1] == 1 else e)) * sw
					p.append(at + turn * q)
				if su * sw > 0.0:
					quad(p[0], p[3], p[2], p[1], light, pattern, glow)
				else:
					quad(p[0], p[1], p[2], p[3], light, pattern, glow)


## A round bar or cone between two points.
func bar(from: Vector3, to: Vector3, r0: float, r1: float, sides: int, color: Color, pattern: int = PLAIN, glow: float = 0.0, caps: bool = true) -> void:
	var y: Vector3 = (to - from).normalized()
	var x: Vector3 = y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.FORWARD).normalized()
	var z: Vector3 = x.cross(y)
	var mark := Vector2(pattern, glow)
	for i in sides:
		var a0: float = TAU * i / sides
		var a1: float = TAU * (i + 1) / sides
		var d0: Vector3 = x * cos(a0) + z * sin(a0)
		var d1: Vector3 = x * cos(a1) + z * sin(a1)
		var slope: Vector3 = y * (r0 - r1) / maxf((to - from).length(), 0.001)
		for row: Array in [[from + d0 * r0, d0], [to + d0 * r1, d0], [to + d1 * r1, d1], [from + d0 * r0, d0], [to + d1 * r1, d1], [from + d1 * r0, d1]]:
			_v.append(place * (row[0] as Vector3))
			_n.append((place.basis * ((row[1] as Vector3) + slope)).normalized())
			_c.append(color)
			_uv.append(mark)
		if caps:
			for cap: Array in [[to, r1, y, d1, d0], [from, r0, -y, d0, d1]]:
				if cap[1] > 0.001:
					for p: Vector3 in [cap[0], cap[0] + cap[3] * cap[1], cap[0] + cap[4] * cap[1]]:
						_v.append(place * p)
						_n.append((place.basis * (cap[2] as Vector3)).normalized())
						_c.append(color)
						_uv.append(mark)


func ball(at: Vector3, r: Vector3, color: Color, pattern: int = PLAIN, glow: float = 0.0, sides: int = 10, rings: int = 6, rough: float = 0.0) -> void:
	var mark := Vector2(pattern, glow)
	var points: Array[Vector3] = []
	for i in rings + 1:
		for j in sides:
			var up: float = PI * i / rings
			var round: float = TAU * j / sides
			var d := Vector3(sin(up) * cos(round), cos(up), sin(up) * sin(round))
			var bump: float = 1.0 + rough * sin(d.x * 7.0 + at.x * 3.0) * sin(d.y * 6.0 + at.z * 5.0) * sin(d.z * 8.0 + at.y)
			points.append(d * bump)
	for i in rings:
		for j in sides:
			var a: Vector3 = points[i * sides + j]
			var b: Vector3 = points[i * sides + (j + 1) % sides]
			var c: Vector3 = points[(i + 1) * sides + (j + 1) % sides]
			var d: Vector3 = points[(i + 1) * sides + j]
			for p: Vector3 in ([a, b, c, a, c, d] if i < rings - 1 else [a, b, d]):
				_v.append(place * (at + p * r))
				_n.append((place.basis * (p / r)).normalized())
				_c.append(color)
				_uv.append(mark)


func mesh() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	var out := ArrayMesh.new()
	if not _v.is_empty():
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


func triangles() -> int:
	@warning_ignore("integer_division")
	return _v.size() / 3


func node(material: Material, shadow: bool = true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh()
	m.material_override = material
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
