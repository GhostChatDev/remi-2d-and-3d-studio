class_name WarLand
extends RefCounted
## Makes ground out of a height function: flat-shaded meshes in cells, a collision surface and grass. Used for the island, the cave
## floor and (upside down) the cave roof.

const STEP: float = 1.5              ## metres between two points
const CELL: int = 20                 ## squares along the side of one mesh

const SAND := Color(0.74, 0.67, 0.55, 0.10)
const GRASS := Color(0.42, 0.50, 0.30, 0.8)
const GRASS_HIGH := Color(0.40, 0.42, 0.30, 0.6)
const EARTH := Color(0.50, 0.44, 0.34, 0.5)
const CLIFF := Color(0.46, 0.45, 0.47, 0.8)
const CLIFF_LOW := Color(0.30, 0.31, 0.37, 0.4)
const CAVE := Color(0.66, 0.66, 0.70, 0.0)
const CAVE_ROOF := Color(0.56, 0.55, 0.64, 0.0)


static var _grass: ShaderMaterial

## Lines of a trodden path, so that the eye finds the way: x, z points.
const PATHS: Array = [
	[Vector2(0, 38), Vector2(-3, 26), Vector2(0, 10), Vector2(3, -2), Vector2(10, -9), Vector2(10, -23), Vector2(6, -28), Vector2(6, -34)],
	[Vector2(0, 10), Vector2(-12, 8), Vector2(-25, 4)], [Vector2(3, 10), Vector2(16, 9), Vector2(27, 6)],
	[Vector2(6, -26), Vector2(16, -28), Vector2(27, -32)],
	[Vector2(13, -91), Vector2(4, -91), Vector2(-7, -96), Vector2(-7, -110), Vector2(0, -118), Vector2(0, -147)],
	[Vector2(-7, -112), Vector2(-26, -114)], [Vector2(13, -91), Vector2(20, -97), Vector2(20, -126), Vector2(4, -133)],
]


static func on_path(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best: float = INF
	for line: Array in PATHS:
		for i in line.size() - 1:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
	return best


static func paint_isle(x: float, y: float, z: float, up: float) -> Color:
	var n: float = WarIsle.noise(x * 1.7 + 30.0, z * 1.7)
	if up < 0.72:
		return CLIFF_LOW.lerp(CLIFF, clampf(y / 20.0 + n * 0.4 + 0.2, 0.0, 1.0))
	if y < 1.3 + n * 0.5:
		return SAND.darkened(0.25 * (1.0 - smoothstep(-0.4, 0.7, y)))
	var c: Color = GRASS.lerp(EARTH, smoothstep(0.05, 0.45, n)) if y < 14.0 else GRASS_HIGH.lerp(CLIFF, smoothstep(0.0, 0.4, n))
	return EARTH.lightened(0.12).lerp(c, smoothstep(0.8, 1.9, on_path(x, z) + n))


static func paint_cave(x: float, y: float, z: float, up: float) -> Color:
	var n: float = WarIsle.noise(x * 2.0, z * 2.0)
	var c: Color = CAVE.lerp(Color(0.52, 0.70, 0.66, 0.0), smoothstep(0.0, 0.5, n)) if up > 0.7 else CAVE.darkened(0.22)
	return c.lerp(Color(0.70, 0.60, 0.72, 0.0), 0.5 * smoothstep(1.0, 6.0, y))


static func paint_roof(_x: float, y: float, _z: float, _up: float) -> Color:
	return CAVE_ROOF.lerp(Color(0.62, 0.60, 0.74, 0.0), smoothstep(8.0, 0.0, y))


## `area` in metres (x, z). `skip` (x, z of the middle of a square) -> true leaves a hole. Gives back the squares made.
static func build(parent: Node3D, solids: StaticBody3D, area: Rect2, height: Callable, paint: Callable, skip: Callable, roof: bool, far: float) -> int:
	var nx: int = ceili(area.size.x / STEP)
	var nz: int = ceili(area.size.y / STEP)
	var points: Array[PackedVector3Array] = []
	for j in nz + 1:
		var row := PackedVector3Array()
		row.resize(nx + 1)
		for i in nx + 1:
			var x: float = area.position.x + i * STEP
			var z: float = area.position.y + j * STEP
			row[i] = Vector3(x, height.call(x, z), z)
		points.append(row)
	var made: int = 0
	for cz in ceili(float(nz) / CELL):
		for cx in ceili(float(nx) / CELL):
			var b := WarBuild.Batch.new()
			var faces := PackedVector3Array()
			for j in range(cz * CELL, mini((cz + 1) * CELL, nz)):
				for i in range(cx * CELL, mini((cx + 1) * CELL, nx)):
					if skip.call(area.position.x + (i + 0.5) * STEP, area.position.y + (j + 0.5) * STEP):
						continue
					made += 1
					var p: Array[Vector3] = [points[j][i], points[j][i + 1], points[j + 1][i + 1], points[j + 1][i]]
					var order: Array = [0, 1, 2, 0, 2, 3] if (i + j) % 2 == 0 else [1, 2, 3, 1, 3, 0]
					for t in [0, 3]:
						var a: Vector3 = p[order[t]]
						var c: Vector3 = p[order[t + (1 if not roof else 2)]]
						var d: Vector3 = p[order[t + (2 if not roof else 1)]]
						var n: Vector3 = (d - a).cross(c - a).normalized()
						var mid: Vector3 = (a + c + d) / 3.0
						var col: Color = paint.call(mid.x, mid.y, mid.z, absf(n.y))
						for v: Vector3 in [a, c, d]:
							b.verts.append(v)
							b.normals.append(n)
							b.colors.append(col)
							b.uv.append(Vector2.ZERO)
							faces.append(v)
			if faces.is_empty():
				continue
			WarBuild.mesh_node(b, parent, far)
			var form := ConcavePolygonShape3D.new()
			form.backface_collision = true
			form.set_faces(faces)
			var s := CollisionShape3D.new()
			s.shape = form
			solids.add_child(s)
	return made


## Tufts of three blades, thousands of them, one draw call for each cell of 24 m. `ask` (x, z) -> [height of the ground, how thick 0..1, colour].
static func grass(parent: Node3D, area: Rect2, ask: Callable, per_cell: int, far: float, seed_by: int) -> Array[MultiMeshInstance3D]:
	const SIDE: float = 24.0
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_by
	var mesh: ArrayMesh = _tuft()
	var out: Array[MultiMeshInstance3D] = []
	for cz in ceili(area.size.y / SIDE):
		for cx in ceili(area.size.x / SIDE):
			var spots: Array[Transform3D] = []
			var colors: Array[Color] = []
			var corner := Vector2(area.position.x + cx * SIDE, area.position.y + cz * SIDE)
			for i in per_cell:
				var x: float = corner.x + rng.randf() * SIDE
				var z: float = corner.y + rng.randf() * SIDE
				var a: Array = ask.call(x, z)
				if rng.randf() >= float(a[1]):
					continue
				var big: float = rng.randf_range(0.7, 1.35) * (0.6 + 0.4 * float(a[1]))
				spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(big, big * rng.randf_range(0.8, 1.3), big)), Vector3(x, a[0], z)))
				colors.append((a[2] as Color).lightened(rng.randf() * 0.15))
			if spots.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = mesh
			mm.instance_count = spots.size()
			for i in spots.size():
				mm.set_instance_transform(i, spots[i])
				mm.set_instance_color(i, colors[i])
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_end = far
			node.visibility_range_end_margin = 6.0
			parent.add_child(node)
			out.append(node)
	return out


static func _tuft() -> ArrayMesh:
	var b := WarBuild.Batch.new()
	for i in 5:
		var a: float = TAU * i / 5.0 + 0.4 * i
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x) * 0.045
		var foot: Vector3 = out * 0.05
		for v: Vector3 in [foot - side, foot + out * (0.14 + 0.05 * (i % 3)) + Vector3(0, 0.42 + 0.09 * (i % 2), 0), foot + side]:
			b.verts.append(v)
			b.normals.append(Vector3.UP)
			b.colors.append(Color.WHITE)
			b.uv.append(Vector2(0, clampf(v.y * 2.2, 0.0, 1.0)))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = b.verts
	arr[Mesh.ARRAY_NORMAL] = b.normals
	arr[Mesh.ARRAY_COLOR] = b.colors
	arr[Mesh.ARRAY_TEX_UV] = b.uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, grass_material())
	return m


## One material for all grass: the game tells it where the hero is and how hard the wind blows.
static func grass_material() -> ShaderMaterial:
	if _grass == null:
		_grass = ShaderMaterial.new()
		_grass.shader = preload("res://games/warden/shaders/war_grass.gdshader")
	return _grass
