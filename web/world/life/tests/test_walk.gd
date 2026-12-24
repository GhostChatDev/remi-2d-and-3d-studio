extends SceneTree
## Rules of the hero on foot, without a screen:  godot --headless --fixed-fps 60 -s test_walk.gd
## He is steered through a yard with walls, a kerb, a narrow alley and people. The camera must never be in a wall or have one between him and it.
const Walk := preload("../city_walk.gd")
const WALLS: Array = [[-6, 6, -9, -8, 5], [-6, -5, -8, 8, 5], [5, 6, -8, 8, 5], [-6, 6, 8, 9, 5], [-1.2, 1.2, -2, 1, 3], [-5, -2.6, 2, 2.6, 4], [-2.6, -2.2, 2, 8, 4]]
var bad: PackedStringArray = []


class Folk:
	var them := PackedVector3Array([Vector3(3, 0.15, -4), Vector3(3.2, 0.15, 3)])
	func nearby(_at: Vector3, _far: float) -> PackedVector3Array:
		return them


func ok(what: String, yes: bool, more: Variant = "") -> void:
	print(("ok   " if yes else "BAD  ") + what + "  " + str(more))
	if not yes:
		bad.append(what)


func box(world: Node3D, a: Vector3, b: Vector3) -> void:
	var s := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = b - a
	s.position = (a + b) / 2.0
	s.add_child(c)
	world.add_child(s)


func _initialize() -> void:
	go.call_deferred()


func go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	box(world, Vector3(-20, -1, -20), Vector3(20, 0, 20))
	box(world, Vector3(1.6, -0.5, -20), Vector3(20, 0.15, 20))      # a pavement 0.15 m high
	for w: Array in WALLS:
		box(world, Vector3(w[0], -0.5, w[2]), Vector3(w[1], w[4], w[3]))
	var h: CharacterBody3D = Walk.new()
	h.crowd = Folk.new()
	h.position = Vector3(-3.6, 0.05, -5)
	world.add_child(h)
	var in_wall := 0
	var hidden := 0
	var through := 0
	var fastest := 0.0
	var jolt := 0.0
	var was: Vector3 = h.camera.global_position
	var was_head := h.global_position
	var high := 0.0
	var moves := {}
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	var far := 0.0
	var was_tall := 0.0
	var spin := 0.0
	var was_turn := 0.0
	for i in 7200:                                           # two minutes
		if i % 50 == 0:
			h.push = Vector2.ZERO if dice.randf() < 0.12 else Vector2(dice.randf_range(-1, 1), dice.randf_range(-0.4, 1.0)).normalized() * [0.5, 0.7, 1.0][dice.randi() % 3]
		if i % 90 < 30:
			h._look(Vector2(dice.randf_range(-0.05, 0.09), dice.randf_range(-0.02, 0.02)))
		await physics_frame
		var c: Vector3 = h.camera.global_position
		for w: Array in WALLS:
			if c.x > w[0] - 0.12 and c.x < w[1] + 0.12 and c.z > w[2] - 0.12 and c.z < w[3] + 0.12 and c.y < w[4]:
				in_wall += 1
		var q := PhysicsRayQueryParameters3D.create(h.global_position + Vector3.UP * 1.5, c)
		q.exclude = [h.get_rid()]
		if not h.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			hidden += 1
		if c.y < 0.1:
			in_wall += 1
		for p: Vector3 in h.crowd.them:
			if Vector2(p.x - h.position.x, p.z - h.position.z).length() < 0.42:
				through += 1
		var gone := h.global_position - was_head
		var v := Vector2(gone.x, gone.z).length() * 60.0
		var tall: float = h.figure.global_position.y
		if i > 5:
			jolt = maxf(jolt, absf(tall - was_tall) * 60.0)
		was_tall = tall
		fastest = maxf(fastest, v)
		high = maxf(high, h.position.y)
		moves[h.now_move] = moves.get(h.now_move, 0) + 1
		if h.reach > 0.7 and i > 0:
			spin = maxf(spin, absf(wrapf(h.figure.rotation.y - was_turn, -PI, PI)) * 60.0)
		was_turn = h.figure.rotation.y
		was_head = h.global_position
		was = c
		far = maxf(far, h.reach)
	ok("the camera is never in a wall or in the ground", in_wall == 0, in_wall)
	ok("no wall between him and the camera", hidden == 0, hidden)
	ok("he walks through nobody", through == 0, through)
	ok("never faster than running", fastest < h.RUN + 0.6, "%.2f m/s" % fastest)
	ok("a kerb is no jolt", jolt < 3.0, "%.1f m/s up or down" % jolt)
	ok("he steps up the kerb and stays on the ground", high > 0.13 and high < 0.3, "%.2f m" % high)
	ok("stands, walks and runs", moves.size() == 3, moves)
	ok("the camera goes back when there is room", far > h.BACK - 0.1, "%.1f m" % far)
	ok("he stays in the yard", absf(h.position.x) < 6 and absf(h.position.z) < 9, h.position)
	# turning round takes a moment
	h.push = Vector2(0, 0.6)
	h.look_turn = 0.0
	h.position = Vector3(3.8, 0.2, 0)
	for i in 60:
		await physics_frame
	h.push = Vector2(0, -0.6)
	h.follows = false
	var t := 0
	while t < 120 and absf(wrapf(h.figure.rotation.y - PI, -PI, PI)) > 0.15:
		await physics_frame
		t += 1
	ok("he turns round softly", t > 8 and t < 50, "%.2f s" % (t / 60.0))
	print("GOOD" if bad.is_empty() else "BAD: " + ", ".join(bad))
	world.free()
	quit(0 if bad.is_empty() else 1)
