class_name MapPageSettings
extends TalScreen
## Settings on a sheet of paper: volumes, voices, letters, motion (full or reduced), easy fights, hold instead of tapping, the buttons. Left and right change a line, a press too.

const LINES: Array = [["graphics", 4], ["fps", 2], ["speed", 1], ["sound", 10], ["music", 10], ["blips", 1], ["big", 3], ["calm", 1], ["easy", 1], ["hold", 1]]
const SAYS: Array[String] = ["graphics", "fps", "touch_size", "touch_clear", "touch_stick", "calm", "hard"]       # each step of these has a word of its own: map_ui.graphics_0 ...
const WORDS: Dictionary = {"blips": "voices"}


func build() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.10, 0.07, 0.09, 0.45)
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dim.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(dim)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(PRESET_FULL_RECT)
	middle.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(middle)
	var sheet := PanelContainer.new()
	middle.add_child(sheet)
	var all := VBoxContainer.new()
	all.custom_minimum_size.x = minf(look.size * 24.0, look.view.x * 0.86)
	all.add_theme_constant_override("separation", look.px(0.1))
	if look.size * 28.0 > look.view.y * 0.94:
		var list := look.scroll(all)
		list.custom_minimum_size = Vector2(all.custom_minimum_size.x, look.view.y * 0.84)
		sheet.add_child(list)
	else:
		sheet.add_child(all)
	var title := look.label(t(_title()), 1.5, look.gold)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	all.add_child(title)
	_lines(all)


func _lines(all: Control) -> void:
	var plays: bool = g.now.room != ""
	if plays:
		all.add_child(look.button(t("map_ui.resume"), host.close, "resume"))
		if "mote" in g.now.flags:
			all.add_child(look.button(t("map_ui.tree" if SkillBook.who == "remi" else "map_ui.tree_her") + ("  (%d)" % SkillBook.points(g) if SkillBook.points(g) > 0 else ""), func() -> void: host.open("tree"), "tree"))
		var game := host.get_parent() as MapGame
		if game != null and game.form != null:
			all.add_child(look.button(t("map_ui.swap_remi" if game.form.leads else "map_ui.swap_nerin"), func() -> void:
				host.close()
				game.form.swaps(), "swap"))
		if "nerin" in g.now.flags:
			all.add_child(look.button(t("map_ui.nerin"), func() -> void: host.open("nerin"), "nerin"))
		if not MapRank.won(g).is_empty() and (g.now.has("again") or not (host.get_parent() is MapGame and (host.get_parent() as MapGame).is_fighting())):
			all.add_child(look.button(t("map_ui.again"), func() -> void: host.open("again"), "again"))
		all.add_child(look.button(t("map_ui.deeds") + "  (%d/%d)" % [(g.now.get("deeds", []) as Array).size(), MapDeeds.book().size()], func() -> void: host.open("deeds"), "deeds"))
	if plays:
		all.add_child(_line("hard", MapHard.opened()))
	for line: Array in LINES:
		all.add_child(_line(line[0], line[1]))
	all.add_child(look.button(t("map_ui.moves"), func() -> void: host.open("moves"), "moves"))
	all.add_child(look.button(t("map_ui.touch_page"), func() -> void: host.open("touch"), "touch"))
	all.add_child(look.button(t("map_ui.keys"), func() -> void: host.open("keys"), "keys"))
	all.add_child(look.button(t("map_ui.to_title"), func() -> void: host.chosen.emit("leave", 0), "leave") if plays else look.button(t("map_ui.back"), host.close, "back"))


func _title() -> String:
	return "map_ui.settings"


func _value(word: String) -> int:
	if word == "hard":
		return MapHard.of(g)
	return MapSettings.now[word] if MapSettings.now.has(word) else TalSettings.now[word]


func _line(word: String, most: int) -> Button:
	var b := look.button("", _press.bind(word, most), word)
	b.set_meta("line", [word, most])
	b.custom_minimum_size.y = maxf(look.px(1.85), look.finger)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.offset_left = look.px(1.0)
	row.offset_right = -look.px(1.0)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(row)
	var l := look.short(t("map_ui." + WORDS.get(word, word)), 1.05)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = SIZE_EXPAND_FILL
	row.add_child(l)
	var v := _value(word)
	if most == 10:
		row.add_child(_strokes(v))
	else:
		var said := look.label(t("set.big.%d" % v) if word == "big" else t("map_ui.%s_%d" % [word, v]) if word in SAYS else t("map_ui.on" if v > 0 else "map_ui.off"), 1.05, look.gold if v > 0 or word in SAYS else look.soft)
		said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		said.size_flags_vertical = SIZE_EXPAND_FILL
		row.add_child(said)
	return b


## Ten strokes of the pencil, the ones that count are dark.
func _strokes(many: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(look.px(7.0), look.px(1.0))
	c.size_flags_vertical = SIZE_SHRINK_CENTER
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		for i in 10:
			var x := c.size.x * (i + 0.5) / 10.0
			var lean := look.size * (0.10 + 0.05 * sin(i * 2.3))
			c.draw_line(Vector2(x + lean, look.size * 0.10), Vector2(x - lean, look.size * 0.92), look.gold if i < many else Color(look.soft, 0.30), look.size * (0.17 if i < many else 0.09), true))
	return c


func _press(word: String, most: int) -> void:
	_change(word, most, 1 if _value(word) < most else -most)


func _change(word: String, most: int, by: int) -> void:
	if word == "hard":
		MapHard.set_(g, posmod(MapHard.of(g) - 1 + signi(by), most) + 1)
	elif MapSettings.now.has(word):
		MapSettings.turn(word, signi(by))
	elif most == 1:
		TalSettings.put(word, 1 - _value(word))
	else:
		TalSettings.put(word, _value(word) + by if by != -most else TalSettings.LEAST.get(word, 0))
	SndBox.play("select" if word == "sound" else "menu")
	if word == "big":
		host.relook()
	else:
		rebuild()


func move(side: Side) -> void:
	var now := get_viewport().gui_get_focus_owner()
	if side in [SIDE_LEFT, SIDE_RIGHT] and now != null and now.has_meta("line"):
		var line: Array = now.get_meta("line")
		return _change(line[0], line[1], 1 if side == SIDE_RIGHT else -1)
	super(side)


func first() -> String:
	return "resume" if g.now.room != "" else "sound"
