class_name MapPageMoves
extends TalScreen
## All his moves on a sheet of paper, with the buttons that the player really has in his hands: arrows for the ways, one after the other, and the names of the buttons.

## [word of the move, what is pressed one after the other]. "..." a breath, "+" a leap into the air before it, a star: hold the button.
const MOVES: Array = [
	["row", ["act_attack", "act_attack", "act_attack", "act_attack"]], ["cross", ["act_attack", "act_attack", "...", "act_attack"]],
	["spear", ["act_dash", "act_attack", "act_attack", "act_attack"]], ["dart", [">", ">", "act_attack"]], ["cartwheel", ["v", ">", "act_attack"]], ["fountain", ["v", "^", "act_attack"]], ["round", ["<", ">", "act_attack"]],
	["round_too", ["act_attack", "act_attack", "act_attack", "...", "act_attack"]], ["up", ["^", "act_attack"]], ["low", ["v", "act_attack"]],
	["air_row", ["act_jump", "act_attack", "act_attack", "act_attack", "act_attack"]], ["air_dart", ["act_jump", ">", ">", "act_attack"]], ["stop", ["act_jump", "v", "act_attack"]],
	["wheel", ["act_jump", "act_jump", "act_attack"]], ["rotor", ["act_jump", "act_jump", "act_attack*"]],
	["whirl", ["act_special*"]], ["tongue", ["act_aim"]], ["guard", ["act_guard"]], ["roll", ["act_dash"]], ["dodge", ["act_dash"]], ["back", ["v", "act_dash"]]]
const HERS: Array = [["ice_leap", ["act_dash", "act_attack", "act_attack", "act_attack"]], ["slide", ["act_dash"]]]       # Nerin's, when she leads
const NOT_HERS: Array[String] = ["spear", "wheel", "rotor", "tongue", "roll"]
const SIGNS: Array[String] = ["Cross", "Circle", "Square", "Triangle"]
const ARROWS: Dictionary = {">": Vector2.RIGHT, "<": Vector2.LEFT, "^": Vector2.UP, "v": Vector2.DOWN}


func build() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var middle := CenterContainer.new()
	middle.set_anchors_preset(PRESET_FULL_RECT)
	middle.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(middle)
	var sheet := PanelContainer.new()
	middle.add_child(sheet)
	var all := VBoxContainer.new()
	all.custom_minimum_size.x = minf(look.size * 38.0, look.view.x * 0.92)
	all.add_theme_constant_override("separation", look.px(0.25))
	sheet.add_child(all)
	var title := look.label(t("map_ui.moves"), 1.3, look.gold)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	all.add_child(title)
	var two := GridContainer.new()
	two.columns = 2 if look.view.x > look.size * 34.0 else 1
	two.add_theme_constant_override("h_separation", look.px(1.4))
	two.add_theme_constant_override("v_separation", look.px(0.12))
	for one: Array in MOVES if SkillBook.who == "remi" else HERS + MOVES.filter(func(m: Array) -> bool: return not m[0] in NOT_HERS):
		two.add_child(_line(one[0], one[1], all.custom_minimum_size.x / two.columns - look.px(0.8)))
	if two.get_child_count() * look.size * 1.75 / two.columns > look.view.y * 0.72:
		var list := look.scroll(two)
		list.custom_minimum_size = Vector2(all.custom_minimum_size.x, look.view.y * 0.70)
		all.add_child(list)
	else:
		all.add_child(two)
	all.add_child(look.button(t("map_ui.back"), host.close, "back"))


func _line(word: String, presses: Array, wide: float) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(wide, look.px(1.62))
	row.mouse_filter = MOUSE_FILTER_IGNORE
	var l := look.short(t("combo." + word), 0.95)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = SIZE_EXPAND_FILL
	row.add_child(l)
	var said := presses.map(func(p: String) -> String: return p if p in ARROWS or p == "..." else host.button_name(p.trim_suffix("*")) + ("*" if p.ends_with("*") else ""))
	var c := Control.new()
	c.custom_minimum_size.x = _wide(said)
	c.size_flags_vertical = SIZE_EXPAND_FILL
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(_draw_presses.bind(c, said))
	row.add_child(c)
	return row


func _of(word: String) -> float:
	if word in ARROWS or word == "...":
		return look.size * 0.95
	var hold := " " + t("combo.hold") if word.ends_with("*") else ""
	if word.trim_suffix("*") in SIGNS:
		return look.size * 1.2 + (get_theme_default_font().get_string_size(hold, HORIZONTAL_ALIGNMENT_LEFT, -1, look.px(0.72)).x + look.size * 0.2 if hold != "" else 0.0)
	return get_theme_default_font().get_string_size(word.trim_suffix("*") + hold, HORIZONTAL_ALIGNMENT_LEFT, -1, look.px(0.72)).x + look.size * 0.6


func _wide(said: Array) -> float:
	return said.reduce(func(sum: float, w: String) -> float: return sum + _of(w) + look.size * 0.14, 0.0)


func _draw_presses(c: Control, said: Array) -> void:
	var x := 0.0
	var y := c.size.y * 0.5
	var u := float(look.size)
	var font := get_theme_default_font()
	for word: String in said:
		var w := _of(word)
		if ARROWS.has(word):
			var d: Vector2 = ARROWS[word]
			var at := Vector2(x + w * 0.5, y)
			c.draw_line(at - d * u * 0.34, at + d * u * 0.12, look.ink, u * 0.15, true)
			c.draw_colored_polygon(PackedVector2Array([at + d * u * 0.42, at + d * u * 0.02 + d.orthogonal() * u * 0.27, at + d * u * 0.02 - d.orthogonal() * u * 0.27]), look.ink)
		elif word == "...":
			for i in 3:
				c.draw_circle(Vector2(x + w * (0.25 + 0.25 * i), y), u * 0.07, look.soft, true, -1.0, true)
		else:
			var text := word.trim_suffix("*") + (" " + t("combo.hold") if word.ends_with("*") else "")
			var box := StyleBoxFlat.new()
			box.bg_color = Color(look.gold, 0.16)
			box.border_color = look.gold
			box.set_border_width_all(maxi(int(u * 0.06), 1))
			box.set_corner_radius_all(int(u * 0.36))
			c.draw_style_box(box, Rect2(x, y - u * 0.60, w, u * 1.20))
			if word.trim_suffix("*") in SIGNS:
				_sign(c, word.trim_suffix("*"), Vector2(x + u * 0.6, y), u * 0.30)
				if word.ends_with("*"):
					c.draw_string(font, Vector2(x + u * 1.15, y + u * 0.25), t("combo.hold"), HORIZONTAL_ALIGNMENT_LEFT, -1, look.px(0.72), look.gold)
				x += w + u * 0.14
				continue
			c.draw_string(font, Vector2(x + u * 0.3, y + u * 0.25), text, HORIZONTAL_ALIGNMENT_LEFT, -1, look.px(0.72), look.gold)
		x += w + u * 0.14


## The four signs of a PlayStation controller, drawn.
func _sign(c: Control, word: String, at: Vector2, r: float) -> void:
	var thick := look.size * 0.11
	match word:
		"Cross":
			c.draw_line(at - Vector2(r, r) * 0.85, at + Vector2(r, r) * 0.85, look.gold, thick, true)
			c.draw_line(at + Vector2(-r, r) * 0.85, at + Vector2(r, -r) * 0.85, look.gold, thick, true)
		"Circle": c.draw_arc(at, r, 0.0, TAU, 32, look.gold, thick, true)
		"Square": c.draw_polyline(_corners(at, [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)], r * 0.85), look.gold, thick, true)
		"Triangle": c.draw_polyline(_corners(at, [Vector2(0, -1.05), Vector2(1.05, 0.8), Vector2(-1.05, 0.8)], r), look.gold, thick, true)


static func _corners(at: Vector2, of: Array, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in of.size() + 2:                       # one more than closed, so that the last corner is sharp too
		out.append(at + (of[i % of.size()] as Vector2) * r)
	return out


func first() -> String:
	return "back"
