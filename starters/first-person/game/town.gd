class_name GameTown
extends Node3D
## Builds the town of GameData.TOWN: houses with ledges, shutters and awnings, boxes, ground, the letters of the two places. It also knows the ways: path(from, to).

const T: float = GameData.TILE

var ways := AStarGrid2D.new()
var cells: Dictionary = {}              # sign -> cells, Vector2i(x, z)
var _tools: Dictionary = {}             # surface -> SurfaceTool


static func at(x: int, z: int) -> String:
	return "#" if z < 0 or z >= GameData.TOWN.size() or x < 0 or x >= GameData.TOWN[0].length() else GameData.TOWN[z][x]


static func height(x: int, z: int) -> float:
	match at(x, z):
		"#": return GameData.HOUSE[absi((x / 4) * 7 + (z / 3) * 13 + (x / 4) * (z / 3)) % GameData.HOUSE.size()]
		"c": return GameData.LOW
		"C": return GameData.HIGH
	return 0.0


static func middle(cell: Vector2i) -> Vector3:
	return Vector3((cell.x + 0.5) * T, 0, (cell.y + 0.5) * T)


static func cell_of(place: Vector3) -> Vector2i:
	return Vector2i(floori(place.x / T), floori(place.z / T))


static func site(place: Vector3) -> String:
	var c := cell_of(place)
	return at(c.x, c.y) if at(c.x, c.y) in ["a", "b"] else ""


func _ready() -> void:
	ways.region = Rect2i(0, 0, GameData.TOWN[0].length(), GameData.TOWN.size())
	ways.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	ways.update()
	for z in GameData.TOWN.size():
		for x in GameData.TOWN[z].length():
			var sign := at(x, z)
			cells[sign] = cells.get(sign, []) + [Vector2i(x, z)]
			ways.set_point_solid(Vector2i(x, z), sign in "#cC")
	for what: String in ["plaster", "paving", "sand", "crate", "wood", "trim", "red", "blue", "dark"]:
		_tools[what] = SurfaceTool.new()
		_tools[what].begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in GameData.TOWN.size():
		for x in GameData.TOWN[z].length():
			_cell(x, z)
	var mesh := ArrayMesh.new()
	for what: String in _tools:
		var before := mesh.get_surface_count()
		_tools[what].generate_tangents()
		_tools[what].commit(mesh)
		if mesh.get_surface_count() > before:
			mesh.surface_set_material(before, stuff(what))
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	add_child(shown)
	_walls()
	for sign: String in ["a", "b"]:
		_letter(sign)


## Points from here to there, over the middles of the tiles; those one can leave out are left out.
func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var a := _free(cell_of(from))
	for c in ways.get_id_path(a, _free(cell_of(to))):
		out.append(middle(c))
	if out.size() > 1:
		out.remove_at(0)
	return out


func _free(c: Vector2i) -> Vector2i:
	c = c.clamp(Vector2i.ZERO, ways.region.size - Vector2i.ONE)
	if not ways.is_point_solid(c):
		return c
	for far in range(1, 4):
		for dz in range(-far, far + 1):
			for dx in range(-far, far + 1):
				var n := c + Vector2i(dx, dz)
				if ways.region.has_point(n) and not ways.is_point_solid(n):
					return n
	return c


static func stuff(what: String) -> Material:
	var flat := {"trim": Color("#c9a877"), "red": Color("#a8402c"), "blue": Color("#2f6f86"), "dark": Color("#2a2420")}
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	if flat.has(what):
		m.albedo_color = flat[what]
		m.roughness = 0.86
		return m
	m.albedo_texture = load("res://art/%s_colour.jpg" % what)
	m.normal_enabled = true
	m.normal_texture = load("res://art/%s_relief.jpg" % what)
	var three: Texture2D = load("res://art/%s_stuff.jpg" % what)
	m.ao_enabled = true
	m.ao_texture = three
	m.roughness_texture = three
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 1.0
	m.metallic_texture = three
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## A face with four corners; uv in metres of its picture, shades: how much light each corner gets.
func _face(what: String, p: Array, uv: Array, shades: Array) -> void:
	var t: SurfaceTool = _tools[what]
	t.set_normal((p[2] - p[0]).cross(p[1] - p[0]).normalized())
	for i: int in [0, 1, 2, 0, 2, 3]:
		t.set_uv(uv[i])
		t.set_color(Color(shades[i], shades[i], shades[i]))
		t.add_vertex(p[i])


func _box(what: String, middle_: Vector3, size: Vector3, wide: float = 2.0) -> void:
	var h := size * 0.5
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			var u := Vector3.UP.cross(n) if axis != 1 else Vector3(side, 0, 0)
			var v := n.cross(u)
			var a := middle_ + n * h
			var du := u * (absf(u.x) * h.x + absf(u.y) * h.y + absf(u.z) * h.z)
			var dv := v * (absf(v.x) * h.x + absf(v.y) * h.y + absf(v.z) * h.z)
			var s := Vector2(du.length(), dv.length()) * 2.0 / wide
			_face(what, [a - du + dv, a + du + dv, a + du - dv, a - du - dv], [Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)], [1.0, 1.0, 0.8, 0.8])


func _cell(x: int, z: int) -> void:
	var h := height(x, z)
	var sign := at(x, z)
	var o := Vector3(x * T, h, z * T)
	var what := "crate" if sign in "cC" else "trim" if sign == "#" else "paving" if sign in "abW" or (x + z * 3) % 11 < 7 and x > 10 and x < 20 else "sand"
	var wide := 3.0 if sign not in "cC" else GameData.LOW
	var light := func(dx: int, dz: int) -> float:                  # the corner lies darker where something high stands beside it
		var n := 0.0
		for k: Vector2i in [Vector2i(dx, 0), Vector2i(0, dz), Vector2i(dx, dz)]:
			n += float(height(x + k.x, z + k.y) > h + 0.5)
		return 1.0 - 0.17 * n
	var m := o + Vector3(T, 0, T) * 0.5
	for q: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:               # four quarters, so that the shade stays in the corners
		var c := m + Vector3(q[0], 0, q[1]) * T * 0.5
		var a := m + Vector3(q[0], 0, 0) * T * 0.5
		var b := m + Vector3(0, 0, q[1]) * T * 0.5
		var pts: Array = [m, a, c, b] if q[0] * q[1] > 0 else [m, b, c, a]
		var edge := func(p: Vector3) -> float: return 1.0 if p == m else light.call(q[0], q[1]) if p == c else 1.0 - 0.10 * float(height(x + (q[0] if p == a else 0), z + (q[1] if p == b else 0)) > h + 0.5)
		_face(what, pts, [Vector2(pts[0].x, pts[0].z) / wide, Vector2(pts[1].x, pts[1].z) / wide, Vector2(pts[2].x, pts[2].z) / wide, Vector2(pts[3].x, pts[3].z) / wide], [edge.call(pts[0]), edge.call(pts[1]), edge.call(pts[2]), edge.call(pts[3])])
	if h == 0.0:
		return
	for side: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var low := height(x + side.x, z + side.y)
		if low >= h:
			continue
		var n := Vector3(side.x, 0, side.y)
		var u := Vector3.UP.cross(n)
		var foot := o + Vector3(T, 0, T) * 0.5 + n * T * 0.5 - Vector3(0, h, 0)
		var a := foot - u * T * 0.5
		var b := foot + u * T * 0.5
		var along := func(p: Vector3) -> float: return p.dot(u.abs())
		var ys: Array[float] = [low, minf(low + 0.7, h), h]
		for i in 2:
			if ys[i + 1] - ys[i] < 0.01:
				continue
			var shade: Array[float] = [1.0 if i == 1 else 0.97, 1.0 if i == 1 else 0.97, 0.97 if i == 1 else 0.66, 0.97 if i == 1 else 0.66]
			var w := 4.4 if sign == "#" else GameData.LOW
			var off := Vector2(fmod((x / 4) * 1.37 + n.x * 0.71, 1.0), fmod((z / 3) * 0.83 + n.z * 0.39, 1.0)) if sign == "#" else Vector2.ZERO      # every house has its own bricks
			_face("plaster" if sign == "#" else "crate", [a + Vector3(0, ys[i + 1], 0), b + Vector3(0, ys[i + 1], 0), b + Vector3(0, ys[i], 0), a + Vector3(0, ys[i], 0)],
				[Vector2(along.call(a), -ys[i + 1]) / w + off, Vector2(along.call(b), -ys[i + 1]) / w + off, Vector2(along.call(b), -ys[i]) / w + off, Vector2(along.call(a), -ys[i]) / w + off], shade)
		if sign == "#":
			_front(x, z, n, u, foot, low, h)


## What hangs on a house: a ledge along its top, shutters, a beam or two, here and there an awning.
func _front(x: int, z: int, n: Vector3, u: Vector3, foot: Vector3, low: float, h: float) -> void:
	var flat := func(along: float, up: float, out: float) -> Vector3: return u.abs() * along + Vector3(0, up, 0) + n.abs() * out
	_box("trim", foot + Vector3(0, h - 0.11, 0) + n * 0.06, flat.call(T, 0.22, 0.30), 3.0)
	if low > 0.0:
		return
	_box("trim", foot + Vector3(0, 0.16, 0) + n * 0.03, flat.call(T, 0.32, 0.12), 3.0)
	var dice := absi(x * 31 + z * 17 + int(n.x) * 5 + int(n.z) * 11) % 9
	if dice in [0, 3, 6]:
		var up := 2.75
		_box("dark", foot + Vector3(0, up, 0) + n * 0.01, flat.call(0.86, 1.10, 0.06))
		_box("wood", foot + Vector3(0, up - 0.62, 0) + n * 0.08, flat.call(1.16, 0.10, 0.22))
		for k: float in [-1.0, 1.0]:
			_box("blue" if dice != 3 else "wood", foot + u * k * 0.66 + Vector3(0, up, 0) + n * 0.05, flat.call(0.44, 1.16, 0.06), 1.0)
	elif dice == 4:
		for k in 3:
			_box("wood", foot + u * (k - 1) * 0.8 + Vector3(0, h - 0.75, 0) + n * 0.25, flat.call(0.13, 0.13, 0.55), 1.0)
	elif dice == 8:
		var top := foot + Vector3(0, 2.75, 0)
		for k in 6:                                                 # stripes of cloth
			var a := top + u * (k - 3) * 0.36
			var b := a + u * 0.36
			var out := n * 1.15 + Vector3(0, -0.45, 0)
			for back in 2:
				var p: Array = [a, b, b + out, a + out] if back == 0 else [b, a, a + out, b + out]
				_face("red" if k % 2 == 0 else "trim", p, [Vector2.ZERO, Vector2.ONE, Vector2.ONE, Vector2.ZERO], [1.0, 1.0, 0.9, 0.9])
		for k: float in [-1.06, 1.06]:
			_box("wood", top + u * k + n * 0.58 + Vector3(0, -0.23, 0), flat.call(0.05, 0.05, 1.2), 1.0)


func _walls() -> void:
	var wall := StaticBody3D.new()
	wall.add_to_group("walls")
	for z in GameData.TOWN.size():
		var x := 0
		while x < GameData.TOWN[z].length():
			var h := height(x, z)
			var to := x + 1
			while to < GameData.TOWN[z].length() and height(to, z) == h:
				to += 1
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3((to - x) * T, h + 2.0, T)
			shape.shape = box
			shape.position = Vector3((x + to) * 0.5 * T, h * 0.5 - 1.0, (z + 0.5) * T)
			wall.add_child(shape)
			x = to
	add_child(wall)


func _letter(sign: String) -> void:
	var all: Array = cells[sign]
	var where := Vector3.ZERO
	for c: Vector2i in all:
		where += middle(c) / all.size()
	for turned: float in [0.0, PI]:
		var l := Label3D.new()
		l.text = sign.to_upper()
		l.font_size = 420
		l.pixel_size = 0.006
		l.outline_size = 0
		l.modulate = Color(0.62, 0.12, 0.07, 0.85)
		l.shaded = true
		l.double_sided = false
		l.position = Vector3(where.x, 0.02, where.z)
		l.rotation = Vector3(-PI / 2.0, turned, 0)
		if turned == 0.0:
			add_child(l)
		else:
			l.free()
