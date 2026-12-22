extends TestKit
## Lantern Row over a real UDP line: this program hosts, a second one joins over 127.0.0.1. Both choose with their buttons,
## play two matches, and then the guest hangs up in the third. Also the pages before a line, typed text, nobody there.

const Hand := preload("res://games/street/tests/str_net_hand.gd")
const PORT: int = 47933
const STEP_MS: float = 3.0

var main: StrMain


func run() -> void:
	StrSave.place = "user://street_test_online.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(StrSave.place))
	main = load("res://games/street/main.tscn").instantiate()
	root.add_child(main)
	await frames(3)
	var g := main.game
	await _pages(g)
	_answers()
	await _two_programs(g)
	main.queue_free()
	await frames(2)


func _key(code: Key, letter: String = "") -> void:
	var k := InputEventKey.new()
	k.keycode = code
	k.physical_keycode = code
	k.unicode = letter.unicode_at(0) if letter != "" else 0
	k.pressed = true
	Input.parse_input_event(k)
	await frames(2)
	k = k.duplicate()
	k.pressed = false
	Input.parse_input_event(k)
	await frames(2)


func _pages(g: StrGame) -> void:
	await tap("str_ok")
	await frames(3)
	var rows := (g.top() as StrMenu).list.rows.map(func(r: Dictionary) -> String: return r.text)
	for i in rows.find("VERSUS: ONLINE"):
		await tap("str_p1_down")
		await frames(2)
	await tap("str_ok")
	await frames(3)
	check((g.top() as StrMenu).title == "ONLINE", "the main menu leads to the online page")
	for i in 2:
		await tap("str_p1_down")
		await frames(2)
	await tap("str_ok")
	await frames(3)
	check(g.top() is StrTyping, "a name can be typed")
	await _key(KEY_DELETE)
	for c in "UWA7":                     # U and W are fight buttons, too: here they are letters
		await _key(OS.find_keycode_from_string(c), c.to_lower())
	check(g.top() is StrTyping and (g.top() as StrTyping).text == "UWA7", "letters stay letters: %s" % ((g.top() as StrTyping).text if g.top() is StrTyping else "page gone"))
	await _key(KEY_ENTER)
	check(g.save.data.name == "UWA7" and StrSave.new().data.name == "UWA7", "the name is kept")
	await frames(3)
	StrOnline.join(g, "not an address")
	await frames(2)
	check((g.top() as StrMenu).title == "THIS IS NO ADDRESS", "nonsense is said so")
	await tap("str_ok")
	StrOnline.host(g, PORT + 1)
	await frames(5)
	check(g.top() is StrLobby and (g.top() as StrLobby).waits(), "the host waits")
	await tap("str_back")
	await frames(3)
	check(g.top() is StrMenu and (g.top() as StrMenu).title == "ONLINE", "and may hang up")
	StrOnline.join(g, "127.0.0.1:%d" % (PORT + 2))
	((g.top() as StrLobby).session.line as NetEnet)._began -= NetEnet.OPENING_MS + 1
	await frames(5)
	check((g.top() as StrMenu).title == "NO MATCH", "nobody answers: a page says it")
	await frames(3)
	await tap("str_ok")
	await frames(3)
	check((g.top() as StrMenu).title == "ONLINE", "and leads back")


## A guest with other rules or a wrong setup gets no match.
func _answers() -> void:
	var ends := NetLoop.pair(5)
	var host := StrSession.make(ends[0], "ANN", true)
	var guest := StrSession.make(ends[1], "BEA", false)
	guest.lobby.print_number = 12
	host.lobby.me.ready = true
	guest.lobby.me.ready = true
	for i in 40:
		ends[0].wire.tick(16.7)
		host.talk()
		guest.talk()
	check(host.lobby.setup.is_empty() and host.gone.contains("version"), "another version is refused: %s" % host.gone)
	check(not NetSetup.problems({"rules": "classic_2d", "a": "suna+", "b": "nobody", "seed": 1}, {"classic_2d": StrSession.known()}).is_empty() and NetSetup.problems({"rules": "classic_2d", "a": "suna+", "b": "vesna", "seed": 1}, {"classic_2d": StrSession.known()}).is_empty(), "only the four fighters may come over the line")


func _two_programs(g: StrGame) -> void:
	var file := ProjectSettings.globalize_path("user://street_peer.json")
	DirAccess.remove_absolute(file)
	StrOnline.host(g, PORT)
	(g.top() as StrLobby).session.extra = {"rounds": 1, "clock": 1500}
	(g.top() as StrLobby).session.lobby.extra.merge({"rounds": 1, "clock": 1500})
	var id := OS.create_process(OS.get_executable_path(), ["--headless", "--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"), "-s", "games/street/tests/str_net_peer.gd", "--", "join=127.0.0.1:%d" % PORT, "name=BEA", file, str(STEP_MS)])
	var hand := Hand.new(g, 1, 3)
	var began := Time.get_ticks_msec()
	var next := Time.get_ticks_usec()
	while Time.get_ticks_msec() - began < 50000 and hand.gone == "":
		await physics_frame
		next = maxi(next + int(STEP_MS * 1000.0), Time.get_ticks_usec() - int(STEP_MS * 4000.0))
		OS.delay_usec(maxi(0, next - Time.get_ticks_usec()))
		hand.one()
	hand.let_go()
	await frames(4)
	check((g.top() as StrMenu).title == "NO MORE FIGHT" and hand.gone == "The other player has left.", "the guest hung up in the third match and the host reads it: %s" % hand.gone)
	await frames(10)
	await tap("str_ok")
	await frames(3)
	check((g.top() as StrMenu).title == "ONLINE", "the way back works")
	for i in 100:
		if not OS.is_process_running(id):
			break
		OS.delay_msec(50)
	if OS.is_process_running(id):
		OS.kill(id)
	var other: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	check(other is Dictionary, "the other program wrote down what it saw")
	if not other is Dictionary:
		return
	check(hand.choice.size() == 3 and hand.choice == Array(other.choice, TYPE_STRING, "", null) and hand.choice[0] == "bram juno", "both saw the same fighters, each chosen at its own end: %s / %s" % [hand.choice, other.choice])
	for i in 2:
		if hand.seen.size() <= i or other.seen.size() <= i:
			check(false, "match %d was played to its end by both" % (i + 1))
			continue
		var a := hand.seen[i]
		var b: Dictionary = other.seen[i]
		print("STREET ONLINE: match %d, %s, %d steps, %d hits, went back %d and %d times, deepest %d and %d, ping up to %.1f ms" % [i + 1, a.stage, a.steps, a.hits, a.back, b.back, a.deepest, b.deepest, hand.most_ping])
		check(a.ended == "over" and b.ended == "over" and a.winner == int(b.winner) and absi(a.steps - int(b.steps)) <= 10 and a.stage == b.stage, "match %d: the same end for both (winner %d and %d, certain after %d and %d steps)" % [i + 1, a.winner, b.winner, a.steps, b.steps])
		var n := mini(a.sums.size(), b.sums.size())
		check(n > 8 and a.sums.slice(0, n) == b.sums.slice(0, n), "%d check numbers are equal" % n)
		var both := mini(a.steps, int(b.steps))
		var same := true
		for side: String in ["a", "b"]:
			same = same and NetReplay.unpack(PackedInt32Array(a[side])).slice(0, both) == NetReplay.unpack(PackedInt32Array(b[side])).slice(0, both)
		check(same and a.a != a.b and a.hits > 3, "the same buttons in all %d steps, and a real fight" % both)
		check(a.names == ["UWA7", "BEA"] and Array(b.names) == a.names and str(a.score) == str(b.score.map(func(v: float) -> int: return int(v))), "names and score agree")
	check(hand.seen.size() >= 2 and hand.seen[0].score != hand.seen[1].score or hand.seen[1].winner < 0, "the rematch counts on")
