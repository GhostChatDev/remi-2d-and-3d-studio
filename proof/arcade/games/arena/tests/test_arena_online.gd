extends TestKit
## Play over a line. First inside one program: writing an address, a bad one, nobody there, a full table. Then two real programs meet at
## 127.0.0.1, choose, fight to the end, fight again, and one walks out: both must have seen the same fight and be told what happened.

const PORT: int = 47961

var game: ArnMain


func run() -> void:
	await _bad_line()
	await _writing()
	_two_programs()


func hit(id: String, wait: int = 3) -> void:
	await tap("arn_" + id, 2)
	await frames(wait)


func key(code: Key, letter: String = "") -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.unicode = letter.unicode_at(0) if letter != "" else 0
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)


func row(id: String) -> void:
	for i in 40:
		if game.menu.id_at() == id:
			return
		await hit("p1_down", 1)
	check(false, "there is a line %s in %s" % [id, game.over])


func _writing() -> void:
	ArnSave.path = "user://arena_test_online.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArnSave.path))
	ArnOnline.port = PORT + 1
	game = load("res://games/arena/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await frames(5)
	await row("online")
	await hit("yes")
	check(game.over == "online" and game.menu.rows[1].get("off", false), "nobody can be called without an address")
	await row("address")
	await hit("yes")
	for c in "10 0.0.x":
		await key(OS.find_keycode_from_string("Period" if c == "." else ("Space" if c == " " else c.to_upper())), c)
	check(game.meet.typing == "address" and ArnSave.data.address == "100.0.x", "letters are written, a space is not: %s" % ArnSave.data.address)
	await key(KEY_BACKSPACE)
	await key(KEY_9, "9")
	await key(KEY_ENTER)
	check(game.meet.typing == "" and ArnSave.data.address == "100.0.9" and game.over == "online", "Enter ends the writing and does nothing else")
	ArnSave.data.address = "1:2:3 4"
	game._open("online", true)
	await row("join")
	await hit("yes")
	check(game.over == "online" and game.meet.note.contains("cannot be read") and game.meet.net == null, "a wrong address is said so")
	ArnSave.data.address = "127.0.0.1"
	await hit("yes")
	check(game.over == "wait" and game.meet.net != null, "it calls")
	(game.meet.net.line as NetEnet)._began -= NetEnet.OPENING_MS + 1
	await frames(5)
	check(game.over == "online" and game.meet.note.contains("Nobody answers") and game.meet.net == null, "nobody there: %s" % game.meet.note)
	await row("host")
	await hit("yes")
	check(game.over == "wait" and game.menu.foot.contains(str(ArnOnline.port)), "a host sees what to tell the other one")
	var second := ArnOnline.host("X")
	second.step()
	check(second.trouble().contains("in use"), "a second host at the same door: %s" % second.trouble())
	await hit("no")
	check(game.over == "online" and game.meet.net == null, "and one key stops the waiting")
	await hit("yes")
	check(game.over == "wait" and game.meet.net != null and game.meet.net.trouble() == "", "the door opens again at once")
	game.queue_free()
	await frames(3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArnSave.path))


## 120 ms there and back, uneven, one packet in twenty lost: both pictures still show the same fight, and each knock-out once.
func _bad_line() -> void:
	ArnSave.data = ArnSave.FRESH.duplicate(true)
	ArnSave.data.rounds = 1
	var ends: Array = NetLoop.pair(3)
	ends[0].wire.delay_ms = 60.0
	ends[0].wire.jitter_ms = 25.0
	ends[0].wire.loss = 0.05
	var nets: Array[ArnOnline] = [ArnOnline.over(ends[0], true, "A"), ArnOnline.over(ends[1], false, "B")]
	for i in 200:
		ends[0].wire.tick(1000.0 / 60.0)
		for n in nets:
			if not n.may_begin():
				n.ready_up(1 + n.side)
				n.step()
		if nets[0].may_begin() and nets[1].may_begin():
			break
	check(nets[0].may_begin() and nets[1].may_begin() and nets[0].names == nets[1].names, "both come to a start over a bad line")
	if not (nets[0].may_begin() and nets[1].may_begin()):
		return
	var fights: Array[ArnFight] = []
	var shown: Array[Dictionary] = [{}, {}]
	for i in 2:
		var ids: Array[String] = ["idris", "nima"]
		var f := ArnFight.make(ids, [0, 0], ArnStage.make("garden"), 1, 1, 60, true)
		f.bout = nets[i].begin()
		f.sim = f.bout.sim
		root.add_child(f)
		f.said.connect(func(e: Dictionary) -> void: shown[i][e.id] = shown[i].get(e.id, 0) + 1)
		fights.append(f)
	var cpus: Array[FightCpu] = [FightCpu.new(4, 5), FightCpu.new(3, 6)]
	var steps: int = 0
	while steps < 9000 and (nets[0].bout.ended == "" or nets[1].bout.ended == ""):
		steps += 1
		ends[0].wire.tick(1000.0 / 60.0)
		for i in 2:
			fights[i].tick(cpus[i].think(fights[i].sim, i), 0)
			if steps % 10 == 0:
				fights[i].display()
	var one: NetMatch = nets[0].bout
	var two: NetMatch = nets[1].bout
	check(one.ended == "over" and two.ended == "over" and one.sim.winner == two.sim.winner and one.end_step == two.end_step, "the fight ends the same at both: %s %s after %d steps" % [one.ended, two.ended, one.end_step])
	var n: int = mini(one.net.sums.size(), two.net.sums.size())
	check(n > 20 and one.net.sums.slice(0, n) == two.net.sums.slice(0, n) and one.net.rollbacks > 50, "%d equal check numbers, though the first went back %d times, %d steps at most; ping %.0f ms" % [n, one.net.rollbacks, one.net.deepest, one.net.ping])
	check(shown[0].get("ko", 0) == shown[1].get("ko", 0) and shown[0].get("ko", 0) <= one.sim.round and shown[0].get("over", 0) == 1, "each knock-out is shown once: %s" % str([shown[0].get("ko", 0), shown[1].get("ko", 0)]))
	check(fights[0].pace == 1.0 and fights[1].pace == 1.0, "and nothing slowed one of the two down")
	for f in fights:
		f.queue_free()
	await frames(2)


func _two_programs() -> void:
	var files: Array[String] = []
	var ids: Array[int] = []
	for i in 2:
		files.append(ProjectSettings.globalize_path("user://arena_peer_%d.json" % i))
		DirAccess.remove_absolute(files[i])
		ids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "games/arena/tests/arn_peer.gd", "--", ["host", "join"][i], str(PORT), files[i]]))
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 90000 and ids.any(func(id: int) -> bool: return OS.is_process_running(id)):
		OS.delay_msec(50)
	for id in ids:
		if OS.is_process_running(id):
			OS.kill(id)
	var seen: Array = files.map(func(f: String) -> Variant: return JSON.parse_string(FileAccess.get_file_as_string(f)) if FileAccess.file_exists(f) else null)
	for f in files:
		DirAccess.remove_absolute(f)
	check(seen[0] is Dictionary and seen[1] is Dictionary, "both programs wrote down what they saw")
	if not (seen[0] is Dictionary and seen[1] is Dictionary):
		return
	var a: Dictionary = seen[0]
	var b: Dictionary = seen[1]
	check(not a.has("stuck") and not b.has("stuck"), "neither got stuck %s %s" % [a.get("stuck", ""), b.get("stuck", "")])
	if a.fights.size() < 2 or b.fights.size() < 2:
		check(false, "two fights each, %d and %d" % [a.fights.size(), b.fights.size()])
		return
	var one: Dictionary = a.fights[0]
	var two: Dictionary = b.fights[0]
	print("ONLINE: %d steps, went back %d and %d times (deepest %d, %d), highest ping %.0f and %.0f ms" % [one.steps, one.rollbacks, two.rollbacks, one.deepest, two.deepest, one.ping, two.ping])
	check(a.side == 0 and b.side == 1 and a.names == b.names and one.who == "idris orso", "each chose for himself: %s" % one.who)
	check(one.ended == "over" and two.ended == "over" and one.winner == two.winner and one.steps == two.steps, "the first fight ended at both after %d steps with the same winner" % one.steps)
	check(one.a == two.a and one.b == two.b and one.a != one.b, "with the same buttons of both")
	var n: int = mini(one.sums.size(), two.sums.size())
	check(n > 10 and one.sums.slice(0, n) == two.sums.slice(0, n), "and %d equal check numbers" % n)
	check(a.score == b.score and a.title == b.title and a.score.max() + int(one.winner < 0) == 1, "both count the fight the same way: %s" % a.title)
	check(one.ping > 0.0 and one.ping < 200.0, "the ping was measured")
	check(a.fights[1].who == one.who and a.fights[1].sums.size() > 5 and b.fights[1].sums.size() > 5, "once more, with the same two")
	check(a.get("broken", ["", ""])[1] == "Bob has left.", "one walks out, the other one reads: %s" % str(a.get("broken")))
	check(a.line_gone and b.line_gone and a.trail[-1] == "title" and b.trail[-1] == "title", "and both are at the title, with the line closed")
