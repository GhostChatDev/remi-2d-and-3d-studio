extends TestKit
## A controller as for a sword fight: Triangle talks to whoever is beside him (and throws no sparks), Square drinks what lies on the red slot.

var game: MapGame


func run() -> void:
	MapKeys.file = "user://test_pad_use_keys.cfg"
	MapSettings.file = "user://test_pad_use.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MapKeys.file))
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_pad_use_"
	MapKeys.usual()
	await frames(3)
	game.screens.start("new", 1)
	await frames(3)
	while game.screens.top != null:
		game.screens.close()
	game.whisper.hush()
	await frames(4)
	await _talk()
	await _drink()
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


func _button(b: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _press(b: JoyButton) -> void:
	_button(b, true)
	await frames(3)
	_button(b, false)
	await frames(3)


func _talk() -> void:
	var henna := game.room.thing("henna")
	check(henna != null, "Henna is on the landing")
	game.stage.remi.place(game.stage.stands(henna.position.x - 60.0))
	game.tale.now.flags.append("mote")                          # so that Triangle would throw sparks if nobody stood here
	await frames(20)
	await _press(JOY_BUTTON_A)
	await frames(30)
	while game.screens.top != null:
		game.screens.close()
	game.stage.remi.place(game.stage.stands(henna.position.x - 60.0))
	await frames(30)
	check(game.screens.by_pad, "the game knows a controller is used")
	check(game.screens.use_name() in ["Y", "Triangle", "X"], "the word before Talk is the button: %s" % game.screens.use_name())
	var sparks_before: int = game.stage.scene.sparks.thrown
	await _press(JOY_BUTTON_Y)
	await frames(6)
	check(game.screens.top != null and game.screens.top.what == "talk", "Triangle talks to her: %s" % [game.screens.top.what if game.screens.top != null else "nothing"])
	check(game.stage.scene.sparks.thrown == sparks_before, "and throws no sparks at her")
	while game.screens.top != null:
		game.screens.close()
	await frames(10)


func _drink() -> void:
	var t := game.tale
	var remi := game.stage.remi
	remi.place(game.stage.stands(900.0))
	remi.hurt.safe = 9999
	t.bag.add("health_potion", 1)
	remi.hp = 20
	await frames(4)
	var before: int = game.stage.scene.sparks.thrown
	await _press(JOY_BUTTON_Y)
	await frames(10)
	check(game.stage.scene.sparks.thrown > before, "where nobody stands, Triangle is still her sparks")
	await frames(40)
	await _press(JOY_BUTTON_X)
	check(remi.hp == 80 and t.bag.count("health_potion") == 0, "Square drinks the health potion: %d" % remi.hp)
