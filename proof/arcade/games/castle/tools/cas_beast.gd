class_name CasBeast
extends Node3D
## The creatures of the castle that are not people, put together from balls and cones on joints, for the bake only.
## They look along -Z with the feet (or the lowest point) at 0; 1.8 m is `px` high.

const CLIPS: Dictionary = {"walk": {"loop": 8}, "warn": {"startup": [0.2, 0.6, 1.0]}, "attack": {"active": [0.0, 0.5, 1.0], "recovery": [0.5]}, "hit": {"stun": [0.5]}, "ko": {"stun": [0.0, 0.5, 1.0]}}
const ALL: Dictionary = {
	"flitter": {"px": 42, "turn": 40.0}, "hound": {"px": 42, "turn": 18.0}, "wickling": {"px": 44, "turn": 30.0}, "crawler": {"px": 40, "turn": 20.0}, "biter": {"px": 40, "turn": 35.0}, "sitter": {"px": 40, "turn": 28.0}, "tallow": {"px": 56, "turn": 30.0}}

var id: String = ""
var j: Dictionary = {}


static func build(which: String) -> CasBeast:
	var b := CasBeast.new()
	b.id = which
	b.call("_make_" + which)
	return b


## clip and phase become a few numbers: s = place in the walk, w = how far it winds up, a = how far it strikes, d = how dead.
func snap(clip: String, phase: String, t: float) -> void:
	var s := t * TAU if clip == "walk" else 0.6
	var w := t if clip == "warn" else 0.0
	var a := (1.0 if phase == "active" else 0.5) if clip == "attack" else 0.0
	if clip == "attack" and phase == "active":
		a = 0.6 + 0.4 * sin(t * PI)
	var hurt := 1.0 if clip == "hit" else 0.0
	call("_pose_" + id, s, w, a, hurt, t if clip == "ko" else 0.0, clip)


func _joint(name_: String, at: Vector3, parent: String = "") -> Node3D:
	var n := Node3D.new()
	n.position = at
	(j[parent] if parent != "" else self).add_child(n)
	j[name_] = n
	return n


func _ball(parent: String, at: Vector3, r: Vector3, colour: String, glow: bool = false) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = 18
	m.rings = 9
	return _put(parent, m, at, r, colour, glow)


func _cone(parent: String, at: Vector3, low: float, top: float, high: float, colour: String, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = low
	m.top_radius = top
	m.height = high
	m.radial_segments = 12
	var n := _put(parent, m, at, Vector3.ONE, colour)
	n.rotation_degrees = turn
	return n


func _box(parent: String, at: Vector3, size: Vector3, colour: String) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _put(parent, m, at, Vector3.ONE, colour)


func _put(parent: String, mesh: PrimitiveMesh, at: Vector3, scale_: Vector3, colour: String, _glow: bool = false) -> MeshInstance3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(colour)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = paint
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.scale = scale_
	j[parent].add_child(m)
	return m


func _wing(parent: String, side: float, long: float, colour: String, bone: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tips := [Vector3(0, 0, 0), Vector3(side * long * 0.5, 0.05, -0.12), Vector3(side * long, 0.0, 0.05), Vector3(side * long * 0.8, -0.0, 0.42), Vector3(side * long * 0.45, 0.0, 0.34), Vector3(side * long * 0.2, 0, 0.46), Vector3(0, 0, 0.3)]
	for i in range(1, tips.size() - 1):
		for p: Vector3 in [tips[0], tips[i], tips[i + 1]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(colour)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = paint
	j[parent].add_child(m)
	for k in 2:
		var arm := _cone(parent, (tips[k] + tips[k + 1]) * 0.5, 0.035, 0.03, (tips[k + 1] - tips[k]).length(), bone)
		arm.quaternion = Quaternion(Vector3.UP, (tips[k + 1] - tips[k]).normalized())


func _make_flitter() -> void:
	_joint("body", Vector3(0, 0.35, 0))
	_ball("body", Vector3.ZERO, Vector3(0.17, 0.19, 0.2), "#7a4a8a")
	_joint("head", Vector3(0, 0.1, -0.2), "body")
	_ball("head", Vector3.ZERO, Vector3(0.15, 0.14, 0.15), "#9a62a6")
	_ball("head", Vector3(0, -0.05, -0.13), Vector3(0.07, 0.05, 0.05), "#e8b0b8")
	for side: float in [-1.0, 1.0]:
		_cone("head", Vector3(side * 0.10, 0.19, 0.0), 0.075, 0.0, 0.24, "#7a4a8a", Vector3(0, 0, side * -16))
		_ball("head", Vector3(side * 0.07, 0.03, -0.12), Vector3(0.045, 0.045, 0.03), "#ffd84a")
		_joint("wing%d" % side, Vector3(side * 0.12, 0.06, 0), "body")
		_wing("wing%d" % side, side, 0.78, "#5a3570", "#b07ab8")


func _pose_flitter(s: float, w: float, a: float, hurt: float, d: float, _clip: String) -> void:
	var flap := sin(s) * 48.0 + w * 55.0 - a * 40.0 - d * 80.0
	for side: float in [-1.0, 1.0]:
		j["wing%d" % side].rotation_degrees = Vector3(0, side * (-26.0 * a), side * flap)
	j.body.position.y = 0.35 - sin(s) * 0.05 - d * 0.2
	j.body.rotation_degrees.x = -20.0 * a + 30.0 * w + 50.0 * hurt + 150.0 * d


func _make_hound() -> void:
	_joint("body", Vector3(0, 0.62, 0))
	_ball("body", Vector3(0, 0.02, -0.22), Vector3(0.2, 0.25, 0.34), "#6a3a40")
	_ball("body", Vector3(0, 0.0, 0.25), Vector3(0.16, 0.18, 0.34), "#5a3038")
	for i in 5:
		_cone("body", Vector3(0, 0.24 - i * 0.015, -0.4 + i * 0.18), 0.07, 0.0, 0.2, "#e8a03c", Vector3(35, 0, 0))
	_joint("head", Vector3(0, 0.16, -0.52), "body")
	_ball("head", Vector3(0, 0.0, -0.06), Vector3(0.15, 0.15, 0.2), "#7a464a")
	_ball("head", Vector3(0, -0.02, -0.3), Vector3(0.09, 0.075, 0.18), "#7a464a")
	_ball("head", Vector3(0, 0.0, -0.46), Vector3(0.05, 0.045, 0.04), "#241420")
	_joint("jaw", Vector3(0, -0.07, -0.12), "head")
	_ball("jaw", Vector3(0, -0.02, -0.14), Vector3(0.07, 0.04, 0.18), "#5a3038")
	for side: float in [-1.0, 1.0]:
		_cone("head", Vector3(side * 0.10, 0.17, 0.02), 0.07, 0.0, 0.2, "#5a3038", Vector3(20, 0, side * -14))
		_ball("head", Vector3(side * 0.10, 0.05, -0.18), Vector3(0.04, 0.045, 0.045), "#ffd84a")
		_cone("jaw", Vector3(side * 0.05, 0.05, -0.24), 0.03, 0.0, 0.1, "#fff4dc")
	for k in 4:
		var side := -1.0 if k % 2 == 0 else 1.0
		var front := k < 2
		_joint("leg%d" % k, Vector3(side * 0.13, -0.05, -0.32 if front else 0.4), "body")
		_ball("leg%d" % k, Vector3(0, -0.12, 0), Vector3(0.085, 0.19, 0.1), "#6a3a40")
		_joint("shin%d" % k, Vector3(0, -0.27, 0), "leg%d" % k)
		_ball("shin%d" % k, Vector3(0, -0.12, 0.0), Vector3(0.055, 0.17, 0.06), "#5a3038")
		_ball("shin%d" % k, Vector3(0, -0.26, -0.05), Vector3(0.065, 0.045, 0.1), "#3a2028")
	_joint("tail", Vector3(0, 0.08, 0.55), "body")
	_cone("tail", Vector3(0, 0.12, 0.16), 0.05, 0.02, 0.42, "#5a3038", Vector3(55, 0, 0))
	_ball("tail", Vector3(0, 0.27, 0.36), Vector3(0.07, 0.1, 0.07), "#ffb84a")


func _pose_hound(s: float, w: float, a: float, hurt: float, d: float, clip: String) -> void:
	var run := 42.0 if clip == "walk" else 0.0
	for k in 4:
		var way := s + (0.0 if k in [0, 3] else PI)
		j["leg%d" % k].rotation_degrees.x = sin(way) * run + (a * (60.0 if k < 2 else -60.0)) + w * (-25.0 if k < 2 else 20.0) + d * 70.0
		j["shin%d" % k].rotation_degrees.x = -maxf(cos(way), 0.0) * run * 1.2 - w * 30.0 - d * 60.0
	j.body.position.y = 0.62 + absf(sin(s)) * (0.05 if clip == "walk" else 0.0) - w * 0.12 + a * 0.06 - d * 0.4
	j.body.rotation_degrees = Vector3(w * -8.0 + a * 8.0 + hurt * 22.0, 0, d * 80.0)
	j.head.rotation_degrees.x = w * 26.0 - a * 14.0 + hurt * 40.0
	j.jaw.rotation_degrees.x = -10.0 - a * 34.0 - w * 16.0
	j.tail.rotation_degrees = Vector3(sin(s) * 14.0 + w * 40.0, 0, 0)


## A runaway candle: a fat stump with thin legs and a flame for hair.
func _make_wickling() -> void:
	_joint("body", Vector3(0, 0.3, 0))
	_cone("body", Vector3(0, 0.16, 0), 0.21, 0.17, 0.42, "#f0e0b8")
	_ball("body", Vector3(0, 0.37, 0), Vector3(0.175, 0.06, 0.175), "#fff4d4")
	for p: Vector3 in [Vector3(0.13, 0.26, -0.13), Vector3(-0.16, 0.2, -0.06), Vector3(0.02, 0.3, -0.18), Vector3(0.1, 0.3, 0.14)]:
		_ball("body", p, Vector3(0.05, 0.12, 0.05), "#fff4d4")
	for side: float in [-1.0, 1.0]:
		_ball("body", Vector3(side * 0.085, 0.17, -0.18), Vector3(0.05, 0.07, 0.04), "#3a1a28")
		_joint("leg%d" % side, Vector3(side * 0.09, -0.03, 0), "body")
		_ball("leg%d" % side, Vector3(0, -0.12, 0), Vector3(0.045, 0.14, 0.045), "#a87a4a")
		_ball("leg%d" % side, Vector3(0, -0.24, -0.04), Vector3(0.07, 0.045, 0.11), "#6a4030")
	_ball("body", Vector3(0, 0.05, -0.2), Vector3(0.06, 0.03, 0.03), "#3a1a28")
	_joint("fire", Vector3(0, 0.42, 0), "body")
	_ball("fire", Vector3(0, 0.15, 0), Vector3(0.12, 0.17, 0.12), "#ff8a2a")
	_cone("fire", Vector3(0, 0.36, 0), 0.1, 0.0, 0.26, "#ff8a2a")
	_ball("fire", Vector3(0, 0.1, -0.07), Vector3(0.07, 0.1, 0.08), "#ffe88a")


func _pose_wickling(s: float, w: float, a: float, hurt: float, d: float, clip: String) -> void:
	var swing := 38.0 if clip == "walk" else 0.0
	for side: float in [-1.0, 1.0]:
		j["leg%d" % side].rotation_degrees.x = sin(s) * swing * side + a * side * 40.0
	j.body.position.y = 0.3 + absf(cos(s)) * (0.05 if clip == "walk" else 0.0) + a * 0.06 - d * 0.1
	j.body.scale = Vector3(1.0 + w * 0.2 + d * 0.5, 1.0 - w * 0.3 + a * 0.14 - d * 0.75, 1.0 + w * 0.2 + d * 0.5)
	j.body.rotation_degrees = Vector3(-a * 18.0 + hurt * 24.0, 0, sin(s) * 7.0)
	j.fire.scale = Vector3.ONE * maxf(0.9 + 0.18 * sin(s * 2.0) + w * 0.75 + a * 0.4 - hurt * 0.5 - d * 1.2, 0.02)
	j.fire.rotation_degrees.x = 16.0 * sin(s) + a * 40.0


func _make_crawler() -> void:
	for i in 6:
		_joint("b%d" % i, Vector3(0, 0.15, -0.42 + i * 0.17))
		var r := 0.17 - absf(i - 2.0) * 0.018
		_ball("b%d" % i, Vector3.ZERO, Vector3(r, r * 1.05, 0.14), "#d8c890" if i % 2 == 0 else "#b89a5c")
		for side: float in [-1.0, 1.0]:
			_ball("b%d" % i, Vector3(side * r * 0.8, -0.09, 0), Vector3(0.05, 0.07, 0.05), "#8a5a3c")
	_ball("b0", Vector3(0, 0.06, -0.1), Vector3(0.12, 0.12, 0.1), "#f0e4b0")
	for side: float in [-1.0, 1.0]:
		_ball("b0", Vector3(side * 0.07, 0.1, -0.17), Vector3(0.04, 0.05, 0.035), "#d83a3a")
		_cone("b0", Vector3(side * 0.06, -0.02, -0.24), 0.035, 0.0, 0.16, "#5a3428", Vector3(-80, 0, 0))
	_joint("wick", Vector3(0, 0.12, 0), "b5")
	_cone("wick", Vector3(0, 0.05, 0), 0.03, 0.02, 0.16, "#5a3428")
	_ball("wick", Vector3(0, 0.2, 0), Vector3(0.06, 0.1, 0.06), "#ffb040")


func _pose_crawler(s: float, w: float, a: float, hurt: float, d: float, clip: String) -> void:
	for i in 6:
		var wave := sin(s - i * 1.1) * (0.055 if clip == "walk" else 0.01)
		j["b%d" % i].position = Vector3(0, 0.15 + maxf(wave, 0.0) + (w * 0.3 * maxf(0.0, 1.0 - i * 0.34)) + a * 0.05 - d * 0.08, (-0.42 + i * 0.17) * (1.0 - w * 0.2 + a * 0.2) - a * 0.1)
		j["b%d" % i].rotation_degrees.x = (w * 34.0 if i < 3 else 0.0) + hurt * 20.0
		j["b%d" % i].scale = Vector3(1.0, 1.0 - d * 0.6, 1.0)


func _make_biter() -> void:
	_joint("body", Vector3(0, 0.45, 0))
	for side: float in [-1.0, 1.0]:
		_joint("half%d" % side, Vector3.ZERO, "body")
		_box("half%d" % side, Vector3(0, side * 0.09, -0.3), Vector3(0.6, 0.06, 0.62), "#8a2f4a" if side > 0.0 else "#74283e")
		_box("half%d" % side, Vector3(0, side * 0.04, -0.28), Vector3(0.52, 0.07, 0.54), "#f4e8c8")
		_box("half%d" % side, Vector3(0, side * 0.125, -0.3), Vector3(0.2, 0.03, 0.2), "#e0b04a")
		for i in 4:
			_cone("half%d" % side, Vector3(-0.21 + i * 0.14, side * -0.03, -0.55), 0.05, 0.0, 0.14, "#ffffff", Vector3(0 if side < 0.0 else 180, 0, 0))
	_ball("body", Vector3(0, 0, 0.0), Vector3(0.3, 0.13, 0.06), "#5a2034")
	for side: float in [-1.0, 1.0]:
		_ball("half1", Vector3(side * 0.16, 0.16, -0.42), Vector3(0.06, 0.07, 0.06), "#fff0a0")
	_joint("mark", Vector3(0, -0.02, -0.4), "half-1")
	_box("mark", Vector3(0.1, -0.02, -0.28), Vector3(0.09, 0.03, 0.3), "#e84a4a")


func _pose_biter(s: float, w: float, a: float, hurt: float, d: float, clip: String) -> void:
	var open := 26.0 + sin(s) * (22.0 if clip == "walk" else 0.0) + w * 40.0 - a * 22.0 + hurt * 20.0
	j["half1"].rotation_degrees.x = open * (1.0 - d) + d * 100.0
	j["half-1"].rotation_degrees.x = -open * (1.0 - d)
	j.body.position.y = 0.45 + sin(s) * 0.05 - d * 0.4
	j.body.rotation_degrees = Vector3(w * 22.0 - a * 12.0, 0, hurt * 30.0 + d * 20.0)
	j.mark.rotation_degrees.x = sin(s + 1.0) * 24.0 - 20.0


## A stone thing that sits still until you come near.
func _make_sitter() -> void:
	_joint("body", Vector3(0, 0.5, 0))
	_ball("body", Vector3(0, 0, 0.02), Vector3(0.24, 0.32, 0.24), "#7a8298")
	_ball("body", Vector3(0, -0.02, -0.14), Vector3(0.16, 0.22, 0.12), "#98a2b4")
	_joint("head", Vector3(0, 0.36, -0.14), "body")
	_ball("head", Vector3.ZERO, Vector3(0.19, 0.18, 0.2), "#7a8298")
	_ball("head", Vector3(0, -0.07, -0.17), Vector3(0.12, 0.08, 0.1), "#98a2b4")
	for side: float in [-1.0, 1.0]:
		_cone("head", Vector3(side * 0.13, 0.2, 0.02), 0.06, 0.0, 0.28, "#c8ccd4", Vector3(20, 0, side * -24))
		_ball("head", Vector3(side * 0.09, 0.03, -0.17), Vector3(0.045, 0.035, 0.035), "#ff5a3a")
		_joint("wing%d" % side, Vector3(side * 0.12, 0.16, 0.18), "body")
		_wing("wing%d" % side, side, 0.8, "#59617a", "#98a2b4")
		_joint("arm%d" % side, Vector3(side * 0.2, 0.12, -0.12), "body")
		_ball("arm%d" % side, Vector3(0, -0.2, -0.04), Vector3(0.075, 0.24, 0.085), "#7a8298")
		_ball("arm%d" % side, Vector3(0, -0.44, -0.1), Vector3(0.1, 0.07, 0.12), "#98a2b4")
		_joint("leg%d" % side, Vector3(side * 0.2, -0.2, 0.06), "body")
		_ball("leg%d" % side, Vector3(0, -0.06, -0.1), Vector3(0.11, 0.15, 0.2), "#7a8298")
		_ball("leg%d" % side, Vector3(0, -0.25, -0.16), Vector3(0.09, 0.055, 0.16), "#98a2b4")


func _pose_sitter(s: float, w: float, a: float, hurt: float, d: float, clip: String) -> void:
	var fold := 1.0 if clip == "walk" else 0.0
	for side: float in [-1.0, 1.0]:
		j["wing%d" % side].rotation_degrees = Vector3(70.0 * fold - 20.0 * w, side * -50.0 * fold, side * (30.0 * fold + 60.0 * w + sin(s) * 3.0 - 10.0 * a))
		j["arm%d" % side].rotation_degrees.x = w * -30.0 + a * 120.0 + d * 90.0
		j["leg%d" % side].rotation_degrees.x = a * -70.0 + d * 40.0
	j.body.position.y = 0.5 - w * 0.1 + a * 0.1 - d * 0.3
	j.body.rotation_degrees.x = w * 10.0 - a * 34.0 + hurt * 26.0 - d * 80.0
	j.head.rotation_degrees.x = sin(s) * 4.0 * fold + w * 20.0 + a * 24.0


## The lady of the cellars: a mountain of melted wax with a crown of candles.
func _make_tallow() -> void:
	_joint("body", Vector3(0, 0, 0))
	_ball("body", Vector3(0, 0.28, 0.0), Vector3(0.95, 0.42, 0.85), "#c8a868")
	_ball("body", Vector3(0, 0.7, 0.02), Vector3(0.66, 0.6, 0.6), "#dcc488")
	_joint("chest", Vector3(0, 1.1, 0), "body")
	_ball("chest", Vector3(0, 0.14, 0), Vector3(0.46, 0.46, 0.42), "#e8d49c")
	for a in 11:
		var way := TAU * a / 11.0
		_ball("body", Vector3(cos(way) * 0.62, 0.52 + 0.14 * sin(a * 2.3), sin(way) * 0.56), Vector3(0.1, 0.3 + 0.08 * cos(a * 1.7), 0.1), "#f0e2b4")
	_joint("head", Vector3(0, 0.66, -0.1), "chest")
	_ball("head", Vector3.ZERO, Vector3(0.27, 0.32, 0.27), "#f4e8c0")
	_ball("head", Vector3(0, -0.1, -0.25), Vector3(0.1, 0.13, 0.05), "#5a1a24")
	for side: float in [-1.0, 1.0]:
		_ball("head", Vector3(side * 0.12, 0.08, -0.23), Vector3(0.075, 0.09, 0.05), "#3a1420")
		_ball("head", Vector3(side * 0.12, 0.08, -0.265), Vector3(0.03, 0.035, 0.03), "#ff9a2a")
		_ball("head", Vector3(side * 0.2, -0.1, -0.12), Vector3(0.05, 0.2, 0.05), "#fff6dc")
		_joint("arm%d" % side, Vector3(side * 0.42, 0.26, -0.05), "chest")
		_ball("arm%d" % side, Vector3(side * 0.06, -0.26, -0.02), Vector3(0.15, 0.34, 0.15), "#e8d49c")
		_joint("fore%d" % side, Vector3(side * 0.08, -0.52, 0), "arm%d" % side)
		_ball("fore%d" % side, Vector3(0, -0.2, -0.05), Vector3(0.13, 0.28, 0.13), "#f0e2b4")
		_ball("fore%d" % side, Vector3(0, -0.46, -0.08), Vector3(0.18, 0.16, 0.18), "#f4e8c0")
	_joint("crown", Vector3(0, 0.22, 0), "head")
	for a in 5:
		var way := TAU * a / 5.0 + 0.3
		var at := Vector3(cos(way) * 0.2, 0.12, sin(way) * 0.2)
		_cone("crown", at, 0.055, 0.05, 0.3, "#c84a4a")
		_ball("crown", at + Vector3(0, 0.25, 0), Vector3(0.06, 0.12, 0.06), "#ffb040")
		_ball("crown", at + Vector3(0, 0.2, 0), Vector3(0.04, 0.06, 0.07), "#fff0a0")


func _pose_tallow(s: float, w: float, a: float, hurt: float, d: float, clip: String) -> void:
	var sway := sin(s) if clip == "walk" else 0.0
	j.body.scale = Vector3(1.0 + 0.03 * sway + 0.1 * w + d * 0.5, 1.0 - 0.03 * sway - 0.12 * w + 0.05 * a - d * 0.72, 1.0 + 0.1 * w + d * 0.4)
	j.chest.rotation_degrees = Vector3(w * 12.0 - a * 16.0 + hurt * 14.0, 0, sway * 4.0)
	j.head.rotation_degrees = Vector3(w * 14.0 - a * 6.0 + hurt * 18.0, 0, -sway * 6.0)
	for side: float in [-1.0, 1.0]:
		j["arm%d" % side].rotation_degrees = Vector3(10.0 + w * 140.0 + a * 60.0 + sway * 8.0 * side, 0, side * (14.0 + w * 14.0))
		j["fore%d" % side].rotation_degrees.x = 26.0 + w * 26.0 - a * 10.0
