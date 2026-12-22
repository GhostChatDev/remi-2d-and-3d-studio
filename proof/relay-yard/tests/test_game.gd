extends SceneTree
## Headless tests of the game rules (pickup, locked exit, hazard, retry, win and restart) and of
## pause and the local save file.
## Run from proof/relay-yard:  godot --headless --fixed-fps 60 -s tests/test_game.gd

const TEST_SAVE: String = "user://test_relay_yard_save.json"

var yard: Yard
var game: RunGame
var failures: int = 0


func _initialize() -> void:
	yard = (load("res://main.tscn") as PackedScene).instantiate() as Yard
	root.add_child(yard)
	_run.call_deferred()


func _run() -> void:
	await _frames(2)
	game = yard.game
	game.save_path = TEST_SAVE  # never touch the real save
	_remove_save()
	# The game already read the real save file when it started: forget it, so the tests
	# begin from a fresh game on every machine.
	game.load_save()
	game.retry()
	await _test_exit_locked_then_open()
	await _test_hazard()
	await _test_retry()
	await _test_three_wins()
	await _test_pause()
	await _test_save()
	_remove_save()
	print("RESULT: %s (%d failed)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		failures += 1


func _remove_save() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _put(pos: Vector3, feet_y: float = 0.0) -> void:
	var p := yard.player
	p.input_override = Vector2.ZERO
	p.global_position = Vector3(pos.x, YardPlayer.HEIGHT * 0.5 + 0.01 + feet_y, pos.z)
	p.velocity = Vector3.ZERO


func _test_exit_locked_then_open() -> void:
	_put(RunGame.EXIT_POS)
	await _frames(5)
	_check(game.state == RunGame.State.PLAYING and not game.has_pickup, "standing at the exit with no key: the run goes on (state %d)" % game.state)
	_check(game.try_exit() == false, "the exit refuses before the pickup")
	_check(game.wins == 0, "no win was counted")
	_put(RunGame.PICKUP_POS)
	await _frames(3)
	_check(game.has_pickup, "walking onto the key takes it")
	_put(RunGame.EXIT_POS)
	await _frames(3)
	_check(game.state == RunGame.State.WON, "the exit opens after the pickup and the run is won")
	_check(game.wins == 1, "one win counted (%d)" % game.wins)
	_check(not yard.player.controls_enabled, "controls are off after the win")


func _test_hazard() -> void:
	game.retry()
	await _frames(1)
	_put(game.hazard_position())
	await _frames(2)
	_check(game.state == RunGame.State.LOST, "touching the hazard loses")
	# A jump clears it: the feet are above the hazard's height.
	game.retry()
	await _frames(1)
	_put(game.hazard_position(), RunGame.HAZARD_HEIGHT + 0.3)
	await _frames(1)
	_check(game.state == RunGame.State.PLAYING, "feet above the hazard (%.1f m): no hit" % (RunGame.HAZARD_HEIGHT + 0.3))
	# Moving: the hazard is at different places at different times and stays inside its limits.
	var lo := 99.0
	var hi := -99.0
	for i in 400:
		var x := RunGame.hazard_x_at(i / 30.0)
		lo = minf(lo, x)
		hi = maxf(hi, x)
	_check(lo >= RunGame.HAZARD_X_MIN - 0.001 and hi <= RunGame.HAZARD_X_MAX + 0.001 and hi - lo > 3.9, "the hazard slides between %.1f and %.1f m" % [lo, hi])
	var x0 := game.hazard_position().x
	_put(Vector3(5.0, 0.0, 5.0))
	await _frames(30)
	_check(absf(game.hazard_position().x - x0) > 0.5, "the hazard moves while playing")


func _test_retry() -> void:
	game.retry()
	await _frames(1)
	_put(RunGame.PICKUP_POS)
	await _frames(3)
	_put(game.hazard_position())
	await _frames(2)
	_check(game.state == RunGame.State.LOST and game.has_pickup, "lost with the key in hand")
	game.retry()
	_check(game.state == RunGame.State.PLAYING, "retry: playing again")
	_check(not game.has_pickup, "retry: the key is back")
	_check(game.hazard_time == 0.0 and game.run_time == 0.0, "retry: hazard and timer are at the start")
	_check(yard.player.controls_enabled, "retry: controls are on")
	_check(yard.player.global_position.distance_to(Yard.SPAWN) < 0.001, "retry: player is back at the spawn")


func _win_once() -> void:
	game.retry()
	await _frames(1)
	_put(RunGame.PICKUP_POS)
	await _frames(3)
	_put(RunGame.EXIT_POS)
	await _frames(3)


func _test_three_wins() -> void:
	game.wins = 0
	for i in 3:
		await _win_once()
		_check(game.state == RunGame.State.WON and game.wins == i + 1, "win and restart, round %d: won, wins = %d" % [i + 1, game.wins])
		game.retry()
		_check(game.state == RunGame.State.PLAYING and not game.has_pickup and yard.player.controls_enabled, "restart, round %d: a clean run" % [i + 1])


func _test_pause() -> void:
	game.retry()
	await _frames(2)
	_put(Vector3(5.0, 0.0, 5.0))
	await _frames(2)
	yard.player.input_override = Vector2(-1.0, 0.0)
	await _frames(5)
	game.toggle_pause()
	var p0 := yard.player.global_position
	var h0 := game.hazard_time
	await _frames(30)
	_check(game.paused and yard.player.global_position.distance_to(p0) < 0.001, "pause stops movement (moved %.4f m)" % yard.player.global_position.distance_to(p0))
	_check(game.hazard_time == h0, "pause stops the hazard and the clock")
	game.toggle_pause()
	await _frames(15)
	var moved := yard.player.global_position.distance_to(p0)
	_check(not game.paused and moved > 0.5, "resume restores movement (moved %.3f m)" % moved)
	_check(not yard.get_tree().paused, "the tree is not paused after resume")
	yard.player.input_override = Vector2.ZERO
	# Pause does nothing once the run is over.
	game.lose()
	game.toggle_pause()
	_check(not game.paused, "pause is ignored after the run is lost")
	game.retry()


func _write(text: String) -> void:
	var f := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _fresh() -> RunGame:
	var g := RunGame.new(yard.player)
	g.save_path = TEST_SAVE
	return g


func _test_save() -> void:
	_remove_save()
	var g0 := _fresh()
	g0.load_save()
	_check(g0.wins == 0 and g0.best_time < 0.0 and not g0.save_was_damaged, "no save file: a fresh start, not damage")
	g0.free()
	game.wins = 0
	game.best_time = -1.0
	await _win_once()
	var wins_before := game.wins
	var best_before := game.best_time
	var g1 := _fresh()  # a restart: a new object that reads the file
	g1.load_save()
	print("NUMBER: saved wins %d, best time %.3f s" % [g1.wins, g1.best_time])
	_check(g1.wins == wins_before and g1.wins == 1 and absf(g1.best_time - best_before) < 0.001 and g1.best_time > 0.0, "a finished run survives a restart")
	g1.free()
	for bad: String in ["", "not json at all {{{", "[1,2,3]", "{\"version\":99,\"wins\":1,\"best_time\":2.0}",
			"{\"version\":1,\"wins\":\"many\",\"best_time\":2.0}", "{\"version\":1,\"wins\":-5,\"best_time\":2.0}", "{\"version\":1}",
			"{\"version\":1,\"wins\":2,\"best_time\":-3.0}", "\u0001\u0002 binary"]:
		_write(bad)
		var g := _fresh()
		g.load_save()
		_check(g.wins == 0 and g.best_time < 0.0 and g.save_was_damaged, "damaged save %s: no crash, fresh start" % bad.substr(0, 24).replace("\u0001", "?").replace("\u0002", "?"))
		g.free()
	# After a damaged file, a new win writes a good file again.
	_write("garbage")
	game.load_save()
	_check(game.save_was_damaged and game.wins == 0, "the live game also survives a damaged file")
	await _win_once()
	var g2 := _fresh()
	g2.load_save()
	_check(g2.wins == 1 and not g2.save_was_damaged, "the next win repairs the save file")
	g2.free()
