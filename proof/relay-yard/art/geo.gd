class_name Geo
extends RefCounted
## Collects simple shapes into ONE mesh with vertex colours, so a whole prop is one draw call and
## one material. Units: metres. Origin at the feet / base of the prop, -Z is forward.

var verts: PackedVector3Array = []
var normals: PackedVector3Array = []
var colors: PackedColorArray = []
var facet: bool = false        # true = every face flat (low-poly look)
var jitter: float = 0.05       # how much each face's brightness varies (hand-made feel)
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(p_facet: bool = false, p_seed: int = 7) -> void:
	facet = p_facet
	rng.seed = p_seed


func vary(c: Color) -> Color:
	var k := 1.0 + rng.randf_range(-jitter, jitter)
	return Color(c.r * k, c.g * k, c.b * k)


## One triangle. The winding is fixed so that it faces along `out`.
func tri(a: Vector3, b: Vector3, c: Vector3, out: Vector3, color: Color, smooth: Array = []) -> void:
	var n := (a - c).cross(a - b).normalized()
	if n == Vector3.ZERO:
		return
	var points: Array = [a, b, c]
	var ns: Array = smooth if not smooth.is_empty() and not facet else [n, n, n]
	if n.dot(out) < 0.0:
		points = [a, c, b]
		ns = [ns[0], ns[2], ns[1]] if ns == smooth else [-n, -n, -n]
	for i in 3:
		verts.append(points[i])
		normals.append(ns[i])
		colors.append(color)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, color: Color) -> void:
	tri(a, b, c, out, color)
	tri(a, c, d, out, color)


## A box. `taper` shrinks the top (1 = straight).
func box(at: Transform3D, size: Vector3, color: Color, taper: float = 1.0) -> void:
	var h := size * 0.5
	var p: Array[Vector3] = []
	for y: float in [-1.0, 1.0]:
		var k := taper if y > 0.0 else 1.0
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append(at * Vector3(c.x * h.x * k, y * h.y, c.y * h.z * k))
	for f: Array in [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		var mid := (p[f[0]] + p[f[1]] + p[f[2]] + p[f[3]]) * 0.25
		quad(p[f[0]], p[f[1]], p[f[2]], p[f[3]], mid - at.origin, vary(color))


## A turned shape. `profile` = points (radius, height) from bottom to top. `bend` moves each point:
## a function (position in the shape's own space) -> position, for rocks, folds and lean.
func lathe(at: Transform3D, profile: Array, sides: int, color: Variant, bend: Callable = Callable()) -> void:
	var rows := profile.size()
	var grid: Array = []
	for i in rows:
		var row: PackedVector3Array = []
		for s in sides + 1:
			var a := TAU * float(s % sides) / sides
			var q := Vector3(cos(a) * profile[i].x, profile[i].y, sin(a) * profile[i].x)
			row.append(at * (bend.call(q) if bend.is_valid() else q))
		grid.append(row)
	var ns: Array = []
	for i in rows:   # smooth normals from the neighbours in the grid
		var row: PackedVector3Array = []
		for s in sides + 1:
			var k := s % sides
			var du: Vector3 = grid[i][(k + 1) % sides] - grid[i][(k + sides - 1) % sides]
			var dv: Vector3 = grid[mini(i + 1, rows - 1)][k] - grid[maxi(i - 1, 0)][k]
			var n := dv.cross(du).normalized()
			if n == Vector3.ZERO:
				n = at.basis.y.normalized() * (1.0 if i > rows / 2 else -1.0)
			row.append(n)
		ns.append(row)
	for i in rows - 1:
		var c: Color = color[mini(i, color.size() - 1)] if color is Array else color
		for s in sides:
			var out: Vector3 = ns[i][s] + ns[i + 1][s + 1] + ns[i][s + 1] + ns[i + 1][s]
			var tint := vary(c)
			tri(grid[i][s], grid[i + 1][s], grid[i + 1][s + 1], out, tint, [ns[i][s], ns[i + 1][s], ns[i + 1][s + 1]])
			tri(grid[i][s], grid[i + 1][s + 1], grid[i][s + 1], out, tint, [ns[i][s], ns[i + 1][s + 1], ns[i][s + 1]])


## A ball or egg.
func ball(at: Transform3D, radius: Vector3, color: Color, sides: int = 12, bend: Callable = Callable()) -> void:
	var profile: Array = []
	var rows := maxi(4, sides / 2)
	for i in rows + 1:
		var a := PI * float(i) / rows - PI * 0.5
		profile.append(Vector2(cos(a), sin(a)))
	lathe(at * Transform3D(Basis.from_scale(radius), Vector3.ZERO), profile, sides, color, bend)


## A straight limb or stick between two points.
func stick(from: Vector3, to: Vector3, r0: float, r1: float, color: Color, sides: int = 8) -> void:
	var up := (to - from).normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
	var length := from.distance_to(to)
	lathe(Transform3D(Basis(side, up, side.cross(up)), from),
		[Vector2(0, 0), Vector2(r0, 0), Vector2(r1, length), Vector2(0, length)], sides, color)


func triangles() -> int:
	return verts.size() / 3


func mesh() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## Makes a MeshInstance3D from what was collected.
func node(parent: Node3D, material: Material, node_name: String, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = node_name
	m.mesh = mesh()
	m.material_override = material
	m.position = pos
	parent.add_child(m)
	return m
