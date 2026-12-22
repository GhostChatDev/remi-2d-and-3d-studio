extends TestKit
## Every pixel game and fighter with a menu layout, played with real touches: few buttons in menus and stories, all of them once it is played.

const GAMES: Dictionary = {"street": 60, "blade": 40, "castle": 60, "rungun": 20}       # how many taps on YES at most

const SAVES: String = "user://thumbs_test_%s.json"


func run() -> void:
	root.size = Vector2i(844, 390)
	StrSave.place = SAVES % "street"
	CasSave.path = SAVES % "castle"
	BlaSave.path = SAVES % "blade"
	_clean()
	for game: String in GAMES:
		TchPad.fingers = true
		TchPad.begin(JSON.parse_string(FileAccess.get_file_as_string("res://games/%s/game.json" % game)).touch)
		change_scene_to_file("res://games/%s/main.tscn" % game)
		await frames(30)
		check(TchPad._asked == "menu" and _names() == ["A", "B", "START"], "%s: the title has only yes, back and pause: %s" % [game, _names()])
		var taps := 0
		while TchPad._asked == "menu" and taps < GAMES[game]:
			taps += 1
			await thumb("A")
			await frames(16)
		check(TchPad._asked == "play" and _names().size() >= 5, "%s: after %d taps on YES it is played, with all buttons" % [game, taps])
		await frames(150)
		await thumb("START")
		await frames(12)
		check(TchPad._asked == "menu", "%s: the pause has few again" % game)
	_clean()
	TchPad.finish()
	TchPad.fingers = false


func _clean() -> void:
	for file: String in DirAccess.get_files_at("user://"):
		if file.begins_with("thumbs_test_"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + file))


func _names() -> Array:
	var out: Array = TchPad._one.spots.buttons.map(func(b: Dictionary) -> String: return b.name)
	return out


func thumb(which: String) -> void:
	for down: bool in [true, false]:
		var found: Array = TchPad._one.spots.buttons.filter(func(b: Dictionary) -> bool: return b.name == which)
		var e := InputEventScreenTouch.new()
		e.position = root.get_final_transform() * (found[0].at if not found.is_empty() else Vector2.ZERO)
		e.pressed = down
		Input.parse_input_event(e)
		await frames(4)
