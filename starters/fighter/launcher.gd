class_name Launcher
extends Control
## The first page: the name, one line, the keys and PLAY. All it says stands in game.json of the game in games/; leaving the game leads back here.

const MAIN: String = "res://main.tscn"
const BACK := Color("#120e1c")
const INK := Color("#f6f0ff")
const LIGHT := Color("#ffc65c")

var about: Dictionary = {}
var play: Button


## The name for the title screen of the game, in capitals: what project.godot says, so a new name shows there too.
static func title_name() -> String:
	var long := str(ProjectSettings.get_setting("application/config/name"))
	if long.length() > 28:                       # more does not fit: cut between two words
		var cut := long.left(29).rfind(" ")
		long = long.left(cut if cut > 0 else 28)
	return long.strip_edges().to_upper()


## The size of the big letters there, 4, 3 or 2, so that the name fits across the picture.
static func title_size() -> int:
	var long := title_name().length()
	return 4 if long <= 10 else (3 if long <= 14 else 2)


static func game() -> Dictionary:
	for folder in DirAccess.get_directories_at("res://games"):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://games/%s/game.json" % folder))
		if data is Dictionary:
			return data
	return {}


func _ready() -> void:
	TchPad.finish()
	about = game()
	var back := ColorRect.new()
	back.color = BACK
	back.set_anchors_preset(PRESET_FULL_RECT)
	add_child(back)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(PRESET_FULL_RECT)
	add_child(middle)
	var page := VBoxContainer.new()
	page.custom_minimum_size.x = 860
	page.add_theme_constant_override("separation", 14)
	middle.add_child(page)
	page.add_child(_words(ProjectSettings.get_setting("application/config/name"), 60, INK))
	page.add_child(_words(about.get("line", ""), 24, Color(INK, 0.8)))
	var keys := GridContainer.new()
	keys.columns = 3
	keys.add_theme_constant_override("h_separation", 36)
	for row: Array in about.get("keys", []):
		for i in 3:
			var cell := _words(row[i], 20, LIGHT if i == 0 else INK)
			cell.custom_minimum_size.x = [330, 250, 200][i]
			keys.add_child(cell)
	page.add_child(keys)
	play = Button.new()
	play.text = "PLAY"
	play.custom_minimum_size = Vector2(260, 84)
	play.size_flags_horizontal = SIZE_SHRINK_CENTER
	play.add_theme_font_size_override("font_size", 34)
	play.pressed.connect(start)
	page.add_child(play)
	play.grab_focus()


func start() -> void:
	SndBox.stop_music(0.3)
	TchPad.begin(about.get("touch", {}))
	get_tree().change_scene_to_file(about.scene)


func _words(text: String, px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	return l


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		TchPad.fingers = true
	elif event is InputEventKey:
		TchPad.fingers = false
