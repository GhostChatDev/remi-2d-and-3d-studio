extends TestKit
## The real game, played with a controller: events of real buttons, from the title into the first place, and every kind of move that begins on them.

var game: MapGame


func run() -> void:
	MapKeys.file = "user://test_pads_keys.cfg"
	MapSettings.file = "user://test_pads_set.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MapKeys.file))
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_pads_"
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.screens.top.rebuild()
	await frames(20)
	for i in 1200:                                  # only with the button of the controller: title, new game, whoever speaks at the start
		if game.stage != null and not game.is_quiet() and game.stage.remi.on_floor and game.screens.top == null:
			break
		if i % 12 == 0:
			await _press(JOY_BUTTON_A, 2)
		await physics_frame
	check(game.stage != null and not game.is_quiet(), "into the game with the controller alone")
	check(game.screens.by_pad, "the game knows that a controller is used")
	if game.stage == null:
		return
	var hero := game.stage.remi
	for one: Array in [["dart", [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_RIGHT]], ["cartwheel", [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT]], ["fountain", [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP]], ["great_round", [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]]]:
		await _rests(hero)
		for b: int in one[1]:
			await _press(b, 3)
			await frames(2)
		await _press(JOY_BUTTON_RIGHT_SHOULDER, 2)
		await frames(3)
		check(hero.st == "attack" and hero.move_name == one[0], "%s on the cross and the stroke: %s %s" % [one[0], hero.st, hero.move_name])
	await _rests(hero)
	_button(JOY_BUTTON_LEFT_SHOULDER, true)
	await frames(2)
	_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	await frames(20)
	check(hero.st == "spin", "the guard held and a stroke, both held: the whirl, %s" % hero.st)
	_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	_button(JOY_BUTTON_LEFT_SHOULDER, false)
	await _rests(hero)
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await frames(2)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await frames(2)
	check(hero.st == "tongue", "the left trigger: the tongue, %s" % hero.st)
	await _rests(hero)
	var from := hero.position.x
	_axis(JOY_AXIS_LEFT_X, 0.5)
	await frames(50)
	check(hero.strolls and hero.state().clip == "walk", "the stick half way: he strolls, %s" % hero.state().clip)
	var slow := absf(hero.position.x - from)
	from = hero.position.x
	_axis(JOY_AXIS_LEFT_X, 1.0)
	await frames(50)
	check(not hero.strolls and absf(hero.position.x - from) > slow * 1.8, "all the way: he runs, %.0f and %.0f px" % [slow, absf(hero.position.x - from)])
	_axis(JOY_AXIS_LEFT_X, 0.0)
	await _rests(hero)
	await _press(JOY_BUTTON_START, 2)
	await frames(6)
	check(game.screens.top != null and game.screens.top.what == "settings", "Start stops the game")
	game.screens.close()
	await frames(20)
	MapPads.one.gone.emit()
	await frames(6)
	check(game.screens.top != null and game.screens.top.what == "settings", "a controller that is gone stops it too")
	game.screens.open("moves")
	await frames(6)
	check(game.screens.top.what == "moves", "the page of all his moves opens")
	await _press(JOY_BUTTON_B, 2)
	await frames(10)
	check(game.screens.top == null or game.screens.top.what != "moves", "and closes with the same button as all pages")
	MapKeys.usual()
	game.queue_free()


func _rests(hero: RemiHero) -> void:
	for i in 200:
		await physics_frame
		if hero.st == "stand" and hero.t > 30:
			return


func _button(code: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = code as JoyButton
	e.pressed = down
	Input.parse_input_event(e)


func _press(code: int, n: int) -> void:
	_button(code, true)
	await frames(n)
	_button(code, false)
	await physics_frame


func _axis(which: int, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = which as JoyAxis
	e.axis_value = value
	Input.parse_input_event(e)
