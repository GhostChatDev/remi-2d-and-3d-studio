class_name ArnOnline
extends RefCounted
## Everything between two machines: the line, the lobby before each match, the match, the count of matches won, and what went wrong
## in plain words. ArnMain asks it once per step; it draws nothing.

const LINGER: int = 45                ## steps the match still answers after its end, so that the other one gets the last buttons

static var port: int = NetEnet.PORT

var line: NetLine
var lobby: NetLobby
var bout: NetMatch                    ## null while nobody fights
var side: int = 0                     ## 0 the host, at the left; 1 the guest
var played: int = 0
var score: PackedInt32Array = [0, 0]
var names: PackedStringArray = ["", ""]
var ping: float = 0.0

var _after: int = 0
var _counted: bool = false


static func host(name: String) -> ArnOnline:
	return over(NetEnet.host(port), true, name)


## null when the address cannot be read.
static func join(address: String, name: String) -> ArnOnline:
	var to: Array = NetEnet.parse(address)
	return null if to.is_empty() else over(NetEnet.join(to[0], to[1] if address.contains(":") else port), false, name)


static func over(a_line: NetLine, is_host: bool, name: String) -> ArnOnline:
	var o := ArnOnline.new()
	o.line = a_line
	o.side = 0 if is_host else 1
	o.names[o.side] = name
	o._new_lobby(0 if is_host else 1)
	return o


func _new_lobby(pick: int) -> void:
	lobby = NetLobby.new(line, side == 0, names[side], played)
	lobby.known = {"arena_3d": ArnCast.PLAYABLE}
	lobby.extra = {"rounds": ArnSave.data.rounds, "clock": 60 * 60, "intro": ArnFight.FIRST_INTRO}
	lobby.me.pick = pick
	lobby.ping = ping


## Before and between matches. In a match ArnFight calls bout.tick().
func step() -> void:
	if bout == null:
		lobby.tick()
	else:
		_after += 1
		if bout.ended == "over" and _after > LINGER and (bout.may_leave() or not bout.net.other_mail.is_empty() or _after > 300):
			_to_lobby()
		else:
			bout.tick(0)
	line.flush()
	_read_other()


func _to_lobby() -> void:
	played += 1
	var mail: Array[PackedByteArray] = bout.net.other_mail
	bout = null
	_new_lobby(lobby.me.pick)
	for packet in mail:
		lobby.read(packet)


func _read_other() -> void:
	if not lobby.them.is_empty():
		names[1 - side] = lobby.them.name if lobby.them.name != "" else "Guest"
	ping = lobby.ping if bout == null else bout.net.ping


## Somebody is there and has said who he is.
func met() -> bool:
	return not lobby.them.is_empty()


func may_begin() -> bool:
	return bout == null and not lobby.setup.is_empty()


func pick_of_other() -> int:
	return posmod(lobby.them.get("pick", 0), 4)


func other_ready() -> bool:
	return bout == null and lobby.them.get("ready", false) and lobby.them.get("round", -1) == played


func ready_up(pick: int, on: bool = true) -> void:
	lobby.me.pick = pick
	lobby.me.ready = on


func begin() -> NetMatch:
	var setup: Dictionary = lobby.setup.duplicate()
	setup.delay = NetRollback.good_delay(ping)
	var rules := FightRules.of_kind(setup.rules)
	rules.rounds_to_win = setup.rounds
	rules.round_steps = setup.clock
	bout = NetMatch.online(setup, line, side, ArnSim.new(rules, ArnCast.data(setup.a), ArnCast.data(setup.b), setup.seed))
	bout.net.prelude = lobby.start_packet
	_after = 0
	_counted = false
	return bout


func count(winner: int) -> void:
	if not _counted and winner >= 0:
		score[winner] += 1
	_counted = true


## Why it cannot go on, "" while all is well.
func trouble() -> String:
	if bout != null:
		return {"left": "%s has left." % names[1 - side], "lost": "%s does not answer any more." % names[1 - side], "desync": "The two machines do not agree about this fight. It does not count."}.get(bout.ended, "")
	return lobby.trouble_text().replace("The other player", names[1 - side] if names[1 - side] != "" else "The other player")


## Only says goodbye. The line has to stay open a moment, or the other end throws the words away with the line.
func leave() -> void:
	if bout != null:
		bout.leave()
	elif line.state == NetLine.OPEN:
		lobby.leave()


## What a host reads to a friend.
static func own_address() -> String:
	var all: Array[String] = NetEnet.my_addresses()
	return ("127.0.0.1" if all.is_empty() else "  or  ".join(all.slice(0, 2))) + ("" if port == NetEnet.PORT else ":%d" % port)
