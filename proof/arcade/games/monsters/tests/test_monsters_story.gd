extends TestKit
## A bot plays the whole story from the title to the credits through the buttons of the real game, once with each
## first creature; then the real scene is opened and real input events are sent to it.

const Bot := preload("res://games/monsters/tests/mur_bot.gd")
const FILE: String = "user://test_murmur_story.save"
const MOST_STEPS: int = 150000
const MOST_BATTLES: int = 65       # a story of five maps: training in the grass must stay short


func run() -> void:
	await _real_scene()
	for row: Array in [[3, "fernip", 3], [5, "kindlam", 4], [7, "dribblet", 8]]:
		_play(row[0], row[1], row[2])
	var silent := ["menu", "select", "step", "hit_light", "hit_mid", "hit_heavy", "catch", "level_up", "heal", "door", "ko"].filter(
		func(id: String) -> bool: return not MurUi.heard.has(id))
	check(silent.is_empty(), "every sound was asked for in one play %s" % [silent])
	MonSave.remove(FILE)


func _play(place: int, starter: String, seed_n: int) -> void:
	MonSave.remove(FILE)
	var g := MurGame.new()
	g.save_path = FILE
	g.rng.seed = seed_n
	g.options = {"text": 3, "show": false}
	var bot := Bot.new(g)
	bot.starter_place.x = place
	while g.mode != MurGame.Mode.CREDITS and bot.steps < MOST_STEPS:
		bot.one()
	check(g.mode == MurGame.Mode.CREDITS and g.flags.has("done"), "%s: from the title to the credits in %d steps, %d battles, %d lost" % [starter, bot.steps, bot.battles, bot.lost])
	check(bot.battles <= MOST_BATTLES, "%s: %d battles, at most %d" % [starter, bot.battles, MOST_BATTLES])
	check(g.first == starter and g.team.owned.has("vesperal"), "%s: the bell spirit came along" % starter)
	for flag: String in ["warden_note", "wren_stair_done", "wren_top_done"]:
		check(g.flags.has(flag), "%s: %s" % [starter, flag])
	var state := MonSave.read(FILE)
	check(not state.is_empty() and "done" in state.state.flags, "%s: the end is saved" % starter)
	for i in 2000:
		g.step(0)
	g.step(MurPad.A)
	for i in 40:
		g.step(0)
	check(g.mode == MurGame.Mode.TITLE and g.title_lines()[0] == "continue", "%s: after the credits one can go on from the title" % starter)
	g.free()


func _key(key: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = key
	e.keycode = key
	e.pressed = down
	Input.parse_input_event(e)


func _hit(key: Key, hold: int = 3) -> void:
	_key(key, true)
	await frames(hold)
	_key(key, false)
	await frames(3)


func _real_scene() -> void:
	var main: Control = load("res://games/monsters/main.tscn").instantiate()
	root.add_child(main)
	var g: MurGame = main.game
	g.save_path = FILE
	g.options.text = 3
	MonSave.remove(FILE)
	g._looked = -1
	await frames(4)
	check(g.mode == MurGame.Mode.TITLE and main._view.size == Vector2i(240, 160), "the scene opens with its title")
	await _hit(KEY_Z)
	await frames(40)
	for i in 30:
		if not g.busy():
			break
		await _hit(KEY_ENTER)
	check(g.mode == MurGame.Mode.WORLD and g.world.map.id == "home" and not g.busy(), "real keys start the story")
	await _hit(KEY_DOWN, 40)
	await _hit(KEY_LEFT, 20)
	await _hit(KEY_DOWN, 40)
	await frames(40)
	check(g.world.map.id == "low_reed", "real keys walk out of the house")
	await _hit(KEY_ESCAPE)
	check(g.menu.open(), "Escape opens the menu")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_B
	pad.pressed = true
	Input.parse_input_event(pad)
	await frames(3)
	check(not g.menu.open(), "the controller closes it")
	pad = pad.duplicate()
	pad.pressed = false
	Input.parse_input_event(pad)
	await frames(2)
	main.queue_free()
	await frames(2)
