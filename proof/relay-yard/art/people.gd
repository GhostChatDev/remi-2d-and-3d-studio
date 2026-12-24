class_name People
extends RefCounted
## Characters built from code. Each moving part is its own pivot node (Hips/ArmL, Hips/LegR ...), so
## one set of animations works for everyone. Height in metres, feet at y = 0, facing -Z.

const WALKER: Dictionary = {"height": 1.8, "width": 1.0, "coat": Color("#8f2f3a"), "under": Color("#3b2f45"),
	"trim": Color("#e0a34a"), "skin": Color("#d9a27c"), "boots": Color("#33262b"), "hood": true, "lantern": true}
const ODRUN: Dictionary = {"height": 1.6, "width": 1.35, "coat": Color("#3f5a63"), "under": Color("#4a3d33"),
	"trim": Color("#c9b489"), "skin": Color("#b98264"), "boots": Color("#2a2422"), "beard": Color("#d8d4c8")}


static func build(look: Dictionary, mats: Dictionary, facet: bool) -> Node3D:
	var root := Node3D.new()
	var s: float = look.height / 1.8
	var w: float = look.width
	var hips := _pivot(root, "Hips", Vector3(0, 0.86, 0) * s)
	var g := Geo.new(facet, 3)
	# Coat: a bell with folds, open to the wind at the hem.
	var folds := func(p: Vector3) -> Vector3:
		var low := clampf(-p.y / 0.5, 0.0, 1.0)
		var k := 1.0 + 0.10 * low * sin(atan2(p.z, p.x) * 7.0)
		return Vector3(p.x * k * w, p.y, p.z * k * w + 0.10 * low * low)
	g.lathe(Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO), [Vector2(0.0, -0.42), Vector2(0.33, -0.46), Vector2(0.27, -0.25),
		Vector2(0.20, 0.0), Vector2(0.185, 0.10), Vector2(0.215, 0.32), Vector2(0.20, 0.47), Vector2(0.09, 0.56), Vector2(0.0, 0.57)],
		21, [look.under, look.trim.lerp(look.coat, 0.55), look.coat, look.coat, look.coat, look.coat, look.coat, look.coat], folds)
	# Belt and buckle.
	g.lathe(Transform3D(Basis.from_scale(Vector3(w, 1, w) * s), Vector3(0, 0.03, 0) * s), [Vector2(0.19, 0), Vector2(0.21, 0.0), Vector2(0.21, 0.06), Vector2(0.18, 0.06)], 16, look.boots)
	g.box(Transform3D(Basis(), Vector3(0, 0.06, -0.21 * w) * s), Vector3(0.08, 0.07, 0.02) * s, look.trim)
	g.node(hips, mats.main, "Coat")
	_head(hips, look, mats, facet, s)
	for side: float in [-1.0, 1.0]:
		var tag := "L" if side < 0.0 else "R"
		var arm := _pivot(hips, "Arm" + tag, Vector3(side * 0.20 * w, 0.44, 0) * s)
		g = Geo.new(facet, 5)
		g.stick(Vector3.ZERO, Vector3(side * 0.05, -0.27, 0.01) * s, 0.085 * s, 0.07 * s, look.coat, 10)
		g.stick(Vector3(side * 0.05, -0.25, 0.01) * s, Vector3(side * 0.05, -0.47, -0.04) * s, 0.075 * s, 0.085 * s, look.coat, 10)
		g.stick(Vector3(side * 0.05, -0.45, -0.035) * s, Vector3(side * 0.05, -0.49, -0.043) * s, 0.09 * s, 0.09 * s, look.trim, 10)
		g.ball(Transform3D(Basis(), Vector3(side * 0.05, -0.53, -0.05) * s), Vector3(0.055, 0.065, 0.06) * s, look.skin, 8)
		g.node(arm, mats.main, "Mesh")
		var leg := _pivot(hips, "Leg" + tag, Vector3(side * 0.095 * w, -0.05, 0) * s)
		g = Geo.new(facet, 6)
		g.stick(Vector3.ZERO, Vector3(0, -0.5, 0) * s, 0.09 * s, 0.075 * s, look.under, 8)
		g.stick(Vector3(0, -0.45, 0) * s, Vector3(0, -0.78, 0) * s, 0.09 * s, 0.075 * s, look.boots, 8)
		g.box(Transform3D(Basis(), Vector3(0, -0.765, -0.045) * s), Vector3(0.14, 0.09, 0.27) * s, look.boots, 0.8)
		g.node(leg, mats.main, "Mesh")
		if look.has("lantern") and side > 0.0:
			lantern(arm, mats, facet, Vector3(side * 0.05, -0.58, -0.05) * s)
	return root


static func _head(hips: Node3D, look: Dictionary, mats: Dictionary, facet: bool, s: float) -> void:
	var head := _pivot(hips, "Head", Vector3(0, 0.55, 0) * s)
	var g := Geo.new(facet, 4)
	var at := func(p: Vector3) -> Transform3D: return Transform3D(Basis(), p * s)
	g.ball(at.call(Vector3(0, 0.15, 0)), Vector3(0.115, 0.14, 0.125) * s, look.skin, 14)
	g.ball(at.call(Vector3(0, 0.135, -0.125)), Vector3(0.022, 0.03, 0.03) * s, look.skin, 6)
	for x: float in [-0.045, 0.045]:
		g.ball(at.call(Vector3(x, 0.165, -0.112)), Vector3(0.014, 0.02, 0.012) * s, Color("#1c1418"), 6)
	if look.has("hood"):
		# A pointed hood: a lathe leaning back, with the front pushed in so the face shows.
		var hood := func(p: Vector3) -> Vector3:
			var up := clampf((p.y - 0.14) / 0.28, 0.0, 1.0)
			var q := p + Vector3(0, 0, 0.16 * up * up)
			if q.z < -0.03 and p.y < 0.27 and p.y > 0.02:
				q.z = lerpf(q.z, -0.03, 0.85)
				q.x *= 1.08
			return q
		g.lathe(at.call(Vector3.ZERO).scaled_local(Vector3.ONE * s), [Vector2(0.20, -0.07), Vector2(0.155, 0.02), Vector2(0.16, 0.12), Vector2(0.155, 0.21),
			Vector2(0.12, 0.29), Vector2(0.06, 0.36), Vector2(0.0, 0.42)], 18, look.coat, hood)
		g.lathe(at.call(Vector3(0, -0.02, 0)).scaled_local(Vector3.ONE * s), [Vector2(0.10, -0.05), Vector2(0.185, -0.04), Vector2(0.175, 0.03), Vector2(0.11, 0.05)], 16, look.trim)
	if look.has("beard"):
		g.ball(at.call(Vector3(0, 0.03, -0.075)), Vector3(0.105, 0.14, 0.075) * s, look.beard, 10)
		g.box(at.call(Vector3(0, 0.195, -0.12)), Vector3(0.14, 0.02, 0.02) * s, look.beard)
		g.lathe(at.call(Vector3(0, 0.19, 0)).scaled_local(Vector3.ONE * s), [Vector2(0.135, 0), Vector2(0.14, 0.05), Vector2(0.12, 0.10), Vector2(0.06, 0.135), Vector2(0, 0.14)], 14, look.trim)
	g.node(head, mats.main, "Mesh")


## A lantern hanging from `at`. Its glass uses the glow material; the caller may add a light at "Lantern".
static func lantern(parent: Node3D, mats: Dictionary, facet: bool, at: Vector3) -> Node3D:
	var root := _pivot(parent, "Lantern", at)
	var metal := Color("#4b3a2c")
	var g := Geo.new(facet, 8)
	g.lathe(Transform3D(), [Vector2(0, -0.05), Vector2(0.03, -0.055), Vector2(0.10, -0.12), Vector2(0.095, -0.135), Vector2(0, -0.13)], 8, metal)
	g.lathe(Transform3D(), [Vector2(0, -0.36), Vector2(0.095, -0.36), Vector2(0.095, -0.325), Vector2(0, -0.32)], 8, metal)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		g.stick(Vector3(cos(a) * 0.082, -0.33, sin(a) * 0.082), Vector3(cos(a) * 0.082, -0.13, sin(a) * 0.082), 0.009, 0.009, metal, 4)
	g.stick(Vector3(0, -0.06, 0), Vector3(0, 0.02, 0), 0.01, 0.01, metal, 5)
	g.node(root, mats.main, "Frame")
	g = Geo.new(facet, 9)
	g.jitter = 0.0
	g.lathe(Transform3D(), [Vector2(0, -0.32), Vector2(0.06, -0.31), Vector2(0.065, -0.17), Vector2(0, -0.14)], 8, Color("#ffd27a"))
	g.node(root, mats.glow, "Glass")
	return root


static func fox(mats: Dictionary, facet: bool) -> Node3D:
	var root := Node3D.new()
	var fur := Color("#d1682c")
	var dark := Color("#3a2620")
	var cream := Color("#f0e0c6")
	var hips := _pivot(root, "Hips", Vector3(0, 0.36, 0))
	var g := Geo.new(facet, 11)
	g.ball(Transform3D(Basis(), Vector3(0, 0, 0.02)), Vector3(0.105, 0.115, 0.27), fur, 12)
	g.ball(Transform3D(Basis(), Vector3(0, -0.01, -0.19)), Vector3(0.085, 0.115, 0.10), cream, 10)
	g.node(hips, mats.main, "Body")
	var head := _pivot(hips, "Head", Vector3(0, 0.13, -0.27))
	g = Geo.new(facet, 12)
	g.stick(Vector3(0, -0.12, 0.08), Vector3(0, 0.02, -0.01), 0.08, 0.06, fur, 8)
	g.ball(Transform3D(Basis(), Vector3(0, 0.05, -0.03)), Vector3(0.09, 0.08, 0.095), fur, 12)
	g.stick(Vector3(0, 0.03, -0.09), Vector3(0, 0.012, -0.21), 0.05, 0.016, cream, 8)
	g.ball(Transform3D(Basis(), Vector3(0, 0.018, -0.215)), Vector3.ONE * 0.018, dark, 6)
	for x: float in [-1.0, 1.0]:
		g.lathe(Transform3D(Basis(Vector3.BACK, -x * 0.25), Vector3(x * 0.055, 0.10, -0.01)), [Vector2(0.04, 0), Vector2(0.03, 0.06), Vector2(0, 0.14)], 4, [fur, dark])
		g.ball(Transform3D(Basis(), Vector3(x * 0.045, 0.065, -0.105)), Vector3(0.011, 0.015, 0.011), dark, 6)
	g.node(head, mats.main, "Mesh")
	var tail := _pivot(hips, "Tail", Vector3(0, 0.05, 0.26))
	g = Geo.new(facet, 13)
	var curl := func(p: Vector3) -> Vector3: return p + Vector3(0, 0, 0.35 * p.y * (1.0 - p.y))
	g.lathe(Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3.ZERO), [Vector2(0.0, 0.0), Vector2(0.035, 0.02), Vector2(0.075, 0.17), Vector2(0.085, 0.29),
		Vector2(0.06, 0.40), Vector2(0.0, 0.50)], 10, [fur, fur, fur, cream, cream], curl)
	g.node(tail, mats.main, "Mesh")
	for i in 4:
		var leg := _pivot(hips, ["LegL", "LegR", "BackL", "BackR"][i], Vector3(-0.055 if i % 2 == 0 else 0.055, -0.05, -0.17 if i < 2 else 0.19))
		g = Geo.new(facet, 14)
		g.stick(Vector3.ZERO, Vector3(0, -0.18, 0), 0.042, 0.027, fur, 7)
		g.stick(Vector3(0, -0.17, 0), Vector3(0, -0.31, -0.01), 0.026, 0.024, dark, 7)
		g.node(leg, mats.main, "Mesh")
	return root


static func _pivot(parent: Node3D, n: String, pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.name = n
	p.position = pos
	parent.add_child(p)
	return p
