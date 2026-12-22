class_name StrPause
extends RefCounted
## The lists that lie over a fight: the pause and the question what comes next.


static func over(f: StrFight) -> StrMenu:
	var m := StrMenu.make("PAUSE", func(me: StrMenu) -> Array[Dictionary]:
		var g := me.game
		var rows: Array[Dictionary] = [{"text": "GO ON", "do": g.pop}]
		if f.session != null:
			rows.append({"text": "MOVE LIST", "do": func() -> void: g.push(StrMoves.make(f.match_.ids[f.session.who], true))})
			rows.append({"text": "GIVE UP AND HANG UP", "do": func() -> void: StrOnline.leave(g, f.session)})
			return rows
		if f.match_.practice != null:
			rows.append_array(f.match_.practice.rows())
			rows.append({"text": "BACK TO THE MIDDLE", "do": func() -> void:
				f.match_.practice.reset()
				g.pop()})
		rows.append({"text": "MOVE LIST", "do": func() -> void: g.push(StrMoves.make(f.plan.ids[0], f.mode != "versus"))})
		rows.append({"text": "OPTIONS", "do": func() -> void: g.push(StrMenu.options(true))})
		if f.mode in ["versus", "cpu", "practice"]:
			rows.append({"text": "CHOOSE AGAIN", "do": func() -> void: _leave(g, f, false)})
		rows.append({"text": "TO THE TITLE", "do": func() -> void: _leave(g, f, true)})
		return rows, true)
	m.line = 14.0
	return m


static func after(f: StrFight, winner: int) -> StrMenu:
	var name := "DRAW" if winner < 0 else f.match_.name_of(winner).to_upper() + " WINS"
	var m := StrMenu.make(name, func(me: StrMenu) -> Array[Dictionary]:
		var g := me.game
		return [
			{"text": "REMATCH", "do": func() -> void:
				g.pop()
				f.rematch()},
			{"text": "CHOOSE AGAIN", "do": func() -> void: _leave(g, f, false)},
			{"text": "TO THE TITLE", "do": func() -> void: _leave(g, f, true)}], true)
	m.can_leave = false
	return m


static func _leave(g: StrGame, _f: StrFight, to_title: bool) -> void:
	if to_title:
		g.show_only(StrTitle.new())
		return
	g.pop()
	g.pop()
