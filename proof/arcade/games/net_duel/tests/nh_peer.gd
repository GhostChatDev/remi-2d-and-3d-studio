extends SceneTree
## One of three real programs of test_nh_net.gd: carries, or comes late, walks along talking and then stays behind, and writes
## down what it saw.
##   godot --headless -s games/net_duel/tests/nh_peer.gd -- host|carry|late <port> <file>


## Walks behind the load until he has been near it for four seconds, however late he came in; then he stands still and is left behind.
class Talker extends NhBot:
	var near_steps: int = 0

	func think(w: NhWalker, _others: Array[int], _clock: int, _bolt: Vector3 = Vector3.INF) -> void:
		var to := point(maxf(along(w.coil.global_position) - 3.5, 0.0)) - w.global_position
		w.move = Vector2.ZERO
		w.runs = to.length() > 4.0
		if w.global_position.distance_to(w.coil.global_position) < 7.0:
			near_steps += 1
		if near_steps < 240 and to.length() > 0.4:
			w.move = Vector2(to.x, to.z).limit_length(1.0)


func _initialize() -> void:
	go.call_deferred()


func go() -> void:
	var args := OS.get_cmdline_user_args()
	var part: String = args[0]
	NdSave.path = "user://test_nh_%s.cfg" % part
	NetReplay.last = "user://test_nh_%s.rep" % part
	NdSave.name = part
	var game := NhGame.new()
	game.name = "Haul"
	root.add_child(game)
	game.start_mark = 2              # without the yard and the ramp, so that the test stays short
	game.begin("host" if part == "host" else "join", "127.0.0.1", args[1].to_int())
	if part == "late":
		var data := PackedByteArray()
		data.resize(44100)
		for i in data.size():
			data[i] = int(sin(TAU * 440.0 * i / 44100.0) * 60.0) & 0xff
		var tone := AudioStreamWAV.new()
		tone.mix_rate = 44100
		tone.data = data
		tone.loop_mode = AudioStreamWAV.LOOP_FORWARD
		tone.loop_end = data.size()
		game.talk.voice.start(tone)
		NdSave.talk_open = true
		game.own_brain = Talker.new()
	else:
		game.own_brain = NhBot.new()
	var out := {"first": {}, "track": {}, "near": 0, "far": 0, "far_steps": 0, "worst_fix": 0.0, "fix": 0.0, "end": {}, "after": [], "best": false}
	var began := Time.get_ticks_msec()
	var after: int = 0
	var got: int = 0
	while Time.get_ticks_msec() - began < 48000 and game.trouble == "":
		await physics_frame
		if game.me() == null:
			continue
		if out.first.is_empty():
			await physics_frame
			await physics_frame
			out.first = game.digest()
		if game.phase == NhGame.Phase.WORK and not out.track.has(str(game.clock)):   # when this moment is first seen
			var c := game.coil.global_position
			var t := game.coil.net_pos   # told, and shown
			out.track[str(game.clock)] = [t.x, t.y, t.z, c.x, c.y, c.z]
			out.fix += game.me().corrected
			out.worst_fix = maxf(out.worst_fix, game.me().corrected)
		for w in game.people():      # voice of the late one, by how far away he stands here
			if w.title == "late" and w != game.me():
				var far: float = w.global_position.distance_to(game.me().global_position)
				if far < NetSpeaker.NEAR_M - 1.0:
					out.near += w.speaker.got - got
				elif far > NetSpeaker.NEAR_M + 1.0:
					out.far += w.speaker.got - got
					out.far_steps += 1
				got = w.speaker.got
		if game.phase != NhGame.Phase.WORK:
			after += 1
		if after == 60:
			out.end = game.digest()
			out.best = game.best
		if after == 90 and part == "carry":
			break
		if after == 200 and part == "host":
			break
		if after == 180:
			out.after = game.digest().people
	out.trouble = game.trouble
	out.fix /= maxi(out.track.size(), 1)
	game.free()
	var file := FileAccess.open(args[2], FileAccess.WRITE)
	file.store_string(JSON.stringify(out))
	file.close()
	quit()
