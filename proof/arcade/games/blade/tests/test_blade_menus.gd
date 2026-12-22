extends BlaRun
## Menus: how to play, settings, pause that really stops the world, controller, losing all lives, the way back to the list of games.


func run() -> void:
	await open("menus", {"seen": ["start", "foundry_0"]})
	await frames(12)
	for row in 2:
		await press(ActInput.DOWN)
	await press(ActInput.JUMP)
	check(game.mode == BlaGame.Mode.HOW, "how to play")
	await frames(10)
	await press(ActInput.JUMP)
	for row in 3:
		await press(ActInput.DOWN)
	await press(ActInput.JUMP)
	check(game.mode == BlaGame.Mode.SETTINGS, "settings")
	await press(ActInput.DOWN)
	await press(ActInput.LEFT)
	await press(ActInput.LEFT)
	check(is_equal_approx(game.save.data.music, 0.6) and is_equal_approx(SndBox.volume("Music"), 0.6), "two steps left: music at 0.6")
	await press(ActInput.DOWN)
	await press(ActInput.DOWN)
	await press(ActInput.JUMP)
	check(game.save.data.calm and ActJuice.calm, "less motion is on")
	await press(ActInput.JUMP)
	check(not ActJuice.calm, "and off")
	await _escape()
	check(game.mode == BlaGame.Mode.TITLE and is_equal_approx(BlaSave.open().data.music, 0.6), "Escape leads back, the volume is on the disk")
	await frames(12)
	await press(ActInput.JUMP)
	await play_until(BlaGame.Mode.MAP, 200)
	await frames(12)
	await press(ActInput.LEFT)
	await press(ActInput.JUMP)
	await frames(40)
	check(game.pick == 3 and game.mode == BlaGame.Mode.MAP, "the tower stays shut without three sparks")
	await press(ActInput.RIGHT)
	await press(ActInput.JUMP)
	for i in 60:
		if game.mode != BlaGame.Mode.PLAY:
			await physics_frame
	await frames(60)
	check(game.stage != null and game.stage.id == "foundry", "the foundry starts")
	await _pad(JOY_BUTTON_START)
	check(game.mode == BlaGame.Mode.PAUSE and paused, "Start on a controller makes a pause")
	check(BlaKeys.pad and BlaKeys.of("dash") == "B", "and the game now names controller buttons")
	var clock := game.stage.clock
	var at := game.stage.hero.position
	bot.send(ActInput.RIGHT)
	await frames(30)
	bot.send(0)
	check(game.stage.clock == clock and game.stage.hero.position == at, "nothing moves in the pause")
	await _escape()
	check(game.mode == BlaGame.Mode.PLAY and not paused, "Escape goes on")
	await press(ActInput.JUMP)
	for life in BlaGame.LIVES:
		check(game.lives == BlaGame.LIVES - life, "%d lives" % game.lives)
		await frames(10)
		game.stage.hero.hurt.safe = 0
		game.stage.hero.take({"damage": 99, "dir": 1})
		await frames(130)
	check(game.mode == BlaGame.Mode.OVER, "three lives lost: the lamp is out")
	await press(ActInput.DOWN)
	await press(ActInput.JUMP)
	await frames(40)
	check(game.mode == BlaGame.Mode.MAP, "back to the map")
	await _escape()
	await frames(50)
	check(game.mode == BlaGame.Mode.TITLE, "Escape leads to the title")
	current_scene = game
	await _escape()
	await frames(10)
	check(current_scene != null and current_scene.scene_file_path == Launcher.MAIN, "and from there back to the list of games")


func _escape() -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_ESCAPE
		e.keycode = KEY_ESCAPE
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await frames(3)


func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await frames(3)
