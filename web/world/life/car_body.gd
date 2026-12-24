extends RefCounted
## One kind of car for CityTraffic: its three bodies, its measures, its surfaces. Without a file it is a plain car made here.
## The shader turns and steers the wheels, so a whole car is one thing to draw. For that every corner of the shape must know
## whether it belongs to a wheel: worked out once while loading, from the places of the axles.

## Our own four from look/make/car.py. half_long, half_wide, axles before and behind the middle, wheel_high = its radius, wheel_wide. All metres.
const OWN: Dictionary = {
	"sedan": {"half_long": 2.36, "half_wide": 0.915, "front_axle": 1.42, "back_axle": 1.38, "wheel_high": 0.325, "wheel_wide": 0.21, "lamp_high": 0.63, "tail_high": 0.82},
	"wagon": {"half_long": 2.38, "half_wide": 0.935, "front_axle": 1.44, "back_axle": 1.36, "wheel_high": 0.365, "wheel_wide": 0.235, "lamp_high": 0.80, "tail_high": 0.95},
	"van": {"half_long": 2.48, "half_wide": 0.95, "front_axle": 1.62, "back_axle": 1.46, "wheel_high": 0.345, "wheel_wide": 0.22, "lamp_high": 0.80, "tail_high": 0.95}}

var half_long: float
var half_wide: float
var front_axle: float
var back_axle: float
var wheel_high: float
var wheel_wide: float
var lamp_high: float
var tail_high: float
var share: float = 1.0
var paint: int = -1
var triangles: Dictionary = {}

var _file: String
var _meshes: Dictionary = {}
var _paint: ShaderMaterial
var _pane: ShaderMaterial
static var signs: Texture2D            ## the picture with the number plates (look/make/signs.py), if the game has it
static var dirt: Texture2DArray        ## the stack of surfaces (look/make/layers.py), if the game has it


func _init(kind: String, file: String, wheels: Dictionary) -> void:
	_file = file
	var d: Dictionary = OWN.get({"cab": "sedan", "plain": "sedan"}.get(kind, kind), OWN["sedan"]).duplicate()
	d.merge(wheels, true)
	for k: String in d:
		set(k, d[k])


## what: "near", "away", "far", "near glass", "away glass"
func mesh(what: String) -> Mesh:
	if _meshes.is_empty():
		_load()
	return _meshes.get(what)


func paint_for(what: String) -> ShaderMaterial:
	var home := (get_script() as Script).resource_path.get_base_dir()
	if what.ends_with("glass"):
		if _pane == null:
			_pane = ShaderMaterial.new()
			_pane.shader = load(home + "/pane.gdshader")
		return _pane
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = load(home + "/car.gdshader")
		_paint.set_shader_parameter("axles", Vector4(-front_axle, back_axle, wheel_high, half_wide - wheel_wide / 2.0))
		var paints := PackedVector3Array()
		var list: Array = (load(home + "/city_traffic.gd") as Script).get_script_constant_map()["PAINTS"]
		for c: Color in list:
			var l := c.srgb_to_linear()
			paints.append(Vector3(l.r, l.g, l.b))
		_paint.set_shader_parameter("paints", paints)
		if signs != null:
			_paint.set_shader_parameter("signs", signs)
			_paint.set_shader_parameter("has_signs", true)
		if dirt != null:
			_paint.set_shader_parameter("surf_d", dirt)
	return _paint


func _load() -> void:
	if _file == "" or not ResourceLoader.exists(_file):
		if _file != "":
			push_warning("No car file " + _file + ", a plain car is made instead")
		var m := _plain()
		for what: String in ["near", "away", "far", "shadow"]:
			_meshes[what] = m
		return
	var n: Node3D = (load(_file) as PackedScene).instantiate()
	for o: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in o.mesh.get_surface_count():
			var part := (o.mesh.surface_get_material(i) as Material).resource_name if o.mesh.surface_get_material(i) != null else "body"
			_meshes[String(o.name) + (" glass" if part == "glass" else "")] = _with_wheels(o.mesh.surface_get_arrays(i), part != "glass")
	n.free()
	if _meshes.has("far"):
		_meshes["far"] = _new_wheels(_meshes["far"])
	_meshes["shadow"] = _hull_of(_meshes.get("far", _meshes.values()[0]))
	for k: String in _meshes:
		triangles[k] = (_meshes[k].surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3


## The colour of every corner moves to CUSTOM0, for the colour of a MultiMesh would be mixed into it.
## CUSTOM0.a = 1 if painted in the car's colour, + 2 for a wheel in front on the left, 4 front right, 6 back left, 8 back right.
func _with_wheels(a: Array, body: bool) -> ArrayMesh:
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var own := PackedFloat32Array()
	own.resize(p.size() * 4)
	for i in p.size():
		var code := 0.0
		if body:
			code = 1.0 if c[i].a > 0.5 else 0.0
			if absf(p[i].x) > half_wide - wheel_wide - 0.035:
				var from := Vector2(p[i].z, p[i].y - wheel_high)
				if (from - Vector2(-front_axle, 0)).length() < wheel_high + 0.012:
					code += 2.0 if p[i].x < 0.0 else 4.0
				elif (from - Vector2(back_axle, 0)).length() < wheel_high + 0.012:
					code += 6.0 if p[i].x < 0.0 else 8.0
		else:
			code = c[i].a
		own[i * 4] = c[i].r
		own[i * 4 + 1] = c[i].g
		own[i * 4 + 2] = c[i].b
		own[i * 4 + 3] = code
	if body:                                               # a triangle is a wheel only if all its corners are
		var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var spoiled := {}
		for i in range(0, t.size(), 3):
			var x := int(own[t[i] * 4 + 3]) / 2
			var y := int(own[t[i + 1] * 4 + 3]) / 2
			var z := int(own[t[i + 2] * 4 + 3]) / 2
			if x != y or y != z:
				for k in 3:
					spoiled[t[i + k]] = true
		for v: int in spoiled:
			own[v * 4 + 3] = fmod(own[v * 4 + 3], 2.0)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]:
		out[k] = a[k]
	out[Mesh.ARRAY_CUSTOM0] = own
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


## The plain body has wheels with a few corners only: turning, they would tumble. They make room for round ones.
func _new_wheels(m: ArrayMesh) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var own: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var rows := {"p": a[Mesh.ARRAY_VERTEX], "n": a[Mesh.ARRAY_NORMAL], "uv": a[Mesh.ARRAY_TEX_UV], "uv2": a[Mesh.ARRAY_TEX_UV2], "c": PackedColorArray(), "i": PackedInt32Array()}
	for i in own.size() / 4:
		rows["c"].append(Color(own[i * 4], own[i * 4 + 1], own[i * 4 + 2], fmod(own[i * 4 + 3] + 0.25, 2.0) - 0.25))
	var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in range(0, t.size(), 3):
		if own[t[i] * 4 + 3] < 1.75:
			rows["i"].append_array(PackedInt32Array([t[i], t[i + 1], t[i + 2]]))
	for e: float in [-1.0, 1.0]:
		for z: float in [-front_axle, back_axle]:
			_wheel(rows, Vector3(e * (half_wide - wheel_wide / 2.0), wheel_high, z), e, 10)
	return _done(rows)


## A plain skin round a car, cut into slices: about 130 triangles, enough to throw its shadow.
func _hull_of(m: Mesh) -> ArrayMesh:
	const N: int = 14
	const UNDER_SKIN: float = 0.07                          # metres inside the real skin, or it would throw stripes of shadow on the car itself
	var p: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var t: PackedInt32Array = m.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var top := PackedFloat32Array()
	top.resize(N)
	var low := PackedFloat32Array()
	low.resize(N)
	low.fill(0.5)
	var slice := 2.0 * half_long / (N - 1)
	for i in range(0, t.size(), 3):                          # along every edge, or a long flat roof would have holes
		for k in 3:
			var a := p[t[i + k]]
			var b := p[t[i + (k + 1) % 3]]
			if absf(a.x) > half_wide + 0.02 and absf(b.x) > half_wide + 0.02:
				continue                                     # the outside mirrors
			for q in 7:
				var v := a.lerp(b, q / 6.0)
				var j := clampi(roundi((v.z + half_long) / slice), 0, N - 1)
				if absf(v.x) > 0.45:                         # not the lit sign on a cab: it is narrow, the skin would stand above the roof
					top[j] = maxf(top[j], v.y)
				if absf(v.z + front_axle) > wheel_high and absf(v.z - back_axle) > wheel_high:
					low[j] = minf(low[j], maxf(v.y, 0.12))
	var rows := {"p": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
	var list := []
	for j in N:
		list.append([(-half_long + j * slice) * 0.985, minf(low[j], 0.3), maxf(top[j] - UNDER_SKIN, 0.4), 0.82 if top[j] > 1.15 else 0.97])
	_hull(rows, list, half_wide - UNDER_SKIN, Color(1, 1, 1, 1), Vector2(0.3, 0))
	for e: float in [-1.0, 1.0]:
		for z: float in [-front_axle, back_axle]:
			_block(rows, Vector3(e * (half_wide - wheel_wide / 2.0), wheel_high, z), Vector3(wheel_wide, wheel_high * 2.0, wheel_high * 1.5), Color(0, 0, 0, 0), Vector2(0.9, 0))
	return _done(rows)


# --- a plain car, so that the traffic works without any file -----------------------------------------------------------

func _plain() -> ArrayMesh:
	var rows := {"p": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
	var l := half_long
	var w := half_wide
	var body := Color(1, 1, 1, 1)
	var dark := Color(0.05, 0.06, 0.07, 0)
	# the side seen from the left: height of the lower body along the length, then the cabin
	_hull(rows, [[-l, 0.34, 0.60, 0.80], [-l + 0.12, 0.26, 0.72, 0.94], [-0.95, 0.22, 0.92, 1.0], [1.55, 0.22, 0.98, 1.0], [l - 0.10, 0.28, 0.92, 0.95], [l, 0.36, 0.80, 0.84]], w, body, Vector2(0.28, 0.0))
	_hull(rows, [[-0.98, 0.90, 0.93, 0.94], [-0.30, 0.90, 1.38, 0.74], [0.92, 0.94, 1.38, 0.74], [1.55, 0.94, 0.99, 0.90]], w, dark, Vector2(0.10, 0.0))
	_hull(rows, [[-0.28, 1.36, 1.40, 0.73], [0.90, 1.36, 1.40, 0.73]], w, body, Vector2(0.28, 0.0))
	for e: float in [-1.0, 1.0]:
		_block(rows, Vector3(e * w * 0.62, 0.62, -l + 0.02), Vector3(0.34, 0.13, 0.12), Color(1, 0.96, 0.86, 0), Vector2(0.2, 2.0))
		_block(rows, Vector3(e * w * 0.66, 0.76, l - 0.03), Vector3(0.34, 0.12, 0.12), Color(0.6, 0.03, 0.02, 0), Vector2(0.14, 3.0))
		for z: float in [-front_axle, back_axle]:
			_wheel(rows, Vector3(e * (w - wheel_wide / 2.0), wheel_high, z), e)
	return _done(rows)


func _done(rows: Dictionary) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = rows["p"]
	a[Mesh.ARRAY_NORMAL] = rows["n"]
	a[Mesh.ARRAY_TEX_UV] = rows["uv"]
	a[Mesh.ARRAY_TEX_UV2] = rows["uv2"]
	a[Mesh.ARRAY_COLOR] = rows["c"]
	a[Mesh.ARRAY_INDEX] = rows["i"]
	return _with_wheels(a, true)


func _quad(r: Dictionary, q: Array, c: Color, rough_metal: Vector2) -> void:
	var n: Vector3 = (q[2] - q[0]).cross(q[1] - q[0]).normalized()
	var k: int = r["p"].size()
	for v: Vector3 in q:
		r["p"].append(v)
		r["n"].append(n)
		r["uv"].append(Vector2(-1, clampf(0.55 + v.y * 0.4, 0.0, 1.0)))
		r["uv2"].append(rough_metal)
		r["c"].append(c)
	r["i"].append_array(PackedInt32Array([k, k + 1, k + 2, k, k + 2, k + 3]))


## rows: [z, low, high, share of the width]
func _hull(r: Dictionary, rows: Array, w: float, c: Color, m: Vector2) -> void:
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		var x: float = w * a[3]
		var y: float = w * b[3]
		_quad(r, [Vector3(-x, a[2], a[0]), Vector3(x, a[2], a[0]), Vector3(y, b[2], b[0]), Vector3(-y, b[2], b[0])], c, m)
		_quad(r, [Vector3(x, a[1], a[0]), Vector3(y, b[1], b[0]), Vector3(y, b[2], b[0]), Vector3(x, a[2], a[0])], c, m)
		_quad(r, [Vector3(-y, b[1], b[0]), Vector3(-x, a[1], a[0]), Vector3(-x, a[2], a[0]), Vector3(-y, b[2], b[0])], c, m)
		_quad(r, [Vector3(x, a[1], a[0]), Vector3(-x, a[1], a[0]), Vector3(-y, b[1], b[0]), Vector3(y, b[1], b[0])], Color(0.03, 0.03, 0.03, 0), Vector2(0.9, 0))
	var f: Array = rows[0]
	var z: Array = rows[-1]
	_quad(r, [Vector3(-w * f[3], f[1], f[0]), Vector3(w * f[3], f[1], f[0]), Vector3(w * f[3], f[2], f[0]), Vector3(-w * f[3], f[2], f[0])], c, m)
	_quad(r, [Vector3(w * z[3], z[1], z[0]), Vector3(-w * z[3], z[1], z[0]), Vector3(-w * z[3], z[2], z[0]), Vector3(w * z[3], z[2], z[0])], c, m)


func _block(r: Dictionary, mid: Vector3, size: Vector3, c: Color, m: Vector2) -> void:
	var h := size / 2.0
	for s: float in [-1.0, 1.0]:
		var q := [mid + Vector3(-h.x * s, -h.y, h.z * s), mid + Vector3(h.x * s, -h.y, h.z * s), mid + Vector3(h.x * s, h.y, h.z * s), mid + Vector3(-h.x * s, h.y, h.z * s)]
		q.reverse()
		_quad(r, q, c, m)
		var e := [mid + Vector3(h.x * s, -h.y, h.z * s), mid + Vector3(h.x * s, -h.y, -h.z * s), mid + Vector3(h.x * s, h.y, -h.z * s), mid + Vector3(h.x * s, h.y, h.z * s)]
		e.reverse()
		_quad(r, e, c, m)


func _wheel(r: Dictionary, mid: Vector3, side: float, parts: int = 16) -> void:
	var rubber := Color(0.055, 0.055, 0.058, 0)
	var o := wheel_wide / 2.0 * side
	for i in parts:
		var a := i * TAU / parts
		var b := (i + 1) * TAU / parts
		var p := Vector3(0, cos(a), sin(a)) * wheel_high
		var q := Vector3(0, cos(b), sin(b)) * wheel_high
		var x := Vector3(o, 0, 0)
		var tread := [mid - x + p, mid + x + p, mid + x + q, mid - x + q]
		var wall := [mid + x + p, mid + x + p * 0.68, mid + x + q * 0.68, mid + x + q]
		var rim := [mid + x + p * 0.68, mid + x * 0.8 + p * 0.1, mid + x * 0.8 + q * 0.1, mid + x + q * 0.68]
		if side < 0.0:
			for list: Array in [tread, wall, rim]:
				list.reverse()
		_quad(r, tread, rubber, Vector2(0.92, 0))
		_quad(r, wall, rubber, Vector2(0.92, 0))
		_quad(r, rim, Color(0.6, 0.61, 0.62, 0) if i % 2 == 0 else Color(0.12, 0.12, 0.12, 0), Vector2(0.4, 0.6))
