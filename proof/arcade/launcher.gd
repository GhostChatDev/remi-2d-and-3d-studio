class_name Launcher
extends Control
## The front door: lists every games/<name>/game.json and starts the one you choose.
## game.json: {"title": "...", "line": "one sentence", "scene": "res://games/<name>/main.tscn", "order": 1}

const MAIN: String = "res://main.tscn"


static func games() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for folder in DirAccess.get_directories_at("res://games"):
		var path := "res://games/%s/game.json" % folder
		if not FileAccess.file_exists(path):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
			var game: Dictionary = json.data
			game["folder"] = folder
			out.append(game)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.get("order", 99) < b.get("order", 99))
	return out


func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color("#15131f")
	back.set_anchors_preset(PRESET_FULL_RECT)
	add_child(back)
	var list := VBoxContainer.new()
	list.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 48)
	list.add_theme_constant_override("separation", 10)
	add_child(list)
	var title := Label.new()
	title.text = "STUDIO ARCADE"
	title.add_theme_font_size_override("font_size", 48)
	list.add_child(title)
	var first: Button = null
	for game in games():
		var b := Button.new()
		b.text = "%s   -   %s" % [game.title, game.line]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(func() -> void: get_tree().change_scene_to_file(game.scene))
		list.add_child(b)
		if first == null:
			first = b
	if first != null:
		first.grab_focus()
