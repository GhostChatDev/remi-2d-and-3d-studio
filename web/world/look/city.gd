extends Node3D
## Key scene: a street corner of our own city, late afternoon.
var rnd := RandomNumberGenerator.new()
var st: Dictionary = {}
var mt: Dictionary = {}
func noise(n: int, f: float, s: int, o := 4) -> Image:
	var a := FastNoiseLite.new(); a.seed = s; a.frequency = f; a.fractal_octaves = o; return a.get_seamless_image(n, n)
func pic(kind: String, a: Color, b: Color, n := 256) -> Array:
	var im := Image.create_empty(n, n, false, Image.FORMAT_RGB8); var hi := Image.create_empty(n, n, false, Image.FORMAT_L8)
	var big := noise(n, 0.012, hash(kind) % 99); var fine := noise(n, 0.12, 7 + hash(kind) % 99, 3)
	for y in n:
		for x in n:
			var g := big.get_pixel(x, y).r; var f := fine.get_pixel(x, y).r; var v := 0.5; var h := 0.6
			match kind:
				"road":
					v = 0.45 + (f - 0.5) * 0.55 + (g - 0.5) * 0.7; h = f
					var crack := absf(g - 0.52)
					if crack < 0.006: v -= 0.35; h = 0.1
				"walk":
					var e := mini(mini(x % 64, 63 - x % 64), mini(y % 64, 63 - y % 64)); v = 0.62 + (f - 0.5) * 0.35 + (g - 0.5) * 0.6 + 0.10 * fmod((x / 64 * 3 + y / 64 * 5) * 0.37, 1.0); h = 0.7
					if e < 1: v = 0.12; h = 0.1
					if (x * 7919 + y * 104729) % 4999 == 0: v -= 0.4
				"brick":
					var row := y / 8; var bx := posmod(x + (row % 2) * 8, 16); var id := (row * 31 + (x + (row % 2) * 8) / 16 * 17) % 11
					v = 0.42 + id * 0.045 + (f - 0.5) * 0.35 + (g - 0.5) * 0.55; h = 0.8
					if y % 8 == 0 or bx == 0: v = 0.95 - g * 0.4; h = 0.25
				"stone":
					var row := y / 32; var bx := posmod(x + (row % 2) * 32, 64); v = 0.6 + (f - 0.5) * 0.3 + (g - 0.5) * 0.7; h = 0.7
					if y % 32 < 1 or bx < 1: v -= 0.35; h = 0.2
				"plain": v = 0.55 + (f - 0.5) * 0.22 + (g - 0.5) * 0.7; h = 0.5 + f * 0.2
				"shutter": v = 0.4 + 0.35 * absf(sin(y * PI / 8.0)) + (g - 0.5) * 0.4; h = absf(sin(y * PI / 8.0))
			im.set_pixel(x, y, a.lerp(b, clampf(v, 0, 1))); hi.set_pixel(x, y, Color(h, h, h))
	hi.convert(Image.FORMAT_RGBA8); hi.bump_map_to_normal_map(2.5); hi.generate_mipmaps(); im.generate_mipmaps()
	return [ImageTexture.create_from_image(im), ImageTexture.create_from_image(hi)]
func m(id: String, kind := "", a := "808080", b := "808080", per := 0.25, rough := 0.95, metal := 0.0) -> String:
	if not mt.has(id):
		var o := StandardMaterial3D.new(); o.roughness = rough; o.metallic = metal; o.vertex_color_use_as_albedo = true; o.metallic_specular = 0.3
		if kind != "":
			var p := pic(kind, Color(a), Color(b)); o.albedo_texture = p[0]; o.normal_enabled = true; o.normal_texture = p[1]; o.normal_scale = 0.8; o.uv1_triplanar = true; o.uv1_world_triplanar = true; o.uv1_scale = Vector3.ONE * per; o.uv1_triplanar_sharpness = 12; o.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		else: o.albedo_color = Color(a)
		mt[id] = o
	return id
func quad(id: String, p: Array, c: Color, c2 := Color(-1, 0, 0)) -> void:
	if not st.has(id): st[id] = SurfaceTool.new(); st[id].begin(Mesh.PRIMITIVE_TRIANGLES)
	var s: SurfaceTool = st[id]; var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
	for i: int in [0, 1, 2, 0, 2, 3]: s.set_normal(n); s.set_color(c if i < 2 or c2.r < 0 else c2); s.add_vertex(p[i])
func bx(id: String, at: Vector3, size: Vector3, c := Color.WHITE, turn := 0.0, dirt := 0.0) -> void:
	var b := Basis(Vector3.UP, turn); var h := size / 2; var v := func(x: float, y: float, z: float) -> Vector3: return at + b * (Vector3(x, y, z) * h)
	var d := c.darkened(dirt)
	quad(id, [v.call(-1, -1, 1), v.call(-1, 1, 1), v.call(1, 1, 1), v.call(1, -1, 1)], d, c) if dirt == 0.0 else _side(id, [v.call(-1, -1, 1), v.call(-1, 1, 1), v.call(1, 1, 1), v.call(1, -1, 1)], c, d)
	_side(id, [v.call(1, -1, 1), v.call(1, 1, 1), v.call(1, 1, -1), v.call(1, -1, -1)], c, d); _side(id, [v.call(1, -1, -1), v.call(1, 1, -1), v.call(-1, 1, -1), v.call(-1, -1, -1)], c, d); _side(id, [v.call(-1, -1, -1), v.call(-1, 1, -1), v.call(-1, 1, 1), v.call(-1, -1, 1)], c, d)
	quad(id, [v.call(-1, 1, 1), v.call(-1, 1, -1), v.call(1, 1, -1), v.call(1, 1, 1)], c); quad(id, [v.call(-1, -1, -1), v.call(-1, -1, 1), v.call(1, -1, 1), v.call(1, -1, -1)], d)
func _side(id: String, p: Array, top: Color, low: Color) -> void:
	if not st.has(id): st[id] = SurfaceTool.new(); st[id].begin(Mesh.PRIMITIVE_TRIANGLES)
	var s: SurfaceTool = st[id]; var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
	for i: int in [0, 1, 2, 0, 2, 3]: s.set_normal(n); s.set_color(low if i in [0, 3] else top); s.add_vertex(p[i])
## A house front. at: middle of its foot, turn: where it looks (0 = +Z).
func house(at: Vector3, turn: float, w: float, floors: int, deep: float, wall: String, trim: String, shop := "", awn := Color("2a5a7a"), tint := Color.WHITE) -> void:
	var b := Basis(Vector3.UP, turn); var F := 3.3; var g := 4.2; var H := g + F * floors
	var o := func(x: float, y: float, z: float) -> Vector3: return at + b * Vector3(x, y, z)
	bx(wall, o.call(0, H / 2, -deep / 2 - 0.25), Vector3(w, H, deep - 0.5), tint, turn, 0.25)
	var bays := int(w / 2.4); var gap := w / bays
	for i in bays + 1: bx(wall, o.call(-w / 2 + i * gap, g + F * floors / 2, -0.12), Vector3(gap - 1.35 if i > 0 and i < bays else (gap - 1.35), F * floors, 0.3), tint, turn)
	for f in floors + 1: bx(wall, o.call(0, g + f * F - 0.05 + (0.0 if f < floors else 0.1), -0.13), Vector3(w, 1.3 if f > 0 and f < floors else 1.0, 0.3), tint, turn)
	for f in floors:
		for i in bays:
			var x := -w / 2 + (i + 0.5) * gap; var y := g + f * F + 1.55
			bx("glass", o.call(x, y, -0.26), Vector3(1.4, 2.0, 0.06), Color("3c4650").lerp(Color("8a8474"), rnd.randf() * 0.5), turn)
			if rnd.randf() < 0.6: bx("plain", o.call(x, y + 1.0 - 0.35, -0.24), Vector3(1.3, 0.7 + rnd.randf() * 0.2, 0.05), Color("b8a888"), turn)
			bx(trim, o.call(x, y - 0.95, 0.02), Vector3(1.6, 0.14, 0.34), Color.WHITE, turn); bx(trim, o.call(x, y + 1.04, 0.02), Vector3(1.6, 0.22, 0.2), Color.WHITE, turn)
			bx("metal", o.call(x, y, -0.2), Vector3(0.05, 2.0, 0.06), Color("3a332c"), turn); bx("metal", o.call(x, y + 0.02, -0.2), Vector3(1.4, 0.06, 0.06), Color("3a332c"), turn)
			if rnd.randf() < 0.16: bx("plain", o.call(x, y - 0.6, 0.18), Vector3(0.62, 0.42, 0.55), Color("a8a49a"), turn)
	bx(trim, o.call(0, H + 0.25, 0.12), Vector3(w + 0.5, 0.35, 0.8), Color.WHITE, turn); bx(trim, o.call(0, H - 0.05, 0.05), Vector3(w + 0.2, 0.25, 0.5), Color(0.85, 0.85, 0.85), turn); bx(wall, o.call(0, H + 0.75, -0.2), Vector3(w, 0.9, 0.35), tint, turn)
	for i in int(w / 0.9): bx(trim, o.call(-w / 2 + 0.45 + i * 0.9, H + 0.02, 0.22), Vector3(0.18, 0.3, 0.4), Color(0.9, 0.9, 0.9), turn)
	bx(trim, o.call(0, g - 0.42, 0.06), Vector3(w + 0.1, 0.24, 0.42), Color.WHITE, turn)
	var doors := int(w / 3.4)
	for i in doors:
		var x := -w / 2 + (i + 0.5) * w / doors; var ww := w / doors
		bx("glass", o.call(x, 1.75, -0.16), Vector3(ww - 0.5, 2.7, 0.08), Color("2c3238"), turn); bx("metal", o.call(x, 0.25, -0.02), Vector3(ww - 0.4, 0.5, 0.2), Color("3a3630"), turn); bx(wall, o.call(x - ww / 2, 1.9, 0.0), Vector3(0.45, 3.8, 0.35), tint.darkened(0.15), turn, 0.3)
		for k: float in [-0.28, 0.12, 0.34]: bx("metal", o.call(x + ww * k, 1.75, -0.08), Vector3(0.07, 2.7, 0.1), Color("4a4438"), turn)
	bx(wall, o.call(w / 2, 1.9, 0.0), Vector3(0.45, 3.8, 0.35), tint.darkened(0.15), turn, 0.3)
	if shop != "":
		var p := [o.call(-w / 2 + 0.3, 3.25, 0.1), o.call(w / 2 - 0.3, 3.25, 0.1), o.call(w / 2 - 0.3, 2.55, 1.45), o.call(-w / 2 + 0.3, 2.55, 1.45)]
		quad("cloth", [p[3], p[0], p[1], p[2]], awn, awn.lightened(0.1)); quad("cloth", [p[0], p[3], p[2], p[1]], awn.darkened(0.5))
		quad("cloth", [p[3] - Vector3(0, 0.32, 0), p[3], p[2], p[2] - Vector3(0, 0.32, 0)], awn.lightened(0.05))
		bx("plain", o.call(0, 3.72, 0.24), Vector3(w - 0.8, 0.62, 0.12), awn.darkened(0.35), turn)
		var t := Label3D.new(); t.text = shop; t.font_size = 96; t.pixel_size = 0.0052; t.outline_size = 0; t.modulate = Color("f2e6c4"); t.position = o.call(0, 3.72, 0.32); t.rotation.y = turn; t.shaded = true; t.double_sided = false; add_child(t)
func escape(at: Vector3, turn: float, floors: int) -> void:
	var b := Basis(Vector3.UP, turn)
	for f in floors:
		var y := 4.7 + f * 3.3; bx("metal", at + b * Vector3(0, y, 0.55), Vector3(3.4, 0.06, 1.0), Color("2c2824"), turn)
		for e in 9: bx("metal", at + b * Vector3(-1.65 + e * 0.41, y + 0.45, 1.03), Vector3(0.035, 0.9, 0.035), Color("2c2824"), turn)
		bx("metal", at + b * Vector3(0, y + 0.92, 1.03), Vector3(3.4, 0.05, 0.05), Color("2c2824"), turn)
		if f < floors - 1:
			for q in 11: bx("metal", at + b * Vector3(-1.1 + q * 0.2, y + 0.3 * q + 0.15, 0.62), Vector3(0.24, 0.04, 0.5), Color("3a342e"), turn)
func pole(a: Vector3, z: Vector3, r: float, c: Color, id := "metal") -> void:
	var w := (z - a).normalized(); var s := w.cross(Vector3.UP if absf(w.y) < 0.9 else Vector3.RIGHT).normalized(); var u := s.cross(w)
	for i in 6:
		var k := s * cos(i * TAU / 6) * r + u * sin(i * TAU / 6) * r; var l := s * cos((i + 1) * TAU / 6) * r + u * sin((i + 1) * TAU / 6) * r; quad(id, [a + l, z + l, z + k, a + k], c)
func wire(a: Vector3, z: Vector3, sag: float) -> void:
	for i in 10: var t := i / 10.0; var q := (i + 1) / 10.0; pole(a.lerp(z, t) - Vector3(0, sag * 4 * t * (1 - t), 0), a.lerp(z, q) - Vector3(0, sag * 4 * q * (1 - q), 0), 0.016, Color("1c1a18"))
func lights(at: Vector3, turn: float, arm: float) -> void:
	var b := Basis(Vector3.UP, turn); pole(at, at + Vector3(0, 6.6, 0), 0.09, Color("6a6a5e")); pole(at + Vector3(0, 6.45, 0), at + b * Vector3(0, 6.7, arm), 0.055, Color("6a6a5e")); bx("metal", at + Vector3(0, 0.25, 0), Vector3(0.34, 0.5, 0.34), Color("5a5a50"))
	for p: Vector3 in [b * Vector3(0, 6.1, arm - 0.2), Vector3(0, 3.0, 0) + b * Vector3(0.25, 0, 0)]:
		bx("plain", at + p, Vector3(0.30, 0.92, 0.26), Color("2e2f2a"), turn)
		for k in 3:
			var c: Color = [Color("ff4a30"), Color("4a3a18"), Color("183a20")][k]; bx("lamp" if k == 0 else "plain", at + p + b * Vector3(-0.19, 0.3 - k * 0.3, 0), Vector3(0.03, 0.2, 0.2), c, turn); bx("lamp" if k == 0 else "plain", at + p + b * Vector3(0, 0.3 - k * 0.3, 0.18), Vector3(0.2, 0.2, 0.03), c, turn)
## Our own car: rings along its length. [z, low, belt, half width, roof, half roof]
func car(at: Vector3, turn: float, paint: Color, kind := 0) -> void:
	var b := Basis(Vector3.UP, turn); var K: Array = [[-2.3, 0.42, 0.66, 0.74], [-2.2, 0.30, 0.80, 0.84], [-1.5, 0.26, 0.90, 0.90], [-0.85, 0.24, 0.97, 0.92], [0.9, 0.24, 0.99, 0.92], [1.6, 0.26, 0.99, 0.90], [2.15, 0.32, 0.94, 0.86], [2.28, 0.44, 0.78, 0.78]]
	if kind == 1: for k: Array in K: k[2] += 0.16; k[1] += 0.10
	var ring := func(k: Array) -> Array: return [Vector3(-k[3] * 0.90, k[1], k[0]), Vector3(-k[3], lerpf(k[1], k[2], 0.35), k[0]), Vector3(-k[3], lerpf(k[1], k[2], 0.68), k[0]), Vector3(-k[3] * 0.93, k[2] - 0.03, k[0]), Vector3(-k[3] * 0.80, k[2] + 0.015, k[0]), Vector3(k[3] * 0.80, k[2] + 0.015, k[0]), Vector3(k[3] * 0.93, k[2] - 0.03, k[0]), Vector3(k[3], lerpf(k[1], k[2], 0.68), k[0]), Vector3(k[3], lerpf(k[1], k[2], 0.35), k[0]), Vector3(k[3] * 0.90, k[1], k[0])]
	var id := "paint" + paint.to_html(); 
	if not mt.has(id): var q := StandardMaterial3D.new(); q.albedo_color = paint; q.metallic = 0.35; q.roughness = 0.22; q.metallic_specular = 0.7; q.clearcoat_enabled = true; mt[id] = q
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var rows := K.map(func(k: Array) -> Array: return ring.call(k))
	for r in rows.size() - 1: for i in 10: var j := (i + 1) % 10; for v: Vector3 in [rows[r][i], rows[r + 1][j], rows[r][j], rows[r][i], rows[r + 1][i], rows[r + 1][j]]: s.add_vertex(v)
	for e: Array in [[0, 1], [rows.size() - 1, -1]]: for i in range(1, 9): var t: Array = [rows[e[0]][0], rows[e[0]][i], rows[e[0]][i + 1]]; if e[1] < 0: t.reverse(); 
	for e: Array in [[0, false], [rows.size() - 1, true]]:
		for i in range(1, 9):
			var t: Array = [rows[e[0]][0], rows[e[0]][i], rows[e[0]][i + 1]]
			if e[1]: t.reverse()
			for v: Vector3 in t: s.add_vertex(v)
	s.generate_normals(); var o := MeshInstance3D.new(); o.mesh = s.commit(); o.material_override = mt[id]; o.transform = Transform3D(b, at); add_child(o)
	var up := 0.16 if kind == 1 else 0.0; var top := 1.42 + up * 2.4; var belt := 0.98 + up; var back := 1.30 if kind == 0 else 2.05; var bt := 0.72 if kind == 0 else 1.8
	var low := [Vector3(-0.80, belt, -0.95), Vector3(0.80, belt, -0.95), Vector3(0.80, belt, back + 0.25), Vector3(-0.80, belt, back + 0.25)]; var hi := [Vector3(-0.60, top, -0.22), Vector3(0.60, top, -0.22), Vector3(0.60, top, bt), Vector3(-0.60, top, bt)]
	var w := func(v: Vector3) -> Vector3: return at + b * v
	for i in 4: var j := (i + 1) % 4; quad("carglass", [w.call(low[j]), w.call(hi[j]), w.call(hi[i]), w.call(low[i])], Color("14181c"))
	var roof := SurfaceTool.new(); roof.begin(Mesh.PRIMITIVE_TRIANGLES); roof.set_normal(Vector3.UP); var e2: Array = hi.map(func(v: Vector3) -> Vector3: return Vector3(v.x * 1.03, v.y + 0.02, v.z * 1.0 + signf(v.z - 0.3) * 0.05)); for v: Vector3 in [e2[0], e2[2], e2[3], e2[0], e2[1], e2[2]]: roof.add_vertex(v)
	var ro := MeshInstance3D.new(); ro.mesh = roof.commit(); ro.material_override = mt[id]; ro.transform = Transform3D(b, at); (mt[id] as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED; add_child(ro)
	for i in 4: pole(w.call(low[i]), w.call(hi[i]), 0.045, paint.darkened(0.15), "metal")
	for sx: float in [-1, 1]:
		pole(w.call(Vector3(sx * 0.80, belt, 0.42)), w.call(Vector3(sx * 0.61, top, 0.36)), 0.035, Color("101010"))
		bx("lamp", w.call(Vector3(sx * 0.62, 0.80 + up, 2.27)), Vector3(0.34, 0.15, 0.06), Color("d8301c"), turn); bx("plain", w.call(Vector3(sx * 0.60, 0.70 + up, -2.27)), Vector3(0.36, 0.15, 0.08), Color("f4ecd4"), turn)
		bx("metal", w.call(Vector3(sx * 0.98, 1.02 + up, -0.72)), Vector3(0.16, 0.12, 0.1), paint.darkened(0.2), turn)
		for z: float in [-1.42, 1.42]:
			pole(w.call(Vector3(sx * 0.70, 0.33, z)), w.call(Vector3(sx * 0.93, 0.33, z)), 0.40, Color("0a0a0a"), "plain")
			var c := CylinderMesh.new(); c.top_radius = 0.33; c.bottom_radius = 0.33; c.height = 0.22; c.radial_segments = 14; var a := MeshInstance3D.new(); a.mesh = c; a.material_override = mt["tyre"]; a.transform = Transform3D(b * Basis(Vector3.BACK, PI / 2), w.call(Vector3(sx * 0.84, 0.33, z))); add_child(a)
			var d := CylinderMesh.new(); d.top_radius = 0.2; d.bottom_radius = 0.2; d.height = 0.235; d.radial_segments = 10; var n := MeshInstance3D.new(); n.mesh = d; n.material_override = mt["rim"]; n.transform = a.transform; add_child(n)
	bx("plain", w.call(Vector3(0, 0.62 + up, 2.30)), Vector3(0.44, 0.13, 0.03), Color("d8d2b8"), turn); bx("metal", w.call(Vector3(0, 0.42 + up * 0.7, 2.28)), Vector3(1.6, 0.16, 0.14), Color("26262a"), turn); bx("metal", w.call(Vector3(0, 0.42 + up * 0.7, -2.30)), Vector3(1.6, 0.18, 0.14), Color("26262a"), turn); bx("metal", w.call(Vector3(0, 0.66 + up, -2.31)), Vector3(0.72, 0.14, 0.04), Color("18181a"), turn)
	quad("shade", [w.call(Vector3(-1.05, 0.03, 2.45)), w.call(Vector3(-1.05, 0.03, -2.45)), w.call(Vector3(1.05, 0.03, -2.45)), w.call(Vector3(1.05, 0.03, 2.45))], Color(0, 0, 0, 0.55))
func tree(at: Vector3, h: float) -> void:
	pole(at, at + Vector3(0.1, h * 0.55, 0), 0.10, Color("4a3c2e"), "plain")
	for k in 5: pole(at + Vector3(0.05, h * (0.4 + k * 0.05), 0), at + Vector3(cos(k * 2.4) * 1.1, h * (0.68 + k * 0.05), sin(k * 2.4) * 1.1), 0.045, Color("4a3c2e"), "plain")
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 420:
		var d := Vector3(rnd.randfn(), rnd.randfn() * 0.8, rnd.randfn()).normalized(); var p := d * pow(rnd.randf(), 0.45) * Vector3(1.75, 1.5, 1.75) + Vector3(cos(i * 1.0) * 0.4, h * 0.78, sin(i * 1.7) * 0.4); var u := Vector3(rnd.randfn(), rnd.randfn(), rnd.randfn()).normalized() * rnd.randf_range(0.10, 0.22); var v := u.cross(d).normalized() * 0.16
		s.set_normal((d + Vector3.UP * 0.4).normalized()); s.set_color(Color("5c5c22").lerp(Color("c8a840"), clampf(0.45 + d.y * 0.4 + rnd.randf_range(-0.25, 0.25), 0, 1)))
		for q: Vector3 in [p - u, p + v, p + u, p - u, p + u, p - v]: s.add_vertex(q)
	var o := MeshInstance3D.new(); o.mesh = s.commit(); o.material_override = mt["leaf"]; o.position = at; add_child(o)
func _ready() -> void:
	rnd.seed = 5
	m("road", "road", "2c2a28", "6e685e", 0.16, 0.85); m("walk", "walk", "4c463e", "a89c88", 0.17); m("brickr", "brick", "4a2820", "a07058", 0.5); m("brickb", "brick", "3c3630", "8c7c68", 0.5); m("stone", "stone", "6a6050", "c4b698", 0.25); m("plain", "plain", "b0b0b0", "ffffff", 0.3); m("metal", "", "ffffff", "", 1, 0.55, 0.3); m("cloth", "plain", "c0c0c0", "ffffff", 0.6); m("line", "road", "8a8478", "f0e8d4", 0.3)
	m("glass", "", "ffffff", "", 1, 0.08, 0.55); m("carglass", "", "ffffff", "", 1, 0.05, 0.6); m("lamp", "", "ffffff"); mt.lamp.emission_enabled = true; mt.lamp.emission = Color("ff3018"); mt.lamp.emission_energy_multiplier = 1.4; m("tyre", "", "121212"); m("rim", "", "a8a8a8", "", 1, 0.3, 0.8); m("leaf", "", "ffffff"); mt.leaf.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.leaf.backlight_enabled = true; mt.leaf.backlight = Color("6a6020"); m("shade", "", "ffffff"); mt.shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m("far", "", "ffffff"); mt.far.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bx("road", Vector3(0, -0.1, -20), Vector3(140, 0.2, 150))
	# pavements: we stand on the near corner, streets run to -Z and +X
	for c: Array in [[Vector3(-14.5, 0.07, -40), Vector3(15, 0.16, 62)], [Vector3(21.5, 0.07, -40), Vector3(30, 0.16, 62)], [Vector3(-14.5, 0.07, 14), Vector3(15, 0.16, 22)], [Vector3(21.5, 0.07, 14), Vector3(30, 0.16, 22)]]:
		bx("walk", c[0], c[1]); bx("stone", c[0] - Vector3(0, 0.01, 0), c[1] + Vector3(0.36, -0.02, 0.36), Color(0.95, 0.95, 0.95))
	for i in 9: # crossings
		bx("line", Vector3(-6.2 + i * 1.45, 0.012, -6.8), Vector3(0.62, 0.02, 2.8)); bx("line", Vector3(-9.2, 0.012, -7.2 + i * 1.15), Vector3(2.4, 0.02, 0.5)); bx("line", Vector3(-6.2 + i * 1.45, 0.012, 2.0), Vector3(0.62, 0.02, 2.2))
	for i in 9: for s: float in [-0.12, 0.12]: bx("line", Vector3(-0.3 + s * 1.3, 0.012, -13 - i * 5.0), Vector3(0.12, 0.02, 5.0), Color("e8b040"))
	bx("line", Vector3(3.2, 0.012, -10), Vector3(6.0, 0.02, 0.4))
	house(Vector3(13.8, 0.15, -10.5), 0, 13, 3, 12, "brickr", "stone", "CORNER  NOODLES", Color("2a5c74")); house(Vector3(7.2, 0.15, -17.0), -PI / 2, 12.5, 3, 11, "brickr", "stone", "LAUNDRY", Color("7c2c26"))
	house(Vector3(7.0, 0.15, -30.0), -PI / 2, 12, 5, 12, "stone", "stone", "HOTEL MIRA", Color("3c5438"), Color("e8dcc0")); house(Vector3(7.1, 0.15, -43.0), -PI / 2, 13, 4, 12, "brickb", "stone", "RADIO + TV", Color("a07a2a")); house(Vector3(27, 0.15, -10.8), 0, 13, 6, 14, "stone", "stone", "SAVINGS", Color("333c50"), Color("d8d0c0"))
	house(Vector3(-7.8, 0.15, -15.5), PI / 2, 11, 4, 12, "brickb", "stone", "PAWN & MORE", Color("5a3a5a")); house(Vector3(-7.8, 0.15, -28), PI / 2, 13, 3, 12, "brickr", "stone", "BAKERY", Color("b06a2a"), Color("e0c8b0")); house(Vector3(-7.8, 0.15, -42), PI / 2, 14, 6, 12, "stone", "stone", "", Color.WHITE, Color("c8c0b0")); house(Vector3(-15.0, 0.15, -10.2), 0, 13, 4, 6, "brickb", "stone", "PAWN & MORE", Color("5a3a5a"))
	escape(Vector3(7.1, 0, -14.2), -PI / 2, 3); escape(Vector3(17.0, 0, -10.4), 0, 3); escape(Vector3(-7.7, 0, -26.5), PI / 2, 3)
	# a big board on the corner roof, a water tank
	for x: float in [10, 13, 16]: pole(Vector3(x, 14.5, -11.5), Vector3(x, 17.0, -11.5), 0.08, Color("3a342c"))
	bx("plain", Vector3(13, 18.6, -11.4), Vector3(8.6, 3.8, 0.25), Color("e0d8c0")); bx("plain", Vector3(13, 17.5, -11.25), Vector3(8.4, 1.4, 0.1), Color("c4502c")); var t := Label3D.new(); t.text = "GO SEE THE SEA"; t.font_size = 128; t.pixel_size = 0.0068; t.modulate = Color("2c3c50"); t.outline_size = 0; t.position = Vector3(13, 19.3, -11.2); add_child(t); var t2 := Label3D.new(); t2.text = "Line 7, every ten minutes"; t2.font_size = 64; t2.pixel_size = 0.0078; t2.modulate = Color("f4e8cc"); t2.outline_size = 0; t2.position = Vector3(13, 17.5, -11.15); add_child(t2)
	var tank := CylinderMesh.new(); tank.top_radius = 1.4; tank.bottom_radius = 1.5; tank.height = 2.8; tank.radial_segments = 12; var tk := MeshInstance3D.new(); tk.mesh = tank; m("tank", "shutter", "3c2c20", "7a5a3c", 0.5); tk.material_override = mt.tank; tk.position = Vector3(-11.5, 21.2, -19); add_child(tk); for q in 4: pole(Vector3(-11.5 + (q % 2 * 2 - 1) * 0.9, 18.2, -19 + (q / 2 * 2 - 1) * 0.9), Vector3(-11.5 + (q % 2 * 2 - 1) * 0.9, 20, -19 + (q / 2 * 2 - 1) * 0.9), 0.08, Color("2c2622"))
	for i in 46: # the far city in the haze
		var x := rnd.randf_range(-70, 70); var h := rnd.randf_range(10, 34) * (1.0 + 0.8 * exp(-pow(x / 26.0, 2))); bx("far", Vector3(x, h / 2, -86 - rnd.randf() * 30), Vector3(rnd.randf_range(5, 11), h, 6), Color("a89a80").lerp(Color("c8b892"), rnd.randf()))
	lights(Vector3(6.6, 0.15, -8.6), PI, 5.0); lights(Vector3(-7.4, 0.15, 3.6), 0.0, 3.0); lights(Vector3(-7.3, 0.15, -8.7), PI / 2, 5.2)
	for z: float in [-8.8, -30, -52]: pole(Vector3(-7.5, 0, z), Vector3(-7.5, 9.5, z), 0.13, Color("4c4032"), "plain"); pole(Vector3(-8.8, 8.8, z), Vector3(-6.2, 8.8, z), 0.07, Color("4c4032"), "plain")
	for x: float in [-8.7, -7.0, -6.3]: wire(Vector3(x, 8.9, -8.8), Vector3(x, 8.9, -30), 0.5); wire(Vector3(x, 8.9, -30), Vector3(x, 8.9, -52), 0.5); wire(Vector3(x, 8.9, -8.8), Vector3(x - 1.0, 9.4, 18), 0.7)
	wire(Vector3(-7.5, 8.6, -8.8), Vector3(9, 12.0, -10.4), 0.8); wire(Vector3(-7.5, 8.9, -30), Vector3(8, 11.0, -26), 0.8)
	car(Vector3(3.3, 0, -13.6), 0.0, Color("1c3c84")); car(Vector3(-1.6, 0, -3.2), PI / 2 + 0.05, Color("16181a")); car(Vector3(5.2, 0, -24), 0.0, Color("8c8a80"), 1); car(Vector3(5.2, 0, -31), 0.0, Color("7a1c18")); car(Vector3(-5.6, 0, -22), PI, Color("c8b48c")); car(Vector3(-5.6, 0, -33), PI, Color("2c4838"), 1); car(Vector3(16, 0, -6.6), PI / 2, Color("b86a1c")); car(Vector3(23, 0, -6.6), PI / 2, Color("4a1c1c"), 1); car(Vector3(-2.6, 0, -40), PI, Color("d0a020"))
	for p: Vector3 in [Vector3(8.4, 0.15, -8.4), Vector3(17.5, 0.15, -8.6), Vector3(7.0, 0.15, -23.5), Vector3(-7.2, 0.15, -19.5), Vector3(-7.2, 0.15, -35)]: tree(p, rnd.randf_range(5.0, 6.4)) if p.x != 8.4 else tree(p + Vector3(3.4, 0, 0.2), 5.2)
	for p: Vector3 in [Vector3(7.6, 0.6, -9.3), Vector3(-7.2, 0.6, 4.6)]: bx("metal", p, Vector3(0.5, 0.95, 0.5), Color("2c4a34")); bx("metal", p + Vector3(0, 0.5, 0), Vector3(0.56, 0.1, 0.56), Color("20342a"))
	bx("plain", Vector3(9.0, 0.75, -9.2), Vector3(0.5, 1.2, 0.45), Color("a02c20")); bx("plain", Vector3(9.6, 0.75, -9.2), Vector3(0.5, 1.2, 0.45), Color("2c5a8a"))
	# high houses behind us throw their shade over the near road
	bx("plain", Vector3(-24, 9, 17), Vector3(26, 18, 12)); bx("plain", Vector3(-34, 16, -2), Vector3(10, 24, 8))
	for id: String in st: st[id].generate_tangents() if false else null; var o := MeshInstance3D.new(); o.mesh = st[id].commit(); o.material_override = mt[id]; add_child(o); if id in ["shade", "far"]: o.cast_shadow = 0
	_folk(); _air()
func _folk() -> void:
	var c := func(h: String) -> Color: return Color(h)
	var man := {"name": "a", "height": 1.80, "bulk": 0.92, "shoulders": 0.94, "limb": 0.94, "head": 0.96, "waist": 1.02, "waist_y": 0.94, "hands": 0.92, "skin": c.call("c89a78"), "hair": "short", "hair_color": c.call("2a201a"), "stubble": 0.5, "top": "jacket", "top_color": c.call("8a6a4c"), "top_trim": c.call("3a2c22"), "vee": 0.12, "loose": 0.022, "sleeve": 0.53, "sleeve_loose": 0.026, "cuff": 0.004, "folds": 0.008, "legs_color": c.call("5c6474"), "trouser": 0.80, "trouser_loose": 0.034, "trouser_folds": 0.008, "shoe_color": c.call("6a5844"), "shoe_trim": c.call("d8d0c0"), "belt_color": c.call("201a16")}
	var all := [[man, Vector3(1.4, 0.0, 4.0), 0.0, "walk_f", 0.12]]
	var tops := ["4a5a70", "8a3c30", "c8bca0", "3c4a38", "a88848", "30343c", "7a6a80"]
	for i in 7:
		var p := man.duplicate(); p.merge({"name": str(i), "height": 1.66 + 0.03 * i, "top": ["shirt", "hoodie", "jacket"][i % 3], "top_color": c.call(tops[i]), "hair": ["short", "tail", "bob", "crest", "none", "short", "braid"][i], "hair_color": c.call(["2a1c14", "6a4428", "1c1a1c", "8a7a68", "302018", "4a3020", "181414"][i]), "skin": c.call(["d8ac88", "8a5c40", "e0b898", "5c3c2c", "c09070", "a87854", "d0a080"][i]), "legs_color": c.call(["2c3448", "5a4c3c", "22222a", "4a4a44"][i % 4])}, true)
		all.append([p, [Vector3(8.0, 0.15, -11.5), Vector3(8.8, 0.15, -11.0), Vector3(10.6, 0.15, -8.2), Vector3(-1.6, 0, -7.0), Vector3(-7.0, 0.15, -12), Vector3(7.6, 0.15, -19), Vector3(-6.9, 0.15, -17)][i], [0.2, 0.2, 2.4, 1.6, 3.1, 0.1, 0.0][i], ["walk_f", "walk_f", "talk", "walk_f", "idle", "walk_f", "walk_f"][i], fmod(i * 0.37, 1.0)])
	for one: Array in all:
		var b := RigBody3.build(one[0]); add_child(b); b.position = one[1]; b.rotation.y = one[2]; b.snap(one[3], "loop", one[4]); var s := b.material; s.set_shader_parameter("steps", 0.15); s.set_shader_parameter("rim", 0.18); s.set_shader_parameter("rim_color", Color("ffd8a0"))
func _air() -> void:
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-31, -124 + 180, 0); sun.light_color = Color("ffdca4"); sun.light_energy = 2.0; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 60; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.shadow_bias = 0.05; sun.shadow_blur = 1.2; add_child(sun)
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = Sky.new(); var s := ProceduralSkyMaterial.new(); s.sky_top_color = Color("7a98b0"); s.sky_horizon_color = Color("e4d4ac"); s.ground_horizon_color = Color("c8b890"); s.ground_bottom_color = Color("4c443a"); s.sky_curve = 0.22; s.sun_angle_max = 24; s.sun_curve = 0.10; var cl := noise(512, 0.006, 3, 5); e.sky.sky_material = s
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_sky_contribution = 0.75; e.ambient_light_color = Color("8894a8"); e.ambient_light_energy = 0.62; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 4.0; e.tonemap_exposure = 0.95
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_depth_begin = 12; e.fog_depth_end = 130; e.fog_depth_curve = 0.9; e.fog_density = 0.85; e.fog_light_color = Color("d8c498"); e.fog_sky_affect = 0.0; e.glow_enabled = true; e.glow_intensity = 0.5; e.glow_bloom = 0.04
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var cam := Camera3D.new(); cam.fov = 48; add_child(cam); cam.look_at_from_position(Vector3(2.4, 2.35, 9.0), Vector3(1.0, 2.0, -4))
