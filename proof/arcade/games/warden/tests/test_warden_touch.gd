extends TestKit
## The title of the real game under a finger: a tap on a line chooses it, and the last line leads back to the arcade without an error.

var g: WarGame


func run() -> void:
	root.size = Vector2i(844, 390)
	TchPad.fingers = true
	TchPad.begin(JSON.parse_string(FileAccess.get_file_as_string("res://games/warden/game.json")).touch)
	change_scene_to_file("res://games/warden/main.tscn")
	await frames(2)
	g = current_scene
	while g.mode == WarGame.Mode.LOADING:
		await physics_frame
	await frames(20)
	await tap_at(g.menu._rows[1].get_center())
	check(g.menu.page() == "how", "a tap on How to play opens it: %s" % g.menu.page())
	g.menu.open("title")
	await frames(6)
	g.menu.at = g.menu.items().find("menu_leave")
	TchPad.send(JOY_BUTTON_A, true)
	await frames(3)
	TchPad.send(JOY_BUTTON_A, false)
	await frames(4)
	check(current_scene is Launcher, "Back to the arcade goes there")


func tap_at(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = root.get_final_transform() * at
		e.pressed = down
		Input.parse_input_event(e)
		await frames(4)
