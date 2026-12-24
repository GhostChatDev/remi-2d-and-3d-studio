extends TestKit
## The real game under a finger: a tap on a line chooses it, the YES button chooses the marked one, hints say what stands on the buttons,
## and the last line leads back to the arcade without an error.

var g: WarGame


func run() -> void:
	root.size = Vector2i(844, 390)
	WarSave.path = "user://warden_test_touch.json"
	_clean()
	TchPad.fingers = true
	TchPad.begin(JSON.parse_string(FileAccess.get_file_as_string("res://games/warden/game.json")).touch)
	change_scene_to_file("res://games/warden/main.tscn")
	await frames(2)
	g = current_scene
	while g.mode == WarGame.Mode.LOADING:
		await physics_frame
	await frames(20)
	await tap_at(g.menu._rows[g.menu.items().find("menu_how")].get_center())
	check(g.menu.page() == "how", "a tap on How to play opens it: %s" % g.menu.page())
	var yes: Vector2 = TchPad._one.spots.buttons.filter(func(b: Dictionary) -> bool: return b.name == "A")[0].at
	await tap_at(yes)
	check(g.menu.page() == "title", "YES on Back goes back: %s" % g.menu.page())
	g.menu.at = g.menu.items().find("menu_new")
	await tap_at(yes, 60)
	check(g.mode == WarGame.Mode.PLAY, "a slow YES on New watch starts it")
	var words := WarText.keys(WarText.t("hint_move") + WarText.t("hint_fight"), g.inp)
	check("Left thumb" in words and "swipe" in words and "[ROLL]" in words and "[STRIKE]" in words and not "W A S D" in words and not "click" in words, "the first hints name the buttons: %s" % words)
	g.go_title()
	await frames(6)
	await frames(6)
	g.menu.at = g.menu.items().find("menu_leave")
	TchPad.send(JOY_BUTTON_A, true)
	await frames(3)
	TchPad.send(JOY_BUTTON_A, false)
	await frames(4)
	check(current_scene is Launcher, "Back to the arcade goes there")
	_clean()


func _clean() -> void:
	for end: String in ["", ".old"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(WarSave.path + end))


func tap_at(at: Vector2, long: int = 4) -> void:
	for down: bool in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = root.get_final_transform() * at
		e.pressed = down
		Input.parse_input_event(e)
		await frames(long)
