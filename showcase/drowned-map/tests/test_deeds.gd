extends TestKit
## Letters for fights, fighting them again, harder, and the way back; and the deeds.

var game: MapGame


func run() -> void:
	MapKeys.file = "user://test_deeds_keys.cfg"
	MapSettings.file = "user://test_deeds_set.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	_letters()
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_deeds_"
	await frames(3)
	_words()
	await _again()
	await _deeds()
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


func _shut() -> void:
	for i in 12:
		if game.screens.top == null:
			return
		game.screens.close()
		await frames(1)


func _letters() -> void:
	var five := {"do": "wave", "foes": ["a", "b", "c", "d", "e"]}
	check(MapRank.rank(MapRank.points(five, 40, 0, 25.0)) == 3, "a long chain, no bite and quick: S")
	check(MapRank.rank(MapRank.points(five, 14, 20, 40.0)) in [1, 2], "a good fight: B or A")
	check(MapRank.rank(MapRank.points(five, 4, 90, 90.0)) == 0, "a poor one: C")
	check(MapRank.points(five, 12, 10, 40.0) > MapRank.points(five, 12, 40, 40.0) and MapRank.points(five, 20, 10, 40.0) > MapRank.points(five, 12, 10, 40.0), "every bite and every stroke counts")


func _words() -> void:
	for id: String in MapDeeds.book():
		check(game.tale.book.t("deed." + id) != "deed." + id and game.tale.book.t("deed.%s.says" % id) != "deed.%s.says" % id, id + " has a name and says what to do")
		var row: Dictionary = MapDeeds.book()[id]
		check(row.has("ask") != row.has("count") and (not row.has("ask") or TalAsk.problems(row.ask, game.tale.book).is_empty()), id + " can be asked for")
	var fights := 0
	for room: String in MapStage.rooms():
		fights += (MapBeats.all().get(room, []) as Array).filter(func(r: Dictionary) -> bool: return r.do in ["wave", "duel"]).size()
	check(fights >= 30, "there are enough fights for all letters: %d" % fights)


func _again() -> void:
	game.screens.start("new", 1)
	await frames(3)
	await _shut()
	for r: String in ["landing", "field", "willow_bank"]:
		game.tale.now.seen[r] = []
	game.tale.now.cleared.append("field")
	for id: String in ["straw", "thanks", "first", "five", "over"]:
		game.tale.now.flags.append("beat.field." + id)
	game.tale.now.flags.append_array(["feast", "dark", "odo_gone"])
	game.tale.enter("willow_bank", "L")
	game.build()
	await frames(4)
	await _shut()
	check(MapRank.won(game.tale).size() == 2, "two fights are won so far: %d" % MapRank.won(game.tale).size())
	game.screens.open("settings")
	game.screens.open("again")
	await frames(3)
	check(game.screens.top is MapPageAgain and game.screens.top.by_id("beat.field.five") != null, "the page has them")
	await _shut()
	game.stage.remi.place(game.stage.stands(900.0))
	game.tale.now["harder"] = true
	game.fights_again("field", "beat.field.five")
	for i in 260:
		await physics_frame
		await _shut()
		if game.stage != null and game.stage.room == "field" and not game.stage.scene.crowd.alive().is_empty():
			break
	check(game.stage.room == "field" and game.play.beats.now().get("id", "") == "five" and game.play.fights, "he stands in the middle of it")
	var usual: int = 0
	for f in game.stage.scene.crowd.alive():
		usual = maxi(usual, f.hp)
	check(usual > 130, "the harder way they stand longer: %d" % usual)
	var gold: int = game.tale.now.coins
	for k in 40:
		for f in game.stage.scene.crowd.alive():
			f.hp = 0
			f._die(1)
		await _steps(12)
		if not game.play.fights:
			break
	await _steps(20)
	check(game.tale.now.ranks.has("beat.field.five") and game.tale.now.coins > gold, "a letter and gold for it")
	var back := false
	for i in 500:
		await physics_frame
		await _shut()
		if game.stage != null and game.stage.room == "willow_bank" and game.play != null:
			back = true
			break
	await frames(4)
	check(back and absf(game.stage.remi.position.x - 900.0) < 60.0 and not game.tale.now.has("again"), "and back to where he was")
	check("beat.field.five" in game.tale.now.flags and game.tale.map.door("field", "R").has("to"), "the way is as open as before")
	game.tale.now["harder"] = false


func _steps(n: int) -> void:
	for i in n:
		await physics_frame
		await _shut()


func _deeds() -> void:
	check(int(game.tale.now.tally.foes) >= 5 and int(game.tale.now.tally.harder) == 1, "they are counted")
	var gold: int = game.tale.now.coins
	game.tale.now["chain"] = 31
	await _steps(40)
	check(MapDeeds.has(game.tale, "chain_30") and game.tale.now.coins >= gold + 15, "a deed is seen at once, and pays")
	gold = game.tale.now.coins
	await _steps(70)
	check(game.tale.now.coins == gold, "but only once")
	game.screens.open("settings")
	game.screens.open("deeds")
	await frames(3)
	check(game.screens.top is MapPageDeeds and game.screens.top.by_id("chain_30") != null, "the page of deeds")
	await _shut()
	check(game.keep(), "all of it is saved")
	var before: Array = game.tale.now.deeds.duplicate()
	game.screens.start("load", 1)
	await frames(4)
	await _shut()
	check(game.tale.now.get("deeds", []) == before and game.tale.now.ranks.has("beat.field.five"), "and there again")
