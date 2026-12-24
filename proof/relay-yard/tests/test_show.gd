extends SceneTree
## Headless tests of the show around the rules: title menu, settings, sounds, endings, the fox.
## Run from proof/relay-yard:  godot --headless --fixed-fps 60 -s tests/test_show.gd

var failures: int = 0
var yard: Yard
var kept_settings: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		failures += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	var path := "user://settings.json"
	var had := FileAccess.file_exists(path)
	if had:
		kept_settings = FileAccess.get_file_as_string(path)
	_write(path, "{ broken")   # a damaged settings file must not stop the game
	var title := (load("res://title.tscn") as PackedScene).instantiate()
	root.add_child(title)
	yard = title.yard
	yard.game.save_path = "user://test_show_save.json"
	await _frames(20)
	_check(title.settings.language == "en", "a damaged settings file gives the defaults")
	_check(root.gui_get_focus_owner() is Button, "the title starts with a button focused (keyboard and controller)")
	_check(yard.game.run_time == 0.0 and yard.game.hazard_time == 0.0, "the game waits behind the title")
	var small := 0
	for b: Control in title.menu.find_children("*", "BaseButton", true, false):
		small += 1 if b.size.y < 48.0 else 0
	_check(small == 0, "every title button is at least 48 px high")
	title.settings.language = "fr"
	title.settings.effects = false
	title.settings.instant_text = true
	title.settings.music = 0.0
	title._apply()
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "music at 0 is silent")
	_check(get_nodes_in_group("style_effects").all(func(n: Node) -> bool: return not n.visible), "screen effects switch off")
	_check(JSON.parse_string(FileAccess.get_file_as_string(path)).language == "fr", "settings are saved")
	title.settings.language = "en"
	title._apply()
	title.play()
	await _frames(30)
	_check(yard.game.run_time > 0.3 and yard.player.controls_enabled, "Play starts the run")
	await _test_sounds_and_walk()
	for which: String in ["send", "keep", "quiet"]:
		await _test_ending(which)
	title.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_show_save.json"))
	if had:
		_write(path, kept_settings)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("RESULT: %s (%d failed)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _test_sounds_and_walk() -> void:
	var p := yard.player
	var played := yard.sounds.played
	p.input_override = Vector2(-1.0, 0.0)
	await _frames(50)
	_check(yard.art.walker_moves.current_animation == "walk", "running plays the walk animation")
	_check(played.get("step", 0) >= 2, "%d footsteps in about 4 m" % played.get("step", 0))
	p.input_override = Vector2.ZERO
	await _frames(60)
	_check(yard.art.walker_moves.current_animation == "idle", "standing plays idle")
	var gap := Vector2(yard.art.fox.global_position.x - p.global_position.x, yard.art.fox.global_position.z - p.global_position.z).length()
	_check(gap < YardArt.FOX_GAP + 0.3, "the fox caught up (%.2f m away)" % gap)
	p.jump_request = true
	await _frames(10)
	_check(yard.art.walker_moves.current_animation == "jump" and played.get("jump", 0) == 1, "a jump has its animation and one sound")
	await _frames(60)
	_check(played.get("land", 0) >= 1, "landing has a sound")


func _test_ending(which: String) -> void:
	var game := yard.game
	game.retry()
	await _frames(2)
	_check(yard.art.gate_light.light_energy == 0.0, which + ": retry puts the gate lamp out")
	yard.player.input_override = Vector2.ZERO
	yard.player.global_position = Vector3(RunGame.PICKUP_POS.x, YardPlayer.HEIGHT * 0.5 + 0.01, RunGame.PICKUP_POS.z)
	await _frames(3)
	if which != "quiet":
		yard.story.runner.flags[which] = true
	yard.player.global_position = Vector3(RunGame.EXIT_POS.x, YardPlayer.HEIGHT * 0.5 + 0.01, RunGame.EXIT_POS.z)
	await _frames(3)
	_check(game.state == RunGame.State.WON and yard.ending.playing == which and yard.ending.camera.current, which + ": the ending plays with its own camera")
	yard.ending.stop()   # skipped at once: the end state must still be right
	var lit := yard.art.wall_lamps.filter(func(l: Node3D) -> bool: return l.get_node("Glass").visible).size()
	_check(yard.rig.camera.current and yard.art.gate_light.light_energy > 1.0 and yard.art.boat_light.visible == (which == "send")
		and yard.art.sun.light_energy < 0.2 and lit == (YardArt.WALL_LAMPS if which == "keep" else 0), "%s: skipping leaves the right lamps on (%d on the wall)" % [which, lit])
