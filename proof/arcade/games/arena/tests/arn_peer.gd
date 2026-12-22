extends SceneTree
## One of the two real programs of test_arena_online.gd. Plays the whole game through its own buttons: host or join from the menu,
## choose, fight, once more; then the guest leaves in the middle of the second fight.
##   godot --headless -s games/arena/tests/arn_peer.gd -- host|join <port> <file>

const LONGEST_MS: int = 80000

var game: ArnMain
var out: Dictionary = {"trail": [], "fights": []}
var _began: int = Time.get_ticks_msec()


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var host: bool = args[0] == "host"
	Engine.physics_ticks_per_second = 150              # quicker than life, or the test takes too long
	Engine.max_fps = 150
	ArnOnline.port = args[1].to_int()
	ArnSave.path = "user://arena_peer_%s.json" % args[0]
	var file := FileAccess.open(ArnSave.path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"rounds": 1, "music": 0, "sound": 0, "calm": true, "mirror": false, "name": "Ann" if host else "Bob", "address": "127.0.0.1:%d" % ArnOnline.port}))
	file.close()
	game = load("res://games/arena/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await wait(20)
	await _line("online")
	await _line("host" if host else "join")
	out.trail.append(game.over)
	await until(func() -> bool: return game.screen == ArnMain.Screen.SELECT and not game.busy())
	out.trail.append("select")
	if host:                                           # Ann goes one to the right, to Idris; Bob stays where he begins and goes back once
		await press("arn_p1_right")
	else:
		await press("arn_p1_right")
		await press("arn_p1_right")
	await press("arn_yes")
	await until(func() -> bool: return game.screen == ArnMain.Screen.FIGHT and game.fight != null and not game.busy())
	out.fight_ms = Time.get_ticks_msec() - _began
	out.names = Array(game.hud.names)
	out.side = game.meet.net.side
	var first: int = game.fight.get_instance_id()
	await _fight(99999)
	await until(func() -> bool: return game.over == "result")
	out.title = game.result.title
	out.first_ms = Time.get_ticks_msec() - _began
	out.score = Array(game.meet.net.score)
	for i in 25:                                       # it may take a moment until the last buttons are over there
		if game.meet.net != null and game.meet.net.bout == null and not game.meet.net.lobby.me.ready:
			await _line("rematch")
		await wait(20)
	await until(func() -> bool: return game.screen == ArnMain.Screen.FIGHT and game.over == "" and game.fight != null and game.fight.get_instance_id() != first and not game.busy())
	await _fight(260 if not host else 99999)
	if not host:
		await press("arn_pause")
		out.trail.append(game.over)
		await _line("title")
		await until(func() -> bool: return game.screen == ArnMain.Screen.TITLE)
	else:
		await until(func() -> bool: return game.over == "result")
		out.broken = [game.result.title, game.result.lines[0]]
		await _line("title")
		await until(func() -> bool: return game.screen == ArnMain.Screen.TITLE and not game.busy())
	out.trail.append(game.over)
	await wait(30)
	out.line_gone = game.meet.net == null
	_write()


## Plays with the hands of a computer player, but through the real keys.
func _fight(steps: int) -> void:
	var bout: NetMatch = game.fight.bout
	if bout == null or game.meet.net == null:
		return
	var side: int = game.meet.net.side
	var cpu := FightCpu.new(4, 77 + side)
	var pings: float = 0.0
	for i in steps:
		await physics_frame
		pings = maxf(pings, game.meet.net.ping if game.meet.net != null else 0.0)
		if not game.result.is_empty() or _late():
			break
		if game.fight.sim.phase_id != FightSim.FIGHT:
			_hold(0)
			continue
		_hold(cpu.think(game.fight.sim, side))
	_hold(0)
	out.fights.append({"ended": bout.ended, "winner": bout.sim.winner, "steps": bout.end_step, "sums": Array(bout.net.sums).map(str), "rollbacks": bout.net.rollbacks, "deepest": bout.net.deepest, "ping": pings,
		"who": "%s %s" % [bout.setup.a, bout.setup.b], "a": NetReplay.pack(bout.log.inputs[0]), "b": NetReplay.pack(bout.log.inputs[1])})


func _hold(bits: int) -> void:
	for move: String in ["up", "down", "left", "right", "lp", "rp", "lk", "rk", "lamp", "super"]:
		if bits & ArnPad.BITS[move]:
			Input.action_press("arn_p1_" + move)
		else:
			Input.action_release("arn_p1_" + move)


func _line(id: String) -> void:
	for i in 30:
		if game.menu.id_at() == id:
			break
		await press("arn_p1_down")
	await press("arn_yes")


func press(id: String) -> void:
	Input.action_press(id)
	await wait(2)
	Input.action_release(id)
	await wait(6)


func wait(steps: int) -> void:
	for i in steps:
		await physics_frame


func until(what: Callable) -> void:
	while not what.call():
		if _late():
			out.stuck = "%s, list %s, %s" % [ArnMain.Screen.keys()[game.screen], game.over, str(game.result.get("lines", ""))]
			var n: ArnOnline = game.meet.net
			if n != null:
				out.stuck += " played %d, bout %s, me %s, them %s, after %d, busy %s" % [n.played, n.bout, n.lobby.me, n.lobby.them, n._after, game.busy()]
			_write()
			return
		await physics_frame


func _late() -> bool:
	return Time.get_ticks_msec() - _began > LONGEST_MS


func _write() -> void:
	if out.has("written"):
		return
	out.written = true
	var file := FileAccess.open(OS.get_cmdline_user_args()[2], FileAccess.WRITE)
	file.store_string(JSON.stringify(out))
	file.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArnSave.path))
	quit()
