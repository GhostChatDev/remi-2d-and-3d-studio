class_name StrButtons
extends StrMenu
## Every button of one player with its key and its pad button; OK on a row waits for a new one.

var who: int = 0


static func of(player: int, over: bool) -> StrButtons:
	var m := StrButtons.new()
	m.who = player
	m.title = "PLAYER %d" % (player + 1)
	m.covers = not over
	m.line = 13.0
	m.build = func(me: StrMenu) -> Array[Dictionary]:
		var g := me.game
		var rows: Array[Dictionary] = []
		for action in StrPad.ACTIONS:
			rows.append({"text": StrPad.NAMES[action], "action": action, "do": func() -> void: g.pad.waiting = [player, action]})
		rows.append({"text": "AS IT WAS AT FIRST", "do": func() -> void:
			g.pad.reset(player)
			g.keep()})
		rows.append({"text": "DONE", "do": g.pop})
		return rows
	return m


func open() -> void:
	super()
	box = Rect2(110, 62, 260, list.rows.size() * line)


func paint() -> void:
	super()
	for i in list.rows.size():
		if list.rows[i].has("action"):
			var pair := game.pad.binding(who, list.rows[i].action)
			var y := box.position.y + 4 + i * line
			StrUi.text(self, StrPad.key_name(pair[0]), Vector2(278, y), StrUi.PALE if i == list.at else StrUi.DIM, 0.5)
			StrUi.text(self, StrPad.pad_name(pair[1]), Vector2(342, y), StrUi.GOLD if i == list.at else StrUi.DIM, 0.5)
	StrUi.text(self, "KEY", Vector2(278, 42), StrUi.DIM, 0.5)
	StrUi.text(self, "PAD", Vector2(342, 42), StrUi.DIM, 0.5)
