extends "res://city.gd"
var cards: Dictionary = {}
var clothes: ShaderMaterial
func t2(n: String) -> Texture2D:
	var im: Image = (load("res://city/%s.png" % n) as Texture2D).get_image(); im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func mm(id: String, pic_name: String, per: float, rough := 0.95, bump := 0.7) -> void:
	var o := StandardMaterial3D.new(); o.vertex_color_use_as_albedo = true; o.vertex_color_is_srgb = true; o.albedo_texture = t2(pic_name); o.normal_enabled = true; o.normal_texture = t2(pic_name + "_n"); o.normal_scale = bump; o.uv1_triplanar = true; o.uv1_world_triplanar = true; o.uv1_scale = Vector3.ONE * per; o.uv1_triplanar_sharpness = 20; o.roughness = rough; o.metallic_specular = 0.25; o.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; mt[id] = o
func flat(id: String, rough: float, metal: float, spec := 0.5) -> StandardMaterial3D:
	var o := StandardMaterial3D.new(); o.vertex_color_use_as_albedo = true; o.vertex_color_is_srgb = true; o.roughness = rough; o.metallic = metal; o.metallic_specular = spec; mt[id] = o; return o
func card(id: String, p: Array, uv: Rect2, c := Color.WHITE) -> void:
	if not cards.has(id): cards[id] = SurfaceTool.new(); cards[id].begin(Mesh.PRIMITIVE_TRIANGLES)
	var s: SurfaceTool = cards[id]; var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized(); var q := [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)]
	for i: int in [0, 1, 2, 0, 2, 3]: s.set_normal(n); s.set_color(c); s.set_uv(uv.position + q[i] * uv.size); s.add_vertex(p[i])
func words(text: String, at: Vector3, turn: float, high: float, c: Color, wide := 99.0) -> void:
	var t := Label3D.new(); t.text = text; t.font_size = 64; t.outline_size = 0; t.modulate = c; t.shaded = true; t.double_sided = false; t.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	t.pixel_size = minf(high / 48.0, wide / (text.length() * 40.0)); t.position = at; t.rotation.y = turn; add_child(t)
var shop_n := 0
func house(at: Vector3, turn: float, w: float, floors: int, deep: float, wall: String, trim: String, shop := "", awn := Color("2a5a7a"), tint := Color.WHITE) -> void:
	var b := Basis(Vector3.UP, turn); var F := 3.4; var g := 4.3; var H := g + F * floors; var o := func(x: float, y: float, z: float) -> Vector3: return at + b * Vector3(x, y, z)
	bx(wall, o.call(0, H / 2, -deep / 2 - 0.3), Vector3(w, H, deep - 0.6), tint, turn, 0.3)
	var bays := maxi(int(w / 2.7), 1); var gap := w / bays; var ow := 1.36; var oh := 2.15; var lintel := rnd.randi() % 3
	for i in bays + 1:                       # piers between the windows
		var x := -w / 2 + i * gap; var pw := gap - ow; var a := maxf(x - pw / 2, -w / 2); var z := minf(x + pw / 2, w / 2); bx(wall, o.call((a + z) / 2, g + F * floors / 2, -0.15), Vector3(z - a, F * floors, 0.3), tint, turn)
	for f in floors + 1:                     # bands under and over them
		var lo := g + f * F + (-(F - 0.62 - oh) if f > 0 else 0.0); var hi := g + f * F + (0.62 if f < floors else 0.0); bx(wall, o.call(0, (lo + hi) / 2, -0.151), Vector3(w, hi - lo, 0.298), tint, turn)
	for f in floors:
		for i in bays:
			var x := -w / 2 + (i + 0.5) * gap; var y := g + f * F + 0.62; var k := rnd.randi() % 8
			card("window", [o.call(x - ow / 2, y, -0.24), o.call(x - ow / 2, y + oh, -0.24), o.call(x + ow / 2, y + oh, -0.24), o.call(x + ow / 2, y, -0.24)], Rect2((k % 4) * 0.25, (k / 4) * 0.5, 0.25, 0.5), Color.WHITE.darkened(rnd.randf() * 0.25))
			bx(trim, o.call(x, y - 0.07, 0.06), Vector3(ow + 0.3, 0.14, 0.42), Color.WHITE, turn)
			if lintel == 0: bx(trim, o.call(x, y + oh + 0.13, 0.03), Vector3(ow + 0.34, 0.26, 0.14), Color.WHITE, turn)
			elif lintel == 1: bx(trim, o.call(x, y + oh + 0.10, 0.03), Vector3(ow + 0.24, 0.20, 0.12), Color.WHITE, turn); bx(trim, o.call(x, y + oh + 0.27, 0.09), Vector3(ow + 0.44, 0.13, 0.30), Color(0.92, 0.92, 0.92), turn); bx(trim, o.call(x, y + oh + 0.16, 0.08), Vector3(0.22, 0.36, 0.22), Color.WHITE, turn)
			else: bx(wall, o.call(x, y + oh + 0.12, 0.02), Vector3(ow + 0.2, 0.24, 0.10), tint.darkened(0.22), turn)
			if rnd.randf() < 0.13: bx("shutter", o.call(x, y + 0.24, 0.22), Vector3(0.66, 0.44, 0.55), Color(1.1, 1.1, 1.05), turn); bx("metal", o.call(x, y + 0.24, 0.50), Vector3(0.5, 0.3, 0.02), Color("4a4842"), turn)
	bx(trim, o.call(0, H + 0.32, 0.22), Vector3(w + 0.7, 0.22, 1.05), Color.WHITE, turn); bx(trim, o.call(0, H + 0.12, 0.10), Vector3(w + 0.4, 0.2, 0.7), Color(0.92, 0.92, 0.9), turn); bx(trim, o.call(0, H - 0.32, 0.03), Vector3(w + 0.1, 0.12, 0.2), Color(0.9, 0.9, 0.88), turn); bx(wall, o.call(0, H + 0.85, -0.3), Vector3(w, 0.85, 0.35), tint, turn); bx(trim, o.call(0, H + 1.31, -0.3), Vector3(w + 0.14, 0.1, 0.5), Color.WHITE, turn)
	for i in int(w / 0.62): bx(trim, o.call(-w / 2 + 0.31 + i * 0.62, H - 0.07, 0.16), Vector3(0.18, 0.28, 0.42), Color(0.95, 0.95, 0.92), turn)
	# the shop: painted wood round painted windows
	bx("metal", o.call(0, g - 0.30, 0.10), Vector3(w + 0.1, 0.16, 0.5), awn.darkened(0.45), turn); var parts := maxi(roundi(w / 3.7), 1); var ww := w / parts
	for i in parts:
		var x := -w / 2 + (i + 0.5) * ww; var hw := ww / 2 - 0.2; shop_n += 1; var k := shop_n % 4
		if shop_n % 5 == 0: card("roller", [o.call(x - hw, 0.0, -0.10), o.call(x - hw, 3.1, -0.10), o.call(x + hw, 3.1, -0.10), o.call(x + hw, 0.0, -0.10)], Rect2(0, 0, 2, 2), Color(0.8, 0.8, 0.78))
		else: card("shops", [o.call(x - hw, 0.0, -0.12), o.call(x - hw, 3.1, -0.12), o.call(x + hw, 3.1, -0.12), o.call(x + hw, 0.0, -0.12)], Rect2(k * 0.25, 0, 0.25, 1), Color.WHITE)
	for i in parts + 1:
		var x := clampf(-w / 2 + i * ww, -w / 2 + 0.2, w / 2 - 0.2); bx("plain", o.call(x, 1.65, 0.02), Vector3(0.4, 3.3, 0.34), awn.darkened(0.42), turn, 0.3); bx("plain", o.call(x, 0.22, 0.05), Vector3(0.48, 0.44, 0.40), awn.darkened(0.55), turn); bx("plain", o.call(x, 3.2, 0.06), Vector3(0.48, 0.16, 0.42), awn.darkened(0.35), turn)
	bx("plain", o.call(0, 3.58, 0.05), Vector3(w, 0.80, 0.40), awn.darkened(0.38), turn); bx("plain", o.call(0, 3.58, 0.255), Vector3(w - 0.5, 0.58, 0.04), awn.darkened(0.55), turn)
	if shop != "":
		words(shop, o.call(0, 3.57, 0.29), turn, 0.34, Color("f0dfae"), w - 1.2)
		var n := int(w / 0.42); var x0 := -w / 2 + 0.25; var sw := (w - 0.5) / n
		for i in n:
			var c := awn if i % 2 == 0 or shop_n % 2 == 0 else Color("d8ceb4"); var xa := x0 + i * sw; var xb := xa + sw; var p := [o.call(xa, 3.14, 0.24), o.call(xb, 3.14, 0.24), o.call(xb, 2.52, 1.5), o.call(xa, 2.52, 1.5)]
			quad("cloth", [p[3], p[0], p[1], p[2]], c.darkened(0.04)); quad("cloth", [p[0], p[3], p[2], p[1]], c.darkened(0.55)); quad("cloth", [p[3] - Vector3(0, 0.26, 0), p[3], p[2], p[2] - Vector3(0, 0.26, 0)], c.darkened(0.12)); quad("cloth", [p[2] - Vector3(0, 0.26, 0), p[2], p[3], p[3] - Vector3(0, 0.26, 0)], c.darkened(0.6))
func sweep(rows: Array, m_id: Material, tr: Transform3D, close := true) -> void:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.set_smooth_group(1); var n: int = rows[0].size()
	for r in rows.size() - 1: for i in n - 1: for v: Vector3 in [rows[r][i], rows[r + 1][i + 1], rows[r][i + 1], rows[r][i], rows[r + 1][i], rows[r + 1][i + 1]]: s.add_vertex(v)
	if close:
		s.set_smooth_group(-1)
		for e: int in [0, rows.size() - 1]:
			for i in range(1, n - 1):
				var t: Array = [rows[e][0], rows[e][i], rows[e][i + 1]]
				if e > 0: t.reverse()
				for v: Vector3 in t: s.add_vertex(v)
	s.generate_normals(); var o := MeshInstance3D.new(); o.mesh = s.commit(); o.material_override = m_id; o.transform = tr; add_child(o)
func line(k: Array, z: float) -> float:        # soft line through [z, value]
	if z <= k[0][0]: return k[0][1]
	for i in k.size() - 1:
		if z <= k[i + 1][0]: return lerpf(k[i][1], k[i + 1][1], smoothstep(0, 1, (z - k[i][0]) / (k[i + 1][0] - k[i][0])))
	return k[-1][1]
func car(at: Vector3, turn: float, paint: Color, kind := 0) -> void:
	var tr := Transform3D(Basis(Vector3.UP, turn), at); var id := "paint" + paint.to_html()
	var w := func(x: float, y: float, z: float) -> Vector3: return tr * Vector3(x, y, z)
	if not mt.has(id): var q := StandardMaterial3D.new(); q.albedo_color = paint; q.metallic = 0.25; q.roughness = 0.20; q.metallic_specular = 0.7; q.cull_mode = BaseMaterial3D.CULL_DISABLED; mt[id] = q
	var up: float = [0.0, 0.16, 0.0][kind]; var L := 2.36; var half := [[-L, 0.70], [-2.1, 0.86], [-1.4, 0.92], [0.0, 0.93], [1.5, 0.92], [2.15, 0.87], [L, 0.76]]
	var top := [[-L, 0.60], [-2.22, 0.70], [-1.9, 0.80], [-0.95, 0.93], [0.2, 0.95], [1.55, 0.98], [2.2, 0.95], [L, 0.86]]; var low := [[-L, 0.34], [-2.0, 0.24], [0, 0.21], [2.0, 0.26], [L, 0.38]]
	var rows := []; var zs := []; var z := -L
	while z < L: zs.append(z); z += 0.047 if absf(absf(z) - 1.42) < 0.5 else 0.12
	zs.append(L)
	for q: float in zs:
		var h := line(half, q); var t := line(top, q) + up; var l := line(low, q) + up * 0.6; var d := absf(absf(q) - 1.42); var arch := maxf(l, 0.33 + sqrt(maxf(0.40 * 0.40 - d * d, 0.0)) if d < 0.40 else 0.0); var ring := []
		for p: Array in [[-0.95, arch - (0.0 if d < 0.4 else 0.0)], [-1.0, maxf(arch + 0.03, lerpf(l, t, 0.30))], [-1.005, maxf(arch + 0.05, lerpf(l, t, 0.62))], [-0.985, maxf(arch + 0.055, lerpf(l, t, 0.67))], [-0.955, maxf(arch + 0.08, t - 0.075)], [-0.90, t - 0.025], [-0.74, t], [-0.40, t + 0.022], [0.0, t + 0.03]]: ring.append(Vector3(p[0] * h, p[1], q))
		for i in range(7, -1, -1): ring.append(Vector3(-ring[i].x, ring[i].y, q))
		rows.append(ring)
	sweep(rows, mt[id], tr); bx("under", w.call(0, 0.36 + up, 0), Vector3(1.55, 0.34, 4.3), Color("0b0b0c"), turn)
	for s: float in [-1, 1]:                    # dark wheel wells
		for e: float in [-1.42, 1.42]: bx("under", w.call(s * 0.70, 0.52 + up, e), Vector3(0.36, 0.5, 0.84), Color("060606"), turn)
	# cabin: glass house under a painted roof
	var y0 := 0.93 + up; var y1 := 1.40 + up * 1.7; var f0 := -1.02; var f1 := -0.28; var r1: float = [0.82, 1.95, 0.82][kind]; var r0: float = [1.62, 2.22, 1.62][kind]; var x0 := 0.80; var x1 := 0.60
	var g := func(sx: float, y: float, zz: float, out := 0.0) -> Vector3: var k := (y - y0) / (y1 - y0); return w.call(sx * (lerpf(x0, x1, k) + out), y, zz)
	quad("carglass", [g.call(1, y0, f0), g.call(1, y1, f1), g.call(-1, y1, f1), g.call(-1, y0, f0)], Color("0c1012")); quad("carglass", [g.call(-1, y0, r0), g.call(-1, y1, r1), g.call(1, y1, r1), g.call(1, y0, r0)], Color("0a0d0f"))
	quad("carglass", [g.call(-1, y0, f0), g.call(-1, y1, f1), g.call(-1, y1, r1), g.call(-1, y0, r0)], Color("0b0e10")); quad("carglass", [g.call(1, y0, r0), g.call(1, y1, r1), g.call(1, y1, f1), g.call(1, y0, f0)], Color("0b0e10"))
	var roof := []; for q in 9: var t := q / 8.0; var zz := lerpf(f1 - 0.03, r1 + 0.03, t); var c := 0.045 * sin(PI * t); roof.append([Vector3(-x1 - 0.03, y1 - 0.03, zz), Vector3(-x1 - 0.02, y1 + 0.012, zz), Vector3(-x1 * 0.8, y1 + 0.03 + c * 0.7, zz), Vector3(0, y1 + 0.045 + c, zz), Vector3(x1 * 0.8, y1 + 0.03 + c * 0.7, zz), Vector3(x1 + 0.02, y1 + 0.012, zz), Vector3(x1 + 0.03, y1 - 0.03, zz)])
	sweep(roof, mt[id], tr)
	for s: float in [-1, 1]:
		var strip := func(za: float, zb: float, wa: float, wb: float) -> void:  # a pillar as a flat painted strip
			var p := [g.call(s, y0 - 0.02, za, 0.008), g.call(s, y1, zb, 0.008), g.call(s, y1, zb + wb, 0.008), g.call(s, y0 - 0.02, za + wa, 0.008)]
			if s > 0: p = [p[3], p[2], p[1], p[0]]
			quad(id + "f", p, paint)
		if not mt.has(id + "f"): var q := flat(id + "f", 0.3, 0.3)
		strip.call(f0 - 0.04, f1 - 0.05, 0.12, 0.08); strip.call(0.32, 0.30, 0.09, 0.08); strip.call(r0 - 0.42 if kind != 1 else r0 - 0.18, r1 - 0.12, 0.46 if kind != 1 else 0.22, 0.16)
		if kind == 1: strip.call(1.15, 1.1, 0.10, 0.09)
		for e: float in [-0.60, 0.42]: bx("metal", w.call(s * 0.925, 0.80 + up, e + 0.42), Vector3(0.03, 0.03, 0.17), Color("b8b4a8"), turn)
		for e: float in [-0.86, 0.36, 1.10]: bx("under", w.call(s * 0.921, 0.60 + up, e), Vector3(0.018, 0.56, 0.014), Color("101010"), turn)
		bx("metal", w.call(s * 0.932, 0.50 + up * 0.8, 0.0), Vector3(0.02, 0.045, 1.9), Color("1a1a1a"), turn); bx(id + "f", w.call(s * 0.98, 1.02 + up, -0.74), Vector3(0.20, 0.13, 0.10), paint, turn)
		bx("lamp", w.call(s * 0.60, 0.78 + up, 2.335), Vector3(0.36, 0.13, 0.06), Color("c4281a"), turn); bx("plain", w.call(s * 0.60, 0.68 + up, 2.335), Vector3(0.36, 0.05, 0.06), Color("e8d8c0"), turn); bx("lens", w.call(s * 0.56, 0.60 + up, -2.33), Vector3(0.36, 0.13, 0.09), Color("f4f0e0"), turn)
		for e: float in [-1.42, 1.42]:
			var c := CylinderMesh.new(); c.top_radius = 0.325; c.bottom_radius = 0.325; c.height = 0.21; c.radial_segments = 18; var a := MeshInstance3D.new(); a.mesh = c; a.material_override = mt["tyre"]; a.transform = tr * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 0.80, 0.325, e)); add_child(a)
			var d := CylinderMesh.new(); d.top_radius = 0.205; d.bottom_radius = 0.205; d.height = 0.22; d.radial_segments = 14; var n := MeshInstance3D.new(); n.mesh = d; n.material_override = mt["rim"]; n.transform = a.transform; add_child(n)
			for q in 5: bx("under", w.call(s * 0.913, 0.325 + sin(q * TAU / 5) * 0.13, e + cos(q * TAU / 5) * 0.13), Vector3(0.012, 0.075, 0.075), Color("1a1a1a"), turn)
	bx("plain", w.call(0, 0.64 + up, 2.365), Vector3(0.46, 0.15, 0.03), Color("d8c878"), turn); bx("metal", w.call(0, 0.42 + up * 0.7, 2.36), Vector3(1.66, 0.15, 0.12), Color("2c2c2e"), turn); bx("metal", w.call(0, 0.38 + up * 0.7, -2.36), Vector3(1.62, 0.16, 0.12), Color("2c2c2e"), turn); bx("under", w.call(0, 0.56 + up, -2.35), Vector3(0.68, 0.13, 0.05), Color("121212"), turn)
	quad("shade", [w.call(-0.98, 0.02, 2.4), w.call(-0.98, 0.02, -2.4), w.call(0.98, 0.02, -2.4), w.call(0.98, 0.02, 2.4)], Color(0, 0, 0, 0.75))
func tree(at: Vector3, h: float) -> void:
	pole(at, at + Vector3(0.08, h * 0.5, 0), 0.10, Color("6a5846"), "bark"); bx("under", at + Vector3(0, 0.015, 0), Vector3(1.2, 0.02, 1.2), Color("2c241c"))
	for k in 7: var a := k * 2.4; pole(at + Vector3(0.07, h * (0.36 + k * 0.025), 0), at + Vector3(cos(a) * 1.0, h * (0.62 + k * 0.045), sin(a) * 1.0), 0.04, Color("5a4a3a"), "bark")
	var clumps := []
	for k in 9: var a := k * 2.4; clumps.append(Vector3(cos(a) * (0.95 if k < 7 else 0.2), h * (0.60 + k * 0.045) + rnd.randf_range(-0.2, 0.2), sin(a) * (0.95 if k < 7 else 0.2)))
	for i in 260:
		var mid: Vector3 = clumps[i % 9]; var d := Vector3(rnd.randfn(), rnd.randfn() * 0.7, rnd.randfn()).normalized(); var p := at + mid + d * pow(rnd.randf(), 0.5) * Vector3(0.80, 0.55, 0.80); var u := Vector3(rnd.randfn(), rnd.randfn(), rnd.randfn()).normalized(); var v := u.cross(d).normalized(); var r := rnd.randf_range(0.20, 0.36); u = v.cross(u).normalized()
		if not cards.has("leaf"): cards["leaf"] = SurfaceTool.new(); cards["leaf"].begin(Mesh.PRIMITIVE_TRIANGLES)
		var s: SurfaceTool = cards["leaf"]; s.set_normal((d + mid.normalized() * 0.5 + Vector3.UP * 0.3).normalized()); s.set_color(Color("55601f").lerp(Color("b89838"), clampf(0.40 + d.y * 0.35 + rnd.randf_range(-0.3, 0.3), 0, 1)))
		for q: Array in [[-1, -1], [-1, 1], [1, 1], [-1, -1], [1, 1], [1, -1]]: s.set_uv(Vector2(q[0], q[1]) * 0.5 + Vector2(0.5, 0.5)); s.add_vertex(p + u * r * q[0] + v * r * q[1])
func rail(z: float) -> void:                     # the raised railway across the street
	var c := Color("5a6a62"); bx("metal2", Vector3(0, 7.3, z), Vector3(90, 1.1, 0.35), c); bx("metal2", Vector3(0, 7.3, z - 6), Vector3(90, 1.1, 0.35), c); bx("under", Vector3(0, 7.95, z - 3), Vector3(90, 0.2, 7), Color("2e2a26"))
	for s: float in [z + 0.2, z - 6.2]:
		for i in 45: bx("metal2", Vector3(-44 + i * 2, 8.6, s), Vector3(0.07, 1.1, 0.07), c)
		bx("metal2", Vector3(0, 9.15, s), Vector3(90, 0.09, 0.09), c)
	for x: float in [-30, -18, -7.2, 7.0, 18, 30]:
		for s: float in [z, z - 6]:
			bx("metal2", Vector3(x, 3.4, s), Vector3(0.5, 6.8, 0.5), c)
			for e: float in [-1, 1]: pole(Vector3(x, 5.2, s), Vector3(x + e * 1.8, 6.9, s), 0.10, c, "metal2")
	bx("shutter", Vector3(9, 9.9, z - 2), Vector3(38, 2.9, 2.6), Color(1.25, 1.22, 1.15)); for i in 26: bx("carglass", Vector3(-9 + i * 1.45, 10.3, z - 0.69), Vector3(0.95, 0.85, 0.04), Color("2c3438")); bx("plain", Vector3(9, 9.2, z - 0.68), Vector3(38, 0.24, 0.04), Color("a83a28"))
func _ready() -> void:
	rnd.seed = 5
	mm("road", "road", 0.13, 0.86, 0.5); mm("walk", "walk", 0.167, 0.95, 0.5); mm("brickr", "brickr", 0.27); mm("brickb", "brickb", 0.27); mm("brickd", "brickd", 0.27); mm("stone", "stone", 0.28, 0.95, 0.5); mm("plain", "plain", 0.3); mm("shutter", "shutter", 0.7, 0.6, 0.8); mm("cloth", "cloth", 1.2, 1.0, 0.3); mm("bark", "bark", 1.0); mm("line", "plain", 0.5, 0.8, 0.2)
	flat("metal", 0.55, 0.2); flat("metal2", 0.75, 0.1); flat("under", 1.0, 0.0, 0.1); flat("carglass", 0.10, 0.0, 0.5); flat("lens", 0.2, 0.1); m("lamp", "", "ffffff"); mt.lamp.emission_enabled = true; mt.lamp.emission = Color("ff2a14"); mt.lamp.emission_energy_multiplier = 0.55; flat("tyre", 0.9, 0.0, 0.2).albedo_color = Color("161616"); flat("rim", 0.35, 0.7).albedo_color = Color("9a9a98"); m("shade", "", "ffffff"); mt.shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mm("far", "far", 0.045, 1.0, 0.0)
	mt.tyre.vertex_color_use_as_albedo = false; mt.rim.vertex_color_use_as_albedo = false
	for k: String in ["window", "shops", "roller", "leaf"]:
		var o := flat(k, 0.22 if k in ["window", "shops"] else 1.0, 0.0, 0.5); o.albedo_texture = t2({"roller": "shutter"}.get(k, k)); o.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if k == "leaf": o.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; o.alpha_scissor_threshold = 0.4; o.cull_mode = BaseMaterial3D.CULL_DISABLED; o.backlight_enabled = true; o.backlight = Color("5a5018")
		if k == "shops": o.emission_enabled = true; o.emission_texture = o.albedo_texture; o.emission_energy_multiplier = 0.35
	quad("road", [Vector3(-75, 0, 60), Vector3(-75, 0, -100), Vector3(75, 0, -100), Vector3(75, 0, 60)], Color(1.0, 0.99, 0.96))
	for c: Array in [[Vector3(-14.5, 0.07, -40), Vector3(15, 0.16, 62)], [Vector3(21.5, 0.07, -40), Vector3(30, 0.16, 62)], [Vector3(-14.5, 0.07, 14), Vector3(15, 0.16, 22)], [Vector3(21.5, 0.07, 14), Vector3(30, 0.16, 22)]]: bx("walk", c[0], c[1]); bx("stone", c[0] - Vector3(0, 0.005, 0), c[1] + Vector3(0.40, -0.01, 0.40), Color(0.86, 0.87, 0.88))
	for s: float in [-6.55, 6.05]: # gutters: dark and dirty
		quad("shade", [Vector3(s - 0.45, 0.008, -9), Vector3(s - 0.45, 0.008, -80), Vector3(s + 0.45, 0.008, -80), Vector3(s + 0.45, 0.008, -9)], Color(0.05, 0.04, 0.03, 0.35))
	for x: float in [-4.6, -2.4, 1.3, 3.9]: quad("shade", [Vector3(x - 0.38, 0.006, 30), Vector3(x - 0.38, 0.006, -90), Vector3(x + 0.38, 0.006, -90), Vector3(x + 0.38, 0.006, 30)], Color(0.04, 0.035, 0.03, 0.16))
	for x: float in [-3.6, 2.6]: quad("shade", [Vector3(x - 0.5, 0.007, 30), Vector3(x - 0.5, 0.007, -90), Vector3(x + 0.5, 0.007, -90), Vector3(x + 0.5, 0.007, 30)], Color(0.02, 0.018, 0.015, 0.20))
	var worn := func() -> Color: return Color("cfc8b6").darkened(rnd.randf() * 0.16)
	for i in 9:
		for part in 4: # worn bars, in pieces
			var a := rnd.randf_range(0.0, 0.05); bx("line", Vector3(-6.0 + i * 1.42 + a, 0.004, -7.9 + part * 0.72), Vector3(0.60 - a, 0.012, 0.72), worn.call()); bx("line", Vector3(-10.0 + part * 0.7, 0.004, -7.0 + i * 1.1), Vector3(0.7, 0.012, 0.5 - a), worn.call()); bx("line", Vector3(-6.0 + i * 1.42 + a, 0.004, 0.3 + part * 0.72), Vector3(0.60 - a, 0.012, 0.72), worn.call())
	for i in 16: for s: float in [-0.13, 0.13]: bx("line", Vector3(-0.25 + s, 0.004, -11.5 - i * 5.0), Vector3(0.11, 0.012, 4.9), Color("c89a3c").darkened(rnd.randf() * 0.2))
	bx("line", Vector3(2.9, 0.004, -9.6), Vector3(5.7, 0.012, 0.36), Color("c8c0ae")); for p: Vector3 in [Vector3(2.4, 0.006, -2.4), Vector3(-3.0, 0.006, -14), Vector3(-2.2, 0.006, 5.0)]: var c := CylinderMesh.new(); c.top_radius = 0.40; c.bottom_radius = 0.40; c.height = 0.012; c.radial_segments = 16; var o := MeshInstance3D.new(); o.mesh = c; o.position = p; var im := flat("cover", 0.6, 0.4); im.albedo_color = Color("3a3732"); im.vertex_color_use_as_albedo = false; o.material_override = im; add_child(o)
	house(Vector3(14.1, 0.15, -11.0), 0, 12.6, 3, 11.8, "brickr", "stone", "CORNER NOODLES", Color("2c6474")); house(Vector3(7.1, 0.15, -17.3), -PI / 2, 11.2, 3, 6, "brickr", "stone", "WASH & FOLD", Color("8a3428"))
	house(Vector3(7.0, 0.15, -30.0), -PI / 2, 13.6, 5, 12, "stone", "stone", "HOTEL MIRA", Color("4a6644"), Color(1.0, 0.97, 0.92)); house(Vector3(7.1, 0.15, -43.4), -PI / 2, 13, 4, 12, "brickd", "stone", "RADIO TV", Color("a8842c")); house(Vector3(27.4, 0.15, -11.2), 0, 13.6, 6, 14, "stone", "stone", "SAVINGS", Color("38465c"), Color(0.92, 0.93, 0.95))
	house(Vector3(-7.8, 0.15, -17.6), PI / 2, 11.8, 4, 7, "brickb", "stone", "PAWN & MORE", Color("6a3c50")); house(Vector3(-7.8, 0.15, -30.4), PI / 2, 13.2, 3, 12, "brickr", "stone", "BAKERY", Color("b8782c"), Color(1.1, 0.95, 0.85)); house(Vector3(-7.8, 0.15, -44), PI / 2, 14, 6, 12, "stone", "stone", "BOOKS", Color("3c4c6c"), Color(0.9, 0.88, 0.85)); house(Vector3(-15.4, 0.15, -11.0), 0, 13.8, 4, 5.8, "brickb", "stone", "OLD CLOCK DINER", Color("7c2c28"))
	for q: Array in [[7.45, 14.5, "brickr"], [-8.15, 17.9, "brickb"]]:
		bx(q[2], Vector3(q[0], q[1] / 2 + 0.55, -11.35), Vector3(0.7, q[1] + 0.9, 0.7), Color.WHITE, 0, 0.2)
		for y in int(q[1] / 0.55): bx("stone", Vector3(q[0], 4.6 + y * 0.55, -11.35), Vector3(0.78 if y % 2 else 0.86, 0.46, 0.86 if y % 2 else 0.78)) if 4.6 + y * 0.55 < q[1] else null
		bx("stone", Vector3(q[0], q[1] + 0.32, -11.35), Vector3(1.5, 0.22, 1.5)); bx("stone", Vector3(q[0], 0.5, -11.35), Vector3(0.84, 0.8, 0.84))
	house(Vector3(-29.8, 0.15, -11.0), 0, 14, 5, 8, "brickd", "stone", "SHOES", Color("2c5648"))
	escape(Vector3(7.1, 0, -14.2), -PI / 2, 3); escape(Vector3(17.4, 0, -10.9), 0, 3); escape(Vector3(-7.7, 0, -28.5), PI / 2, 3); escape(Vector3(-11.4, 0, -10.9), 0, 4)
	for x: float in [9.4, 12.6, 15.8]: pole(Vector3(x, 15.0, -13.0), Vector3(x, 17.0, -12.4), 0.08, Color("4a443c")); pole(Vector3(x, 15.4, -15.0), Vector3(x, 18.5, -12.6), 0.05, Color("4a443c"))
	bx("plain", Vector3(12.6, 18.7, -12.4), Vector3(9.2, 3.9, 0.25), Color("e6dcc2")); bx("plain", Vector3(12.6, 17.5, -12.26), Vector3(9.0, 1.3, 0.06), Color("b8482a")); words("GO SEE THE SEA", Vector3(12.6, 19.35, -12.22), 0, 1.1, Color("2c4058"), 8.4); words("Line 7, every ten minutes", Vector3(12.6, 17.5, -12.2), 0, 0.5, Color("f4e8cc"), 8.4)
	var tank := CylinderMesh.new(); tank.top_radius = 1.5; tank.bottom_radius = 1.6; tank.height = 3.0; tank.radial_segments = 14; var tk := MeshInstance3D.new(); tk.mesh = tank; mm("tank", "bark", 0.5); mt.tank.vertex_color_use_as_albedo = false; tk.material_override = mt.tank; tk.position = Vector3(-12, 22.8, -16); add_child(tk); var hat := CylinderMesh.new(); hat.top_radius = 0.05; hat.bottom_radius = 1.8; hat.height = 1.0; hat.radial_segments = 14; var hk := MeshInstance3D.new(); hk.mesh = hat; hk.material_override = mt.tank; hk.position = Vector3(-12, 24.8, -16); add_child(hk); for q in 4: pole(Vector3(-12 + (q % 2 * 2 - 1) * 1.0, 18.2, -16 + (q / 2 * 2 - 1) * 1.0), Vector3(-12 + (q % 2 * 2 - 1) * 1.0, 21.4, -16 + (q / 2 * 2 - 1) * 1.0), 0.09, Color("3a322c"))
	rail(-62.0)
	for i in 60: var x := rnd.randf_range(-80, 80); var h := rnd.randf_range(9, 26) * (1.0 + 1.1 * exp(-pow((x - 8) / 22.0, 2))); bx("far", Vector3(x, h / 2, -92 - rnd.randf() * 40), Vector3(rnd.randf_range(5, 11), h, 6), Color("8a8c90").lerp(Color("b8a68c"), rnd.randf()))
	lights(Vector3(6.6, 0.15, -8.9), PI, -5.0); lights(Vector3(-7.4, 0.15, 3.6), 0.0, 3.0); lights(Vector3(-7.3, 0.15, -9.1), PI / 2, 5.2)
	for z: float in [-10.2, -32, -54]: pole(Vector3(-7.5, 0, z), Vector3(-7.5, 9.8, z), 0.14, Color("8a7660"), "bark"); pole(Vector3(-8.8, 9.0, z), Vector3(-6.2, 9.0, z), 0.07, Color("8a7660"), "bark")
	for x: float in [-8.7, -7.0, -6.3]: wire(Vector3(x, 9.1, -10.2), Vector3(x, 9.1, -32), 0.5); wire(Vector3(x, 9.1, -32), Vector3(x, 9.1, -54), 0.5); wire(Vector3(x, 9.1, -10.2), Vector3(x - 1.0, 9.8, 18), 0.7)
	wire(Vector3(-7.5, 8.8, -10.2), Vector3(9, 12.4, -10.9), 0.9); wire(Vector3(-7.5, 9.1, -32), Vector3(8, 11.0, -28), 0.8)
	for z: float in [-15.0, -27.0, -39.0]: for s: float in [-1, 1]: var x := 6.9 * s - 0.25; pole(Vector3(x, 0, z), Vector3(x, 7.0, z), 0.075, Color("4c544c")); pole(Vector3(x, 6.95, z), Vector3(x - s * 1.7, 7.3, z), 0.05, Color("4c544c")); bx("metal", Vector3(x - s * 1.8, 7.3, z), Vector3(0.7, 0.12, 0.26), Color("7a7a70"))
	car(Vector3(3.2, 0, -14.2), 0.0, Color("1a3a78")); car(Vector3(-3.6, 0, -3.4), PI / 2 + 0.03, Color("1c1e20")); car(Vector3(5.0, 0, -25), 0.0, Color("8c8a82"), 1); car(Vector3(5.0, 0, -31.5), 0.0, Color("6e1c18")); car(Vector3(-5.5, 0, -23), PI, Color("b8a47c")); car(Vector3(-5.5, 0, -29.5), PI, Color("2c4838"), 1); car(Vector3(16, 0, -7.1), PI / 2, Color("a85c1c")); car(Vector3(22.6, 0, -7.1), PI / 2, Color("4a1c1c"), 1); car(Vector3(-2.7, 0, -42), PI, Color("c89a24")); car(Vector3(-16.5, 0, -7.2), PI / 2, Color("7c8a90")); car(Vector3(-23, 0, -7.2), PI / 2, Color("34463c"), 1)
	for p: Vector3 in [Vector3(11.8, 0.15, -9.3), Vector3(19.5, 0.15, -9.3), Vector3(6.8, 0.15, -21.5), Vector3(-7.2, 0.15, -20.5), Vector3(-7.2, 0.15, -36), Vector3(6.8, 0.15, -37), Vector3(-19, 0.15, -9.3)]: tree(p, rnd.randf_range(5.2, 6.4))
	for p: Vector3 in [Vector3(7.7, 0.62, -9.7), Vector3(-7.2, 0.62, 4.6)]: bx("metal2", p, Vector3(0.52, 0.95, 0.52), Color("3c5a44"), 0, 0.3); bx("metal2", p + Vector3(0, 0.5, 0), Vector3(0.6, 0.1, 0.6), Color("2c4434")); for i in 5: bx("under", p + Vector3(-0.2 + i * 0.1, 0, 0.262), Vector3(0.025, 0.75, 0.01), Color("1c2c22"))
	for q: Array in [[8.7, "9c2c20"], [9.3, "2c5a8a"], [9.9, "c89a2c"]]: var p := Vector3(q[0], 0.72, -9.9); bx("metal2", p, Vector3(0.48, 0.85, 0.42), Color(q[1]), 0, 0.3); bx("carglass", p + Vector3(0, 0.12, 0.215), Vector3(0.38, 0.42, 0.01), Color("c8c0a8")); bx("under", p - Vector3(0, 0.50, 0), Vector3(0.36, 0.16, 0.3), Color("202020"))
	for p: Vector3 in [Vector3(-8.0, 0.15, -9.5)]: pole(p, p + Vector3(0, 0.75, 0), 0.13, Color("a83020"), "metal2"); pole(p + Vector3(-0.22, 0.5, 0), p + Vector3(0.22, 0.5, 0), 0.07, Color("a83020"), "metal2"); pole(p + Vector3(0, 0.7, 0), p + Vector3(0, 0.88, 0), 0.09, Color("c8c0b0"), "metal2")
	for i in 26: var a := rnd.randf() * 6.28; bx("line", Vector3([-6.9, 6.5][i % 2] + rnd.randf_range(-0.4, 0.4), 0.012 + (0.15 if rnd.randf() < 0.3 else 0.0), rnd.randf_range(-30, 6)), Vector3(rnd.randf_range(0.08, 0.26), 0.008, rnd.randf_range(0.06, 0.2)), Color("c8c0a8").darkened(rnd.randf() * 0.5), a)
	bx("plain", Vector3(33, 13, 20), Vector3(20, 26, 14)); bx("plain", Vector3(44, 16, 2), Vector3(10, 28, 10)); bx("plain", Vector3(17.5, 8, 14.5), Vector3(8, 16, 9))
	for id: String in st: var o := MeshInstance3D.new(); o.mesh = st[id].commit(); o.material_override = mt[id]; add_child(o); if id in ["shade", "far", "line"]: o.cast_shadow = 0
	for id: String in cards: var o := MeshInstance3D.new(); o.mesh = cards[id].commit(); o.material_override = mt[id]; add_child(o)
	clothes = ShaderMaterial.new(); clothes.shader = load("res://person.gdshader"); clothes.set_shader_parameter("cloth", t2("cloth")); clothes.set_shader_parameter("cloth_n", t2("cloth_n")); _folk()
	for b in get_children():
		if b is RigBody3:
			var me: ArrayMesh = b.skin.mesh; var out := ArrayMesh.new()
			for s in me.get_surface_count():
				var a := me.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var f := PackedFloat32Array(); f.resize(v.size() * 3); for i in v.size(): f[i * 3] = v[i].x; f[i * 3 + 1] = v[i].y; f[i * 3 + 2] = v[i].z
				a[Mesh.ARRAY_CUSTOM0] = f; out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (me.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
			b.skin.mesh = out; b.skin.material_override = clothes; if b.clip == "walk_f": b.snap("walk", "loop", b.at)
	_air()
func _air() -> void:
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-29, 52, 0); sun.light_color = Color("ffd9a0"); sun.light_energy = 2.5; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 70; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_split_1 = 0.28; sun.shadow_bias = 0.04; sun.shadow_normal_bias = 1.2; sun.shadow_blur = 1.4; add_child(sun)
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = Sky.new(); var s := PanoramaSkyMaterial.new(); s.panorama = t2("sky"); e.sky.sky_material = s; e.sky_rotation = Vector3(0, 0.6, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("98a4b4"); e.ambient_light_energy = 0.95; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 5.0; e.tonemap_exposure = 1.0
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_depth_begin = 20; e.fog_depth_end = 210; e.fog_depth_curve = 1.0; e.fog_density = 0.80; e.fog_light_color = Color("a9b0ac"); e.fog_sky_affect = 0.0; e.glow_enabled = true; e.glow_intensity = 0.45; e.glow_bloom = 0.03; e.glow_hdr_threshold = 0.95
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); var fill := DirectionalLight3D.new(); fill.rotation_degrees = Vector3(-35, 232, 0); fill.light_color = Color("a8bcd8"); fill.light_energy = 0.28; add_child(fill)
	e.ssao_enabled = OS.get_environment("AO") != "0"; e.ssao_radius = 0.9; e.ssao_intensity = 2.4; e.ssao_light_affect = 0.25
	var cam := Camera3D.new(); cam.fov = 46; add_child(cam); cam.look_at_from_position(Vector3(1.0, 2.5, 9.6), Vector3(0.9, 2.55, -4))
