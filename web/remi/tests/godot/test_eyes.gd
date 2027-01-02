extends TestKit
## The second room behind the scenes (behind.gd, eyes.gd): it knows what stands where, its test player comes to the same end as one in the running game, and the room of the
## person stays as it was, also when it is stopped in the middle. The pictures are tested in the browser. Run by tests/godot.js.

const Choices := preload("res://remi/choices.gd")
const HERE: String = "res://remi_tests/"
## What lies in static vars and is the same for every room: things worked out once, and settings that no room changes. Everything else belongs into _shared of behind.gd.
const SAME: Array[String] = ["ActPattern.extra", "ActHint.pad", "ActWeight.crowd", "FxWind.restless", "FxWind.breath", "FxStyle._told", "TchPad.fingers", "TchPad._one", "TchPad._asked", "GameMain.settings_file",
	"FxCrescent._px", "FxInk._fans", "FxInk._bands", "FxPieces._images", "SprBig._made", "SprFont._tables", "SprFont._atlas", "SprPalette._cache", "SprTiles._pictures",
	"SndBand.follow", "SndBand.keep", "SndBox.tune", "SndBox.always", "SndBox._streams", "SndBox._levels", "SndBox._levels_read", "SndLayers.keep", "SndLayers._bank", "SndLayers._own", "SndLayers._words",
	"GameSounds.hero", "GameSounds.foe", "GameSounds._worn", "GameSounds._tested", "GameData.MUSIC", "RemiProject.lent", "GameArm._sheet", "GameArm._book", "GameArm._inked", "GameArm._pictures",
	"res://game/place.gd.room", "res://game/place.gd.floor_y", "res://remi/kinds/endless-run/data.gd.ROOM"]      # these three only for baking

var game: RemiBridge
var limits := Choices.new()
var starts: Array

var lent: Array = []      # test players that a hero borrows: a hero does not keep his alive, and asks him for as long as its room stands


func run() -> void:
	game = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await steps(30)
	starts = JSON.parse_string(FileAccess.get_file_as_string(HERE + "starts.json"))
	_all_that_is_shared()
	await _what_stands_there()
	await _the_start()
	await _nonsense()
	await _same_end()
	await _roads_and_roofs()
	await _nothing_changes()
	await _stopped()
	await _while_somebody_plays()
	game.queue_free()


func _of(id: String) -> Dictionary:
	return starts.filter(func(s: Dictionary) -> bool: return s.id == id)[0]


func _look(what: Dictionary) -> Dictionary:
	game.hear(JSON.stringify(what.merged({"do": "look", "id": "l"})))
	return game.said[-1]


func _try(what: Dictionary) -> Dictionary:
	game.said.clear()
	game.hear(JSON.stringify(what.merged({"do": "try", "id": "t", "most": 20000})))
	for i in 4000:
		if not _tried().is_empty():
			break
		await process_frame
	return _tried().back()


func _tried() -> Array:
	return game.said.filter(func(w: Dictionary) -> bool: return w.e == "try")


## Whoever adds a static var to a kit or a starter has to say whether two rooms may share it: this test is red until he does.
func _all_that_is_shared() -> void:
	var known := SAME.duplicate()
	for s: Array in game._eyes._shared:
		if s[0] is Script:
			known.append_array(s[1].map(func(n: String) -> String: return "%s.%s" % [(s[0] as Script).get_global_name(), n]))
	var new := PackedStringArray()
	for file in _scripts("res://kit") + _scripts("res://game") + _scripts("res://remi"):
		var text := FileAccess.get_file_as_string(file)
		var whose := RegEx.create_from_string("(?m)^class_name (\\w+)").search(text)
		for m in RegEx.create_from_string("(?m)^static var (\\w+)").search_all(text):
			var name_ := "%s.%s" % [whose.get_string(1) if whose != null else file, m.get_string(1)]
			if not name_ in known:
				new.append(name_)
	check(new.is_empty() and known.size() > 30, "everything that rooms share is taken out while another one is looked at %s" % [new])


func _scripts(folder: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(folder):
		if f.ends_with(".gd"):
			out.append(folder.path_join(f))
	for d in DirAccess.get_directories_at(folder):
		if not d in ["tests", "tools"]:
			out.append_array(_scripts(folder.path_join(d)))
	return out


func _what_stands_there() -> void:
	var g: Dictionary = _of("steps").game
	var a := _look({"choices": g})
	var f: Dictionary = a.get("facts", {})
	check(a.id == "l" and a.views == [] and f.kind == "side-action" and f.size == [1440, 576] and f.start == [108, 528], "without a screen there are no pictures, but it knows the room: %s" % [f.size])
	var signs := {}
	for y in 24:
		for x in 60:
			var c: String = g.room[y][x]
			if c in "of^":
				signs.get_or_add(c, []).append([x * 24 + 12, (y + 1) * 24])
	var same := true
	for c: String in "of^":
		var here: Array = f.things.get(c, [])
		same = same and here.size() == signs.get(c, []).size() and here.all(func(p: Array) -> bool: return p in signs[c])
	check(same and not signs.is_empty(), "every coin, foe and spike stands where it was drawn: %s" % [f.things.keys()])
	check(f.hero.stands and f.hero.in == "" and is_equal_approx(f.jump, 138.0) and is_equal_approx(f.run, 5.75) and f.hero.hearts == 6.0, "and what the hero can do")
	var high := limits.clean((g as Dictionary).merged({"feel": {"jump": 100, "speed": 0}}, true))
	f = _look({"choices": high}).facts
	check(is_equal_approx(f.jump, 192.0) and is_equal_approx(f.run, 3.5) and is_equal_approx(GameData.HERO.jump_height, 138.0), "another game than the one that runs: he jumps 192 px there, and 138 here")
	f = _look({}).facts
	check(f.jump == 138.0 and f.light == [int(game.room.goal.x), int(game.room.goal.y)], "without choices it is the game that runs")
	await steps(1)


## He stands in a wall, in spikes, on a foe, on nothing.
func _the_start() -> void:
	var told := []
	for put: Array in [["#", 0, -2], ["^", 0, -1], ["f", 1, 0], ["", 0, 0]]:
		var g: Dictionary = limits.clean((_of("steps").game as Dictionary).duplicate(true))
		var y: int = range(24).filter(func(i: int) -> bool: return "P" in g.room[i])[0]
		var x: int = g.room[y].find("P")
		if put[0] != "":
			var line: String = g.room[y + put[2]]
			g.room[y + put[2]] = line.left(x + put[1]) + put[0] + line.substr(x + put[1] + 1)
		told.append(_look({"choices": g}).facts.hero.in)
	check(told == ["wall", "spikes", "foe", ""], "it says what is in the way at the start: %s" % [told])
	await steps(1)


func _nonsense() -> void:
	var fine := true
	for w: Dictionary in [{"choices": 5}, {"choices": {"room": "x", "kind": "moon"}}, {"views": 7}, {"views": ["there", [], [1], ["a", {}], [-99999, 99999], null]}, {"id": [1]}]:
		var a: Dictionary = _look(w)
		fine = fine and a.e == "look" and a.has("facts") and a.id is String and not game._eyes.inside
	check(fine, "nonsense gives an answer like any other")
	var a := await _try({"way": "there", "most": "long", "id": 7})
	# "long" is no number: he gets the least time there is, a fifth of a second, and on a busy machine that is over before he stands still. So "late" is an answer here too.
	check(a.e == "try" and a.id == "" and a.end in ["time", "lost", "light", "late"] and not a.has("walk"), "a try without a way and with a nonsense time is answered all the same: %s after %s s" % [a.end, a.time])
	a = await _try({"way": "there", "most": 20000})
	check(a.e == "try" and a.end in ["time", "lost", "light"] and not a.has("walk"), "a try without a way, with enough time, comes to its own end: %s after %s s" % [a.end, a.time])


## The rules alone, worked out in some ms, and the running game: the same hands come to the same end.
func _same_end() -> void:
	FxFeel.off("slow")                         # the slow end of a fight is for the eye: the test player does not wait for it
	var other := PackedStringArray()
	var ms := []
	for s: Dictionary in starts:
		if limits.clean(s.game).has("kind"):
			continue
		var a := await _try({"choices": s.game, "way": s.way})
		ms.append(a.ms)
		game.hear(JSON.stringify({"do": "choose", "choices": limits.clean(s.game)}))
		game.hear(JSON.stringify({"do": "play"}))
		game.hear(JSON.stringify({"do": "again"}))         # from play a fresh room, from the title the one that stands there
		var hero := game.room.hero
		var hits := [0]
		hero.was_hurt.connect(func(_n: int) -> void: hits[0] += 1)
		var bot := WayBot.new(game.room, limits.way(s.way))
		bot.fights = a.hand == "fights"                    # the same hands: he may have come there only past them all
		hero.control = bot.think
		lent.append(bot)
		var n := 0
		while game.mode == GameMain.Mode.PLAY and n < mini(int(a.time * 60.0) + 120, 3000):
			await steps(1)
			n += 1
		var won := game.mode == GameMain.Mode.WON
		if won != (a.end == "light") or (won and (hits[0] != a.hits or absf(n / 60.0 - a.time) > 0.6)) or (a.has("walk") and not a.walk.there):
			other.append("%s: %s %.1f s, %d hits; really %s %.1f s, %d hits" % [s.id, a.end, a.time, a.hits, GameMain.Mode.find_key(game.mode), n / 60.0, hits[0]])
	FxFeel.on("slow")
	ms.sort()
	check(ms.size() >= 24 and other.is_empty(), "%d rooms: the test player ends as in the running game %s" % [ms.size(), other])
	check(ms[-1] / slower() < 1500.0, "and needs no time for it: %d ms in the middle, %d at most" % [ms[ms.size() / 2], ms[-1]])


func _roads_and_roofs() -> void:
	var road := limits.clean({"kind": "endless-run"})
	var f: Dictionary = _look({"choices": road, "views": ["busy"]}).facts
	check(f.light == null and f.things.has("o") and f.things.has("^") and f.things.has("%") and f.things.has("f"), "a road has coins, spikes, boxes and foes: %s" % [f.things.keys()])
	var a := await _try({"choices": road})
	var b := await _try({"choices": road})
	check(a.end in ["far", "down"] and a.metres > 60 and a.metres == b.metres and a.hits == b.hits, "he runs %d metres, twice the same" % a.metres)
	road.road = {"foes": 100, "boxes": 100, "spikes": 100, "holes": 100, "coins": 0}
	a = await _try({"choices": road})
	check(a.has("metres") and a.coins == 0, "a hard road: %s after %d metres, hit %d times" % [a.end, a.metres, a.hits])
	for id: String in ["roofs", "yard", "chimney"]:
		var s := _of(id)
		f = _look({"choices": s.game}).facts
		a = await _try({"choices": s.game, "way": s.way})
		b = await _try({"choices": s.game, "way": s.way})
		check(f.things.has("B") and f.things.has("y") and (a.end == "light" or a.walk.there) and a.end == b.end and a.time == b.time, "%s: %s after %.1f s, hit %d times, fallen %d times, twice the same" % [id, a.end, a.time, a.hits, a.falls])
	for id: String in ["castle", "well", "towers"]:
		var s := _of(id)
		f = _look({"choices": s.game}).facts
		a = await _try({"choices": s.game, "way": s.way})
		b = await _try({"choices": s.game, "way": s.way})
		check(f.things.has("s") and (f.things.has("j") or f.things.has("k")) and (a.end == "light" or a.get("walk", {}).get("there", false)) and a.end == b.end and a.time == b.time, "%s: %s after %.1f s, hit %d times, twice the same" % [id, a.end, a.time, a.hits])
	check(game.kind == "side-action" and GameData.PICTURE == Vector2i(480, 270) and game.view.small.size == Vector2i(480, 270), "and the game that runs is still a room")


## Everything that two rooms share, and what the person has.
func _mine() -> Dictionary:
	return {"shared": game._eyes._shared.map(func(s: Array) -> Array: return s[1].map(func(n: String) -> Variant: return _still((s[0] as Object).get(n)))), "mode": game.mode, "at": game.room.hero.position, "hp": game.room.hero.hp,
		"coins": game.room.coins.lie.duplicate(), "settings": game.settings.duplicate(), "sounds": SndBox.counts.duplicate(), "band": SndBand.on(), "ears": root.get_tree().node_added.get_connections().size(),
		"nodes": get_node_count(), "paused": paused, "title": root.title, "bodies": ActWorld.actors.size(), "boxes": ActBox.all.size(), "maps": ActWorld.maps.size()}


func _still(v: Variant) -> Variant:
	return v.get_instance_id() if v is Object else v.duplicate() if v is Array or v is Dictionary else v


func _other(a: Dictionary, b: Dictionary) -> Array:
	return a.keys().filter(func(k: String) -> bool: return a[k] != b[k])


func _nothing_changes() -> void:
	for kind: String in ["side-action", "endless-run", "run-shoot", "castle", "duel"]:
		game.hear(JSON.stringify({"do": "choose", "choices": limits.clean({"kind": kind}), "best": 212.0}))
		game.hear(JSON.stringify({"do": "again" if kind != "endless-run" else "title"}))
		if kind == "duel":                     # a rival who fights changes what is compared here: he waits, for nobody plays
			game._alone = game.IDLE
			await steps(240)
		await steps(60)
		var kept := FileAccess.get_file_as_string("user://remi_best.cfg")
		var before := _mine()
		var said: Array[Dictionary] = []
		for s: Dictionary in [_of("hall"), {"game": {"kind": "endless-run", "road": {"holes": 100, "spikes": 100, "foes": 100}}, "way": []}, _of("yard"), _of("towers")]:
			_look({"choices": s.game, "views": ["busy", [700, 300]]})
			await _try({"choices": s.game, "way": s.way})
			said.append_array(game.said.filter(func(w: Dictionary) -> bool: return not w.e in ["look", "try"]))
		var other := _other(before, _mine())
		check(other.is_empty() and game._eyes._stage == null, "%s: three games looked at and played, and the running one is as it was %s" % [kind, other])
		check(said.all(func(w: Dictionary) -> bool: return w.e == "now" and not w.has("mode") and not w.has("best")) and FileAccess.get_file_as_string("user://remi_best.cfg") == kept and GameRun.best == (212 if kind == "endless-run" else GameRun.best), "%s: the page hears of nobody else's jumps, hits and records" % kind)


func _stopped() -> void:
	var s := _of("hall")
	game.hear(JSON.stringify({"do": "choose", "choices": limits.clean({})}))
	await steps(60)
	var before := _mine()
	game._eyes._begin("try", {"id": "x"})
	game.hear(JSON.stringify({"do": "try", "id": "one", "choices": s.game, "way": s.way}))
	check(game.said[-1] == {"e": "try", "id": "x", "error": "stopped"}, "whoever asks again gets no two answers: the first question is answered with stopped")
	for i in 3:
		await process_frame
	check(game._eyes._stage != null and not game._eyes._try.is_empty() and game._eyes._try.steps > 0, "in the middle of a try, %d steps far" % game._eyes._try.get("steps", 0))
	game.hear('{"do":"unlook"}')
	check(game.said[-1] == {"e": "try", "id": "one", "error": "stopped"} and game._eyes._stage == null and not game._eyes.inside, "stopped at once, and it says so")
	check(_other(before, _mine()).is_empty(), "everything is as it was %s" % [_other(before, _mine())])
	game.hear('{"do":"unlook"}')
	check(game.said.filter(func(w: Dictionary) -> bool: return w.get("id") == "one").size() == 1, "and stopped once more it says nothing")


## Somebody goes his way to the light while the test player plays another game.
func _while_somebody_plays() -> void:
	var mine := _of("long")
	game.hear(JSON.stringify({"do": "choose", "choices": limits.clean(mine.game)}))
	game.hear(JSON.stringify({"do": "way", "way": mine.way}))
	var n := 0
	var tries := 0
	while game.mode == GameMain.Mode.PLAY and n < 2400:
		if n % 60 == 0:
			_look({"choices": _of("yard").game})
			game.hear(JSON.stringify({"do": "try", "id": "t", "choices": _of("hall").game, "way": _of("hall").way}))
			tries += 1
		await steps(1)
		n += 1
	check(game.mode == GameMain.Mode.WON and game.room.hero.hp == game.room.hero.feel.max_hp, "he goes to the light undisturbed, and %d games were tried meanwhile" % tries)
	game.hear('{"do":"unlook"}')


func steps(n: int) -> void:
	for i in n:
		await physics_frame
