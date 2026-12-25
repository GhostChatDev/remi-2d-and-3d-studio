extends TestKit
## The game as a person gets it, with its fades (quick is off): falling and waking, doors with a key held down, water at the end of the landing.
## Each of these was wrong once and no test saw it, because the tests skipped the dark between two rooms.

var game: MapGame


func run() -> void:
	MapKeys.file = "user://test_fair_keys.cfg"
	MapSettings.file = "user://test_fair.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	game = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	game.tale.slots.folder = "user://test_fair_"
	await frames(3)
	await _wakes_whole()
	await _wakes_inside()
	await _left_held()
	await _right_held()
	await _dry_talk()
	await _well_again()
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


## Until the dark is over and the room stands there.
func _light(most: int = 400) -> void:
	for i in most:
		await physics_frame
		if game.stage != null and not game.layer.is_moving() and game._down == 0:
			return
	check(false, "the dark ends")


func _into(room: String, flags: Array = [], letter: String = "L") -> void:
	Input.action_release("act_left")
	Input.action_release("act_right")
	game.screens.start("new", 1)
	await _light()
	while game.screens.top != null:
		game.screens.close()
	game.whisper.hush()
	var order := ["landing", "field", "willow_bank", "broken_lamp", "ditch", "jetties", "toll_house", "nets", "market", "mill_wall", "wood_path", "stag_clearing", "ink_cellar", "high_stair", "tower_roof"]
	for r: String in order.slice(0, order.find(room)):
		game.tale.now.seen[r] = []
		if r != "landing":
			game.tale.now.cleared.append(r)
	if room != "landing":
		game.tale.now.flags.append_array(["feast", "dark", "odo_gone"])
	game.tale.now.flags.append_array(flags)
	game.tale.enter(room, letter)
	MapSaves.forget_place(game.tale)
	game.build()
	await _light()


func _falls() -> void:
	var remi := game.stage.remi
	remi.hp = 1
	remi.hurt.safe = 0
	remi.take({"damage": 50, "weight": 2, "dir": 1, "at": remi.position - Vector2(0, 120), "push": Vector2(1, -0.2), "kind": "blow"})
	for i in 30:
		await physics_frame
		if remi.st == "dead":
			break
	check(remi.st == "dead", "beaten")
	var old := game.stage
	for i in 600:
		await physics_frame
		if game.stage != old and not game.layer.is_moving():
			break
	check(game.stage != old, "a new room, after a fade")


func _wakes_whole() -> void:
	await _into("field", ["beat.field.straw"])
	var remi := game.stage.remi
	remi.place(game.stage.stands(1900.0))
	for i in 200:
		await physics_frame
	await _falls()
	var most: int = game.tale.most_health()
	check(game.stage.remi.hp == most and game.tale.now.health == most, "he wakes with all his health: %d and %d of %d" % [game.stage.remi.hp, game.tale.now.health, most])
	game.tale.now.health = 1
	game.tale.slots.load(1)
	check(int(game.tale.now.health) == most, "and that is what is saved: %s" % game.tale.now.health)


func _wakes_inside() -> void:
	var before := ["mote", "beat.ditch.wide", "beat.ditch.flown", "beat.ditch.chest", "beat.ditch.crowd"]
	await _into("ditch", before)
	game.stage.remi.place(game.stage.stands(3900.0))
	for i in 20:
		await physics_frame
		while game.screens.top != null:
			game.screens.close()
	check(game.play.beats.runs("old"), "the old one is there")
	await _falls()
	var remi := game.stage.remi
	check(absf(remi.position.x - 3480.0) < 40.0, "he wakes before the old one, not at the far door: %.0f" % remi.position.x)
	var last := remi.position.x
	var most := 0.0
	var bites := 0
	var came := -1
	for i in 330:
		await physics_frame
		while game.screens.top != null:
			game.screens.close()
		if remi.st != "hurt":                        # a bite may throw him
			most = maxf(most, absf(remi.position.x - last))
		last = remi.position.x
		if game.play.fights and came < 0:
			came = i
		if came >= 0 and i - came < MapWaves.GRACE:
			bites += int(game.stage.scene.crowd.alive().any(func(f: CmbFoe) -> bool: return f.st in ["warn", "attack"]))
	check(most <= 10.0, "nobody drags him: %.1f px in a step at most" % most)
	check(came > 60 and bites == 0, "it growls first, then they come, and nobody bites in the first moment: %d steps, %d bites" % [came, bites])
	check(game.play.wet.all == 0 and remi.position.x > 3300.0, "and he stays dry")


func _left_held() -> void:
	await _into("landing", ["feast", "dark", "odo_gone", "beat.landing.run", "beat.landing.henna", "beat.landing.lampions", "beat.landing.people", "beat.landing.steps", "beat.landing.dark", "beat.landing.goes", "beat.landing.rows"])
	game.tale.do(["start road"])
	game.stage.remi.place(game.stage.stands(500.0))
	Input.action_press("act_left")
	var rooms := 0
	var last: String = game.tale.now.room
	for i in 420:
		await physics_frame
		rooms += int(game.tale.now.room != last)
		last = game.tale.now.room
	check(rooms == 1 and last == "field", "the key held down leads him through one door, not to and fro: %d, %s" % [rooms, last])
	check(game.stage.remi.position.x > 380.0, "he walks in by himself: %.0f" % game.stage.remi.position.x)
	Input.action_release("act_left")
	await frames(3)
	Input.action_press("act_left")
	var x := game.stage.remi.position.x
	for i in 12:
		await physics_frame
	Input.action_release("act_left")
	check(game.stage.remi.position.x < x - 20.0, "let go and pressed anew, the key counts again")


func _right_held() -> void:
	await _into("landing")
	var hp: int = game.stage.remi.hp
	Input.action_press("act_right")
	for i in 25 * 60:
		await physics_frame
		while game.screens.top != null:
			game.screens.close()
	Input.action_release("act_right")
	check(game.play.wet.all <= 3, "at the end of the landing he does not fall in again and again: %d baths" % game.play.wet.all)
	check(game.stage.remi.hp == hp, "and the water there costs nothing: %d of %d" % [game.stage.remi.hp, hp])
	check(game.stage.remi.position.x < game.stage.wide() - 200.0 and game.stage.remi.on_floor, "he stands on wood: %.0f" % game.stage.remi.position.x)
	game.stage.remi.place(Vector2(7000.0, game.stage.water_at(7000.0) + 60.0))
	for i in MapWet.STEPS + 20:
		await physics_frame
	check(game.stage.remi.on_floor and not game.stage.is_under(game.stage.remi.position), "whoever gets into it all the same comes back onto wood: %.0f" % game.stage.remi.position.x)


## At the ferry steps: from wherever he comes to Odo, while they talk he stands on wood; and whoever stands in the water there gets out.
func _dry_talk() -> void:
	for x: float in [-200.0, -60.0, 0.0, 60.0, 140.0, 220.0]:
		await _into("landing", ["feast", "beat.landing.run", "beat.landing.henna", "beat.landing.lampions", "beat.landing.people", "beat.landing.steps", "beat.landing.dark", "dark"])
		for i in 700:                                 # Odo is there and has begun to speak
			await physics_frame
			if game.screens.top != null:
				break
		var remi := game.stage.remi
		var odo: float = game.folk.who.odo.position.x
		remi.place(game.stage.stands(odo + x))
		for i in 260:
			await physics_frame
		check(remi.on_floor and game.stage.water_at(remi.position.x) > remi.position.y, "beside Odo, from %.0f px, he stands dry: %.0f, %.0f over the water" % [x, remi.position.x - odo, game.stage.water_at(remi.position.x) - remi.position.y])
		remi.place(Vector2(6640.0, game.stage.water_at(6640.0) + 100.0))
		for i in 120:
			await physics_frame
		check(remi.on_floor and game.stage.water_at(remi.position.x) > remi.position.y, "also after a bath in the middle of the talk: %.0f" % remi.position.x)
	while game.screens.top != null:
		game.screens.close()


func _well_again() -> void:
	await _into("landing", ["feast", "dark", "odo_gone"])
	game.stage.remi.hp = 40
	await frames(3)
	game.goes("field", "L")
	await frames(3)
	await _light()
	check(game.tale.now.room == "field" and game.stage.remi.hp == game.tale.most_health(), "he goes into the dark with all his health: %d" % game.stage.remi.hp)
