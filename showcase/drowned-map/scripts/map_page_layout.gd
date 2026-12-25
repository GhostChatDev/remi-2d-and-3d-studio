class_name MapPageLayout
extends TalScreen
## The thumb buttons lie on the screen as in the game; he drags each one to where his thumb is, and makes it larger or smaller. Kept in MapSettings.places.

const STEP: float = 0.1
const LEAST: float = 0.6
const MOST: float = 1.8

var chosen: String = "A"
var _drags: bool = false
var _off: Vector2 = Vector2.ZERO


func _enter_tree() -> void:
	TchPad.edit(true)


func _exit_tree() -> void:
	TchPad.edit(false)


func build() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.10, 0.07, 0.09, 0.62)
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dim.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(dim)
	var ring := Control.new()
	ring.set_anchors_preset(PRESET_FULL_RECT)
	ring.mouse_filter = MOUSE_FILTER_IGNORE
	ring.draw.connect(func() -> void:
		var b := _spot(chosen)
		if not b.is_empty():
			ring.draw_arc(b.at, b.r * 1.16, 0.0, TAU, 48, Color("#ffd27a"), look.size * 0.16, true))
	add_child(ring)
	var top_ := CenterContainer.new()
	top_.set_anchors_preset(PRESET_TOP_WIDE)
	top_.offset_top = look.px(0.8)
	top_.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(top_)
	var sheet := PanelContainer.new()
	top_.add_child(sheet)
	var all := VBoxContainer.new()
	all.custom_minimum_size.x = minf(look.size * 19.0, look.view.x * 0.5)
	all.add_theme_constant_override("separation", look.px(0.2))
	sheet.add_child(all)
	var title := look.label(t("map_ui.layout_how"), 1.0, look.gold)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	all.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", look.px(0.3))
	all.add_child(row)
	var name_ := look.short(t("map_ui.layout_stick") if chosen == "MOVE" else t("map_ui.layout_pause") if chosen == "START" else TchPad.word_of(TchLayout.CODES[chosen]), 1.1, look.ink)
	name_.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_.size_flags_vertical = SIZE_EXPAND_FILL
	row.add_child(name_)
	for spec: Array in [["-", -STEP, "smaller"], ["+", STEP, "larger"]]:
		var b := look.button(spec[0], _grows.bind(spec[1]), spec[2])
		b.custom_minimum_size = Vector2(maxf(look.px(2.6), look.finger * 1.2), maxf(look.px(1.9), look.finger))
		row.add_child(b)
	all.add_child(look.button(t("map_ui.keys_usual"), func() -> void:
		MapSettings.places = {}
		_keep()
		rebuild(), "usual"))
	all.add_child(look.button(t("map_ui.layout_done"), host.close, "done"))


func _spot(which: String) -> Dictionary:
	if not is_instance_valid(TchPad._one):
		return {}
	var spots := TchPad._one.spots
	if which == "MOVE":
		return spots.pad
	for b: Dictionary in spots.buttons:
		if b.name == which:
			return b
	return {}


func _under(at: Vector2) -> String:
	var best := ""
	var near := 1.25
	for b: Dictionary in TchPad._one.spots.buttons + [TchPad._one.spots.pad]:
		if not b.is_empty() and at.distance_to(b.at) / b.r < near:
			near = at.distance_to(b.at) / b.r
			best = b.get("name", "MOVE")
	return best


## A finger comes here as the mouse the engine makes of it, so both work.
func _gui_input(event: InputEvent) -> void:
	if not is_instance_valid(TchPad._one):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var which := _under(event.position)
			if which != "":
				chosen = which
				_drags = true
				_off = _spot(which).at - event.position
				SndBox.play("select")
				rebuild()
		elif _drags:
			_drags = false
			MapSettings.save()
	elif event is InputEventMouseMotion and _drags:
		_puts(event.position + _off, _grown())
		queue_redraw()
		for c in get_children():
			(c as Control).queue_redraw()


func _grown() -> float:
	return MapSettings.places[chosen][2] if MapSettings.places.has(chosen) else 1.0


func _puts(at: Vector2, k: float) -> void:
	MapSettings.places[chosen] = [clampf(at.x / look.view.x, 0.0, 1.0), clampf(at.y / look.view.y, 0.0, 1.0), k]
	MapSettings.touch()


func _grows(by: float) -> void:
	var b := _spot(chosen)
	if not b.is_empty():
		_puts(b.at, clampf(_grown() + by, LEAST, MOST))
		_keep()
		rebuild()


func _keep() -> void:
	MapSettings.save()
	MapSettings.touch()
	SndBox.play("menu")


func first() -> String:
	return "done"
