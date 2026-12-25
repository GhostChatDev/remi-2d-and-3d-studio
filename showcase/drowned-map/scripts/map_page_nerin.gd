class_name MapPageNerin
extends TalScreen
## Nerin's ten skills: a drop for each, full when she can do it. The first press shows one, the next chooses what she does when he calls her.

const BLUE := Color("#1f8fa3")
const LEAD := Color("#2b2a30")

var _shown: String = ""
var _name: Label
var _says: Label
var _state: Label
var _drops: Dictionary = {}


func build() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var middle := CenterContainer.new()
	middle.set_anchors_preset(PRESET_FULL_RECT)
	middle.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(middle)
	var sheet := PanelContainer.new()
	middle.add_child(sheet)
	var all := VBoxContainer.new()
	all.custom_minimum_size.x = minf(look.size * 34.0, look.view.x * 0.92)
	all.add_theme_constant_override("separation", look.px(0.25))
	sheet.add_child(all)
	all.add_child(look.label(t("map_ui.nerin"), 1.35, look.gold))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", look.px(0.5))
	grid.add_theme_constant_override("v_separation", 0)
	all.add_child(grid)
	var high := clampf((look.view.y * 0.9 - look.size * 9.5) / 5.0, look.size * 1.5, look.size * 2.6)
	for id: String in NerinMate.book().skills:
		var b := look.button("", _press.bind(id), id)
		b.custom_minimum_size = Vector2(0, high)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		for word: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(word, StyleBoxEmpty.new())
		b.focus_entered.connect(_shows.bind(id))
		b.draw.connect(_paint.bind(b, id))
		_drops[id] = b
		grid.add_child(b)
	_name = look.label("", 1.15, look.gold)
	_says = look.label("", 1.0)
	_state = look.label("", 0.95, look.soft)
	for l: Label in [_name, _says, _state]:
		l.custom_minimum_size.y = look.px(1.35)
		all.add_child(l)
	all.add_child(look.button(t("map_ui.back"), host.close, "back"))
	_shows(chosen())


func first() -> String:
	return chosen()


func chosen() -> String:
	return str(g.now.get("nerin_skill", "wave"))


func _press(id: String) -> void:
	var row := NerinMate.row(id)
	if id == _shown and row.kind != "self" and NerinMate.can(id):
		g.now["nerin_skill"] = id
		var game := host.get_parent() as MapGame
		if game != null and game.nerin != null:
			game.nerin.chosen = id
		SndBox.play("map_done")
	_shows(id)


func _shows(id: String) -> void:
	_shown = id
	var row := NerinMate.row(id)
	_name.text = t("nerin." + id) + ("" if float(row.cost) <= 0.0 else "   (%s)" % t("map_ui.nerin_cold", {"n": int(row.cost)}))
	_says.text = t("nerin.%s.says" % id)
	if not NerinMate.can(id):
		_state.text = t("map_ui.nerin_later")
	elif row.kind == "self":
		_state.text = t("map_ui.nerin_self")
	elif id == chosen():
		_state.text = t("map_ui.nerin_chosen")
	else:
		_state.text = t("map_ui.nerin_call", {"key": "%s + %s" % [host.button_name("act_special"), host.button_name("act_dash")]})
	for b: Button in _drops.values():
		b.queue_redraw()


func _paint(b: Button, id: String) -> void:
	var row := NerinMate.row(id)
	var r := minf(b.size.y * 0.34, look.size * 0.8)
	var at := Vector2(r * 1.6, b.size.y * 0.52)
	if id == _shown:
		b.draw_rect(Rect2(Vector2(2, 2), b.size - Vector2(4, 4)), Color(look.gold, 0.18))
		b.draw_rect(Rect2(Vector2(2, 2), b.size - Vector2(4, 4)), look.gold, false, 2.0)
	drop(b, at, r, 1.0 if NerinMate.can(id) else 0.0, Color(LEAD, 0.30) if not NerinMate.can(id) else BLUE)
	if id == chosen() and NerinMate.can(id):
		b.draw_arc(at, r * 1.35, 0.0, TAU, 32, look.gold, r * 0.16, true)
	var font := look.theme.default_font
	var size_ := roundi(look.size * 0.98)
	b.draw_string(font, Vector2(r * 3.4, b.size.y * 0.5 + size_ * 0.35), t("nerin." + id), HORIZONTAL_ALIGNMENT_LEFT, b.size.x - r * 3.6, size_, Color(LEAD, 1.0 if NerinMate.can(id) else 0.45))


## A drop of water, so full. The bar at the top of the picture draws it too.
static func drop(on: CanvasItem, at: Vector2, r: float, full: float, c: Color) -> void:
	var edge := PackedVector2Array()
	for i in 22:
		var a := TAU * i / 22.0 - PI * 0.5
		var pull := pow(maxf(-sin(a), 0.0), 6.0) * 0.62
		edge.append(at + Vector2(cos(a) * r * 0.86 * (1.0 - pull * 0.4), sin(a) * r * (0.86 + pull)))
	on.draw_colored_polygon(edge, Color(c, 0.20))
	if full > 0.02:
		var line := at.y + r * 0.86 - r * 2.34 * full
		var water := PackedVector2Array()
		for p in edge:
			water.append(Vector2(p.x, maxf(p.y, line)))
		if full > 0.98:
			water = edge
		var area := 0.0
		for i in water.size():
			area += water[i].cross(water[(i + 1) % water.size()])
		if absf(area) > 4.0 and not Geometry2D.triangulate_polygon(water).is_empty():
			on.draw_colored_polygon(water, c)
	edge.append(edge[0])
	on.draw_polyline(edge, Color(LEAD, 0.75), maxf(r * 0.10, 1.5), true)
	on.draw_circle(at + Vector2(-0.30, 0.02) * r, r * 0.13, Color(1, 1, 1, 0.8 if full > 0.5 else 0.3), true, -1.0, true)
