extends TestKit
## A machine in a world: hits find their part, broken parts are gone, one blow hurts one part, it goes through its states, blows up, burns, and carries a hero.

var world: Node2D
var broke: Array[String] = []
var states: Array[int] = []
var ends: Array[int] = [0]


func run() -> void:
	world = Node2D.new()
	root.add_child(world)
	world.add_child(ActJuice.new())
	world.add_child(ActSolid.make(Rect2i(-200, 200, 1000, 40)))
	await frames(1)
	await _parts()
	await _blows()
	await _drives()
	await _end()
	await _keeps()
	await _once()
	await _two_blasts()
	await _skips()
	await _rides()
	await _flies_out()
	await _long_piece()


## A long gun that turns over lies on the floor and never goes through it. What the end blew off is burnt, and lies there as long as the wreck burns.
func _long_piece() -> void:
	var m := _new("tank", 300)
	var look := m.sheet.look("gun", "burnt").duplicate()
	var half: Vector2 = look.box.size * 0.5
	var p := MchPiece.throw(world, m.sheet, look, Vector2(100, 150), Vector2(1.5, -4), {"smokes": false})
	p.spin = 0.21
	var low := 0.0
	for i in 160:
		await frames(1)
		var turned := p.turned()
		low = maxf(low, p.position.y + absf(half.x * sin(turned)) + absf(half.y * cos(turned)) - 200.0)
	check(p.rests and low < 3.5, "a gun of %d px turns over the floor, %.1f px below it at most" % [half.x * 2, low])
	m._hurt(m.main, {"at": m.middle(), "dir": 1, "damage": 900})
	await frames(MchMachine.DIES + 2)
	var pieces: Array = world.get_children().filter(func(n: Node) -> bool: return n is MchPiece and n != p)
	var burnt: Array = ["gun", "turret"].map(func(id: String) -> Rect2: return m.sheet.look(id, "burnt").from)
	check(pieces.size() == 2 and pieces.all(func(n: MchPiece) -> bool: return n._from in burnt and n.lies >= 360), "what it loses at its end is burnt and lies there as long as it burns")
	m.queue_free()
	await frames(2)


func _new(id: String, x: float) -> MchMachine:
	for old in world.get_children():
		if old is MchPiece:
			old.free()
	var m := MchMachine.make(tank() if id == "tank" else MchMachine.read("res://kit/mech/machines/%s.json" % id))
	world.add_child(m)
	m.place(Vector2(x, 200))
	broke.clear()
	states.clear()
	ends[0] = 0
	m.part_broke.connect(func(what: String) -> void: broke.append(what))
	m.state_changed.connect(func(n: int) -> void: states.append(n))
	m.wrecked.connect(func() -> void: ends[0] += 1)
	return m


func _at(m: MchMachine, id: String) -> Vector2:
	return Rect2(m.parts[id].box.rect()).get_center()


func _parts() -> void:
	var m := _new("kettle_crab", 200)
	await frames(3)
	check(m.on_floor and m.position.y == 200.0, "it stands on the floor")
	var there: Array = BngSheet._of(BngSheet.HOME).filter(func(s: BngSheet) -> bool: return s.texture != null and s.look == "pixel").map(func(s: BngSheet) -> String: return s.kind)
	check(["small", "fuel", "burn", "plume", "puff", "trail"].all(func(id: String) -> bool: return id in there), "the pictures of its end are loaded before the first hit")
	var gun := _at(m, "gun")
	m.take({"at": gun, "dir": -1, "damage": 7, "weight": 2})
	check(m.parts.gun.hp == 11 and m.main.hp == 60 and m.parts.gun.condition == 1, "a hit at the gun hurts the gun")
	m.take({"at": _at(m, "far_legs"), "dir": 1, "damage": 2})
	var before: Rect2i = m.parts.gun.box.rect()
	check(m.parts.gun.box.on and before.has_point(Vector2i(gun)), "it has a box of its own there")
	m.take({"at": gun, "dir": -1, "damage": 20, "weight": 3})
	await frames(2)
	check(broke == ["gun"] and not m.parts.gun.box.on, "it breaks off and its box is gone")
	var hull: float = m.main.hp
	var struck := ActBox.strike(ActBox.HERO, Rect2i(before.end - Vector2i(6, 14), Vector2i(6, 6)), {"name": "cut", "damage": 3, "dir": -1}, {})
	check(struck.is_empty(), "a blow into the place where it was hits nothing")
	m.take({"at": gun, "dir": -1, "damage": 3})
	check(m.main.hp < hull, "a hit there finds what is nearest instead")
	check(world.get_children().any(func(n: Node) -> bool: return n is MchPiece), "and the gun flies through the world")
	m.free()
	var toad := _new("lantern_toad", 200)
	await frames(2)
	toad.take({"at": _at(toad, "mortar"), "dir": 1, "damage": 30})
	await frames(4)
	var a: float = toad.parts.mortar.swing
	await frames(12)
	check(toad.parts.mortar.hangs and toad.parts.mortar.sprite.visible and absf(toad.parts.mortar.swing - a) > 0.05 and not toad.parts.mortar.box.on, "the mortar hangs on its last bolt and swings, nobody can hit it")
	toad.free()


func _blows() -> void:
	var m := _new("kettle_crab", 200)
	await frames(2)
	var wide := Rect2i(120, 100, 200, 100)
	var foe := Node.new()
	var done := {}
	for i in 4:                                    # the same blow for four steps, over all of it
		ActBox.strike(ActBox.HERO, wide, {"name": "sweep", "from": foe, "damage": 2, "dir": 1, "quiet": true}, done)
		await frames(1)
	var lost := 0.0
	for p: MchMachine.Part in m.parts.values():
		lost += p.most - p.hp
	check(lost == 2.0, "one wide blow hurts one part once: %.0f" % lost)
	await frames(MchMachine.SAME_BLOW + 1)
	ActBox.strike(ActBox.HERO, wide, {"name": "sweep", "from": foe, "damage": 2, "dir": 1, "quiet": true}, {})
	lost = 0.0
	for p: MchMachine.Part in m.parts.values():
		lost += p.most - p.hp
	check(lost == 4.0, "the next one again")
	foe.free()
	m.free()


func _drives() -> void:
	var m := _new("kettle_crab", 100)
	m.vel.x = 0.5
	await frames(3)
	var legs: int = m.parts.near_legs.number
	await frames(20)
	check(m.position.x > 108.0 and m.parts.near_legs.number != legs, "it drives and its legs walk")
	ActStep.freeze(8)
	await frames(1)
	var there := m.position.x
	await frames(4)
	check(m.position.x == there, "while a hit holds the time, it stands still")
	await frames(8)
	m.vel.x = 0.0
	m.aim("gun", m.position + Vector2(100, -120))
	var low := m.muzzle("gun")
	await frames(40)
	check(m.muzzle("gun").y < low.y - 15.0, "its gun turns up to the hero, the muzzle goes with it: %.0f px" % (low.y - m.muzzle("gun").y))
	m.kick("gun")
	await frames(1)
	check(m.parts.gun.back > 2.0, "a shot kicks the barrel back")
	m.facing = -1
	await frames(1)
	check(m.muzzle("gun").x < m.position.x and m.parts.gun.box.rect().get_center().x < int(m.position.x), "turned round, muzzle and box are on the other side")
	m.free()


func _end() -> void:
	var m := _new("lantern_toad", 200)
	await frames(2)
	var whites := 0
	var was := false
	for i in 60:                                   # a quick gun, ten shots a second
		if i % 6 == 0:
			m.take({"at": m.position + Vector2(0, -28), "dir": 1, "damage": 0})
		await frames(1)
		whites += int(m.main.sprite.material != null and not was)
		was = m.main.sprite.material != null
	check(whites in [2, 3], "ten hits in a second turn it white %d times, never more than 3" % whites)
	for i in 30:
		if not m.gone:
			m.take({"at": m.position + Vector2(0, -28), "dir": 1, "damage": 4, "weight": 2})
			await frames(2)
	check(states == [1, 2] and ends[0] == 1, "it goes through its states and is beaten once: %s" % [states])
	check(m.take({"at": m.middle(), "damage": 5}) == "miss" and m.parts.values().all(func(p: MchMachine.Part) -> bool: return not p.box.on), "after that nothing hits it any more")
	await frames(MchMachine.DIES + 6)
	var toys := ["mortar", "eye", "far_eye", "exhaust"]
	check(toys.all(func(id: String) -> bool: return m.parts[id].gone and id in broke), "its parts fly off: %s" % [broke])
	check(m.main.sprite.visible and m.main.sprite.region_rect == m.sheet.look("hull", "burnt").from and m._burn.filter(func(b: BngBlast) -> bool: return b.kind == "plume").size() == 1 and m._burn.size() > 3, "a black wreck stands there and burns")
	var way: Array = world.get_children().filter(func(n: Node) -> bool: return n is BngBlast and n.kind == "fuel")
	check(way.size() == 1, "in the great blast")
	var pieces: Array = world.get_children().filter(func(n: Node) -> bool: return n is MchPiece)
	await frames(200)
	check(pieces.size() == 4 and pieces.all(func(p: MchPiece) -> bool: return p.rests and p.position.y < 200.0 and p.position.y > 150.0), "and all four pieces come down and lie on the floor")
	await frames(260)
	check(is_instance_valid(m) and m._burn.all(func(b: Variant) -> bool: return not is_instance_valid(b)), "the fire goes out, the wreck stays")
	m.free()


## A machine on legs falls on its belly between those the wreck keeps, so there is something left of it. No piece flies for them, nobody is told.
func _keeps() -> void:
	var m := _new("kettle_crab", 200)
	await frames(2)
	m._hurt(m.main, {"at": m.middle(), "dir": 1, "damage": 900})
	await frames(MchMachine.DIES + 6)
	var legs: MchMachine.Part = m.parts.far_legs
	check(legs.sprite.visible and legs.sprite.region_rect == m.sheet.look("far_legs", "burnt").from and not "far_legs" in broke and "near_legs" in broke, "the wreck keeps its far legs, the others fly: %s" % [broke])
	var whole := m.sheet.whole(m.data, 0).get_used_rect().size
	var wreck := m.sheet.whole(m.data, 3).get_used_rect().size
	check(wreck.x > whole.x * 0.7 and wreck.y > whole.y * 0.5, "it is still a machine: %s px of %s" % [wreck, whole])
	m.free()


## A tank as everybody builds it first: a gun on a turret on a hull.
static func tank() -> Dictionary:
	return {"name": "tank", "ramps": [["#1a1a2e", "#3e3a5e", "#6c6494", "#a49cc8", "#e4dcf4"], ["#22181c", "#5a3c34", "#96684c", "#cc9c6c", "#f4dca8"]], "parts": [
		{"id": "hull", "hp": 50, "shape": [["poly", 0, [-44, -8, 44, -8, 36, -36, -36, -36]]]},
		{"id": "turret", "on": "hull", "joint": [-8, -36], "hp": 24, "shape": [["soft", 0, [-16, 2, -14, -16, 14, -16, 16, 2]]]},
		{"id": "gun", "on": "turret", "joint": [14, -9], "hp": 12, "aims": [-50, 20], "breaks": "hangs", "shape": [["tube", 1, [0, 0, 4, 36, 0, 3], "mouth"]]}],
		"states": [{"below": 0.66, "dents": 3, "smoke": 1}, {"below": 0.33, "dents": 5, "fire": 1}]}


## Points and loot hang on part_broke: it comes once for each part, whatever hung already and whatever it sat on.
func _once() -> void:
	for id: String in ["lantern_toad", "tank"]:
		var m := _new(id, 200)
		await frames(2)
		m.take({"at": _at(m, "mortar" if id == "lantern_toad" else "gun"), "dir": 1, "damage": 30})
		await frames(10)
		var early := broke.duplicate()
		m._hurt(m.main, {"at": m.middle(), "dir": 1, "damage": 900})
		var pieces := {}
		for i in MchMachine.DIES + 10:
			await frames(1)
			for n in world.get_children():
				if n is MchPiece:
					pieces[n.get_instance_id()] = true
		var can: Array = m.parts.values().filter(func(p: MchMachine.Part) -> bool: return p != m.main and p.data.shape[0][0] != "track").map(func(p: MchMachine.Part) -> String: return p.id)
		check(early.size() == 1 and broke.size() == can.size() and can.all(func(what: String) -> bool: return broke.count(what) == 1), "%s: every part is told once: %s" % [id, broke])
		check(pieces.size() == can.size(), "%s: and flies once: %d pieces of %d parts" % [id, pieces.size(), can.size()])
		m.free()


## Two grenades one after the other are two blows, wherever the second goes off.
func _two_blasts() -> void:
	var m := _new("kettle_crab", 200)
	await frames(2)
	var hits: Array[String] = []
	m.was_hit.connect(func(id: String, _damage: int) -> void: hits.append(id))
	BngBlast.at(world, _at(m, "gun") + Vector2(20, 0), {"kind": "small", "team": ActBox.HERO, "damage": 2, "reach": 8})
	await frames(6)
	BngBlast.at(world, _at(m, "hull") + Vector2(-20, -10), {"kind": "small", "team": ActBox.HERO, "damage": 2, "reach": 8})
	check(hits.size() == 2 and hits[0] == "gun" and hits[1] != "gun", "two blasts six steps apart hurt twice: %s" % [hits])
	await frames(20)
	hits.clear()
	BngBlast.at(world, m.middle(), {"kind": "fuel", "team": ActBox.HERO, "damage": 2, "reach": 60})
	check(hits.size() == 1, "one large blast over all of it hurts one part: %s" % [hits])
	m.free()


## One mighty blow through two states: it smokes and burns as if it had come through both.
func _skips() -> void:
	var m := _new("kettle_crab", 200)
	await frames(2)
	m._hurt(m.main, {"at": m.middle(), "dir": 1, "damage": 45})
	check(m.stage == 2 and m._burn.map(func(b: BngBlast) -> String: return b.kind) == ["plume", "burn"], "a blow that skips a state leaves its smoke too")
	m.free()


func _rides() -> void:
	var m := _new("kettle_crab", 300)
	var hero := ActBody.new()
	world.add_child(hero)
	hero.place(Vector2(250, 200))
	var box := ActBox.make(hero, ActBox.HERO, func(_hit: Dictionary) -> String: return "hit")
	hero.add_child(box)
	await frames(2)
	check(m.get_in(hero) and not m.get_in(hero), "a hero gets in, once")
	await frames(20)
	m.vel.x = 1.0
	await frames(20)
	check(not hero.visible and not box.on and hero.position.distance_to(m.seat()) < 3.0 and m.main.box.team == ActBox.HERO, "he sits in it, it carries him and is on his side")
	m.take({"at": m.middle() + Vector2(0, -10), "dir": 1, "damage": 200})
	check(hero.visible and box.on and box.safe > 0 and hero.vel.y < 0.0 and m.rider == null, "when it blows up he is thrown out, safe for a moment")
	m.free()
	hero.free()


## The hero of the kit has a will of his own: he has to fly out by his own legs, clear of the machine, with no stick held.
func _flies_out() -> void:
	for thrown: bool in [false, true]:
		var m := _new("kettle_crab", 300)
		var hero := ActHero.new()
		hero.feel = ActFeel.preset("blade")
		hero.control = func() -> int: return 0
		world.add_child(hero)
		hero.place(Vector2(250, 200))
		await frames(3)
		m.get_in(hero)
		await frames(30)
		var from := m.seat().y
		if thrown:
			m.take({"at": m.middle(), "dir": 1, "damage": 900})
		else:
			m.vel.x = 1.0
			m.get_out()
		var top := from
		for i in 90:
			await frames(1)
			top = minf(top, hero.position.y)
		var word := "thrown out" if thrown else "climbing out"
		check(from - top >= 30.0, "%s, he rises %.0f px" % [word, from - top])
		check(hero.on_floor and hero.position.y == 200.0 and not hero.box().intersects(m.box()), "%s, he lands beside it: %.0f px from its middle" % [word, absf(hero.position.x - m.position.x)])
		check(hero.hp == hero.feel.max_hp and hero.visible, "%s, he loses nothing" % word)
		check(m.vel.x == 0.0, "%s: without him it stops" % word)
		m.free()
		hero.free()
	var m := _new("kettle_crab", 300)
	var hero := ActBody.new()
	world.add_child(hero)
	m.get_in(hero)
	await frames(30)
	m.queue_free()
	await frames(2)
	check(hero.visible and hero.process_mode == Node.PROCESS_MODE_INHERIT, "a machine that is taken away lets him go")
	hero.free()
