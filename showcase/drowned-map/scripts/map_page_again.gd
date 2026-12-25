class_name MapPageAgain
extends TalScreen
## Every fight he has won, with its best letter: one press and he is in the middle of it again. Harder ones pay twice.

func build() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	var middle := CenterContainer.new()
	middle.set_anchors_preset(PRESET_FULL_RECT)
	middle.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(middle)
	var sheet := PanelContainer.new()
	middle.add_child(sheet)
	var all := VBoxContainer.new()
	all.custom_minimum_size.x = minf(look.size * 26.0, look.view.x * 0.88)
	all.add_theme_constant_override("separation", look.px(0.1))
	var list := look.scroll(all)
	list.custom_minimum_size = Vector2(all.custom_minimum_size.x, minf(look.view.y * 0.84, look.size * 24.0))
	sheet.add_child(list)
	var title := look.label(t("map_ui.again"), 1.4, look.gold)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	all.add_child(title)
	if g.now.has("again"):
		all.add_child(look.button(t("map_ui.again_back"), func() -> void: _goes(func(game: MapGame) -> void: game.returns()), "return"))
	all.add_child(_row(t("map_ui.harder"), t("map_ui.on" if MapRank.is_harder(g) else "map_ui.off"), look.gold if MapRank.is_harder(g) else look.soft, "harder", func() -> void:
		g.now["harder"] = not MapRank.is_harder(g)
		SndBox.play("menu")
		rebuild()))
	for one: Dictionary in MapRank.won(g):
		var best := int(g.now.get("ranks", {}).get(one.flag, -1))
		var name_ := "%s %d" % [t("room." + one.room), one.nth] if one.row.do == "wave" else t("foe." + str(MapStage.book()[one.room].keeper[0]))
		all.add_child(_row(name_, MapRank.LETTERS[best] if best >= 0 else "-", MapLetter.COLOURS[best] if best >= 0 else look.soft, one.flag, func() -> void: _goes(func(game: MapGame) -> void: game.fights_again(one.room, one.flag))))
	all.add_child(look.button(t("map_ui.back"), host.close, "back"))


func _row(words: String, right: String, colour: Color, id_: String, does: Callable) -> Button:
	var b := look.button("", does, id_)
	b.custom_minimum_size.y = maxf(look.px(1.75), look.finger)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.offset_left = look.px(1.0)
	row.offset_right = -look.px(1.0)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(row)
	var l := look.short(words, 1.05)
	var v := look.label(right, 1.15, colour)
	for one: Label in [l, v]:
		one.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		one.size_flags_vertical = SIZE_EXPAND_FILL
		row.add_child(one)
	return b


func _goes(does: Callable) -> void:
	var game := host.get_parent() as MapGame
	if game == null or game.is_fighting() and not g.now.has("again"):
		return
	while host.top != null:
		host.close()
	does.call(game)


func first() -> String:
	return "return" if g.now.has("again") else "harder"
