extends TestKit
## Story 2: the boat across, foes that are folded, a blot that falls apart, the stag, Kesra with her stall, the Light Fisher, Ardith, and the end.

var game: MapGame


func run() -> void:
	MapKeys.file = "user://test_tower_keys.cfg"
	MapSettings.file = "user://test_tower_set.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_tower_"
	await frames(3)
	await _sails()
	await _folded()
	await _stag()
	await _stall()
	await _fisher()
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


func _into(room: String, beats: Array = [], flags: Array = []) -> void:
	game.screens.start("new", 1)
	await frames(3)
	await _shut()
	var order := ["landing", "field", "willow_bank", "broken_lamp", "ditch", "jetties", "toll_house", "nets", "market", "mill_wall", "wood_path", "stag_clearing", "ink_cellar", "high_stair", "tower_roof"]
	for r: String in order.slice(0, order.find(room) if room != "landing" else 10):
		game.tale.now.seen[r] = []
		if r != "landing":
			game.tale.now.cleared.append(r)
	for id: String in ["run", "henna", "lampions", "people", "steps", "dark", "goes", "rows", "road", "back", "party", "end"]:
		game.tale.now.flags.append("beat.landing." + id)
	game.tale.now.flags.append_array(["feast", "odo_gone", "lamp_lit", "mote", "drop", "home", "nerin"] + (["to_tower"] if room != "landing" else []) + flags + beats.map(func(b: String) -> String: return "beat.%s.%s" % [room, b]))
	game.tale.hear("odo_home")
	game.tale.now["hour"] = 23.0
	if room != "landing":
		game.tale.quests.start("paper")
	game.tale.enter(room, "L")
	if room != "landing":
		game.tale.now.erase("hour")
	MapSaves.forget_place(game.tale)
	game.build()
	await frames(5)
	await _shut()


func _shut() -> void:
	for i in 12:
		if game.screens.top == null:
			return
		game.screens.close()
		await frames(1)


func _says(who: String, picks: Array) -> void:
	var t := game.tale.talk_to(who)
	for i in 40:
		var got := t.next()
		if got.has("choose"):
			t.answer(picks.pop_front())
		elif t.over or got.is_empty() or got.get("over", false):
			game.tale.hear(t.id)
			return


func _sails() -> void:
	await _into("landing")
	check(game.tale.people.talk_of("odo") == "odo_sail" and game.play.beats.now().get("id", "") == "sail", "after the feast Odo has something on his map")
	_says("odo", [1])
	check(not "to_tower" in game.tale.now.flags, "he may wait")
	_says("odo", [0])
	for i in 120:
		await physics_frame
		await _shut()
		if game.stage.room == "wood_path" and game.play != null:
			break
	check(game.stage.room == "wood_path" and game.tale.quests.is_in("paper", "on"), "and they sail")
	check(game.stage.place.hour < 18.0, "on a new day: %.1f" % game.stage.place.hour)


func _folded() -> void:
	await _into("ink_cellar")
	var scene := game.stage.scene
	game.play.process_mode = Node.PROCESS_MODE_DISABLED
	game.nerin.process_mode = Node.PROCESS_MODE_DISABLED          # she would throw water at them
	scene.mote.process_mode = Node.PROCESS_MODE_DISABLED
	game.stage.remi.place(game.stage.stands(1200.0))
	game.stage.remi.hurt.safe = 99999
	for kind: String in ["paper_fox", "paper_crane", "blot", "blot_small", "folded_stag"]:
		var f := MapFoe.put(scene, kind, game.stage.stands(1500.0) - Vector2(0, 300 if kind == "paper_crane" else 0))
		f.go("move")
		check(f.get_node_or_null("dress") is MapPaper, kind + " is folded, no figure is loaded")
		check(game.tale.book.foes.has(kind) and game.tale.book.t("foe." + kind) != "foe." + kind, kind + " has a name and gives something")
		for i in 50:
			await physics_frame
		check(is_instance_valid(f) and f.st != "dead" and f.hp == int(f.data.hp), kind + " stands and moves")
		f.free()
	var blot: CmbFoe = game.stage.scene.crowd.come(["blot"], [game.stage.stands(1500.0)])[0]
	await frames(3)
	blot.hp = 0
	blot._die(1)
	for i in 10:
		await physics_frame
	var left: Array[CmbFoe] = scene.crowd.alive()
	check(left.size() == 2 and left.all(func(f: CmbFoe) -> bool: return f.get("kind_name") == "blot_small"), "a great blot falls apart into two small ones: %d" % left.size())
	for f in left:
		f.hp = 0
		f._die(1)
	for i in 90:
		await physics_frame
	check(scene.crowd.alive().is_empty(), "and those stay down")


func _stag() -> void:
	await _into("stag_clearing", ["ring", "guards"])
	game.stage.remi.place(game.stage.stands(1900.0))
	game.stage.remi.hurt.safe = 99999
	for i in 200:
		await physics_frame
		await _shut()
		if not game.stage.scene.crowd.alive().is_empty():
			break
	var stag: Array = game.stage.scene.crowd.alive().filter(func(f: CmbFoe) -> bool: return f.get("kind_name") == "folded_stag")
	check(stag.size() == 1 and (stag[0] as MapFoe).leads(), "the Folded Stag leads the others")
	await _into("stag_clearing", ["ring", "guards", "stag", "again"])
	check(game.room.thing("heron_letter") != null, "a sheet with writing lies there")
	_says("heron_letter", [1])
	for i in 30:
		await physics_frame
		await _shut()
	check("stag_clearing" in game.tale.now.cleared, "read, and the way is open")


func _stall() -> void:
	await _into("ink_cellar", ["drip", "one", "two", "three"])
	check(game.folk.who.has("kesra") and game.tale.people.talk_of("kesra") == "kesra_tower", "Kesra came across the lake with her stall")
	game.tale.now.coins = 1000
	check(game.tale.trade.buy("kesra", "ink_belt") == "" and game.tale.trade.buy("wick", "steel_nib") == "", "and sells everything")


func _fisher() -> void:
	await _into("tower_roof", ["roof", "guards", "asks"])
	game.tale.now.quests.paper = {"at": 4, "n": [0], "done": false}
	var duel := game.play.duel
	check(duel != null and duel.who == "fisher" and duel.keeper.lamps.bones.size() == 3, "the Light Fisher has three lights on his rod")
	check(game.stage.place.weather == "clear" and game.stage.place.snow > 0.9, "the night is clear, and the snow lies")
	var book: Dictionary = CmbDuel.learn("res://game/data/duel.json").duelists.fisher
	for part in 3:
		check((book.rows as Array).filter(func(r: Dictionary) -> bool: return r.has("in") and (r["in"] as Array).any(func(n: float) -> bool: return int(n) == part)).size() >= 4, "light %d: four rows at least" % (part + 1))
	for r: Dictionary in book.rows:
		check((r.blows as Array).all(func(b: String) -> bool: return book.blows.has(b)) and (r.beats as Array).size() == (r.blows as Array).size() - 1, "row %s fits" % r.id)
	game.stage.remi.place(game.stage.stands(2800.0))
	game.stage.remi.hurt.safe = 99999
	for i in 60:
		await physics_frame
	check(duel.fights, "it begins")
	var keeper := duel.keeper.foe
	keeper.duel.lamps = 0
	keeper.hp = 0
	keeper.go("dead")
	keeper.died.emit(keeper)
	for i in 260:
		await physics_frame
		await _shut()
	check("beat.tower_roof.duel" in game.tale.now.flags and game.room.thing("ardith") != null, "he is beaten, and Ardith has come up")
	await frames(3)
	check(is_instance_valid(game._heron), "she stands there in the snow")
	_says("ardith", [0])
	check(game.tale.quests.is_in("paper", "done"), "the second story is done")
	var seen := false
	for i in 1300:
		await physics_frame
		await _shut()
		seen = seen or is_instance_valid(game.moments._end) and game.moments._end.t > 300
		if "beat.tower_roof.over" in game.tale.now.flags:
			break
	check(seen and "beat.tower_roof.over" in game.tale.now.flags and not game.is_quiet(), "the end is told, and he may walk on")
	check(game.keep(), "and it is saved")
