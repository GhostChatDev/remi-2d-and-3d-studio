class_name MapPageKeys
extends TalScreen
## The buttons on a sheet of paper: choose a move, press the new key or the new button of the controller. Two moves change places if they want the same one.

var waits: String = ""                   # the move that gets a new button
var _since: int = 0


func build() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var middle := CenterContainer.new()
	middle.set_anchors_preset(PRESET_FULL_RECT)
	middle.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(middle)
	var sheet := PanelContainer.new()
	middle.add_child(sheet)
	var all := VBoxContainer.new()
	all.custom_minimum_size.x = minf(look.size * 24.0, look.view.x * 0.86)
	all.add_theme_constant_override("separation", look.px(0.1))
	sheet.add_child(all)
	var title := look.label(t("map_ui.press_new") if waits != "" else t("map_ui.keys"), 1.3, look.gold)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	all.add_child(title)
	for action in MapKeys.MOVES:
		all.add_child(_line(action))
	all.add_child(look.button(t("map_ui.keys_usual"), func() -> void:
		MapKeys.usual()
		rebuild(), "usual"))
	all.add_child(look.button(t("map_ui.back"), host.close, "back"))


func _line(action: String) -> Button:
	var b := look.button("", _wait.bind(action), action)
	b.custom_minimum_size.y = maxf(look.px(1.6), look.finger)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.offset_left = look.px(1.0)
	row.offset_right = -look.px(1.0)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(row)
	for spec: Array in [[t("move." + action), look.ink, 1.0], ["?" if waits == action else MapKeys.name_of(action, false), look.gold, 0.45], ["?" if waits == action else MapKeys.name_of(action, true), look.soft, 0.35]]:
		var l := look.short(spec[0], 1.05, spec[1])
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size_flags_vertical = SIZE_EXPAND_FILL
		l.size_flags_stretch_ratio = spec[2]
		row.add_child(l)
	return b


func _wait(action: String) -> void:
	waits = action
	_since = 0
	SndBox.play("select")
	rebuild()


func _physics_process(_delta: float) -> void:
	_since += 1
	if waits != "":
		host.set("_quiet", 3)                # what is pressed now is not for the menu


func _input(event: InputEvent) -> void:
	if waits == "" or _since < 6:
		return
	var pulls: bool = event is InputEventJoypadMotion and event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and event.axis_value > 0.6
	var of_pad: bool = pulls or event is InputEventJoypadButton and event.pressed
	if not of_pad and not (event is InputEventKey and event.pressed and not event.echo):
		return
	get_viewport().set_input_as_handled()
	var code: int = TchLayout.AXIS + event.axis if pulls else event.button_index if of_pad else (event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode)
	if code != KEY_ESCAPE and not MapKeys.put(waits, code, of_pad):
		return                               # that one belongs to the menus: it goes on waiting
	SndBox.play("coin")
	waits = ""
	rebuild()


func back() -> bool:
	if waits == "":
		return false
	waits = ""
	rebuild()
	return true


func first() -> String:
	return MapKeys.MOVES[4]
