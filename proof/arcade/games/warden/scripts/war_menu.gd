class_name WarMenu
extends RefCounted
## Title, pause, options, how to play, the last choice. Pages lie on a stack; keys, controller and mouse all move the same mark.

var game: WarGame
var pages: Array[String] = []
var at: int = 0
var _marks: Dictionary = {}          ## page -> place of the mark, to come back to it
var _rows: Array[Rect2] = []


func open(page: String) -> void:
	pages = [page]
	at = 0


func close() -> void:
	pages.clear()


func page() -> String:
	return "" if pages.is_empty() else pages[-1]


func items() -> Array[String]:
	match page():
		"title":
			var out: Array[String] = ["menu_new", "menu_how", "menu_options", "menu_leave"]
			if game.save.started():
				out.push_front("menu_continue")
			return out
		"pause": return ["menu_resume", "menu_hearth", "menu_how", "menu_options", "menu_title"]
		"options": return ["opt_music", "opt_sfx", "opt_calm", "opt_quality", "opt_grain", "opt_sense", "opt_flip_y", "menu_back"]
		"sure": return ["menu_no", "menu_yes"]
		"how": return ["menu_back"]
		"choice": return ["choice_stay", "choice_go"]
	return []


func _go(p: String) -> void:
	_marks[page()] = at
	pages.append(p)
	at = 0


func _back() -> void:
	if pages.size() > 1:
		pages.pop_back()
		at = _marks.get(page(), 0)
		SndBox.play("menu", null, 0.0)
	elif page() == "pause":
		game.resume()
	elif page() == "title":
		game.leave()


func step() -> void:
	var list: Array[String] = items()
	if list.is_empty() or game.t < 3:
		return
	var move: int = int(Input.is_action_just_pressed("war_menu_down")) - int(Input.is_action_just_pressed("war_menu_up"))
	if move != 0:
		at = posmod(at + move, list.size())
		SndBox.play("menu", null, 0.0)
	var side: int = int(Input.is_action_just_pressed("war_menu_right")) - int(Input.is_action_just_pressed("war_menu_left"))
	var ok: bool = Input.is_action_just_pressed("war_ok")
	var mouse: Vector2 = game.hud.get_local_mouse_position() if game.hud.is_inside_tree() else Vector2.ZERO
	if ok and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		ok = false
		for i in _rows.size():
			if _rows[i].has_point(mouse) and i < list.size():
				at = i
				ok = true
	if side != 0 and list[at].begins_with("opt_"):
		_change(list[at], side)
	elif ok:
		SndBox.play("select", null, 0.0)
		_choose(list[at])
	elif Input.is_action_just_pressed("war_back") and page() != "choice" and not (page() == "pause"):
		_back()


func _choose(id: String) -> void:
	match id:
		"menu_continue": _start(false)
		"menu_new":
			if game.save.started():
				_go("sure")
			else:
				_start(true)
		"menu_yes": _start(true)
		"menu_no", "menu_back": _back()
		"menu_how": _go("how")
		"menu_options": _go("options")
		"menu_leave": game.leave()
		"menu_resume": game.resume()
		"menu_hearth":
			close()
			game.back_to_hearth()
		"menu_title":
			game.save.store()
			WarRun.build(game)
			game.go_title()
		"choice_stay", "choice_go": WarEnding.choose(game, id == "choice_stay")
		_: _change(id, 1)


func _start(anew: bool) -> void:
	close()
	game.play(anew)


func _change(id: String, side: int) -> void:
	var o: Dictionary = game.save.options
	var k: String = id.trim_prefix("opt_")
	match k:
		"music", "sfx": o[k] = clampf(snappedf(float(o[k]) + side * 0.1, 0.1), 0.0, 1.0)
		"sense": o[k] = clampf(snappedf(float(o[k]) + side * 0.1, 0.1), 0.3, 2.5)
		"quality": o[k] = ["low", "medium", "high"][posmod(["low", "medium", "high"].find(o[k]) + side, 3)]
		_: o[k] = not o[k]
	WarQuality.apply(game)
	game.save.store()
	SndBox.play("menu", null, 0.0)


func value(id: String) -> String:
	var v: Variant = game.save.options[id.trim_prefix("opt_")]
	if v is bool:
		return WarText.t("on" if v else "off")
	if v is String:
		return WarText.t(v)
	return "%d %%" % roundi(float(v) * 100.0)


func draw(h: WarHud) -> void:
	_rows.clear()
	if pages.is_empty():
		return
	var s: Vector2 = h.size
	var p: String = page()
	var left: float = maxf(84.0, s.x * 0.5 - 556.0)
	var y: float = s.y * 0.5
	match p:
		"title":
			_side(h, 470)
			h.words(Vector2(left, s.y * 0.5 - 130), WarText.t("title"), 74, WarHud.PAPER, h.wide)
			h.words(Vector2(left + 4, s.y * 0.5 - 92), WarText.t("subtitle"), 25, WarHud.GOLD)
			y = s.y * 0.5 - 16
			if not game.save.best.is_empty():
				h.words(Vector2(left, s.y - 40), WarText.t("best") % [WarSave.clock(int(game.save.best.steps)), int(game.save.best.deaths), int(game.save.best.shards)], 22, Color(WarHud.PAPER, 0.75))
		"choice":
			left = s.x * 0.5 - 170
			y = s.y - 92
			h.panel(Rect2(0, s.y - 150, s.x, 150))
		_:
			h.draw_rect(Rect2(Vector2.ZERO, s), Color(WarHud.INK, 0.66))
			var head: String = {"pause": "paused", "options": "menu_options", "how": "menu_how", "sure": "menu_new"}[p]
			y = s.y * 0.5 - items().size() * 21.0
			if p == "how":
				y = s.y * 0.5 + 200
			h.words(Vector2(left, (s.y * 0.5 - 230) if p == "how" else y - 62), WarText.t(head), 44, WarHud.PAPER, h.wide)
	if p == "sure":
		h.words(Vector2(left, y - 18), WarText.t("menu_sure"), 26, WarHud.PAPER)
		y += 24
	if p == "how":
		var list: Array = WarText.lines("how")
		for i in list.size():
			h.words(Vector2(left, s.y * 0.5 - 172 + i * 37), WarText.keys(list[i], game.inp), 24, WarHud.PAPER if i < 7 else WarHud.SEA)
	var rows: Array[String] = items()
	for i in rows.size():
		var at_row := Vector2(left, y + i * 42.0)
		var on: bool = i == at
		_rows.append(Rect2(at_row + Vector2(-16, -29), Vector2(440, 40)))
		if on:
			h.gem(at_row + Vector2(-20, -8), 6.0, WarHud.FIRE, true)
		h.words(at_row, WarText.t(rows[i]), 26, WarHud.PAPER if on else Color(WarHud.PAPER, 0.62))
		if rows[i].begins_with("opt_"):
			h.words(at_row + Vector2(330, 0), "<  %s  >" % value(rows[i]) if on else value(rows[i]), 24, WarHud.GOLD if on else Color(WarHud.GOLD, 0.7))


## A soft dark side so that words stand clear on any picture.
func _side(h: WarHud, wide: float) -> void:
	var s: Vector2 = h.size
	var c := Color(WarHud.INK, 0.72)
	var left: float = maxf(0.0, s.x * 0.5 - 640.0)
	h.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(left + wide + 320, 0), Vector2(left + wide, s.y), Vector2(0, s.y)]), PackedColorArray([c, Color(c, 0.0), Color(c, 0.0), c]))
