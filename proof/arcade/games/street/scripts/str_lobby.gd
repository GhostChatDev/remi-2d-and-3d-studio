class_name StrLobby
extends StrSelect
## The choice of fighters over a line: each end moves only its own cursor and sees the other one's. When both are
## ready the match begins by itself.

var session: StrSession


static func of(with: StrSession) -> StrLobby:
	var l := StrLobby.new()
	l.session = with
	l.mode = "versus"
	return l


func open() -> void:
	SndBox.music("menu")
	at[session.who] = int(session.lobby.me.pick) % 4


func back_on_top() -> void:
	SndBox.music("menu")


## After a match: the same people talk again. `again` = I keep my fighter and am ready.
func once_more(again: bool) -> void:
	var mine := session.who
	session.next(game.save.data.name, at[mine] + 4 * costume[mine], again)


func waits() -> bool:
	return session.lobby.them.is_empty()


func step() -> void:
	var lobby := session.lobby
	var begins := session.talk()
	if session.gone != "":
		if not session.told:
			session.told = true
			game.push(StrOnline.notice("NO MATCH", session.gone, func() -> void: StrOnline.leave(game, session)))
		return
	var mine := session.who
	if not waits():
		var pick := posmod(int(lobby.them.pick), 8)
		at[1 - mine] = pick % 4
		costume[1 - mine] = pick / 4
		if lobby.them.ready and not chosen[1 - mine]:
			SndBox.play("coin", null, 0.0)
		chosen[1 - mine] = lobby.them.ready
	chosen[mine] = lobby.me.ready
	if begins:
		var f := StrFight.make(session.plan(), "online")
		f.session = session
		chosen = [false, false]
		game.push(f)
		return
	_my_hand(lobby, mine)


func _my_hand(lobby: NetLobby, mine: int) -> void:
	var fresh := game.pad.fresh[0]
	var buttons := fresh & FightInput.BUTTONS
	if game.pad.pressed & (StrPad.PAUSE | StrPad.BACK) and buttons == 0:
		SndBox.play("select", null, 0.0)
		if lobby.me.ready:
			lobby.me.ready = false
		else:
			StrOnline.leave(game, session)
		return
	if lobby.me.ready or waits():
		return
	var turn := (1 if fresh & StrPad.RIGHT else 0) - (1 if fresh & StrPad.LEFT else 0)
	if turn != 0:
		at[mine] = posmod(at[mine] + turn, 4)
		SndBox.play("select", null, 0.0)
	if buttons or game.pad.pressed & StrPad.OK:
		costume[mine] = 1 if fresh & (FightInput.RP | FightInput.RK) else 0
		lobby.me.ready = true
		SndBox.play("coin", null, 0.0)
	lobby.me.pick = at[mine] + 4 * costume[mine]


func paint() -> void:
	if waits():
		_waiting()
		return
	super()
	var names := [session.lobby.me.name, session.lobby.them.name]
	if session.who == 1:
		names.reverse()
	for side in 2:
		var x := 8.0 if side == 0 else 472.0
		StrUi.text(self, names[side] + ("  (YOU)" if side == session.who else ""), Vector2(x, 20), StrUi.GOLD, side)
		StrUi.text(self, "READY" if chosen[side] else "chooses ...", Vector2(62 if side == 0 else 418, 238), Color("#4ad07a") if chosen[side] else StrUi.DIM, 0.5)
	StrOnline.draw_ping(self, session.ping(), Vector2(218, 238))
	if session.played > 0:
		StrUi.text(self, "%d : %d" % session.score, Vector2(240, 214), StrUi.PALE, 0.5)


func _hint() -> String:
	return "WAITING FOR THE OTHER ONE    BACKSPACE / B: CHOOSE AGAIN" if session.lobby.me.ready else "←→ CHOOSE    LIGHT BUTTON OR ENTER: READY    HEAVY: SECOND COSTUME    BACKSPACE: HANG UP"


func _waiting() -> void:
	StrUi.night_sky(self, game.steps, Color("#1c1236"))
	var hosts := session.who == 0
	SprBig.text(self, "YOU ARE THE HOST" if hosts else "CALLING ...", Vector2(240, 26), 2, "gold", 0.5)
	StrUi.lamp(self, Vector2(240, 76), 0.55 + 0.45 * sin(game.steps * 0.06))
	StrUi.panel(self, Rect2(70, 100, 340, 96))
	if hosts:
		StrUi.text(self, "Waiting for the other one. Give him one of these addresses:", Vector2(240, 108), StrUi.PALE, 0.5)
		var mine := NetEnet.my_addresses()
		mine.append("127.0.0.1  (a second window here)")
		for i in mini(4, mine.size()):
			StrUi.text(self, mine[i], Vector2(240, 128 + i * 13), StrUi.GOLD, 0.5)
		StrUi.text(self, "In the same house it works at once. From outside your router must let UDP port %d in." % NetEnet.PORT, Vector2(240, 208), StrUi.DIM, 0.5, true)
	else:
		StrUi.text(self, "Knocking at", Vector2(240, 120), StrUi.PALE, 0.5)
		StrUi.text(self, game.save.data.address, Vector2(240, 140), StrUi.GOLD, 0.5)
	StrUi.foot(self, "BACKSPACE / B: HANG UP")
