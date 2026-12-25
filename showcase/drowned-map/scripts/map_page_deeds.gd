class_name MapPageDeeds
extends TalScreen
## His deeds on a sheet of paper: a cross for each that is done, a stroke of the pencil for how far the others are.

func build() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var middle := CenterContainer.new()
	middle.set_anchors_preset(PRESET_FULL_RECT)
	middle.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(middle)
	var sheet := PanelContainer.new()
	middle.add_child(sheet)
	var all := VBoxContainer.new()
	all.custom_minimum_size.x = minf(look.size * 32.0, look.view.x * 0.92)
	all.add_theme_constant_override("separation", look.px(0.1))
	var list := look.scroll(all)
	list.custom_minimum_size = Vector2(all.custom_minimum_size.x, minf(look.view.y * 0.84, look.size * 24.0))
	sheet.add_child(list)
	var title := look.label(t("map_ui.deeds") + "   %d/%d" % [(g.now.get("deeds", []) as Array).size(), MapDeeds.book().size()], 1.4, look.gold)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	all.add_child(title)
	all.add_child(look.button(t("map_ui.back"), host.close, "back"))
	for id_: String in MapDeeds.book():
		var b := look.button("", func() -> void: pass, id_)            # a button only so that a controller can go through them
		b.custom_minimum_size.y = maxf(look.px(2.4), look.finger)
		for word: String in ["normal", "pressed", "disabled"]:
			b.add_theme_stylebox_override(word, StyleBoxEmpty.new())
		b.draw.connect(_paint.bind(b, id_))
		all.add_child(b)


func _paint(b: Button, id_: String) -> void:
	var font := look.theme.default_font
	var row: Dictionary = MapDeeds.book()[id_]
	var done := MapDeeds.has(g, id_)
	var s := look.size
	var at := Vector2(s * 1.0, b.size.y * 0.5)
	b.draw_rect(Rect2(at - Vector2.ONE * s * 0.42, Vector2.ONE * s * 0.84), Color(look.ink, 0.6), false, s * 0.08)
	if done:
		b.draw_line(at + Vector2(-0.4, -0.45) * s, at + Vector2(0.45, 0.42) * s, look.gold, s * 0.20, true)
		b.draw_line(at + Vector2(0.42, -0.5) * s, at + Vector2(-0.42, 0.45) * s, look.gold, s * 0.20, true)
	var gold := int(row.get("gold", 0))
	var side := s * 6.0
	b.draw_string(font, Vector2(s * 2.0, b.size.y * 0.5 - s * 0.10), t("deed." + id_), HORIZONTAL_ALIGNMENT_LEFT, b.size.x - side - s * 2.0, roundi(s * 1.05), look.gold if done else look.ink)
	b.draw_string(font, Vector2(s * 2.0, b.size.y * 0.5 + s * 0.88), t("deed.%s.says" % id_), HORIZONTAL_ALIGNMENT_LEFT, b.size.x - side - s * 2.0, roundi(s * 0.85), look.soft)
	var words := ("+%d" % gold) if gold > 0 else ""
	if row.has("count") and not done:
		var n := mini(MapDeeds.many(g, row.count[0]), int(row.count[1]))
		words = "%d/%d" % [n, int(row.count[1])]
		var from := Vector2(b.size.x - side + s * 0.4, b.size.y * 0.5 + s * 0.62)
		b.draw_line(from, from + Vector2(side - s * 1.4, 0), Color(look.soft, 0.35), s * 0.14, true)
		b.draw_line(from, from + Vector2((side - s * 1.4) * n / float(row.count[1]), 0), look.gold, s * 0.22, true)
	b.draw_string(font, Vector2(b.size.x - side, b.size.y * 0.5 + s * 0.20), words, HORIZONTAL_ALIGNMENT_RIGHT, side - s * 1.0, roundi(s * 0.95), look.soft)


func first() -> String:
	return "back"
