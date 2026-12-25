class_name MapPageTouch
extends MapPageSettings
## The thumb buttons on a sheet of paper: how large, how clear, how the stick behaves, a buzz; and the way to the page where they are moved.

const TOUCH: Array = [["touch_stick", 1], ["touch_size", 4], ["touch_clear", 3], ["touch_buzz", 1]]


func _title() -> String:
	return "map_ui.touch_page"


func _lines(all: Control) -> void:
	all.add_child(look.button(t("map_ui.layout"), func() -> void: host.open("layout"), "layout"))
	for line: Array in TOUCH:
		all.add_child(_line(line[0], line[1]))
	all.add_child(look.button(t("map_ui.back"), host.close, "back"))


func first() -> String:
	return "layout"
