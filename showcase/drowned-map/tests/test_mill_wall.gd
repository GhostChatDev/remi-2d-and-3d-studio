extends TestKit
## The end of story 1: the bridge of ice, the Lamp Warden with his three lamps, the dark he makes, and the way home to the feast.

var game: MapGame


func run() -> void:
	MapKeys.file = "user://test_mill_keys.cfg"
	MapSettings.file = "user://test_mill_set.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_mill_"
	await frames(3)
	await _ice()
	await _warden()
	await _home()
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


func _into(beats: Array, flags: Array = []) -> void:
	game.screens.start("new", 1)
	await frames(3)
	await _shut()
	for r: String in ["landing", "field", "willow_bank", "broken_lamp", "ditch", "jetties", "toll_house", "nets", "market"]:
		game.tale.now.seen[r] = []
		if r != "landing":
			game.tale.now.cleared.append(r)
	for id: String in ["run", "henna", "lampions", "people", "steps", "dark", "goes", "rows", "road"]:
		game.tale.now.flags.append("beat.landing." + id)
	game.tale.now.flags.append_array(["feast", "dark", "odo_gone", "lamp_lit", "mote", "drop"] + flags + beats.map(func(b: String) -> String: return "beat.mill_wall." + b))
	game.tale.quests.start("lantern")
	game.tale.enter("mill_wall", "L")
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


func _ice() -> void:
	for with_her: bool in [false, true]:
		await _into(["cold", "one", "two"], ["nerin"] if with_her else [])
		var g := game.stage.place.ground
		var deep := g.stands(3500.0, game.stage.up(200.0))
		check(deep > game.stage.up(-200.0), "before it there is only water")
		check(game.tale.people.talk_of("cold_water") == ("ice_nerin" if with_her else "ice_drop"), "with Nerin or with the drop alone")
		_says("cold_water", [])
		check("ice_bridge" in game.tale.now.flags, "the water stands still")
		for i in 110:
			await physics_frame
		check([2990.0, 3300.0, 3700.0, 4030.0].all(func(x: float) -> bool: return absf(g.stands(x, game.stage.up(200.0)) - game.stage.up(134.0)) < 8.0), "from bank to bank it carries")
	game.stage.remi.place(Vector2(3500.0, game.stage.up(134.0)))
	for i in 20:
		await physics_frame
	check(game.stage.remi.on_floor and absf(game.stage.remi.position.y - game.stage.up(134.0)) < 8.0, "he stands on it")
	game.build()
	await frames(3)
	check(absf(game.stage.place.ground.stands(3500.0, game.stage.up(200.0)) - game.stage.up(134.0)) < 8.0, "and it is still there when he comes back")


func _warden() -> void:
	await _into(["cold", "one", "two", "ice", "three", "guards", "asks"], ["nerin", "ice_bridge"])
	var duel := game.play.duel
	check(duel != null and duel.who == "warden" and duel.keeper.lamps.bones.size() == 3, "the Lamp Warden stands there with three lamps")
	var keeper := duel.keeper.foe
	check(keeper.duel.stop and not CmbFoe.all.has(keeper), "nobody strikes before it begins")
	var book: Dictionary = CmbDuel.learn("res://game/data/duel.json").duelists.warden
	for part in 3:
		check((book.rows as Array).filter(func(r: Dictionary) -> bool: return r.has("in") and (r["in"] as Array).any(func(n: float) -> bool: return int(n) == part)).size() >= 3, "lamp %d: three rows of his own at least" % (part + 1))
	for r: Dictionary in book.rows:
		check((r.blows as Array).all(func(b: String) -> bool: return book.blows.has(b)) and (r.beats as Array).size() == (r.blows as Array).size() - 1, "row %s fits" % r.id)
	game.stage.remi.place(game.stage.stands(6200.0))
	game.stage.remi.hurt.safe = 99999
	for i in 60:
		await physics_frame
	check(duel.fights and game.is_fighting(), "it begins")
	var dims := []
	for left in [2, 1]:
		keeper.duel.lamps = left
		keeper.lamp_out.emit(keeper, left)
		for i in 120:
			await physics_frame
		dims.append(duel._dims)
	check(dims[0] > 0.4, "without his first lamp he makes it dark: %.2f" % dims[0])
	check(dims[1] < 0.1, "and when the lantern cracks the light comes back: %.2f" % dims[1])
	keeper.duel.lamps = 0
	keeper.hp = 0
	keeper.go("dead")
	keeper.died.emit(keeper)
	for i in 260:
		await physics_frame
		await _shut()
	check(not duel.fights and "beat.mill_wall.duel" in game.tale.now.flags, "he is beaten")
	check(game.tale.quests.now_at("lantern") == 2 if game.tale.quests.has_method("now_at") else int(game.tale.now.quests.lantern.at) == 2, "now it is about Odo")
	check(game.room.thing("odo") != null and game.folk.who.has("odo"), "and there he is")


func _home() -> void:
	_says("odo", [1])
	for i in 200:
		await physics_frame
		await _shut()
		if game.stage.room == "landing" and game.play != null and game.room.thing("odo") != null:
			break
	check(game.stage.room == "landing" and not game.is_dark() and "home" in game.tale.now.flags, "home, and it is light")
	check(game.tale.quests.is_in("lantern", "done"), "the job is done")
	for who: String in ["henna", "wick", "kesra", "odo"]:
		check(game.room.thing(who) != null and game.tale.people.talk_of(who) == who + "_home", who + " is there and has something new to say")
	_says("odo", [0])
	var seen := false
	for i in 1400:
		await physics_frame
		await _shut()
		seen = seen or game.moments.runs == "end" and is_instance_valid(game.moments._end) and game.moments._end.t > 300
		if "beat.landing.end" in game.tale.now.flags:
			break
	check(seen and "beat.landing.end" in game.tale.now.flags, "the end of the first story is told")
	check(game.moments.runs == "" and not is_instance_valid(game.moments._end) and not game.is_quiet(), "and he may go on walking about")
	check(game.tale.now.room == "landing" and game.keep(), "and it is saved")
