extends RefCounted
## One end of an online evening at Lantern Row, played with the real buttons of player 1. The guest and the host use the
## same hand: it chooses a fighter, fights with the computer player's head, takes the rematch and writes down what it saw.

const Bot := preload("res://games/street/tests/str_bot.gd")

var game: StrGame
var session: StrSession
var turns: int = 0                       # how often to press right before choosing
var seen: Array[Dictionary] = []         # one entry for each match
var gone: String = ""
var most_ping: float = 0.0
var choice: Array[String] = []           # whom this end saw on both sides, before each match
var _bot: Bot
var _brain: FightCpu
var _of: StrMatch
var _t: int = 0


func _init(g: StrGame, right: int, level: int) -> void:
	game = g
	turns = right
	_bot = Bot.new(g, level)


func one() -> void:
	_t += 1
	var top := game.top()
	var f: StrFight = null
	for p in game.pages:
		if p is StrFight:
			f = p
	if f != null:
		session = f.session
		most_ping = maxf(most_ping, session.ping())
		if f.match_ != _of and f.match_.bout != null:
			_of = f.match_
			_brain = FightCpu.new(3, 5 + session.who)
			choice.append(" ".join(_of.ids))
		if _of != null and _of.bout != null and _of.bout.ended != "" and seen.size() < session.played:
			var b := _of.bout
			seen.append({"ended": b.ended, "steps": b.end_step, "winner": b.sim.winner, "sums": Array(b.log.sums).map(str), "back": b.net.rollbacks, "deepest": b.net.deepest, "hits": _of.log.get("hit", 0) + _of.log.get("counter", 0),
				"a": Array(NetReplay.pack(b.log.inputs[0])), "b": Array(NetReplay.pack(b.log.inputs[1])), "score": session.score.duplicate(), "stage": _of.stage.id, "names": session.names.duplicate()})
	if session != null and session.gone != "":
		gone = session.gone
	if top is StrFight and _of != null and _of.bout != null:
		Input.action_release("str_ok")
		_bot.press(_brain.think(_of.sim, session.who))
		return
	_bot.press(0)
	if top is StrLobby:
		var l := top as StrLobby
		session = l.session
		if l.waits() or l.session.lobby.me.ready:
			return
		if turns > 0:
			if _t % 8 == 0:
				turns -= 1
				Input.action_press("str_p1_right")
			return
		if _t % 40 == 0:
			_bot.press(FightInput.LP)
	elif top is StrMenu and _t % 30 == 0 and gone == "":
		Input.action_press("str_ok")
	else:
		Input.action_release("str_ok")


func let_go() -> void:
	_bot.let_go()
