extends TestKit
## The beats of the rooms: they come one after the other, wait where they should, give hints, and a saved game goes on with the right one.

const ROWS: Array = [
	{"id": "a", "do": "reach", "to": 100},
	{"id": "b", "do": "wave", "at": 300, "foes": ["nibbler"], "hint": "roll"},
	{"id": "c", "do": "swing", "n": 3, "gives_up": 5, "past": 900},
	{"id": "d", "do": "moment", "moment": "dark"},
	{"id": "e", "do": "ask", "ask": "flag said"},
	{"id": "f", "do": "now", "clears": true}]


func run() -> void:
	var row := {"lock": [2060, 3900]}
	check(MapWaves.is_near(row, 3000.0) and MapWaves.is_near(row, 3862.0) and not MapWaves.is_near(row, 2100.0) and not MapWaves.is_near(row, 4400.0) and not MapWaves.is_inside(row, 3862.0), "who shot past the far end of a fight still begins it")
	var tale := TalGame.new(TalBook.open("res://game/data/tale"))
	root.add_child(tale)
	tale.begin()
	check(MapBeats.problems(tale.book).is_empty(), "the file of the beats has no slips: %s" % str(MapBeats.problems(tale.book)))
	check(MapBeats.problems(tale.book, {"nowhere": [{"id": "a", "do": "dance", "talk": "x", "hint": "y", "sign": [1, "z"], "foes": ["q"]}, {"id": "a", "do": "reach"}]}).size() == 8, "slips are told")
	for room: String in tale.book.rooms:
		check(MapBeats.all().has(room), "something happens in " + room)
	var b := MapBeats.of("field", tale, ROWS)
	check(_words(b.step(50)) == ["begin a"], "the first begins at once")
	check(_words(b.step(99)) == [], "and waits until he is there")
	check(_words(b.step(100)) == ["done a"], "then it is over")
	check(_words(b.step(200)) == [] and not b.begun, "the next one waits for its place")
	b.tell("wave")
	check(_words(b.step(300)) == ["begin b"] and b.n == 0, "a word too early does not count")
	b.tell("swing")
	b.tell("moment", "dark")
	check(_words(b.step(300)) == [], "nor does another word")
	var hints: Array[int] = []
	for i in 60 * 50:
		if "hint b" in _words(b.step(300)):
			hints.append(i)
	check(hints.size() == 2 and absi(hints[0] - 1197) < 4 and hints[1] - hints[0] == 1440, "a hint after 20 seconds and again after 24: %s" % str(hints))
	b.tell("wave")
	check(_words(b.step(300)) == ["done b"], "the wave is beaten")
	b.step(300)
	b.tell("swing")
	b.tell("swing")
	check(_words(b.step(300)) == [], "two of three")
	b.tell("swing")
	check(_words(b.step(300)) == ["done c"], "three of three")
	b.step(300)
	b.tell("moment", "rows")
	check(_words(b.step(300)) == [], "another scene is not this one")
	b.tell("moment", "dark")
	check(_words(b.step(300)) == ["done d"], "this one is")
	b = MapBeats.of("field", tale, ROWS)
	check(b.now().id == "e" and not b.begun, "a saved game goes on with the first that is not done")
	b.step(0)
	tale.set_flag("said", true)
	check(_words(b.step(0)) == ["done e"], "a condition of the tale")
	check(_words(b.step(0)) == ["begin f", "done f"], "at once")
	check(b.step(0).is_empty() and b.now().is_empty(), "and then there is nothing more")
	tale.now.flags.clear()
	b = MapBeats.of("field", tale, [ROWS[2]])
	b.step(0)
	for i in 298:
		b.step(0)
	check(b.at == 0, "it waits five seconds")
	b.step(0)
	b.step(0)
	check(b.at == 1, "and then lets him go on")
	tale.now.flags.clear()
	b = MapBeats.of("field", tale, [ROWS[2]])
	b.step(0)
	b.step(901)
	check(b.at == 1, "or when he simply goes by")
	tale.now.flags.assign(["said"])
	b = MapBeats.of("field", tale, [{"id": "e", "do": "ask", "ask": "flag said", "talk": "field_first", "music": "none"}])
	var first: Dictionary = b.step(0)[0][1]
	check(not first.has("talk") and first.music == "none", "what has happened already is not talked about again")


func _words(events: Array) -> Array:
	return events.map(func(e: Array) -> String: return "%s %s" % [e[0], e[1].id])
