extends TestKit
## Doors, stones, saving and words on the real island: what is opened stays open, what is broken in a file is noticed.

var world: WarWorld
var hero: WarHero
var things: WarThings
var inp := WarInput.new()
var said: Array = []


func go(n: int) -> void:
	for i in n:
		await physics_frame
		inp.step(false)
		hero.step(inp, 0.0)
		things.step()


func run() -> void:
	WarInput.add_actions()
	WarClips.install()
	SndBox.add("war_thunder", null)
	_saves()
	_words()
	world = WarWorld.new()
	root.add_child(world)
	await world.build()
	await _build(WarSave.new())
	await _doors()
	await _weight()
	await _push()
	await _throw()
	# what was opened is open in the next run
	var s := WarSave.new()
	s.opened = ["west", "rift", "tide", "east", "beacon"]
	s.embers = ["sail"]
	await _build(s)
	check(things.get_thing("gate", "beacon").body.position.y > 5.0 and things.get_thing("bridge", "tide").body.rotation.x == 0.0, "gates and bridges are open again after loading")
	check(things.get_thing("ember", "sail") == null and things.get_thing("ember", "edge") != null, "a found ember is not there twice")


func _build(s: WarSave) -> void:
	if things != null:
		things.queue_free()
		hero.queue_free()
	hero = WarHero.new()
	world.add_child(hero)
	hero.born()
	hero.game = WarFight.new()
	hero.game.hero = hero
	hero.game.space = world.get_world_3d().direct_space_state
	hero.position = WarSpots.place(WarSpots.START)
	things = WarThings.new()
	things.hero = hero
	things.fight = hero.game
	things.world = world
	world.add_child(things)
	things.did.connect(func(what: String, _at: Vector3, more: Dictionary) -> void: said.append([what, more]))
	things.build(s)
	await go(4)


func stand(at: Vector3, yaw: float) -> void:
	hero.global_position = WarSpots.place(at) + Vector3(0, 0.1, 0)
	hero.speed = Vector3.ZERO
	hero.yaw = deg_to_rad(yaw)
	await go(4)


func _doors() -> void:
	var gate: WarThings.Thing = things.get_thing("gate", "east")
	check(not world.doors["east"][0].enabled, "a shut door is no way for foes")
	await stand(Vector3(27.0, 2.4, -37.2), -90.0)
	var near_now: WarThings.Thing = things.near()
	check(near_now != null and near_now.kind == "lever", "the lever offers itself to the hand")
	things.open("east")
	await go(WarThings.GATE_STEPS + 5)
	check(gate.x == 1.0 and world.doors["east"][0].enabled, "the lever opens the door, and foes know the way")
	await stand(Vector3(0.0, 25.1, -133.0), 0.0)
	check(things.near() != null and things.near().id == "beacon", "the great gate offers itself for the embers")


## The plate goes down under the stone and stays; under her feet only while she stands there.
func _weight() -> void:
	var gate: WarThings.Thing = things.get_thing("gate", "west")
	await stand(Vector3(-6.4, WarSpots.C, -65.6), 0.0)
	await go(100)
	check(gate.x == 1.0, "her weight opens the west gate")
	await stand(Vector3(-2.0, WarSpots.C, -65.6), 0.0)
	await go(100)
	check(gate.x == 0.0, "and it falls shut when she leaves")
	var key: WarThings.Thing = things.get_thing("key", "")
	things.pick_up(key)
	await go(4)
	check(key.body.global_position.distance_to(hero.global_position) < 1.9, "the stone is in her arms")
	await stand(Vector3(-5.4, WarSpots.C, -65.6), 90.0)
	things.throw_it(true)
	await go(110)
	await stand(Vector3(-1.0, WarSpots.C, -65.6), 0.0)
	await go(60)
	check(hero.held == null and gate.x == 1.0, "the stone on the plate keeps it open")
	check(said.any(func(e: Array) -> bool: return e[0] == "open" and e[1].id == "west"), "and that is written down")


func _push() -> void:
	var block: WarThings.Thing = null
	for t: WarThings.Thing in things.all:
		if t.kind == "block":
			block = t
	var from: Vector3 = block.body.global_position
	await stand(Vector3(from.x - 1.5, WarSpots.G, from.z), -90.0)
	Input.action_press("war_right")
	await go(120)
	Input.action_release("war_right")
	var way: Vector3 = block.body.global_position - from
	check(way.x > 1.0 and absf(way.z) < 0.4, "two seconds of pushing move the great stone %.1f m, straight" % way.x)


func _throw() -> void:
	var before: int = things.all.size()
	var jar: WarThings.Thing = null
	for t: WarThings.Thing in things.all:
		if t.kind == "jar" and jar == null:
			jar = t
	await stand(Vector3(-2.0, WarSpots.G, 14.0), 0.0)
	things.pick_up(jar)
	await go(3)
	things.throw_it(false)
	await go(120)
	check(things.all.size() == before - 1, "a thrown jar breaks")


func _saves() -> void:
	WarSave.path = "user://war_test_save.json"
	for f: String in [WarSave.path, WarSave.path + ".old"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	var s: WarSave = WarSave.read()
	check(not s.started(), "without a file there is a new game")
	s.hearth = "hall"
	s.embers = ["sail"]
	s.steps = 5000
	s.fallen = [13]
	s.store()
	s.deaths = 2
	s.store()
	s = WarSave.read()
	check(s.hearth == "hall" and s.embers == ["sail"] and s.deaths == 2 and s.fallen == [13] and s.fallen[0] is int, "everything comes back from the file")
	var f := FileAccess.open(WarSave.path, FileAccess.WRITE)
	f.store_string("{\"sum\": \"0\", \"data\": \"half a fi")
	f.close()
	s = WarSave.read()
	check(s.hearth == "hall" and s.steps == 5000, "a broken file: the copy from before is taken")
	check(s.finish() and s.best.steps == 5000, "the first finished run is the best")
	s.steps = 6000
	check(not s.finish(), "a slower one is not")
	s.steps = 4000
	check(s.finish(), "a faster one is")
	s.new_run()
	check(not s.started() and s.best.steps == 4000 and s.embers.is_empty(), "a new watch keeps the best and nothing else")
	DirAccess.remove_absolute(WarSave.path)
	DirAccess.remove_absolute(WarSave.path + ".old")


func _words() -> void:
	var missing: Array[String] = []
	for h: Array in WarSpots.HINTS:
		if not WarText.all().has(h[3]):
			missing.append(h[3])
	for list: Array in [WarSpots.EMBERS]:
		for e: Array in list:
			for k: String in ["ember_" + e[0], "ember_" + e[0] + "_text"]:
				if not WarText.all().has(k):
					missing.append(k)
	for k: String in ["talk_maud_1", "talk_maud_2", "talk_maud_3", "talk_maud_4", "talk_pell_1", "talk_pell_2", "talk_pell_3", "talk_boss", "talk_end"]:
		for line: Array in WarText.lines(k):
			if WarText.who(line[0]) == line[0]:
				missing.append(k + ": " + line[0])
	check(missing.is_empty(), "no word is missing %s" % [missing])
	inp.pad = false
	var keys: String = WarText.keys(WarText.t("hint_roll"), inp)
	inp.pad = true
	check("Shift" in keys and "[B]" in WarText.keys(WarText.t("hint_roll"), inp), "hints name the buttons of the thing in the hands")
