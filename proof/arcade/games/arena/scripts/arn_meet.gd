class_name ArnMeet
extends RefCounted
## The screens around a match over a line, for ArnMain: host or join, wait, choose at the same time, fight, once more, and every way
## it can go wrong. ArnOnline does the talking.

const LISTS: Array[String] = ["online", "wait"]
const LONGEST: Dictionary = {"name": 12, "address": 40}

const NO_LINE: String = "A web page cannot open a direct line to another machine. To play online, take the version for Windows, macOS or Linux. Everything else works here."

static var in_browser: bool = OS.has_feature("web")      ## a browser has no UDP

var main: ArnMain
var net: ArnOnline
var typing: String = ""               ## the word that is being written: name, address, "" none
var _going: NetLine                   ## said goodbye, closes in a moment
var _going_for: int = 0
var note: String = ""                 ## what went wrong last


func _init(a_main: ArnMain) -> void:
	main = a_main


# ---------------------------------------------------------------- lists

func rows(which: String) -> Array[Dictionary]:
	var d: Dictionary = ArnSave.data
	if which == "wait":
		var hosting: bool = net != null and net.side == 0
		main.menu.foot = ("Tell the other one this address:   %s\nIn the same house that is enough. From outside, the router has to let port %d (UDP) in." % [ArnOnline.own_address(), ArnOnline.port]) if hosting else "Calling %s" % d.address
		return [{"id": "stop", "text": "Stop waiting" if hosting else "Stop calling"}]
	if in_browser:
		return [{"id": "done", "text": "Back", "hint": NO_LINE}]
	main.menu.foot = note
	return [{"id": "host", "text": "Wait for a guest", "hint": note if note != "" else "This machine opens the fight. It stands at the left."},
		{"id": "join", "text": "Visit a host", "off": d.address == "" and typing != "address", "hint": note if note != "" else "Calls the address below."},
		{"id": "address", "text": "Address", "value": _written("address", "not set"), "press": true, "hint": "Of the host, as 192.168.1.20. Yes, then write it; Ctrl and V pastes."},
		{"id": "name", "text": "Your name", "value": _written("name", "Guest"), "press": true, "hint": "What the other one sees."},
		{"id": "done", "text": "Back"}]


func _written(id: String, empty: String) -> String:
	var word: String = ArnSave.data[id]
	return word + "_" if typing == id else (word if word != "" else empty)


func head(which: String) -> String:
	return "PLAY ONLINE" if which == "online" else ("THE DOOR IS OPEN" if net != null and net.side == 0 else "CALLING")


func choose(id: String) -> void:
	note = ""
	if in_browser and id != "done":
		return
	match id:
		"host":
			_close()                                    # the door may still be held by the last visit
			_meet(ArnOnline.host(ArnSave.data.name))
		"join":
			_meet(ArnOnline.join(ArnSave.data.address, ArnSave.data.name))
		"address", "name":
			typing = id
			main._open("online", true)
		"done":
			main._back()
		"stop":
			hang_up()
			main._open("online")


func _meet(a_net: ArnOnline) -> void:
	if a_net == null:
		note = "This address cannot be read. It looks like 192.168.1.20"
		main._open("online", true)
		return
	net = a_net
	main._open("wait")


func hang_up() -> void:
	_close()
	if net != null:
		net.leave()
		_going = net.line
		_going_for = 20
	net = null


func _close() -> void:
	if _going != null:
		_going.close()
	_going = null


## Letters for a name or an address.
func type(e: InputEventKey) -> void:
	var word: String = ArnSave.data[typing]
	if not e.pressed:
		return
	if e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE] or e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		ArnSave.data[typing] = word.strip_edges()
		typing = ""
		ArnSave.write()
		SndBox.play("select")
	elif e.keycode == KEY_BACKSPACE or e.physical_keycode == KEY_BACKSPACE:
		ArnSave.data[typing] = word.left(-1)
	elif e.keycode == KEY_V and e.is_command_or_control_pressed():
		ArnSave.data[typing] = (word + DisplayServer.clipboard_get().strip_escapes().strip_edges()).left(LONGEST[typing])
	elif e.unicode >= 32 and e.unicode != 127 and (typing == "name" or e.unicode != 32):
		ArnSave.data[typing] = (word + char(e.unicode)).left(LONGEST[typing])
	main._open("online", true)


# ---------------------------------------------------------------- every step

## Keeps the line alive on every screen but the fight, and goes on when the other one is there.
func step(closed: bool) -> void:
	if _going != null:
		_going.poll()
		_going_for -= 1
		if _going_for <= 0:
			_close()
	if net == null or main.busy() and main.screen != ArnMain.Screen.FIGHT:
		return
	if main.screen == ArnMain.Screen.FIGHT and net.bout != null and main.result.is_empty():
		return                                         # the fight itself keeps the line
	net.step()
	var why: String = net.trouble()
	if why != "":
		_broken(why)
	elif main.screen == ArnMain.Screen.TITLE and net.met():
		main.mode = "online"
		main.go(main._open_select)
	elif net.may_begin() and not closed:
		main.go(main._open_fight)
	elif main.screen == ArnMain.Screen.FIGHT and main.over == "result":
		main.result.lines[2] = "%s waits for you" % net.names[1 - net.side] if net.other_ready() and not net.lobby.me.ready else ("Waiting for %s" % net.names[1 - net.side] if net.lobby.me.ready else "")


func _broken(why: String) -> void:
	note = why
	if main.screen == ArnMain.Screen.TITLE:
		hang_up()
		main._open("online")
		return
	hang_up()
	main.result = {"title": "THE FIGHT IS OFF", "tone": ArnStyle.HOT, "lines": [why, "", ""], "rows": [{"id": "title", "text": "To the title"}] as Array[Dictionary]}
	main._open("result")


func turn_of(spot: int) -> int:
	return 0 if net != null and spot == net.side and main.picked[spot] < 0 else -1


## Both choose at once; each sees where the other one looks.
func step_select() -> void:
	if net == null:
		return
	var there: int = 1 - net.side
	var here: int = net.side
	main.cursor[there] = net.pick_of_other()
	var ready: bool = net.other_ready()
	if ready and main.picked[there] < 0:
		main.show_room.cheer(there)
		SndBox.play("select")
	main.picked[there] = net.pick_of_other() if ready else -1
	if main.picked[here] < 0:
		net.ready_up(mini(main.cursor[here], 3), false)
	else:
		net.ready_up(main.picked[here])
		if ArnPad.menu().no and not net.may_begin():
			main.picked[here] = -1
			SndBox.play("menu")


## The names and numbers of a new match, for _open_fight.
func open_fight() -> void:
	var setup: Dictionary = net.lobby.setup
	main.picked = [ArnCast.PLAYABLE.find(setup.a), ArnCast.PLAYABLE.find(setup.b)]
	main.place = ArnCast.HOME[setup.b]


func step_fight(closed: bool, listed: bool) -> void:
	var fight: ArnFight = main.fight
	if main.over == "" and ArnPad.hit("pause") and not closed and not listed:
		SndBox.play("menu")
		main._open("pause")
	elif main.over == "pause" and ArnPad.hit("pause") and main.clock > main._opened_at + 2:
		main._open_none()
	if net == null:
		fight.stage.step(1.0 / 60.0)
		return
	if not main.result.is_empty():
		fight._go_on(1.0)
		fight.display()
		return
	fight.tick(0 if closed or main.over != "" else main._buttons(0), 0)
	net.ping = net.bout.net.ping
	net.line.flush()
	fight.display()
	main.hud.online = "%s   %d ms   %s" % [net.names[0], roundi(net.ping), net.names[1]]
	main.hud.alarm = "The line has trouble. Waiting for %s." % net.names[1 - net.side] if net.bout.net.in_trouble() else ""
	main.hud.step()
	if net.trouble() != "":
		_broken(net.trouble())
	elif net.bout.ended == "over" and fight.sim.phase_id == FightSim.OVER:
		_finish()


func _finish() -> void:
	var w: int = main.fight.sim.winner
	net.count(w)
	var lines: Array[String] = ["%d : %d rounds" % [main.fight.sim.wins[0], main.fight.sim.wins[1]], "fights won   %s %d   %s %d" % [net.names[0], net.score[0], net.names[1], net.score[1]], ""]
	main.result = {"title": "NOBODY WINS" if w < 0 else "%s WINS" % net.names[w].to_upper(), "tone": ArnStyle.PAPER if w < 0 else main.hud.tones[w].lightened(0.25), "lines": lines,
		"rows": [{"id": "rematch", "text": "Once more"}, {"id": "select", "text": "Choose again"}, {"id": "title", "text": "Leave"}] as Array[Dictionary]}
	main._open("result")


## A line of the result was chosen. True when it was for us.
func after(id: String) -> bool:
	if net == null or net.bout != null and id != "title":
		return net != null                             # the last packets are still on their way; press again
	match id:
		"rematch":
			net.ready_up(net.lobby.me.pick, not net.lobby.me.ready)
			return true
		"select":
			net.ready_up(net.lobby.me.pick, false)
			main.result = {}
	return false
