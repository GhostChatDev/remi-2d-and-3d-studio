extends SceneTree
## Writes down the tunes of real instruments, once round with their last blow, and a board: everything the kit can say, in one minute.
##   godot --headless -s kit/sound/tools/hear_all.gd -- stone_remembers loose_rivets board out=/tmp/hear      any tune of bands/

const GUNS: Array = [[0.0, "shot", ""], [0.45, "shot", ""], [0.9, "shot", ""], [1.5, "shot", "rifle"], [1.62, "shot", "rifle"], [1.74, "shot", "rifle"], [2.4, "shot", "scatter"], [3.6, "shot", "beam"], [4.0, "charge", ""], [4.95, "shot", "charged"], [6.0, "shot", "cannon"]]
const BLASTS: Array = ["small", "ground", "air", "metal", "water", "fuel"]

var tape: SndTape


func _initialize() -> void:
	var out := OS.get_user_data_dir().path_join("hear")
	var what: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		else: what.append(a)
	DirAccess.make_dir_recursive_absolute(out)
	SndLayers._get_me()._rng.seed = 11
	seed(11)
	for id in what:
		if id == "board":
			tape = SndTape.new(61.0)
			_board()
			tape.finish(1.8)
		else:
			var bank: SndBank = load(SndBank.BANDS + id + ".res")
			tape = SndTape.new(bank.about.length / 60.0 + 10.0)
			tape.tune(id, 0.05)
			tape.finish()
		tape.save(out.path_join(id + ".wav"))
		print("%s: loudness %.1f dB, peak %.1f dB" % [out.path_join(id + ".wav"), linear_to_db(SndChip.loudness(tape.dry[0], SndTape.RATE)), linear_to_db(SndChip.peak(tape.dry[0]))])
	quit()


func _board() -> void:
	# a church at night: an old man asks, two fighters answer
	_air("cathedral", 0.0, 20.0)
	_say("Who rings at night?", "old_man", 1.0, -0.4)
	_say("Only the wind, father.", "woman", 3.2, 0.35)
	_call("round_1", 5.4)
	_call("fight", 7.0)
	var at := 8.2
	for blow: Array in [[1, "light"], [1, ""], [2, "heavy"], [1, ""], [2, ""], [3, "heavy"], [4, "heavy"]]:
		tape.event("swing", {"weight": blow[0], "blade": "edge"}, at, -0.2, 0.12)
		tape.event("hit", {"weight": blow[0], "material": "metal" if blow[0] == 2 else "stone"}, at + 0.07, 0.1, 0.16)
		if blow[1] != "":
			_shout("mara", blow[1], at - 0.03, -0.25)
		if blow[0] in [2, 3]:
			_shout("ogre", "hurt", at + 0.12, 0.3)
		at += 0.34 + 0.12 * blow[0]
	_shout("ogre", "die", at, 0.3)
	tape.event("land", {"weight": 4}, at + 1.0, 0.3, 0.2)
	_call("winner", at + 1.9)
	# a cave: three beasts
	_air("cave", 16.6, 10.2)
	_cry("ash drake", "call", 17.7, 0.3)
	_cry("tin rat", "call", 19.8, -0.6)
	_cry("mossback", "rage", 21.0, 0.0)
	_cry("ash drake", "die", 22.8, 0.3)
	# a street: weapons, then six kinds of blast
	_air("street", 26.0, 9.2)
	for g: Array in GUNS:
		tape.event(g[1], {"kind": g[2]}, 26.8 + g[0], -0.25, 0.08)
		if g[1] == "shot" and g[2] in ["", "rifle"]:
			tape.event("casing", {}, 26.8 + g[0], 0.25, 0.08)
	_air("rain", 34.4, 14.2)
	for i in BLASTS.size():
		tape.event("blast", {"kind": BLASTS[i]}, 35.4 + i * 1.95 + (0.0 if i == 0 else -0.7), [-0.5, 0.3, 0.0, 0.5, -0.4, 0.0][i], 0.1)
	# a wood in the morning, a room with a fire
	_air("forest", 47.4, 7.2)
	_say("Hello! Is it morning already?", "child", 50.0, 0.3)
	_air("wood_room", 53.4, 7.4)
	_say("Sit down. The fire is still warm.", "giant", 55.4, -0.2)


func _air(room: String, at: float, seconds: float) -> void:
	var r: Dictionary = SndAir.ROOMS[room]
	var bank: SndBank = SndAir._get_bank()
	tape.lay(bank.sounds["bed " + r.bed][0], at, bank.levels["bed " + r.bed][0] + r.db, 1.0, 0.0, 0.0, seconds, 1.0)
	for what: String in r.dots:
		var t: float = at + randf_range(0.2, 0.5) * r.dots[what][0]
		while t < at + seconds - 1.5:
			var i: int = randi() % SndAir.DOTS[what].kin
			tape.lay(bank.sounds[what][i], t, bank.levels[what][i] + r.dots[what][2], randf_range(0.9, 1.1), randf_range(-0.8, 0.8), 0.4)
			t += randf_range(r.dots[what][0], r.dots[what][1])


func _say(text: String, voice: String, at: float, side: float) -> void:
	tape.lay(SndTalk.stream(text, {"voice": voice}), at, 1.0, 1.0, side, 0.12)


func _call(what: String, at: float) -> void:
	tape.lay(SndBox._stream("call_" + what), at, -3.0, 1.0, 0.0, 0.12)


func _shout(voice: String, kind: String, at: float, side: float) -> void:
	var takes: Array = SndShout.voices(voice)[kind]
	tape.lay(takes[randi() % takes.size()], at, SndShout.DB[kind], 1.0, side, 0.14)


func _cry(who: String, mood: String, at: float, side: float) -> void:
	tape.lay(SndCry.of(who, mood), at, 0.0, 1.0, side, 0.3)
