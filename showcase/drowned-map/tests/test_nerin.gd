extends TestKit
## Nerin: the riddle, how she comes along, wet and ice, her button; and the eel hands of room 1.8. Rules only, no picture.

var game: MapGame


func run() -> void:
	MapKeys.file = "user://test_nerin_keys.cfg"
	MapSettings.file = "user://test_nerin.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_nerin_"
	await frames(3)
	await _riddle()
	await _along()
	await _ice()
	await _button()
	await _eels()
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


func _into(room: String, flags: Array) -> void:
	game.screens.start("new", 1)
	await frames(3)
	while game.screens.top != null:
		game.screens.close()
	game.whisper.hush()
	game.tale.now.flags.append_array(["feast", "dark", "odo_gone", "mote", "lamp_lit", "told", "compass"] + flags)
	game.tale.now.skills = ["wind_dash"]
	game.tale.enter(room, "L")
	MapSaves.forget_place(game.tale)
	game.build()
	await frames(4)


func _beats(of: Array) -> Array:
	return of.map(func(b: String) -> String: return "beat.nets." + b)


func _quiet(n: int) -> void:
	for i in n:
		await physics_frame
		while game.screens.top != null:
			game.screens.close()


## Plays a talk through, always with these answers.
func _says(talk: String, answers: Array) -> void:
	var t := TalTalk.new(game.tale, talk)
	for i in 40:
		var got := t.next()
		if got.has("choose"):
			t.answer(answers.pop_front())
		elif t.over or got.is_empty() or got.get("over", false):
			return


func _riddle() -> void:
	await _into("nets", _beats(["note", "rings", "two"]) + ["note"])
	game.tale.quests.start("cold")
	var words := game.tale.quests.says("cold").to_lower()
	check(not words.contains("ice") and not words.contains("nerin") and words.contains("run"), "the job is only a riddle: %s" % words)
	check(game.tale.people.talk_of("nerin") == "nerin_first", "she sits there and fishes")
	_says("nerin_first", [0, 0])
	check(not "helps_nerin" in game.tale.now.flags, "a puddle is not the answer")
	_says("nerin_first", [0, 1])
	_says("nerin_first", [1])
	check(not "helps_nerin" in game.tale.now.flags, "nor soup, nor yellow boots")
	_says("nerin_first", [0, 2])
	check("helps_nerin" in game.tale.now.flags and game.tale.quests.is_in("river", "on"), "ice is, and then she says what she needs")
	game.tale.bag.add("river_bottle")
	check(game.tale.people.talk_of("nerin") == "nerin_thanks", "she sees the bottle")
	var said := game.tale.talk_to("nerin")                     # as a player does it: the job takes the bottle out of his bag first
	check(game.tale.quests.is_in("river", "done") and said != null and game.tale.people.talk_of("nerin") == "nerin_thanks", "she has it, and thanks him also when the bag is empty: %s" % game.tale.people.talk_of("nerin"))
	_says("nerin_thanks", [1])
	check(game.tale.bag.count("still_drop") == 1 and not "nerin" in game.tale.now.flags, "she gives the drop, also to who goes on alone")
	await _quiet(30)
	check(game.nerin == null and game.room.things.any(func(t: TalThing) -> bool: return t.what == "nerin"), "then she stays where she is")
	_says("nerin_again", [0])
	await _quiet(30)
	check("nerin" in game.tale.now.flags and game.nerin != null, "and can be asked later")
	check(game.room.things.all(func(t: TalThing) -> bool: return t.what != "nerin"), "there is only one of her")


## Over the gaps of the jetties, back and forth: she is never in the water and never far.
func _along() -> void:
	await _into("jetties", ["nerin", "beat.jetties.planks"])
	var remi := game.stage.remi
	check(game.nerin != null, "she is there in the next room as well")
	var bot := MapBot.on(game, {"good": true})
	bot.set_physics_process(false)
	var wet := 0
	var lost := 0
	var most := 0.0
	remi.place(game.stage.stands(500.0))
	game.nerin.comes()
	remi.hurt.safe = 99999
	for i in 420:
		bot.steps += 1
		bot._walk(2850.0)
		for a: String in ["act_left", "act_right", "act_jump"]:
			bot._key(a, bot.press.get(a, 0) > 0)
			bot.press[a] = bot.press.get(a, 0) - 1
		await physics_frame
		var n := game.nerin
		var stands := false
		wet += int(n.on_floor and game.stage.is_under(n.position))
		most = maxf(most, n.position.distance_to(remi.position))
		for foot: float in [-40.0, 0.0, 40.0]:                       # half a foot over an edge is no fall: he stands like that too
			if absf(n.position.y - game.stage.stands_from(n.position.x + foot, n.position.y - 30.0)) <= 12.0:
				stands = true
		lost += int(n.on_floor and not stands)
	for a: String in ["act_left", "act_right", "act_jump"]:
		bot._key(a, false)
	bot.free()
	check(remi.position.x > 2000.0, "he went over the planks: %.0f" % remi.position.x)
	check(wet == 0 and lost <= 6, "she never stands in the water or in the air: %d %d" % [wet, lost])
	check(most < 5.0 * 240.0, "and is never far away: %.0f px" % most)
	remi.place(game.stage.stands(3400.0))
	game.nerin.position = remi.position
	game.nerin._trail.clear()
	await _quiet(70)
	check(absf(game.nerin.position.x - remi.position.x) > 130.0, "came she down on him, she steps aside: %.0f" % absf(game.nerin.position.x - remi.position.x))
	remi.place(game.stage.stands(5000.0))
	await _quiet(10)
	check(game.nerin.position.distance_to(remi.position) < 500.0, "is he suddenly elsewhere, so is she: %.0f" % game.nerin.position.distance_to(remi.position))
	await _quiet(90)
	check(game.nerin.position.distance_to(remi.position) > 100.0, "and she doesn't stand in him: %.0f" % game.nerin.position.distance_to(remi.position))


func _ice() -> void:
	await _into("field", ["nerin"] + ["straw", "thanks", "first", "five", "over"].map(func(b: String) -> String: return "beat.field." + b))
	var remi := game.stage.remi
	remi.place(game.stage.stands(2600.0))
	remi.control = func() -> int: return 0
	remi.hurt.safe = 99999
	game.nerin.comes()
	var frost := game.nerin.frost
	var foes := game.stage.call_foes(["nibbler", "nibbler", "old_nibbler"], [game.stage.stands(3000.0)], {})
	for f: MapFoe in foes:
		f.rest_left = 9999
	await frames(30)
	for i in 200:                                      # her ball comes by itself
		await physics_frame
		if frost.many_wet() > 0:
			break
	check(frost.many_wet() > 0, "she throws without being asked, and whoever is hit is wet")
	game.nerin.process_mode = Node.PROCESS_MODE_DISABLED
	var a: MapFoe = foes[0]
	var b: MapFoe = foes[1]
	frost._wet.clear()
	frost.wets(a)
	check(frost.freezes(a) and frost.freezes(b) and frost.freezes(foes[2]), "they freeze")
	check(frost._ice[a].left > frost._ice[b].left * 2, "who is wet for longer: %d and %d" % [frost._ice[a].left, frost._ice[b].left])
	check(frost._ice[foes[2]].left < frost._ice[a].left, "the old one only for a moment")
	var steps := a.steps
	var at := a.position
	await frames(20)
	check(a.steps == steps and a.position == at, "ice does nothing at all")
	var hp := a.hp
	a.take({"name": "spark", "damage": 3, "soft": true, "dir": 1, "kind": "blow", "from": remi, "weight": 1})
	check(frost.is_ice(a) and hp - a.hp == 3, "a spark does not break it")
	hp = a.hp
	a.take({"name": "swing", "damage": 10, "dir": 1, "kind": "blow", "from": remi, "weight": 2, "knock": 1.0, "stun": 12})
	check(not frost.is_ice(a) and hp - a.hp == 20, "a real blow does, and counts double: %d" % (hp - a.hp))
	await frames(3)
	check(a.is_physics_processing() and not a.has_meta("ice"), "and it lives again")
	for i in 200:
		await physics_frame
		if not frost.is_ice(b):
			break
	check(not frost.is_ice(b) and b.is_physics_processing(), "ice melts by itself")
	frost.wets(b)
	frost.freezes(b)
	b.take({"name": "swing", "damage": 60, "dir": 1, "kind": "blow", "from": remi, "weight": 2, "knock": 1.0, "stun": 12})
	check(b.st == "dead", "who is beaten in the ice is beaten")
	for f: Variant in foes:
		if is_instance_valid(f):
			f.queue_free()
	await frames(4)
	var p := DuelPartner.make(game.stage.scene, "lancer", MapFoe.at_home("art/lancer"), game.stage.stands(3000.0))
	await frames(4)
	check(frost.freezes(p.foe) and p.foe.st in ["stun", "dizzy"] and p.foe.is_physics_processing(), "who duels is no block of ice, he loses his balance: %s" % p.foe.st)
	check(not frost.freezes(p.foe), "and not again at once")
	p.gone()
	game.nerin.process_mode = Node.PROCESS_MODE_INHERIT


## The whirl held and the roll: it calls her, and he neither rolls nor dodges.
func _button() -> void:
	var remi := game.stage.remi
	var held := [0]
	remi.control = func() -> int: return held[0]
	game.nerin.meter = 100.0
	game.nerin.chosen = "wave"
	var used := []
	game.nerin.used.connect(func(id: String) -> void: used.append(id))
	remi.go("stand")
	await frames(20)
	held[0] = ActInput.SPECIAL
	await frames(2)
	held[0] = ActInput.SPECIAL | ActInput.DASH
	var rolled := false
	for i in 40:
		await physics_frame
		rolled = rolled or remi.st in ["roll", "dodge"]
	held[0] = 0
	check(used == ["wave"] and not rolled, "she does what he chose, and he does not roll: %s" % [used])
	check(game.nerin.meter < 75.0, "it costs her cold: %.0f" % game.nerin.meter)
	game.nerin.meter = 5.0
	await frames(60)
	check(not game.nerin.calls(), "without cold there is nothing")
	check(not NerinMate.can("frozen_river") and NerinMate.book().skills.size() == 10, "ten skills in her book, and she says which she can't do yet")
	await _later()
	game.tale.now["nerin_skill"] = "frost_breath"
	game.build()
	await frames(4)
	check(game.nerin.chosen == "frost_breath", "what was chosen stays")
	for id: String in NerinMate.book().skills:
		check(game.tale.book.words.has("nerin." + id) and game.tale.book.words.has("nerin.%s.says" % id), id + ": has a name and says what it does")


func _eels() -> void:
	await _into("nets", _beats(["note"]) + ["note"])
	var remi := game.stage.remi
	remi.control = func() -> int: return 0
	remi.place(game.stage.stands(1500.0))
	for i in 500:
		await physics_frame
		if game.play.waves.fights:
			break
	var e := game.stage.scene.crowd.alive()[0] as MapEel
	check(e != null and MapEel.has_water(e.position.x), "it is under the boards")
	check(e.take({"damage": 50, "dir": 1, "kind": "blow", "weight": 2, "name": "x", "from": remi}) == "miss", "nobody hits it there")
	remi.hp = 100
	var warned := 0
	for i in 900:
		await physics_frame
		warned += int(e.st == "warn")
		if e.st == "recover":
			break
	check(warned >= 45, "the water makes rings long enough to step aside: %d steps" % warned)
	check(remi.hp < 100, "who stays is bitten: %d" % remi.hp)
	remi.hp = 100
	remi.hurt.safe = 0
	remi.go("stand")
	for i in 900:
		await physics_frame
		if e.st == "warn":
			break
	remi.control = func() -> int: return ActInput.RIGHT if e.st == "warn" else 0
	for i in 200:
		await physics_frame
		if e.st == "recover" and e.t > 4:
			break
	check(remi.hp == 100, "who walks out of the rings is not: %d" % remi.hp)
	var hp := e.hp
	check(e.take({"damage": 12, "dir": 1, "kind": "blow", "weight": 4, "lifts": 90.0, "name": "x", "from": remi, "stun": 20}) == "hit" and e.hp < hp and e.st == "stun", "then it stands there and can be hit, and no blow throws it out: %s" % e.st)
	remi.control = func() -> int: return 0
	remi.place(game.stage.stands(2470.0))
	remi.hp = 100
	for i in 600:
		await physics_frame
	check(MapEel.has_water(e.position.x), "it never leaves the water: %.0f" % e.position.x)
	while is_instance_valid(e) and e.st != "dead":
		e.go("recover")
		e.out = 1.0
		e.take({"damage": 60, "dir": 1, "kind": "blow", "weight": 2, "name": "x", "from": remi})
	await _quiet(120)
	check("beat.nets.rings" in game.tale.now.flags, "beaten it counts like everybody else")


## The seven she remembers on the way: each is given at its place in the story, and does what its words say.
func _later() -> void:
	await _into("field", ["nerin", "home"] + ["straw", "thanks", "first", "five", "over"].map(func(b: String) -> String: return "beat.field." + b))
	game.tale.now.cleared.append_array(["market", "mill_wall", "wood_path", "stag_clearing", "ink_cellar"])
	check(NerinMate.book().skills.keys().all(func(id: String) -> bool: return NerinMate.can(id)), "by then she can do all ten")
	var n := game.nerin
	n._remembers()
	check(int(n.frost.numbers.ice.wet) > int(NerinMate.book().ice.wet), "cold hands: ice holds longer")
	var remi := game.stage.remi
	remi.control = func() -> int: return 0
	remi.place(game.stage.stands(2600.0))
	n.comes()
	var foes: Array[CmbFoe] = game.stage.call_foes(["nibbler", "nibbler", "nibbler"], [game.stage.stands(3000.0)], {})
	for f in foes:
		f.rest_left = 9999
	remi.hurt.safe = 9999
	await _quiet(20)
	n.meter = 100.0
	n.frost.wets(foes[0])
	check(n.uses("ice_needles"), "needles")
	for i in 60:
		await physics_frame
	check(foes.any(func(f: CmbFoe) -> bool: return is_instance_valid(f) and (f.hp < int(f.data.hp) or n.frost.is_ice(f))), "five quick ones hit")
	n.meter = 100.0
	n._casts = ""
	n.uses("ice_step")
	await _quiet(16)
	check(n.arts.blocks.size() == 1, "a block of ice")
	if n.arts.blocks.size() == 1:
		var at: Vector2 = n.arts.blocks[0].at
		remi.place(at - Vector2(0, 60))
		await _quiet(30)
		check(remi.on_floor and absf(remi.position.y - at.y) < 6.0, "he stands on it: %.0f, %.0f" % [remi.position.y, at.y])
		n.arts.blocks[0].age = 9999
		await _quiet(4)
		check(n.arts.blocks.is_empty(), "and it goes again")
	remi.place(game.stage.stands(2600.0))
	remi.hp = 40
	n.meter = 100.0
	n._casts = ""
	n.uses("soft_rain")
	await _quiet(120)
	check(remi.hp > 42, "rain does him good: %d" % remi.hp)
	for spec: Array in [["water_coat", 1], ["ice_mirror", 3]]:
		n.meter = 100.0
		n._casts = ""
		n.uses(spec[0])
		await _quiet(24)
		var before := remi.hp
		var free: Array = foes.filter(func(f: CmbFoe) -> bool: return is_instance_valid(f) and not n.frost.is_ice(f))
		for k in int(spec[1]):
			remi.hurt.safe = 0
			remi.take({"kind": "blow", "damage": 9, "dir": 1, "weight": 2, "from": free[0] if not free.is_empty() else null})
		check(remi.hp >= before, "%s stops it" % spec[0])
		if spec[0] == "ice_mirror" and not free.is_empty():
			check(n.frost.is_ice(free[0]), "and the biter is ice")
			n.arts.mirror = 0
	check(not n.arts.coat, "the coat is spent")
	remi.hurt.safe = 9999
	n.meter = 100.0
	n._casts = ""
	n.uses("frozen_river")
	await _quiet(90)
	check(foes.all(func(f: CmbFoe) -> bool: return not is_instance_valid(f) or f.st == "dead" or n.frost.is_ice(f)), "the river stops all of them")
	for f in foes:
		if is_instance_valid(f):
			f.free()
