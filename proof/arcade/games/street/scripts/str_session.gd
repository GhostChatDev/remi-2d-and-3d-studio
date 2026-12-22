class_name StrSession
extends RefCounted
## An evening with one other person over a line: the line, the talk before each match, the match itself and the score.
## Side 0 is the host. A fighter is told as its id, with "+" behind it for the second costume.

static var _print: int = 0

var line: NetLine
var who: int = 0
var lobby: NetLobby
var bout: NetMatch
var played: int = 0
var score: Array[int] = [0, 0]
var names: Array[String] = ["", ""]
var gone: String = ""                  # why there is nobody to play with any more, in plain words
var told: bool = false                 # the player has read it
var wants_more: bool = false           # the other one is already waiting for the next match
var extra: Dictionary = {}             # rounds, clock: the host decides; empty = as always
var _mail: Array[PackedByteArray] = []


static func make(a_line: NetLine, name: String, host: bool) -> StrSession:
	var s := StrSession.new()
	s.line = a_line
	s.who = 0 if host else 1
	NetSetup.fingerprint()             # now, not at the end of the first match
	s.next(name, 0, false)
	return s


static func known() -> Array:
	return StrRoster.IDS + StrRoster.IDS.map(func(id: String) -> String: return id + "+")


## Changes as soon as anything in the rules or in one of the four fighters changes: each plays ten seconds with fixed hands.
static func fingerprint() -> int:
	if _print == 0:
		var sums: PackedInt64Array = [NetSetup.PROTOCOL]
		for i in 4:
			var sim := FightSim.new(StrRoster.rules(), StrRoster.data(StrRoster.IDS[i]), StrRoster.data(StrRoster.IDS[(i + 1) % 4]), 5)
			sim.fighters[0].x = -400
			sim.fighters[1].x = 400
			var n := 777 + i
			for step in 700:
				if step % 7 == 0:
					n = (n * 1103515245 + 12345) & 0x7fffffff
				sim.step((n >> 9) & 0x3ff, (n >> 17) & 0x3ff)
			sums.append(sim.checksum())
		_print = FightMath.check_number(sums)
	return _print


## The talk before a match. `again` = ready at once with the same fighter.
func next(name: String, pick: int, again: bool) -> void:
	lobby = NetLobby.new(line, who == 0, name, played)
	lobby.known = {"classic_2d": known()}
	lobby.rules = "classic_2d"
	lobby.print_number = fingerprint()
	lobby.me.pick = pick
	lobby.me.ready = again
	lobby.extra = extra.duplicate()
	lobby.extra.stage = StrStage.ids()[(played + randi() % 2) % StrStage.ids().size()]
	if bout != null:
		lobby.ping = bout.net.ping
	for packet in _mail:
		lobby.read(packet)
	_mail.clear()
	bout = null
	wants_more = false


## Once a step in the lobby. True when the match may begin.
func talk() -> bool:
	lobby.tick()
	line.flush()
	if lobby.trouble != "":
		gone = lobby.trouble_text()
	return not lobby.setup.is_empty()


func plan() -> Dictionary:
	var s := lobby.setup
	var stage: String = s.stage if s.get("stage") is String and s.stage in StrStage.ids() else "market"
	names = [lobby.me.name, lobby.them.get("name", "GUEST")]
	if who == 1:
		names.reverse()
	var out := {"ids": [(s.a as String).trim_suffix("+"), (s.b as String).trim_suffix("+")], "costumes": [int((s.a as String).ends_with("+")), int((s.b as String).ends_with("+"))], "stage": stage, "seed": s.seed}
	for key: String in ["rounds", "clock"]:
		if s.has(key):
			out[key] = s[key]
	return out


func begin(m: StrMatch) -> void:
	var setup := lobby.setup.duplicate()
	setup.delay = NetRollback.good_delay(lobby.ping)
	bout = NetMatch.online(setup, line, who, m.sim)
	bout.net.prelude = lobby.start_packet
	m.bout = bout
	played += 1


## After each step of a match, and while its result is on the screen.
func after_step() -> void:
	line.flush()
	for packet in bout.net.other_mail:
		if packet[0] == NetLobby.BYE:
			gone = "The other player has left."
		elif packet[0] == NetLobby.HELLO:
			wants_more = true
			_mail = [packet]
	bout.net.other_mail.clear()
	if gone != "":
		return
	match bout.net.state:
		NetRollback.State.LEFT: gone = "The other player has left."
		NetRollback.State.LOST: gone = "The other player does not answer any more." if line.state != NetLine.CLOSED or bout.net.silent > 60 else "The other player has left."
		NetRollback.State.DESYNC: gone = "The two games no longer agree. The match does not count."
	if gone == "" and line.state == NetLine.CLOSED:
		gone = "The other player has left."


func count(winner: int) -> void:
	if winner >= 0:
		score[winner] += 1


func ping() -> float:
	return bout.net.ping if bout != null else lobby.ping


func hang_up() -> void:
	if bout != null:
		bout.leave()
	lobby.leave()
	line.close()
