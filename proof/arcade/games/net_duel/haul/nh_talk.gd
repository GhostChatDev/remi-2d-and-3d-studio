class_name NhTalk
extends Node
## Calling "here!" and talking: the microphone's packets go to the host, and he passes them on to those who stand near.

const CHANNEL: int = 2               # a line of its own: a late voice never holds up the buttons

var game: NhGame
var voice: NetVoice
var calls: Array = []                # [walker name, steps left]
var _called: Dictionary[int, int] = {}   # when each player called last (ms), against a flood


func _ready() -> void:
	voice = NetVoice.new()
	voice.packet.connect(_send_voice)
	add_child(voice)


func call_out() -> void:
	if game.hosting:
		_calling()
	elif game.linked():
		_calling.rpc_id(1)


func step() -> void:
	for c: Array in calls:
		c[1] -= 1
	calls = calls.filter(func(c: Array) -> bool: return c[1] > 0)


## One press: everybody hears where you are. At most two a second.
@rpc("any_peer", "call_remote", "reliable")
func _calling() -> void:
	var id := multiplayer.get_remote_sender_id()
	var w := game.walker_of(id if id != 0 else 1)
	if game.hosting and w != null and Time.get_ticks_msec() - _called.get(w.id, -999) >= 500:
		_called[w.id] = Time.get_ticks_msec()
		_call_of.rpc(String(w.name))


@rpc("authority", "call_local", "reliable")
func _call_of(who: String) -> void:
	var w := game.walkers.get_node_or_null(NodePath(who)) as NhWalker
	if w != null:
		SndBox.play("warn", w.global_position, 0.15)
		game.view.sparks.add(2, w.global_position + Vector3(0, 1.4, 0), 1.6, 30, Color(NhWalker.COLORS[w.place_no % 4], 0.9))
		calls.append([who, 90])


func _send_voice(p: PackedByteArray) -> void:
	if game.peer == null:
		return
	if game.hosting:
		_pass_on(1, p)
	elif game.joined and game.linked():
		_voice_up.rpc_id(1, p)


@rpc("any_peer", "call_remote", "unreliable", CHANNEL)
func _voice_up(p: PackedByteArray) -> void:
	if game.hosting and p.size() == NetVoice.BYTES:
		_pass_on(multiplayer.get_remote_sender_id(), p)


## The host gives a voice only to those who stand near enough to hear it: less to send, and nobody can listen from afar.
func _pass_on(from: int, p: PackedByteArray) -> void:
	var speaker := game.walker_of(from)
	if speaker == null:
		return
	for w in game.people():
		if w.id == from or w.id < 0 or w.global_position.distance_to(speaker.global_position) > NetSpeaker.NEAR_M:
			continue
		if w.id == 1:
			_voice_down(from, p)
		else:
			_voice_down.rpc_id(w.id, from, p)


@rpc("authority", "call_remote", "unreliable", CHANNEL)
func _voice_down(from: int, p: PackedByteArray) -> void:
	var w := game.walker_of(from)
	if w != null:
		w.speaker.feed(p)
