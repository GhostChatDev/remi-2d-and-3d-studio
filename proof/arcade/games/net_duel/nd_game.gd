class_name NdGame
extends Node
## Long Line: duels over made or real lines, and the way between its screens. The rules run in FightSim, the line in kit/net.
## A second window on the same machine:   godot --path proof/arcade res://games/net_duel/main.tscn -- join=127.0.0.1
## The words after "--": host, join=ADDRESS[:PORT], haul_host, haul_join=ADDRESS[:PORT], name=NAME.

enum Mode { MENU, LOBBY, FIGHT, REPLAY, HAUL }
enum Kind { DEMO, TOUR, FREE, HERE, ONLINE }

var tour_rules: Dictionary = {"rounds": 2, "clock": 60 * 45, "intro": 70}
const SPEEDS: Array[float] = [0.25, 0.5, 1.0, 2.0, 4.0]

var mode: Mode = Mode.MENU
var kind: Kind = Kind.DEMO
var stage: NdStage
var hud: NdHud
var menu: NdMenu
var bout: NetMatch
var rival: NdRival                   # tour and free line
var lobby: NetLobby                  # before an online match
var line: NetEnet
var played: int = 0                  # online matches with this other player
var score: PackedInt32Array = [0, 0]
var paused: bool = false             # the menu is over the match
var showed_end: bool = false
var end_t: int = 0

# choices of the menus
var rules: String = "arena_3d"
var picks: PackedInt32Array = [0, 1]
var place: int = 0                   # where a match outside of the tour is fought (NdScene)
var free_line: Dictionary = {"ping": 120, "jitter": 15, "loss": 5, "level": 3}

# the tour
var station: int = 0
var tour_steps: int = 0
var tour_lost: int = 0
var new_best: bool = false

var _demo_cpu: Array[FightCpu] = []
var _speed: int = 2
var _slow: float = 0.0
var _still: bool = false
var _other: SubViewportContainer     # the picture of the far end
var _other_stage: NdStage
var _haul: NhGame


func _ready() -> void:
	NdPad.setup()
	NdSave.read()
	stage = NdStage.new()
	add_child(stage)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = NdHud.new()
	layer.add_child(hud)
	menu = NdMenu.new()
	menu.game = self
	layer.add_child(menu)
	_start_demo()
	menu.open("title")
	SndBox.music("menu")
	_read_words(OS.get_cmdline_user_args())


func _exit_tree() -> void:
	if not stage.is_inside_tree():
		stage.free()
	_hang_up()
	SndBox.stop_music(0.2)


func _read_words(words: PackedStringArray) -> void:
	for word in words:               # the name first, wherever it stands: hosting and joining already tell it to the other one
		if word.begins_with("name=") and word.length() > 5:
			NdSave.other_player(word.get_slice("=", 1).left(16))
	for word in words:
		var value := word.get_slice("=", 1)
		match word.get_slice("=", 0):
			"host": host_online()
			"join": join_online(value)
			"haul_host": start_haul("host")
			"haul_join": start_haul("join", value)


# --- starting -------------------------------------------------------------------------------------------------------

func fighters() -> Array[String]:
	return FightData.ids(rules)


func fighter_name(player: int) -> String:
	return FightData.load_id(fighters()[picks[player] % 2]).name.to_upper()


func _setup_here(more: Dictionary = {}) -> Dictionary:
	var out := {"rules": rules, "a": fighters()[picks[0] % 2], "b": fighters()[picks[1] % 2], "seed": randi() & 0xffffff, "place": place}
	out.merge(more, true)
	return out


func _begin(a_kind: Kind, a_bout: NetMatch, names: Array[String]) -> void:
	kind = a_kind
	bout = a_bout
	mode = Mode.FIGHT if kind != Kind.DEMO else Mode.MENU
	paused = false
	showed_end = false
	end_t = 0
	stage.start(bout, _looks_of(bout))
	hud.start(bout, names)
	hud.replay_line = ""
	hud.visible = kind != Kind.DEMO
	stage.camera.h_offset = -1.15 if kind == Kind.DEMO else 0.0   # the menu stands on the left
	_close_other()
	if kind != Kind.DEMO:
		menu.close()
		SndBox.music("boss" if kind == Kind.TOUR and station == 3 else ("fight_1" if rules == "arena_3d" else "fight_2"))


## Who stands for the two sides; kept in the setup, so that a replay shows the same people.
func _looks_of(a_bout: NetMatch) -> Array[String]:
	var out: Array[String] = ["", ""]
	var asked: Variant = a_bout.setup.get("looks")
	if asked is Array and asked.size() == 2:
		for i in 2:
			out[i] = asked[i] if RigLooks.ALL.has(asked[i]) else ""
	return out


## Two computer players behind the menu.
func _start_demo() -> void:
	rival = null
	var ids := FightData.ids("arena_3d")
	_demo_cpu = [FightCpu.new(4, randi() % 999), FightCpu.new(4, randi() % 999)]
	var first: int = randi() % 2
	_begin(Kind.DEMO, NetMatch.local({"rules": "arena_3d", "a": ids[first], "b": ids[1 - first], "seed": randi() & 0xffff, "rounds": 2, "intro": 1}), ["", ""])


func start_tour() -> void:
	station = 0
	tour_steps = 0
	tour_lost = 0
	new_best = false
	start_station()


func start_station() -> void:
	var s := NdRival.STATIONS[station]
	var setup := _setup_here(tour_rules)
	var they := NdRival.fighter(station, rules)
	setup.b = they.base
	setup.b_more = they.more
	setup.place = station
	setup.looks = ["", s.look]
	rival = NdRival.make(setup, s.level, s.ping, s.jitter, s.loss, NdSave.delay)
	_begin(Kind.TOUR, rival.mine, [NdSave.name.to_upper(), s.who])


func start_free() -> void:
	rival = NdRival.make(_setup_here(tour_rules), free_line.level, free_line.ping, free_line.jitter, free_line.loss / 100.0, NdSave.delay)
	_begin(Kind.FREE, rival.mine, [NdSave.name.to_upper(), "FAR END"])


func start_here() -> void:
	rival = null
	_begin(Kind.HERE, NetMatch.local(_setup_here(tour_rules)), ["LEFT HAND", "RIGHT HAND"])


func again() -> void:
	match kind:
		Kind.TOUR: start_station()
		Kind.FREE: start_free()
		Kind.HERE: start_here()


# --- online ---------------------------------------------------------------------------------------------------------

func host_online() -> void:
	_go_online(NetEnet.host())


func join_online(address: String) -> void:
	var to := NetEnet.parse(address)
	if to.is_empty():
		menu.say("Write an address such as 192.168.1.20")
		return
	NdSave.address = address
	NdSave.write()
	_go_online(NetEnet.join(to[0], to[1]))


func _go_online(a_line: NetEnet) -> void:
	_hang_up()
	line = a_line
	played = 0
	score = [0, 0]
	_new_lobby()


func _new_lobby() -> void:
	var before := lobby
	lobby = NetLobby.new(line, line.is_host, NdSave.name, played)
	lobby.rules = rules
	lobby.extra = {"rounds": 2, "clock": 60 * 60, "place": (place + played) % NdScene.NAMES.size()}   # after each match on to the next place
	if before != null:               # known from the match before
		lobby.me.pick = before.me.pick
		lobby.rules = before.rules
		lobby.ping = before.ping
	if bout != null and bout.net != null:
		for packet in bout.net.other_mail:
			lobby.read(packet)
	mode = Mode.LOBBY
	if kind != Kind.DEMO:
		_start_demo()
	mode = Mode.LOBBY
	SndBox.music("menu")
	menu.open("lobby")


## Another window of the same program on this machine that joins at once.
func second_window(engine_words: PackedStringArray = []) -> int:
	var id := OS.create_instance(engine_words + PackedStringArray(["--path", ProjectSettings.globalize_path("res://"), "res://games/net_duel/main.tscn", "--", "join=127.0.0.1", "name=Second"]))
	host_online()
	return id


func rematch() -> void:
	played += 1
	_new_lobby()


func _tick_lobby() -> void:
	lobby.tick()
	line.flush()
	if lobby.setup.is_empty():
		menu.refresh()
		return
	var setup := lobby.setup.duplicate()
	rules = setup.rules
	setup.delay = NdSave.delay if NdSave.delay >= 0 else NetRollback.good_delay(lobby.ping)
	var who: int = 0 if lobby.is_host else 1
	var next := NetMatch.online(setup, line, who)
	next.net.prelude = lobby.start_packet
	var names: Array[String] = [lobby.me.name.to_upper(), String(lobby.them.get("name", "GUEST")).to_upper()]
	if who == 1:
		names.reverse()
	_begin(Kind.ONLINE, next, names)


func _hang_up() -> void:
	if bout != null and bout.net != null and kind == Kind.ONLINE:
		bout.leave()
	elif lobby != null and line != null:
		lobby.leave()
	if line != null:
		line.close()
	line = null
	lobby = null


# --- going back and forth ---------------------------------------------------------------------------------------------

func to_title() -> void:
	_hang_up()
	if _haul != null:
		_haul.queue_free()
		_haul = null
		add_child(stage)
		stage.camera.make_current()
	mode = Mode.MENU
	_start_demo()
	SndBox.music("menu")
	menu.open("title")


func leave_game() -> void:
	_hang_up()
	get_tree().change_scene_to_file(Launcher.MAIN)


func pause(on: bool) -> void:
	paused = on
	if on:
		menu.open("pause")
	else:
		menu.close()


func watch_last() -> void:
	var log := NetReplay.read()
	if log == null:
		menu.say("There is no match to watch yet.")
		return
	if log.print_number != NetSetup.fingerprint():
		menu.say("That match was played with other rules and cannot be shown any more.")
		return
	_hang_up()
	kind = Kind.HERE
	_begin(Kind.HERE, NetMatch.replay(log), [str(log.names[0]), str(log.names[1])])
	mode = Mode.REPLAY
	TchPad.use("replay")
	_speed = 2
	_still = false


# --- each step --------------------------------------------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	match mode:
		Mode.MENU: _tick_demo()
		Mode.LOBBY:
			_tick_demo()
			_tick_lobby()
		Mode.FIGHT: _tick_fight()
		Mode.REPLAY: _tick_replay()


func _tick_demo() -> void:
	bout.tick(_demo_cpu[0].think(bout.sim, 0), _demo_cpu[1].think(bout.sim, 1))
	stage.calm = NdSave.calm
	stage.show_step(bout)
	if bout.ended != "":
		end_t += 1
		if end_t > 120:
			var was := mode
			_start_demo()
			mode = was


func _tick_fight() -> void:
	if paused and kind != Kind.ONLINE:
		return
	var bits: int = 0 if paused or showed_end else NdPad.bits(0, kind != Kind.HERE)
	if rival != null:
		rival.tick(bits)
	else:
		bout.tick(bits, NdPad.bits(1, false) if not paused and not showed_end else 0)
	if line != null:
		line.flush()
	_show()
	hud.note = "The line has trouble. Waiting for the other end..." if bout.net != null and bout.net.in_trouble() and bout.ended == "" else ""
	if _other_stage != null:
		_other_stage.show_step(rival.theirs)
	if bout.ended != "":
		_after_end()


func _show() -> void:
	stage.calm = NdSave.calm
	hud.calm = NdSave.calm
	hud.panel = NdSave.panel
	stage.show_step(bout)
	hud.step()
	NdSound.play(bout.events, stage)


func _after_end() -> void:
	end_t += 1
	if end_t < (130 if bout.ended == "over" else 30) or showed_end:
		return
	showed_end = true
	_close_other()
	hud.visible = false
	bout.log.names = hud.names.duplicate()
	bout.log.save()
	hud.note = ""
	if kind == Kind.ONLINE and bout.ended == "over" and bout.sim.winner >= 0:
		score[bout.sim.winner] += 1
	if kind == Kind.TOUR:
		tour_steps += bout.end_step
		if bout.sim.winner != 0:
			tour_lost += 1
		elif station == NdRival.STATIONS.size() - 1:
			new_best = NdSave.tour_done(tour_steps, tour_lost)
			SndBox.music("town")
			menu.open("ending")
			return
	menu.open("result")


func next_station() -> void:
	station += 1
	start_station()


func _tick_replay() -> void:
	if paused:
		return
	var way := int(Input.is_action_pressed("ui_right")) - int(Input.is_action_pressed("ui_left"))
	if Input.is_action_just_pressed("ui_accept"):
		_still = not _still
	_speed = clampi(_speed + int(Input.is_action_just_pressed("ui_up")) - int(Input.is_action_just_pressed("ui_down")), 0, SPEEDS.size() - 1)
	hud.replay_line = "%s  x%s     SPACE  STOP     LEFT RIGHT  WIND     UP DOWN  SPEED     ESC  LEAVE" % ["STOPPED" if _still else "PLAYING", str(SPEEDS[_speed])]
	if way != 0:
		bout.seek(bout.sim.step_no + way * 12)
		_show()
		return
	if _still or bout.sim.step_no >= bout.log.steps:
		hud.queue_redraw()
		return
	_slow += SPEEDS[_speed]
	while _slow >= 1.0:
		_slow -= 1.0
		bout.tick()
		_show()


## A small picture of what the far end sees at this moment: later than here, and with its own guesses.
func toggle_other() -> void:
	if _other != null:
		_close_other()
	elif rival != null and mode == Mode.FIGHT:
		_other = SubViewportContainer.new()
		_other.stretch = true
		_other.size = Vector2(640, 360)   # drawn twice as large and shown at half size, so that it stays clear in a big window
		_other.scale = Vector2(0.5, 0.5)
		_other.position = Vector2(hud.size.x - 344, hud.size.y - 204)
		var small := SubViewport.new()
		small.own_world_3d = true
		_other.add_child(small)
		hud.add_child(_other)
		_other_stage = NdStage.new()
		small.add_child(_other_stage)
		_other_stage.start(rival.theirs, _looks_of(rival.theirs))
		var words := NdUi.label("THE FAR END NOW", 26, NdUi.GOLD, true)
		words.position = Vector2(16, 8)
		_other.add_child(words)


func _close_other() -> void:
	if _other != null:
		_other.queue_free()
	_other = null
	_other_stage = null


func _unhandled_input(event: InputEvent) -> void:
	if mode == Mode.HAUL:
		return
	if event.is_action_pressed("nd_pause") and (mode == Mode.FIGHT or mode == Mode.REPLAY) and not showed_end:
		if mode == Mode.REPLAY:
			to_title()
		else:
			pause(not paused)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("nd_panel") and mode == Mode.FIGHT:
		NdSave.panel = not NdSave.panel
		NdSave.write()
	elif event.is_action_pressed("nd_both") and mode == Mode.FIGHT:
		toggle_other()


# --- the other mode ----------------------------------------------------------------------------------------------------

## how: "alone" (with a helper), "host", "join"
func start_haul(how: String, address: String = "") -> void:
	if how == "join":
		if NetEnet.parse(address).is_empty():
			menu.say("Write an address such as 192.168.1.20")
			return
		NdSave.address = address
		NdSave.write()
	_hang_up()
	mode = Mode.HAUL
	menu.close()
	hud.visible = false
	remove_child(stage)              # its sky and lights must not shine into the other place
	_haul = NhGame.new()
	_haul.name = "Haul"
	add_child(_haul)
	_haul.left.connect(to_title)
	_haul.begin(how, address)
