extends SceneTree
## Headless tests of the 3D art: size, budget, feet on the floor, one material, animations, styles.
## Run from proof/relay-yard:  godot --headless --fixed-fps 60 -s tests/test_art.gd

const BUDGET: Dictionary = {"walker": 3000, "odrun": 3000, "fox": 1500, "tower": 4500, "pine": 600, "rock": 100}  # triangles

var failures: int = 0


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


## [box around everything, triangles, different materials]
func _measure(who: Node3D) -> Array:
	var box := AABB()
	var first := true
	var tris := 0
	var mats: Dictionary = {}
	for m: MeshInstance3D in who.find_children("*", "MeshInstance3D", true, false):
		var b := m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
		tris += m.mesh.surface_get_array_len(0) / 3
		mats[m.material_override] = true
	return [box, tris, mats.size()]


func _run() -> void:
	var mats := Style3D.materials("11-storybook-adventure")
	for spec: Array in [["walker", People.build(People.WALKER, mats, false), 1.8], ["odrun", People.build(People.ODRUN, mats, false), 1.6], ["fox", People.fox(mats, false), 0.7]]:
		root.add_child(spec[1])
		var m := _measure(spec[1])
		var box: AABB = m[0]
		_check(absf(box.end.y - spec[2]) < 0.12, "%s is %.2f m tall (wanted about %.1f)" % [spec[0], box.end.y, spec[2]])
		_check(absf(box.position.y) < 0.03, "%s: lowest point at y %.3f, so the feet touch the floor" % [spec[0], box.position.y])
		_check(m[1] <= BUDGET[spec[0]], "%s: %d triangles (budget %d)" % [spec[0], m[1], BUDGET[spec[0]]])
		_check(m[2] <= 2, "%s: %d materials" % [spec[0], m[2]])
	var g := Geo.new(true)
	Props.tower(g, Geo.new(true), 2.3, 6.8)
	_check(g.triangles() <= BUDGET.tower, "tower: %d triangles in one mesh (budget %d)" % [g.triangles(), BUDGET.tower])
	g = Geo.new(true)
	Props.pine(g, Vector3.ZERO, 7.0, Color.GREEN)
	_check(g.triangles() <= BUDGET.pine, "pine: %d triangles (budget %d)" % [g.triangles(), BUDGET.pine])
	g = Geo.new(true)
	Props.rock(g, Vector3.ZERO, 0.4, Color.GRAY)
	_check(g.triangles() <= BUDGET.rock, "rock: %d triangles (budget %d)" % [g.triangles(), BUDGET.rock])
	_test_normals()
	await _test_moves(mats)
	for id: String in Style3D.STYLES:
		var world := Node3D.new()
		root.add_child(world)
		Style3D.light_up(world, id, Vector3(1, 2, 1))
		if not Style3D.materials(id).main.shader is Shader or world.get_child_count() < 2:
			_check(false, id + " builds")
		world.free()
	_check(Style3D.STYLES.size() == 12, "%d styles build" % Style3D.STYLES.size())
	print("RESULT: %s (%d failed)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)


## A ball's faces must all look outwards, or the model has holes.
func _test_normals() -> void:
	var g := Geo.new(false)
	g.ball(Transform3D(), Vector3.ONE, Color.WHITE)
	g.box(Transform3D(), Vector3.ONE * 3.0, Color.WHITE)
	var wrong := 0
	for i in range(0, g.verts.size(), 3):
		var a := g.verts[i]
		var b := g.verts[i + 1]
		var c := g.verts[i + 2]
		if (a - c).cross(a - b).dot(a + b + c) <= 0.0 or g.normals[i].dot(a) <= 0.0:
			wrong += 1
	_check(wrong == 0, "%d of %d faces look the wrong way" % [wrong, g.triangles()])


func _test_moves(mats: Dictionary) -> void:
	var who := People.build(People.WALKER, mats, true)
	root.add_child(who)
	var player := Moves.add_to(who, Moves.PEOPLE)
	var lowest := 9.0
	for id: String in Moves.PEOPLE:
		player.play(id, 0.0)
		for i in 8:
			player.seek(i * player.get_animation(id).length / 8.0, true)
			lowest = minf(lowest, (_measure(who)[0] as AABB).position.y)
		await process_frame
	_check(lowest > -0.06, "no pose sinks more than 6 cm into the floor (lowest %.3f m)" % lowest)
	player.play("walk", 0.0)
	player.seek(0.0, true)
	var leg: Node3D = who.get_node("Hips/LegL")
	var front := leg.rotation.x
	player.seek(0.5, true)
	_check(front > 0.5 and leg.rotation.x < -0.5, "walk swings the leg from %.2f to %.2f rad" % [front, leg.rotation.x])
	player.seek(1.0, true)
	_check(absf(leg.rotation.x - front) < 0.01, "the walk ends where it starts, so the loop has no jump")
