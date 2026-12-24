extends SceneTree
## Headless tests of Ember Post. A bot finishes the whole level with real input.
## Run from proof/ember-post:  godot --headless --fixed-fps 60 -s tests/test_post.gd

const T: float = Fox.T

var game: EmberPost
var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _put(column: float, up: float = 0.0) -> void:
	game.fox.velocity = Vector2.ZERO
	game.fox.position = Vector2(column * T, EmberPost.ground_y(int(column)) - Fox.SIZE.y * 0.5 - 1.0 - up)


func _run() -> void:
	game = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await _frames(3)
	_check(Level.problems().is_empty(), "the level text has no mistakes %s" % [Level.problems()])
	_check(game.state == EmberPost.State.TITLE and game.clock == 0.0, "the title waits")
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	await _frames(3)
	_check(game.state == EmberPost.State.PLAYING and game.fox.is_on_floor(), "jump starts the run, and that press is not a jump")
	await _test_jump()
	await _test_forgiveness()
	await _test_rules()
	await _test_bot()
	print("RESULT: %s (%d failed)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)


func _jump(hold: int) -> float:
	_put(8.5)
	await _frames(10)
	var floor_y := game.fox.position.y
	var top := floor_y
	Input.action_press("jump")
	for i in 60:
		await physics_frame
		if i == hold:
			Input.action_release("jump")
		top = minf(top, game.fox.position.y)
	Input.action_release("jump")
	return (floor_y - top) / T


func _test_jump() -> void:
	var full: float = await _jump(40)
	_check(absf(full - 3.5) < 0.1, "a held jump is %.2f tiles high (wanted 3.5)" % full)
	var short: float = await _jump(4)
	_check(short < full * 0.65, "a tapped jump is only %.2f tiles high" % short)
	_put(6.5)
	await _frames(10)
	var from := game.fox.position.x
	Input.action_press("right")
	await _frames(60)
	Input.action_release("right")
	_check(absf((game.fox.position.x - from) / T - 8.0) < 0.6, "runs %.2f tiles in the first second (top speed 8)" % ((game.fox.position.x - from) / T))


func _test_forgiveness() -> void:
	game.new_run()
	_put(26.6)   # the edge of the first hole
	await _frames(5)
	Input.action_press("right")
	var left_at := -1
	for i in 60:
		await physics_frame
		if not game.fox.is_on_floor():
			left_at = i
			break
	await _frames(3)
	Input.action_press("jump")
	await _frames(2)
	_check(left_at >= 0 and game.fox.velocity.y < 0.0, "a jump 3 steps after the edge still counts (coyote)")
	Input.action_release("jump")
	Input.action_release("right")
	_put(8.5, 1.0 * T)
	var y := game.fox.position.y
	for i in 60:
		await physics_frame
		if game.fox.position.y > y + 0.75 * T:
			break
	Input.action_press("jump")
	await _frames(6)
	_check(game.fox.velocity.y < 0.0, "a jump pressed just before landing still counts (buffer)")
	Input.action_release("jump")


func _test_rules() -> void:
	game.new_run()
	await _frames(2)
	_put(game.goal.x / T)
	await _frames(3)
	_check(game.state == EmberPost.State.PLAYING, "the last lamp waits for every ember")
	_put(game.lamps[0].pos.x / T)
	await _frames(3)
	_put(game.brambles[0].x / T)
	await _frames(3)
	_check(game.falls == 1 and game.fox.frozen, "brambles hurt")
	await _frames(40)
	_check(absf(game.fox.position.x - game.lamps[0].pos.x) < 2.0 and not game.fox.frozen, "back at the lit lamp after half a second")
	for safe: Vector2 in game.lamps.map(func(l: Dictionary) -> Vector2: return l.pos) + [game.start]:
		_put(safe.x / T)
		await _frames(1)
	for i in game.lamps.size():
		var near := game.sweepers.any(func(s: Vector2) -> bool: return absf(s.x - game.lamps[i].pos.x) < EmberPost.SWEEP + 1.0 * T)
		_check(not near, "lamp %d is out of reach of every sweeper" % (i + 1))


## Runs right, jumps at holes, steps, brambles and sweepers. If this simple bot can do it, a person can.
func _test_bot() -> void:
	game.new_run()
	game.played.clear()
	var land := Level.land()
	Input.action_press("right")
	var hold := 0
	var steps := 0
	while game.state == EmberPost.State.PLAYING and steps < 60 * 90:
		steps += 1
		await physics_frame
		var fox := game.fox
		if hold > 0:
			hold -= 1
			if hold == 0:
				Input.action_release("jump")
			continue
		if not fox.is_on_floor():
			continue
		var x := fox.position.x / T
		var here := int(x)
		var ahead := mini(int(x + 0.95), land.length() - 1)
		var need: bool = land[ahead] == "." or (land[here] != "." and int(land[ahead]) > int(land[here]))
		for b in game.brambles:
			need = need or (b.x / T - x > 0.0 and b.x / T - x < 1.7)
		for i in game.sweepers.size():
			var d := game.sweeper_x(i) / T - x
			need = need or (d > 0.0 and d < 2.2)
		for e in game.embers:
			need = need or (not e.taken and e.pos.y < fox.position.y - 2.0 * T and absf(e.pos.x / T - x - 2.0) < 0.3)
		if need:
			# A small step needs only a tap; everything else the full jump.
			var tap: bool = land[ahead] != "." and int(land[ahead]) - int(land[here]) == 1
			for e in game.embers:
				tap = tap and (e.taken or e.pos.y > fox.position.y - 2.0 * T or absf(e.pos.x / T - x - 2.0) > 1.5)
			Input.action_press("jump")
			hold = 8 if tap else 26
	Input.action_release("right")
	Input.action_release("jump")
	_check(game.state == EmberPost.State.WON, "the bot finishes: %.1f s, %d falls, %d of %d embers, at column %d" % [game.clock, game.falls, game.taken(), game.embers.size(), int(game.fox.position.x / T)])
	_check(game.played.get("key", 0) == game.embers.size(), "one sound for each ember")
