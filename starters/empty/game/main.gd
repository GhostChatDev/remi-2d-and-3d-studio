class_name GameMain
extends Node
## The first scene. Until there is a game it says so. The first thing of yours: take the words out and put in a gray box that moves.

var words := Label.new()


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("#1c2436"))
	words.text = "%s\n\nNothing here yet. It begins in game/main.gd" % ProjectSettings.get_setting("application/config/name")
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override("font_size", 32)
	words.add_theme_color_override("font_color", Color("#f4e8c8"))
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(words)
