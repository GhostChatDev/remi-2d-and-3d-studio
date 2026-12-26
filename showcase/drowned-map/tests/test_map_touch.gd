extends TestKit
## The thumb buttons of this game: their places on every phone, the joystick, the page where they are moved, and that all of it is remembered.

const PHONES: Dictionary = {"phone": Vector2(844, 390), "small phone": Vector2(667, 375), "tablet": Vector2(1024, 768)}

var game: MapGame


func run() -> void:
	MapKeys.file = "user://test_touch_keys.cfg"
	MapSettings.file = "user://test_touch_set.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MapSettings.file))
	_places()
	TchPad.fingers = true
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_touch_"
	await frames(4)
	check(game.screens.top != null and game.screens.top.what == "title" and TchPad._one.spots.buttons.is_empty(), "no game buttons over the title menu: %d" % TchPad._one.spots.buttons.size())
	game.screens.start("new", 1)
	await frames(4)
	while game.screens.top != null:
		game.screens.close()
	await frames(4)
	await _runs()
	await _moves()
	_levels()
	MapSettings.places = {}
	MapSettings.now = MapSettings.USUAL.duplicate()
	MapSettings.touch()
	TchPad.fingers = false
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


func _places() -> void:
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/data/touch.json")).play
	check(TchLayout.problems(layout).is_empty(), "no problems: %s" % [TchLayout.problems(layout)])
	for phone: String in PHONES:
		var view: Vector2 = PHONES[phone]
		var p := TchLayout.place(layout, view, 1.0)
		var all: Array = p.buttons + [p.pad]
		var apart := INF
		var inside := true
		var small := INF
		for i in all.size():
			inside = inside and Rect2(Vector2.ZERO, view).encloses(Rect2(all[i].at - Vector2.ONE * all[i].r, Vector2.ONE * 2.0 * all[i].r))
			small = minf(small, all[i].r * 2.0)
			for k in i:
				apart = minf(apart, all[i].at.distance_to(all[k].at) - all[i].r - all[k].r)
		check(all.size() == 12 and inside and apart >= 2.0 and small >= 44.0, "%s: %d things, %.1f apart, the smallest %.0f wide" % [phone, all.size(), apart, small])


func _runs() -> void:
	var pad := TchPad._one
	check(pad.layout.move == "joy", "a joystick, no cross")
	var at: Vector2 = pad.spots.pad.at
	var r: float = pad.spots.pad.r
	var from := game.stage.remi.position.x
	pad._touch(0, at)
	pad._slide(0, at + Vector2(r * 0.9, r * 0.35), Vector2.ZERO)
	await frames(3)
	check(Input.is_action_pressed("act_right") and not Input.is_action_pressed("act_down"), "a thumb a little low runs, and doesn't duck")
	for i in 40:
		await physics_frame
	pad._lift(0)
	await frames(5)
	check(game.stage.remi.position.x > from + 60.0 and not Input.is_action_pressed("act_right"), "he runs and stops: %.0f px" % (game.stage.remi.position.x - from))
	var far := pad._face.size * Vector2(0.40, 0.36)
	check(pad.what_is_at(far).is_empty(), "usually the stick stays where it is")
	MapSettings.turn("touch_stick")
	check(pad.what_is_at(far).get("kind", "") == "pad", "or it comes to the thumb")
	pad._touch(0, far)
	check(pad._middle == far, "right under it")
	pad._lift(0)
	MapSettings.turn("touch_stick")
	check(game.screens.button_name("act_right") == ">" and game.screens.button_name("act_attack") == "STRIKE", "signs show what is under the thumbs")


func _moves() -> void:
	game.screens.open("settings")
	game.screens.open("touch")
	game.screens.open("layout")
	await frames(3)
	var page: MapPageLayout = game.screens.top
	var pad := TchPad._one
	check(TchPad.editing and pad.visible and not pad.spots.buttons.is_empty(), "the page shows the buttons of the game")
	var goal := pad._face.size * Vector2(0.5, 0.75)
	_press(page, page._spot("RB").at, true)
	var m := InputEventMouseMotion.new()
	m.position = goal
	page._gui_input(m)
	_press(page, goal, false)
	check(page.chosen == "RB" and (page._spot("RB").at as Vector2).distance_to(goal) < 2.0, "he drags one to where he wants it")
	var r: float = page._spot("RB").r
	page._grows(MapPageLayout.STEP)
	check(page._spot("RB").r > r * 1.05 and not Input.is_action_pressed("act_attack"), "makes it larger, and nothing is struck")
	MapSettings.places = {}
	MapSettings.read()
	check(MapSettings.places.has("RB") and absf(float(MapSettings.places.RB[0]) - 0.5) < 0.01, "remembered: %s" % MapSettings.places)
	page.by_id("usual").pressed.emit()
	check(MapSettings.places.is_empty() and (page._spot("RB").at as Vector2).distance_to(goal) > 50.0, "and all as before")
	while game.screens.top != null:
		game.screens.close()
	await frames(3)
	check(not TchPad.editing, "then they are buttons again")


func _levels() -> void:
	var parts: Array = []
	for i in 5:
		MapSettings.now.graphics = i
		game._picture()
		if i > 0:
			parts.append(game.view.part)
	check(parts == [0.5, 0.67, 0.82, 1.0], "low, medium, high, ultra draw more and more: %s" % [parts])
	for word: String in MapPageSettings.SAYS:
		for i in int(MapSettings.MOST.get(word, 1)) + 1:
			var key := "map_ui.%s_%d" % [word, i]
			check(game.tale.book.t(key) != key and game.tale.book.t(key) != "", "%s has a word" % key)


func _press(page: MapPageLayout, at: Vector2, down: bool) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.position = at
	b.pressed = down
	page._gui_input(b)
