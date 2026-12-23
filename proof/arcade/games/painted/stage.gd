class_name PaintedStage
extends Node3D
## The boat shed at the end of the day: planks, timbers, a hull on trestles, a hanging sail, and behind the open gate the harbour in the haze.
## One warm light from the front with a shadow, a painted back, cards of lit dust. dress(paint) gives the people the same light.

const LIGHT := {
	"paint_shade": Color("555c80"), "paint_sky": Color("7f8ba6"), "paint_ground": Color("9a5f4c"),
	"paint_rim": Color("ffc890"), "paint_rim_from": Vector3(-0.45, 0.42, 0.79), "paint_rim_much": 1.25, "paint_key": 0.76,
}
## The shed stands in the dark: its timbers take little of the light, their edges a little of the evening.
const DIM := {"paint_shade": Color("3c4460"), "paint_sky": Color("465068"), "paint_ground": Color("5a4440"), "paint_rim_much": 0.9, "paint_key": 0.20}
const HOME := "res://games/painted/made/"
var sun: DirectionalLight3D
var floor_paint: ShaderMaterial
var _wood: ShaderMaterial


static func dress(paint: RigPaint) -> void:
	for id: String in LIGHT:
		paint.put(id, LIGHT[id])


## The last layer over the whole picture: small patches of one colour, edges a little broken, the corners darker.
static func varnish() -> CanvasLayer:
	var layer := CanvasLayer.new()
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://kit/rig/paint/paint_screen.gdshader")
	r.material = m
	layer.add_child(r)
	return layer


func _init() -> void:
	name = "Stage"
	var world := WorldEnvironment.new()
	var e := Environment.new()
	world.environment = e
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("2a3338")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_energy = 0.0
	add_child(world)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-42, 164, 0)
	sun.light_color = Color("ffe6c4")
	sun.light_energy = 1.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 12.0
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.8
	add_child(sun)
	_wood = _paint("wood", {"tint": Color(0.80, 0.90, 1.02)})
	_ground()
	_back()
	_shed()
	_boat()
	_things()
	_air()
	_lamps()


func _paint(picture: String, more: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://kit/rig/paint/paint_prop.gdshader")
	m.set_shader_parameter("colour", RigFlesh._picture(HOME + picture + ".webp"))
	for id: String in LIGHT:
		m.set_shader_parameter(id, LIGHT[id])
	if picture != "ground":
		for id: String in DIM:
			m.set_shader_parameter(id, DIM[id])
	else:
		m.set_shader_parameter("paint_rim_much", 0.0)
	m.set_shader_parameter("air", Color("b08f78"))
	for id: String in more:
		m.set_shader_parameter(id, more[id])
	return m


func _put(mesh: Mesh, m: Material, at: Transform3D = Transform3D.IDENTITY, shadow: bool = false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.transform = at
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


func _ground() -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(26, 17)
	p.subdivide_width = 1
	floor_paint = _paint("ground", {"ground": true, "times": Vector2(0.2, 0.2), "air_much": 0.75, "air_from": Vector2(5.0, 16.0), "pool": Vector4(0, 0.3, 0.7, 3.7)})
	var st := SurfaceTool.new()
	st.create_from(p, 0)
	_put(_white(p), floor_paint, Transform3D(Basis.IDENTITY, Vector3(0, 0, 2.0)))


## A net with "open to light" = 1 everywhere.
func _white(mesh: PrimitiveMesh) -> ArrayMesh:
	var a := mesh.get_mesh_arrays()
	var c := PackedColorArray()
	c.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	c.fill(Color.WHITE)
	a[Mesh.ARRAY_COLOR] = c
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


func _back() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(26, 13)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = RigFlesh._picture(HOME + "back.webp")
	m.albedo_color = Color(0.86, 0.86, 0.88)
	_put(q, m, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 5.5, 14.0)))


## A timber from a to b, a little crooked, darker toward its ends.
func _timber(st: SurfaceTool, a: Vector3, b: Vector3, thick: float, r: RandomNumberGenerator, dark: float = 1.0) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3(0.31, 0.2, 0.9)).normalized()
	if absf(d.y) > 0.8:
		u = Vector3(1, 0, 0)
	u = (u - d * u.dot(d)).normalized()
	var v := d.cross(u)
	var n := 5
	var long := a.distance_to(b)
	var u0 := r.randf()
	var rows: Array = []
	for i in n:
		var t := float(i) / (n - 1)
		var c := a.lerp(b, t) + (u * r.randf_range(-1, 1) + v * r.randf_range(-1, 1)) * thick * 0.10
		var w := thick * 0.5 * r.randf_range(0.93, 1.07)
		rows.append([c + (u + v) * w, c + (-u + v) * w, c + (-u - v) * w, c + (u - v) * w, u0 + long * t * 0.5])
	for i in n - 1:
		for k in 4:
			var q := (k + 1) % 4
			var normal: Vector3 = ((rows[i][k] - a.lerp(b, float(i) / (n - 1))) + (rows[i][q] - a.lerp(b, float(i) / (n - 1)))).normalized()
			var p: Array = [rows[i][k], rows[i + 1][k], rows[i + 1][q], rows[i][q]]
			var uv: Array = [Vector2(k * 0.25, rows[i][4]), Vector2(k * 0.25, rows[i + 1][4]), Vector2(k * 0.25 + 0.25, rows[i + 1][4]), Vector2(k * 0.25 + 0.25, rows[i][4])]
			var order := [0, 1, 2, 0, 2, 3]
			if ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).dot(normal) > 0.0:
				order = [0, 2, 1, 0, 3, 2]
			for j: int in order:
				st.set_normal(normal)
				st.set_color(Color(dark, dark, dark))
				st.set_uv(uv[j])
				st.add_vertex(p[j])


func _shed() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := 6.2
	for side: float in [-1.0, 1.0]:
		_timber(st, Vector3(side * 4.1, 0, z), Vector3(side * 4.1, 5.0, z), 0.34, r, 0.8)
		_timber(st, Vector3(side * 4.1, 3.0, z - 0.02), Vector3(side * 2.7, 4.35, z - 0.02), 0.20, r, 0.8)
		_timber(st, Vector3(side * 5.2, 0, 1.6), Vector3(side * 5.2, 5.0, 1.6), 0.36, r, 0.8)
		for k in 15:                                    # the wall beside the gate, here and there a gap
			var x := side * (4.42 + k * 0.36)
			if (k * 7 + int(side)) % 11 == 3:
				continue
			_timber(st, Vector3(x, 0, z + 0.25), Vector3(x + r.randf_range(-0.04, 0.04), r.randf_range(4.8, 5.0), z + 0.25), 0.33, r, 0.55)
	_timber(st, Vector3(-9.5, 4.55, z), Vector3(9.5, 4.55, z), 0.36, r, 0.8)
	for k in 12:                                        # boards above the gate
		_timber(st, Vector3(-9.0, 4.85 + k * 0.3, z + 0.2), Vector3(9.0, 4.85 + k * 0.3 + r.randf_range(-0.03, 0.03), z + 0.2), 0.30, r, 0.45)
	_timber(st, Vector3(-4.3, 0.06, z + 0.1), Vector3(4.3, 0.06, z + 0.1), 0.22, r, 0.7)      # the sill
	for zz: float in [0.6, 3.6]:
		_timber(st, Vector3(-8, 4.25, zz), Vector3(8, 4.25, zz), 0.34, r, 0.6)
	_put(st.commit(), _wood)


## A small hull on trestles, seen half from the front: ribs of planks bent over four frames.
func _boat() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var long := 4.6
	var n := 14
	var m := 9
	var p := func(i: int, j: int) -> Vector3:
		var t := float(i) / n * 2.0 - 1.0
		var s := float(j) / m
		var wide := 0.78 * pow(maxf(1.0 - absf(t) ** 2.2, 0.0), 0.75) + 0.01
		var high := 0.95 + 0.42 * t * t
		var a := s * PI * 0.5
		return Vector3(t * long * 0.5 * (1.0 - 0.10 * (1.0 - s)), high * (1.0 - cos(a) ** 1.4) + 0.12 * t * t, wide * sin(a) ** 0.62)
	for side: float in [-1.0, 1.0]:
		for i in n:
			for j in m:
				var q: Array = [p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1)]
				for k in 4:
					q[k] = (q[k] as Vector3) * Vector3(1, 1, side)
				var normal: Vector3 = -((q[1] - q[0]) as Vector3).cross(q[3] - q[0]).normalized() * side
				var order := [0, 1, 2, 0, 2, 3] if side < 0.0 else [0, 2, 1, 0, 3, 2]
				for k: int in order:
					st.set_normal(normal)
					var d := 0.55 + 0.45 * float(j) / m
					st.set_color(Color(d, d, d))
					st.set_uv(Vector2((j + (1.0 if k >= 2 else 0.0)) * 0.25, (i + (1.0 if k == 1 or k == 2 else 0.0)) * 0.17 + j * 0.37))
					st.add_vertex(q[k])
	var hull := _put(st.commit(), _paint("wood", {"tint": Color(1.25, 1.0, 0.86)}), Transform3D(Basis(Vector3.UP, -0.55), Vector3(4.6, 0.62, 3.9)), false)
	hull.material_override.set_shader_parameter("air_from", Vector2(4.0, 20.0))
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [-1.35, 1.35]:
		var c := hull.transform * Vector3(x, 0, 0)
		c.y = 0
		var across := hull.transform.basis * Vector3(0, 0, 1)
		_timber(wood, c - across * 0.75 + Vector3(0, 0.72, 0), c + across * 0.75 + Vector3(0, 0.72, 0), 0.15, r, 0.7)
		for s: float in [-0.6, 0.6]:
			_timber(wood, c + across * (s - 0.14), c + across * s + Vector3(0, 0.70, 0), 0.11, r, 0.6)
			_timber(wood, c + across * (s + 0.14), c + across * s + Vector3(0, 0.70, 0), 0.11, r, 0.6)
	_put(wood.commit(), _wood)


func _things() -> void:
	# a sail hung up to dry: a sheet with deep folds
	var n := 26
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := func(i: int, j: int) -> Vector3:
		var x := float(i) / n
		var y := float(j) / 8.0
		var sag := 0.35 * sin(PI * x)
		return Vector3((x - 0.5) * 3.0 * (1.0 - 0.10 * y), -y * 2.7 - sag * (1.0 - y * 0.5), (0.05 + 0.16 * y) * sin(x * 24.0 + 1.5 * sin(x * 7.0) + y))
	for i in n:
		for j in 8:
			var a: Vector3 = p.call(i, j); var b: Vector3 = p.call(i + 1, j); var c: Vector3 = p.call(i + 1, j + 1); var d: Vector3 = p.call(i, j + 1)
			var normal := (d - a).cross(b - a).normalized()
			for k: Array in [[a, 0, 0], [b, 1, 0], [c, 1, 1], [a, 0, 0], [c, 1, 1], [d, 0, 1]]:
				st.set_normal(normal if normal.z < 0.0 else -normal)
				st.set_color(Color.WHITE)
				st.set_uv(Vector2((i + k[1]) / float(n), (j + k[2]) / 8.0))
				st.add_vertex(k[0])
	st.generate_normals()
	var sail := _paint("cloth", {"tint": Color(0.66, 0.60, 0.60), "glow": 0.22})
	_put(st.commit(), sail, Transform3D(Basis(Vector3.UP, 0.25), Vector3(-4.35, 4.2, 4.9)))
	# barrels and a chest
	var barrel := SurfaceTool.new()
	barrel.begin(Mesh.PRIMITIVE_TRIANGLES)
	for at: Array in [[Vector3(-3.35, 0, 2.7), 0.36, 0.95], [Vector3(-4.05, 0, 2.2), 0.34, 0.90], [Vector3(-3.9, 0, 3.35), 0.36, 0.95]]:
		_barrel(barrel, at[0], at[1], at[2])
	_put(barrel.commit(), _paint("wood", {"tint": Color(1.05, 0.86, 0.72)}))


func _barrel(st: SurfaceTool, at: Vector3, wide: float, high: float) -> void:
	var rows := [[0.0, 0.80], [0.12, 0.89], [0.13, 0.94], [0.20, 0.95], [0.21, 0.92], [0.5, 1.0], [0.79, 0.92], [0.80, 0.95], [0.87, 0.94], [0.88, 0.89], [1.0, 0.80], [0.97, 0.72], [0.97, 0.0]]
	var n := 16
	for i in rows.size() - 1:
		for k in n:
			var a := TAU * k / n
			var b := TAU * (k + 1) / n
			var pt := func(r: Array, t: float) -> Vector3: return at + Vector3(sin(t) * wide * r[1], high * r[0], cos(t) * wide * r[1])
			var q: Array = [pt.call(rows[i], a), pt.call(rows[i + 1], a), pt.call(rows[i + 1], b), pt.call(rows[i], b)]
			var normal := ((q[1] - q[0]) as Vector3).cross(q[2] - q[0])
			if normal.length() < 0.00001:
				normal = ((q[2] - q[0]) as Vector3).cross(q[3] - q[0])
			var hoop: bool = i in [2, 7]
			var d := 0.30 if hoop else 0.55 + 0.45 * float(rows[i][0])
			for j: int in [0, 2, 1, 0, 3, 2]:
				st.set_normal(-normal.normalized() if -normal.dot(((q[0] + q[2]) * 0.5 as Vector3) - at - Vector3(0, high * 0.45, 0)) > 0.0 else normal.normalized())
				st.set_color(Color(d, d, d))
				st.set_uv(Vector2((k + (1.0 if j >= 2 else 0.0)) * 0.125, (rows[i + (1 if j == 1 or j == 2 else 0)][0] as float) * 0.45 + k * 0.13))
				st.add_vertex(q[j])


func _air() -> void:
	var shader: Shader = load("res://kit/rig/paint/paint_air.gdshader")
	for c: Array in [[Vector3(-0.8, 1.9, 5.6), Vector2(9.5, 6.5), 0.22, 0.0, Color("ffb57a")], [Vector3(-0.8, 1.2, 2.6), Vector2(6.0, 3.2), 0.07, 0.0, Color("ffc79a")],
			[Vector3(-1.5, 2.6, 3.2), Vector2(2.2, 6.0), 0.11, 1.0, Color("ffd9a8")], [Vector3(2.0, 2.7, 2.2), Vector2(1.5, 6.0), 0.07, 1.0, Color("ffd9a8")]]:
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("colour", c[4])
		m.set_shader_parameter("much", c[2])
		m.set_shader_parameter("shaft", c[3])
		var q := QuadMesh.new()
		q.size = c[1]
		_put(q, m, Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3(0, 0, 1), 0.30 * c[3]), c[0]))


## Two ship's lamps that are lit already: a warm spot on each dark side of the picture.
func _lamps() -> void:
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_color = Color("ffd27a")
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var bulb := SphereMesh.new()
	bulb.radius = 0.085
	bulb.height = 0.21
	bulb.radial_segments = 8
	bulb.rings = 4
	var halo: Shader = load("res://kit/rig/paint/paint_air.gdshader")
	for at: Vector3 in [Vector3(-4.62, 2.05, 3.3), Vector3(3.55, 2.75, 5.7)]:
		_put(bulb, glass, Transform3D(Basis.IDENTITY, at))
		_timber(body, at + Vector3(-0.13, 0.15, 0), at + Vector3(0.13, 0.15, 0), 0.10, r, 0.35)
		_timber(body, at + Vector3(-0.11, -0.14, 0), at + Vector3(0.11, -0.14, 0), 0.07, r, 0.35)
		for x: float in [-0.10, 0.10]:
			_timber(body, at + Vector3(x, -0.12, -0.04), at + Vector3(x, 0.14, -0.04), 0.025, r, 0.35)
		_timber(body, at + Vector3(0, 0.2, 0), Vector3(at.x, 4.6, at.z), 0.022, r, 0.3)
		for size: Array in [[2.6, 0.30], [0.75, 0.55]]:
			var m := ShaderMaterial.new()
			m.shader = halo
			m.set_shader_parameter("colour", Color("ff9a45"))
			m.set_shader_parameter("much", size[1])
			m.set_shader_parameter("shaft", 0.0)
			var q := QuadMesh.new()
			q.size = Vector2(size[0], size[0])
			_put(q, m, Transform3D(Basis(Vector3.UP, PI), at + Vector3(0, 0, -0.08)))
	_put(body.commit(), _wood)


## Where feet stand the ground is darker: call it every frame with the bodies.
func ground_under(bodies: Array) -> void:
	var out := PackedVector4Array()
	for b: RigBody3 in bodies:
		for id: String in ["ankle_l", "ankle_r"]:
			var p: Vector3 = b.joint(id)
			out.append(Vector4(p.x, p.z, 0.26, clampf(1.0 - (p.y - 0.10) * 3.0, 0.0, 0.85)))
		var h: Vector3 = b.joint("hips")
		out.append(Vector4(h.x, h.z, 0.75, 0.45))
	while out.size() < 9:
		out.append(Vector4.ZERO)
	floor_paint.set_shader_parameter("feet", out)
