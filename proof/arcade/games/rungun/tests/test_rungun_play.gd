extends TestKit
## The real game from its title to the end: a bot (run_bot.gd) holds the real buttons, falls, goes on, beats both bosses,
## sees the count and comes back to the title. Then the menus: pause, volume, two players, leaving.

const MOST_STEPS: int = 26000

var game: RunGame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)


func run() -> void:
	RunScore.path = "user://test_brass_play.json"
	if FileAccess.file_exists(RunScore.path):
		DirAccess.remove_absolute(RunScore.path)
	game = load(JSON.parse_string(FileAccess.get_file_as_string("res://games/rungun/game.json")).scene).instantiate()
	root.add_child(game)
	await frames(50)
	check(game.mode == RunGame.Mode.TITLE, "the game opens with its title")
	await _menus()
	await _whole_game()
	await _two()
	game.leave()
	await frames(5)
	check(current_scene != null and current_scene.scene_file_path == Launcher.MAIN, "leaving goes back to the launcher")
	DirAccess.remove_absolute(RunScore.path)


func _menus() -> void:
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	check(game.mode == RunGame.Mode.HOW, "how to play is in the title menu")
	await _key(KEY_ENTER)
	await _key(KEY_ENTER)
	check(game.mode == RunGame.Mode.PLAY and not game.two, "one player starts")
	await frames(60)
	await _key(KEY_ESCAPE)
	var x := game.stage.heroes[0].position.x
	Input.action_press("run1_right")
	await frames(20)
	Input.action_release("run1_right")
	check(paused and game.stage.heroes[0].position.x == x, "pause holds everything")
	var before := SndBox.volume("Music")
	await _key(KEY_DOWN)
	await _key(KEY_LEFT)
	await _key(KEY_LEFT)
	near(SndBox.volume("Music"), before - 0.2, 0.02, "the volume goes down in the pause")
	SndBox.set_volume("Music", before)
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	check(ActJuice.calm, "less motion can be switched on")
	await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)
	check(game.mode == RunGame.Mode.PLAY and not paused and not ActJuice.calm, "and on it goes")


func _whole_game() -> void:
	var bot := RunBot.new()
	var parts := {}
	var bosses := {}
	var guns := {}
	var rode := false
	var steps := 0
	var blind := 0
	while steps < MOST_STEPS and game.mode in [RunGame.Mode.PLAY, RunGame.Mode.CONTINUE]:
		steps += 1
		if game.mode == RunGame.Mode.CONTINUE:
			bot.let_go()
			await frames(25)
			await tap("run_ok")
			await frames(2)
			continue
		if not parts.has(game.part_i):
			parts[game.part_i] = steps
		var h := game.stage.heroes[0]
		guns[h.gun_id] = true
		rode = rode or h.st == "ride"
		if game.stage.boss != null and is_instance_valid(game.stage.boss):
			bosses[game.stage.boss.title] = true
		bot.step(game.stage)
		await physics_frame
		if game.stage != null and parts.has(game.part_i) and steps > parts[game.part_i] + 5:
			blind += int(game.view.small.get_camera_2d() != game.stage.camera)
	bot.let_go()
	check(blind == 0, "the picture follows the play in every part (%d steps without a camera)" % blind)
	check(game.mode == RunGame.Mode.COUNT, "the bot plays from the first step to the end: %d steps (%.1f minutes), %d times gone on, %d musicians" % [steps, steps / 3600.0, game.score.continues, game.score.band()])
	check(parts.size() == 5 and bosses.size() == 2, "through 5 parts %s and past %s" % [parts, bosses.keys()])
	check(guns.size() >= 5 and rode, "with the guns %s and on the walker" % [guns.keys()])
	var before := game.score.total()
	var waited := 0
	while not game.count_over() and waited < 2000:
		waited += 1
		await physics_frame
	check(game.count_over() and game.score.total() > before, "the count ends after %d steps and gives points: %d, then %d" % [waited, before, game.score.total()])
	check(int(RunScore.best().get("points", 0)) == game.score.total(), "the best result is saved")
	await frames(70)
	await _key(KEY_ENTER)
	check(game.mode == RunGame.Mode.WON, "the end")
	await frames(70)
	await _key(KEY_ENTER)
	check(game.mode == RunGame.Mode.TITLE, "and back to the title")


func _two() -> void:
	await frames(50)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await frames(50)
	check(game.two and game.stage.heroes.size() == 2, "two players start")
	var a := game.stage.heroes[0]
	var b := game.stage.heroes[1]
	var from := [a.position.x, b.position.x]
	var e := InputEventKey.new()
	e.physical_keycode = KEY_D
	e.pressed = true
	Input.parse_input_event(e)
	await frames(20)
	check(a.position.x > from[0] + 20 and b.position.x == from[1], "D moves only the first")
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await frames(3)
	for i in 3:                                     # the first one loses all lives, the second plays on
		a.fly_in(a.position)
		a.chute = false
		a.hurt.safe = 0
		b.hurt.safe = 1000
		a.take({"damage": 1, "dir": 1})
		await frames(RunGame.BACK_AFTER + 3)
	check(game.mode == RunGame.Mode.PLAY and a.st == "dead" and game.score.lives[0] < 0, "one player out: the other plays on")
	b.hurt.safe = 0
	game.score.lives[1] = 0
	b.take({"damage": 1, "dir": 1})
	await frames(RunGame.BACK_AFTER + 3)
	check(game.mode == RunGame.Mode.CONTINUE, "both out: go on?")
	await _key(KEY_ESCAPE)
	check(game.mode == RunGame.Mode.LOST, "no: all is quiet")
	await frames(70)
	await _key(KEY_ENTER)
	check(game.mode == RunGame.Mode.TITLE, "title again")
