extends TestKit
## The four bodyguards: a fight of their own right before each boss, with their own figure and moves, and Rose makes him whole for it.

var game: MapGame
const ROOMS: Array = [
	["toll_house", ["light", "one", "guard", "both"], ["bailiff", "bailiff"], "asks", 1300.0],
	["mill_wall", ["cold", "one", "two", "ice", "three"], ["shutter_guard", "nibbler_small"], "asks", 4500.0],
	["stag_clearing", ["ring"], ["huntsman", "huntsman"], "stag", 1900.0],
	["tower_roof", ["roof"], ["rusthull"], "asks", 1000.0],
]


func run() -> void:
	MapKeys.file = "user://test_guards_keys.cfg"
	MapSettings.file = "user://test_guards.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_guards_"
	await frames(3)
	check(MapBeats.problems(game.tale.book).is_empty(), "the beats are right: %s" % [MapBeats.problems(game.tale.book)])
	for row: Array in ROOMS:
		await _fights(row)
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


func _quiet(n: int) -> void:
	for i in n:
		await physics_frame
		while game.screens.top != null:
			game.screens.close()


func _fights(row: Array) -> void:
	var room: String = row[0]
	game.screens.start("new", 1)
	await frames(3)
	while game.screens.top != null:
		game.screens.close()
	game.whisper.hush()
	game.tale.now.flags.append_array(["feast", "dark", "odo_gone", "mote", "lamp_lit", "told", "compass", "drop", "nerin", "ice_bridge"])
	for r: String in ["landing", "field", "willow_bank", "broken_lamp", "ditch", "jetties", "toll_house", "nets", "market", "mill_wall", "wood_path", "stag_clearing", "ink_cellar", "high_stair"]:
		if r == room:
			break
		game.tale.now.cleared.append(r)
	game.tale.now.flags.append_array((row[1] as Array).map(func(b: String) -> String: return "beat.%s.%s" % [room, b]))
	game.tale.enter(room, "L")
	MapSaves.forget_place(game.tale)
	game.build()
	await _quiet(4)
	var remi := game.stage.remi
	remi.hp = 1
	remi.hurt.safe = 9999
	remi.place(game.stage.stands(float(row[4])))
	for i in 500:
		await physics_frame
		while game.screens.top != null:
			game.screens.close()
		if game.play.waves.fights:
			break
	var names: Array = game.stage.scene.crowd.alive().map(func(f: CmbFoe) -> String: return f.duel.name if f.duel != null else str(f.get("kind_name")))
	names.sort()
	var want: Array = (row[2] as Array).duplicate()
	want.sort()
	check(game.play.waves.fights and names == want, "%s: the bodyguards stand in the way: %s" % [room, names])
	check(remi.hp == game.tale.most_health(), "%s: she makes him whole for them: %d" % [room, remi.hp])
	var moving := 0
	for f: CmbFoe in game.stage.scene.crowd.alive():
		if f.duel == null:
			continue
		for n in f.get_children():
			if n is PntSkin and n.moves is DuelMoves:
				var m := n.moves as DuelMoves
				if (CmbDuel.book.duelists[f.duel.name].blows as Dictionary).keys().all(func(id: String) -> bool: return m.has(id + ".wind") and m.has(id + ".hit")):
					moving += 1
	check(moving == names.filter(func(n: String) -> bool: return n != "nibbler_small").size(), "%s: each has a pose for each of its blows" % room)
	for f in game.stage.scene.crowd.alive():
		f.hp = 0
		f.go("dead")
		f.died.emit(f)
	await _quiet(200)
	check("beat.%s.guards" % room in game.tale.now.flags, "%s: they are beaten" % room)
	check(game.play.beats.now().get("id", "") == row[3], "%s: and then comes the boss: %s" % [room, game.play.beats.now().get("id", "")])
