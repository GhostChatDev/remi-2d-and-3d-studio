class_name StrOnline
extends RefCounted
## The pages round a match over a line: host or join, what the line does during a fight, what comes after it.
## A second window on one machine:  godot --path proof/arcade res://games/street/main.tscn -- join=127.0.0.1 name=ANN

static var possible: bool = not OS.has_feature("web")      # a web page may not open a direct line (UDP)


static func menu() -> StrMenu:
	var m := StrMenu.make("ONLINE", func(me: StrMenu) -> Array[Dictionary]:
		var g := me.game
		var d := g.save.data
		return [
			{"text": "HOST A MATCH", "do": func() -> void: host(g)},
			{"text": "JOIN BY ADDRESS", "do": func() -> void:
				g.push(StrTyping.ask("ADDRESS OF THE HOST", d.address, StrTyping.ADDRESS, 40, "such as 192.168.1.20 or 192.168.1.20:47810", func(text: String) -> void: join(g, text)))},
			{"text": "YOUR NAME", "values": [d.name], "get": func() -> int: return 0, "set": func(_v: int) -> void: _ask_name(g, me)},
			{"text": "BACK", "do": g.pop}])
	m.note = func(at: int) -> String:
		m.list.rows[2].values = [m.game.save.data.name]
		return ["You wait here; the other one needs one of your addresses.", "The host reads the address out to you.", "The other one sees it over his fighter's bar.", "Back to the main menu."][at]
	return m


static func _ask_name(g: StrGame, _me: StrMenu) -> void:
	g.push(StrTyping.ask("YOUR NAME", g.save.data.name, StrTyping.NAME, 12, "up to 12 letters", func(text: String) -> void:
		g.save.data.name = text
		g.keep()))


static func host(g: StrGame, port: int = NetEnet.PORT) -> void:
	if not _refused(g):
		_start(g, NetEnet.host(port), true)


static func join(g: StrGame, address: String) -> void:
	if _refused(g):
		return
	var to := NetEnet.parse(address)
	if to.is_empty():
		g.push(notice("THIS IS NO ADDRESS", "Write it such as 192.168.1.20", g.pop))
		return
	g.save.data.address = address
	g.keep()
	_start(g, NetEnet.join(to[0], to[1]), false)


static func _refused(g: StrGame) -> bool:
	if not possible:
		g.push(notice("NOT IN A WEB PAGE", "A web page cannot call another machine. The computer version can.", g.pop))
	return not possible


static func _start(g: StrGame, line: NetEnet, as_host: bool) -> void:
	g.push(StrLobby.of(StrSession.make(line, g.save.data.name, as_host)))


## Words behind "--" on the command line: host or host=PORT, join=ADDRESS, name=NAME.
static func words(g: StrGame, said: PackedStringArray) -> void:
	for word in said:
		if word.begins_with("name="):
			g.save.data.name = word.get_slice("=", 1).left(12).to_upper()
	for word in said:
		if word == "host" or word.begins_with("host="):
			host(g, word.get_slice("=", 1).to_int() if word.contains("=") else NetEnet.PORT)
		elif word.begins_with("join="):
			join(g, word.get_slice("=", 1))


static func notice(title: String, text: String, then: Callable) -> StrMenu:
	var m := StrMenu.make(title, func(_me: StrMenu) -> Array[Dictionary]: return [{"text": "ALL RIGHT", "do": then}], true)
	m.note = func(_at: int) -> String: return text
	m.can_leave = false
	return m


## Back to the choice between host and join; closes the line.
static func leave(g: StrGame, session: StrSession) -> void:
	session.hang_up()
	g.show_only(StrTitle.new())
	g.push(StrMenu.main())
	g.push(menu())


static func gone(f: StrFight) -> StrMenu:
	return notice("NO MORE FIGHT", f.session.gone, func() -> void: leave(f.game, f.session))


static func after(f: StrFight, winner: int) -> StrMenu:
	var s := f.session
	var title := "DRAW" if winner < 0 else "%s WINS" % s.names[winner].to_upper()
	var go := func(again: bool) -> void:
		var g := f.game
		var lobby := g.pages[-3] as StrLobby
		g.pop()
		lobby.once_more(again)
		g.pop()
	var m := StrMenu.make(title, func(_me: StrMenu) -> Array[Dictionary]:
		return [
			{"text": "REMATCH", "do": go.bind(true)},
			{"text": "CHOOSE AGAIN", "do": go.bind(false)},
			{"text": "HANG UP", "do": func() -> void: leave(f.game, s)}], true)
	m.can_leave = false
	m.note = func(_at: int) -> String: return "%s  %d : %d  %s%s" % [s.names[0], s.score[0], s.score[1], s.names[1], "     %s WAITS FOR YOU" % s.names[1 - s.who] if s.wants_more else ""]
	return m


static func quality(ping: float) -> Color:
	return Color("#4ad07a") if ping < 80.0 else StrUi.GOLD if ping < 160.0 else Color("#ff6a4a")


## Ping as three bars and a number.
static func draw_ping(on: CanvasItem, ping: float, at: Vector2) -> void:
	var color := quality(ping)
	for i in 3:
		var lit: bool = ping < [9999.0, 160.0, 80.0][i]
		on.draw_rect(Rect2(at + Vector2(i * 4, 5 - i * 2), Vector2(3, 3 + i * 2)), color if lit else StrUi.EDGE)
	StrUi.text(on, "%d MS" % roundi(ping), at + Vector2(15, 1), StrUi.PALE, 0.0)


## Over a fight: both names, the score, the ping, and a word when the line stands still.
static func draw_line(on: CanvasItem, s: StrSession) -> void:
	StrUi.text(on, "%s  %d : %d  %s" % [s.names[0], s.score[0], s.score[1], s.names[1]], Vector2(240, 44), StrUi.PALE, 0.5)
	draw_ping(on, s.ping(), Vector2(218, 246))
	if s.bout.net.in_trouble() and s.gone == "":
		StrUi.panel(on, Rect2(130, 118, 220, 22), Color("#5a2040"), StrUi.GOLD)
		StrUi.text(on, "The line has trouble. Waiting ...", Vector2(240, 125), StrUi.PALE, 0.5)
