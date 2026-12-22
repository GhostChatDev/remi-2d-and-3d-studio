class_name DialogueBox
extends CanvasLayer
## Shows one line of a DialogueRunner: name, typed text, choices. Keyboard, controller and touch
## all work through Godot's own ui_accept / ui_up / ui_down and real buttons.

signal finished

const FONT_PX: int = 28              # px at 1280 x 720
const TOUCH_MIN_PX: float = 56.0     # px, height of a choice button

var runner: DialogueRunner
var chars_per_second: float = 50.0   # 0 = instant (a setting)
var panel: PanelContainer
var name_label: Label
var text_label: Label
var choice_box: VBoxContainer
var shown: float = 0.0


func _init(p_runner: DialogueRunner) -> void:
	runner = p_runner


func _ready() -> void:
	layer = 5
	panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#12161fee")
	style.set_corner_radius_all(10)
	style.set_content_margin_all(22.0)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 32)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = 170.0
	panel.offset_right = -170.0
	panel.gui_input.connect(_on_panel_input)
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(column)
	name_label = _label(column, 22, Color("#ffc36b"))
	text_label = _label(column, FONT_PX, Color("#f4efe4"))
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.custom_minimum_size.y = FONT_PX * 2.9  # two lines, so the box does not jump
	choice_box = VBoxContainer.new()
	column.add_child(choice_box)
	hide()


func _label(parent: Node, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func open(list: String) -> void:
	runner.start(list)
	_show_line()


func close() -> void:
	runner.node_id = ""
	hide()


func _show_line() -> void:
	for b in choice_box.get_children():
		choice_box.remove_child(b)
		b.queue_free()
	visible = runner.active()
	if not visible:
		finished.emit()
		return
	var speaker: String = runner.node().speaker
	name_label.text = tr(speaker) if speaker != "" else ""
	name_label.visible = speaker != ""
	text_label.text = tr(runner.node().text)
	shown = 0.0 if chars_per_second > 0.0 else 1.0
	text_label.visible_ratio = shown
	if shown >= 1.0:
		_show_choices()


func _process(delta: float) -> void:
	if not visible or shown >= 1.0:
		return
	shown = minf(shown + delta * chars_per_second / maxf(1.0, text_label.text.length()), 1.0)
	text_label.visible_ratio = shown
	if shown >= 1.0:
		_show_choices()


func _show_choices() -> void:
	if choice_box.get_child_count() > 0:
		return
	var list := runner.choices()
	for i in list.size():
		var b := Button.new()
		b.text = tr(list[i].text)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = TOUCH_MIN_PX
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(func() -> void:
			runner.choose(i)
			_show_line())
		choice_box.add_child(b)
		if i == 0:
			b.grab_focus()


## First press: finish the line. Second press: next line. A choice waits for a real answer.
func press() -> void:
	if shown < 1.0:
		shown = 1.0
		text_label.visible_ratio = 1.0
		_show_choices()
	elif runner.choices().is_empty():
		runner.advance()
		_show_line()


func _on_panel_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		press()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_accept") or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		press()
