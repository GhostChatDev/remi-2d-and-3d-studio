class_name NhGame
extends Node3D
## Haul: two to four carry one heavy coil to the last mast. One machine is the host: it alone moves the load, the walkers,
## the clock and the wind, and tells the others. Uses Godot's high-level multiplayer: a spawner, synchronizers and calls.
##   game.begin("alone"), game.begin("host"), game.begin("join", "192.168.1.20")

signal left

const PORT: int = 47811
const VERSION: int = 2
const MOST: int = 4
const CLOCK: int = 60 * 130          # steps until the storm is here
const FALL_Y: float = -3.0
const FALL_COST: int = 25
const GUST_N: float = 330.0          # push of the wind on the load; half as much again at the end
const BOLT_WARN: int = 84            # steps the ring lies on the floor before the lightning
const BOLT_COST: int = 22
const BOLT_FIRST: int = 240          # steps after the gate until the first one

enum Phase { WORK, WON, LOST }

# told by the host
var phase: int = Phase.WORK
var clock: int = 0
var care: int = 100                  # state of the coil, percent
var mark: int = 0                    # checkpoint
var why: String = ""
var bolt_at := Vector3.ZERO          # where the next lightning strikes
var bolt_clock: int = -1             # and when; -1 = none on its way

var place: NhPlace
var walkers: Node3D
var coil: NhLoad
var hud: NhHud
var view: NhView
var talk: NhTalk
var peer: ENetMultiplayerPeer
var hosting: bool = false
var joined: bool = false             # the host has let us in
var trouble: String = ""
var brains: Dictionary[int, NhBot] = {}
var own_brain: NhBot                 # tests let the own body be moved by a helper too
var menu_open: bool = false
var best: bool = false
var start_mark: int = 0              # tests begin later on the way
var _next_bolt: int = BOLT_FIRST
var _spawner: MultiplayerSpawner
var _seq: int = 0
var _grabs: int = 0
var _said_end: bool = false


func _ready() -> void:
	NhGame.actions()
	RigClips.warm()
	place = NhPlace.new()
	add_child(place)
	walkers = Node3D.new()
	walkers.name = "Walkers"
	add_child(walkers)
	coil = NhLoad.new()
	add_child(coil)
	coil.put(NhPlace.START, 0.0)
	coil.net_pos = NhPlace.START
	coil.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	coil.knocked.connect(_on_knock)
	_spawner = MultiplayerSpawner.new()
	_spawner.name = "Spawner"
	add_child(_spawner)
	_spawner.spawn_path = NodePath("../Walkers")
	_spawner.spawn_function = _make_walker
	var sync := MultiplayerSynchronizer.new()
	sync.name = "StateSync"
	sync.replication_interval = 0.033    # clock and load in one packet, so they always belong together
	sync.delta_interval = 0.05
	sync.replication_config = NhWalker.shared(["clock", "Load:net_pos", "Load:net_rot", "Load:net_vel"], ["phase", "care", "mark", "why", "bolt_at", "bolt_clock"])
	add_child(sync)
	view = NhView.new()
	view.game = self
	add_child(view)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = NhHud.new()
	hud.game = self
	layer.add_child(hud)
	talk = NhTalk.new()
	talk.name = "Talk"
	talk.game = self
	add_child(talk)
	SndBox.music("town")


static func actions() -> void:
	NdPad.setup()
	for a: Array in [["nh_grab", KEY_E, JOY_BUTTON_A], ["nh_run", KEY_SHIFT, JOY_BUTTON_LEFT_SHOULDER], ["nh_call", KEY_Q, JOY_BUTTON_X], ["nh_talk", KEY_V, JOY_BUTTON_RIGHT_SHOULDER]]:
		if not InputMap.has_action(a[0]):
			InputMap.add_action(a[0])
			NdPad._key(a[0], a[1])
			NdPad._button(a[0], a[2], -1)


# --- the line ---------------------------------------------------------------------------------------------------------

func begin(how: String, to: String = "", port: int = PORT) -> void:
	hosting = how != "join"
	coil.freeze = not hosting
	if start_mark > 0:
		_put_back(start_mark)
	if how == "alone":
		_enter(1, NdSave.name)
		add_helper()
		return
	peer = ENetMultiplayerPeer.new()
	if hosting:
		var free := PacketPeerUDP.new()
		var ok: bool = free.bind(port) == OK
		free.close()
		if not ok or peer.create_server(port, MOST - 1, 3) != OK:
			_give_up("Port %d is in use by another program." % port)
			return
	else:
		var where := NetEnet.parse(to)
		if where.is_empty() or peer.create_client(where[0], port if where[1] == NetEnet.PORT else where[1], 3) != OK:
			_give_up("The address \"%s\" is not known." % to)
			return
	multiplayer.multiplayer_peer = peer
	if hosting:
		multiplayer.peer_disconnected.connect(_on_gone)
		_enter(1, NdSave.name)
	else:
		multiplayer.connected_to_server.connect(func() -> void: _hello.rpc_id(1, VERSION, NdSave.name))
		multiplayer.connection_failed.connect(func() -> void: _give_up("Nobody answers at this address."))
		multiplayer.server_disconnected.connect(func() -> void: _give_up("The host has gone."))
	talk.voice.start()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	if peer != null:
		if multiplayer.multiplayer_peer == peer:
			multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		peer.close()


func _give_up(text: String) -> void:
	if trouble == "":
		trouble = text
		hud.end("NO LINE", text)


## Who comes says the version and a name. The host alone decides who gets a body.
@rpc("any_peer", "call_remote", "reliable")
func _hello(version: int, title: String) -> void:
	if not hosting:
		return
	var id := multiplayer.get_remote_sender_id()
	if version != VERSION:
		_refuse.rpc_id(id, "The host plays another version.")
	elif walker_of(id) != null:
		return
	else:
		if people().size() >= MOST and not brains.is_empty():
			_remove_helper()
		if people().size() >= MOST:
			_refuse.rpc_id(id, "Four are at work already.")
			return
		_now.rpc_id(id, [phase, care, mark, clock, bolt_clock], bolt_at, coil.global_position, coil.quaternion)
		_enter(id, title.left(16).strip_escapes())


## Before his body appears a late one gets what the synchronizers would tell him only a moment later: no jump at the start.
@rpc("authority", "call_remote", "reliable")
func _now(state: PackedInt32Array, bolt: Vector3, where: Vector3, turn: Quaternion) -> void:
	phase = state[0]
	care = state[1]
	mark = state[2]
	clock = state[3]
	bolt_clock = state[4]
	bolt_at = bolt
	coil.net_pos = where
	coil.net_rot = turn
	coil.global_transform = Transform3D(Basis(turn), where)


@rpc("authority", "call_remote", "reliable")
func _refuse(text: String) -> void:
	_give_up(text)


func _on_gone(id: int) -> void:
	var w := walker_of(id)
	if w != null:
		w.name = "Gone%d" % id
		w.queue_free()
		hud.say("%s HAS LEFT" % w.title.to_upper())


func _enter(id: int, title: String) -> void:
	var used: Array = people().map(func(w: NhWalker) -> int: return w.place_no)
	var n: int = 0
	while used.has(n):
		n += 1
	var at := NhPlace.CHECKPOINTS[mark] + Vector3([1.6, -1.6, 2.4, -2.4][n], 0.05, 1.5)
	if mark == 0:
		at = Vector3([-0.4, 1.2, 0.4, 2.2][n], 0.05, [2.4, 1.8, 3.6, 3.2][n])
	_spawner.spawn({"id": id, "title": title if title != "" else "Player", "place": n, "at": at})


func add_helper() -> void:
	var id: int = -1
	while brains.has(id):
		id -= 1
	brains[id] = NhBot.new()
	_enter(id, "Helper")


func _remove_helper() -> void:
	for id: int in brains.keys():
		var w := walker_of(id)
		brains.erase(id)
		if w != null:
			walkers.remove_child(w)
			w.queue_free()
		return


## Runs on every machine, also for a late joiner, with the data the host gave.
func _make_walker(data: Dictionary) -> Node:
	var w := NhWalker.make(data)
	w.coil = coil
	w.host = hosting
	w.mine = data.id == multiplayer.get_unique_id()
	if w.mine:
		joined = true
	elif is_inside_tree() and clock > 60:
		hud.say("%s IS HERE" % w.title.to_upper())
	return w


func people() -> Array[NhWalker]:
	var out: Array[NhWalker] = []
	for w in walkers.get_children():
		if w is NhWalker and not w.is_queued_for_deletion():
			out.append(w)
	return out


func walker_of(id: int) -> NhWalker:
	for w in people():
		if w.id == id:
			return w
	return null


## Can a word be sent? Between the break of a line and the signal that says so there are some steps.
func linked() -> bool:
	return hosting or (peer != null and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED)


func me() -> NhWalker:
	if not linked():
		return null
	return walker_of(multiplayer.get_unique_id())


# --- each step --------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var own := me()
	if own != null:
		_read_hands(own)
	if hosting:
		_host_step(delta)
	else:
		coil.follow()
		if own != null and phase == Phase.WORK:
			_seq += 1
			own.seq = _seq
			_buttons.rpc_id(1, _seq, own.move, own.runs, own.grabs)
			own.own_step(delta)
		for w in people():
			if w != own or phase != Phase.WORK:   # after the end the host's word alone counts
				w.other_step()
	for w in people():
		w.show_step(delta)
	view.show_step(own)
	talk.step()
	_look_for_end()
	hud.queue_redraw()


func _read_hands(own: NhWalker) -> void:
	talk.voice.talking = not menu_open and (NdSave.talk_open or Input.is_action_pressed("nh_talk"))
	if own_brain != null:
		own_brain.think(own, _taken(own), clock, bolt_at if bolt_clock >= 0 else Vector3.INF)
		return
	var stick := Vector2.ZERO
	own.runs = false
	if not menu_open and phase == Phase.WORK:
		stick = Input.get_vector("nd1_left", "nd1_right", "nd1_up", "nd1_down")
		own.runs = Input.is_action_pressed("nh_run")
		if Input.is_action_just_pressed("nh_grab"):
			_grabs = (_grabs + 1) & 255
			own.grabs = _grabs
		if Input.is_action_just_pressed("nh_call"):
			talk.call_out()
		var turn := Input.get_axis("nd2_left", "nd2_right") + Input.get_joy_axis(0, JOY_AXIS_RIGHT_X) * float(absf(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)) > 0.2)
		view.come_round(own)
		view.look(turn * 0.04, Input.get_axis("nd2_up", "nd2_down") * 0.02)
	own.move = stick.rotated(-view.yaw)


func _taken(but: NhWalker) -> Array[int]:
	var out: Array[int] = []
	for w in people():
		if w != but and w.hold >= 0:
			out.append(w.hold)
	return out


## Buttons of one player, sixty times a second. What does not make sense is cut to size; nobody can move another one.
@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _buttons(seq: int, move: Vector2, runs: bool, grabs: int) -> void:
	var w := walker_of(multiplayer.get_remote_sender_id())
	if not hosting or w == null or seq <= w.seq or not move.is_finite():
		return
	w.seq = seq
	w.move = move.limit_length(1.0)
	w.runs = runs
	w.grabs = grabs & 255


func _host_step(delta: float) -> void:
	if phase != Phase.WORK:
		return
	clock += 1
	var wind := NhPlace.gust(clock)
	for w in people():
		if brains.has(w.id):
			brains[w.id].think(w, _taken(w), clock, bolt_at if bolt_clock >= 0 else Vector3.INF)
		w.host_step(delta, _taken(w))
		var under := NhPlace.bridge(w.global_position + Vector3(0, 0.5, 0))
		if wind == 2 and under >= 0 and w.hold < 0:
			w.velocity += NhPlace.WINDS[under] * 16.0 * delta
		if w.global_position.y < FALL_Y:
			w.hold = -1
			w.velocity = Vector3.ZERO
			w.global_position = NhPlace.CHECKPOINTS[mark] + Vector3(1.4, 0.3, 1.0)
	var over := NhPlace.bridge(coil.global_position)
	if wind == 2 and over >= 0:
		coil.apply_central_force(NhPlace.WINDS[over] * GUST_N * (1.0 + 0.5 * clock / CLOCK) * minf(1.0, (clock % NhPlace.GUST_EVERY - NhPlace.GUST_EVERY + NhPlace.GUST_STEPS) / 40.0))
	_lightning()
	coil.net_pos = coil.global_position
	coil.net_rot = coil.quaternion
	coil.net_vel = coil.linear_velocity
	_rules()


## From the gate on lightning looks for the copper: first a ring where the coil will be if everybody just goes on, then the
## stroke. Stop, go back or run on. It comes more often as the storm comes nearer, never on a bridge or behind the wall there.
func _lightning() -> void:
	if bolt_clock >= 0:
		if clock >= bolt_clock:
			_strike()
		return
	if mark == 0:
		_next_bolt = clock + BOLT_FIRST
	if clock < _next_bolt:
		return
	var flat := Vector3(coil.linear_velocity.x, 0, coil.linear_velocity.z)
	var at := coil.global_position + flat * (BOLT_WARN / 60.0) * 0.85
	if NhPlace.bridge(at, 2.6) >= 0 or NhPlace.bridge(coil.global_position, 2.6) >= 0:
		_next_bolt = clock + 30
		return
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.5, 0), at - Vector3(0, 3, 0), 1))
	bolt_at = hit.position if not hit.is_empty() else coil.global_position - Vector3(0, 0.36, 0)
	bolt_clock = clock + BOLT_WARN


func _strike() -> void:
	bolt_clock = -1
	@warning_ignore("integer_division")
	_next_bolt = clock + 480 - 200 * clock / CLOCK
	_bolt.rpc(bolt_at)
	for w in people():
		if _flat(w.global_position, bolt_at) < NhPlace.RING_M:
			w.hold = -1
			w.velocity = (w.global_position - bolt_at).normalized() * 4.0 + Vector3(0, 3.0, 0)
	if _flat(coil.global_position, bolt_at) < NhPlace.RING_M:
		coil.apply_central_impulse(Vector3(0, 90.0, 0))
		_on_knock(BOLT_COST)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


@rpc("authority", "call_local", "reliable")
func _bolt(at: Vector3) -> void:
	view.bolt(at)


func _rules() -> void:
	for i in range(mark + 1, NhPlace.CHECKPOINTS.size()):
		var c := NhPlace.CHECKPOINTS[i]
		if NhBot.along(coil.global_position) > NhBot.along(c) and absf(coil.global_position.y - c.y) < 1.6:
			mark = i
	if coil.global_position.y < FALL_Y:
		for w in people():
			w.hold = -1
		_put_back(mark)
		_hurt(FALL_COST)
	var to := coil.global_position - NhPlace.SOCKET
	if Vector2(to.x, to.z).length() < 0.85 and absf(to.y) < 1.0 and coil.linear_velocity.length() < 0.9 and absf(coil.global_basis.z.z) > 0.85:
		phase = Phase.WON
		coil.freeze = true
		for w in people():
			w.hold = -1
			w.net_vel = Vector3.ZERO
	elif clock >= CLOCK:
		why = "The storm is here before the coil."
		phase = Phase.LOST


func _put_back(at_mark: int) -> void:
	mark = at_mark
	coil.put(NhPlace.CHECKPOINTS[mark] + Vector3(0, 0.5, 0), NhPlace.TURNS[mark])


func _on_knock(damage: int) -> void:
	if hosting and phase == Phase.WORK:
		_hurt(damage)
		_knock.rpc(coil.global_position, damage)


func _hurt(damage: int) -> void:
	care = maxi(care - damage, 0)
	if care == 0:
		why = "The coil has taken too many knocks."
		phase = Phase.LOST
		coil.freeze = true


@rpc("authority", "call_local", "unreliable")
func _knock(at: Vector3, damage: int) -> void:
	SndBox.play("hit_heavy" if damage > 15 else "hit_mid", at)
	view.sparks.burst(at, 8 + damage, 3.0, 0.03, NdPlace.COPPER, 20)


func _look_for_end() -> void:
	if phase != Phase.WORK and not _said_end and joined:
		_said_end = true
		if phase == Phase.WON:
			best = NdSave.haul_done(clock, care)
			SndBox.play("level_up")
			hud.end("THE LINE HOLDS", "%s     the coil at %d %%%s" % [NdSave.clock(clock), care, "     NEW BEST" if best else ""])
		else:
			SndBox.play("ko")
			hud.end("NOT TODAY", why)


## The host starts the work anew for everybody.
func again() -> void:
	if not hosting:
		return
	phase = Phase.WORK
	clock = 0
	care = 100
	mark = 0
	why = ""
	bolt_clock = -1
	_next_bolt = BOLT_FIRST
	coil.freeze = false
	coil.put(NhPlace.START, 0.0)
	for w in people():
		w.hold = -1
		w.global_position = Vector3([-0.4, 1.2, 0.4, 2.2][w.place_no], 0.05, [2.4, 1.8, 3.6, 3.2][w.place_no])
	_fresh.rpc()


@rpc("authority", "call_local", "reliable")
func _fresh() -> void:
	_said_end = false
	hud.close_end()


func leave() -> void:
	left.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("nd_pause"):
		get_viewport().set_input_as_handled()
		hud.toggle_menu()
	elif event is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or event.device == TchPad.SWIPE):
		view.look(event.relative.x * 0.003, event.relative.y * 0.003)


## What a machine believes, rounded: two machines that see the same world give the same words.
func digest() -> Dictionary:
	var names: Array = []
	for w in people():
		var p := w.global_position
		names.append("%s %s hold %d at %.1f %.1f %.1f" % [w.name, w.title, w.hold, p.x, p.y, p.z])
	names.sort()
	var c := coil.global_position
	return {"phase": phase, "care": care, "mark": mark, "clock": clock, "people": names, "coil": [c.x, c.y, c.z], "coil_turn": rad_to_deg(coil.global_basis.get_euler().y)}
