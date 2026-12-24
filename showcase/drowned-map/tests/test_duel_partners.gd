extends TestKit
## The two partners in the scene where one meets them, scenes/duel_trial.tscn: every blow has its poses, weapon meets pencil within a few pixels in every repel, two lamps go out one
## after the other, the beaten one kneels and stays, Odo teaches as often as one asks, and one press begins again. How it looks is judged from films, not here.

const NEAR: float = 6.0                    # pixels of a hero of 240 between the two weapons at a contact
const PARTS: Array[String] = [".wind", ".hit", ".end"]

var trial: DuelTrial
var bits: int = 0


func run() -> void:
	_poses()
	await _opens()
	await _far_from_each_other()
	await _odo()
	await _keeper()
	await _again()
	await _lost()
	trial.free()


func _poses() -> void:
	var book: Dictionary = CmbDuel.learn("res://game/data/duel.json").duelists
	for one: Array in [["odo", "odo_stick"], ["toll_keeper", "toll_keeper"]]:
		var m := DuelMoves.new(PntFigure.open("res://game/art/" + String(one[1])))
		for id: String in book[one[0]].blows:
			check(PARTS.all(func(p: String) -> bool: return m.has(id + p)), "%s, %s: warned, landed, ended" % [one[0], id])
		for name: String in ["stand", "sprung.high", "sprung.middle", "sprung.low", "flung", "open.1", "open.2", "kneel", "struck", "rise.1", "ward.high", "ward.middle", "ward.low"]:
			check(m.has(name), "%s has the pose %s" % [one[0], name])


func _go(n: int, buttons: int = 0) -> void:
	for i in n:
		bits = buttons
		await physics_frame
	bits = 0


func _opens() -> void:
	trial = (load("res://game/scenes/duel_trial.tscn") as PackedScene).instantiate()
	trial.player = func() -> int: return bits
	root.add_child(trial)
	await _go(30)
	check(trial.hero.st == "stand" and trial.keeper.foe.duel.lamps == 2, "Remi stands there, and the toll keeper has two lamps")
	check(trial.hero.on_floor and trial.odo.foe.on_floor and trial.keeper.foe.on_floor, "everybody stands on the ground")
	check(range(3700, 5000, 50).all(func(x: int) -> bool: return trial.stage.place.ground.stands(x, -100000.0) == trial.stage.place.ground.way(x)), "nothing over the ground of the duel on which one could stay out of reach")
	check(trial.keeper.foe.duel.stop and trial.odo.foe.duel.stop, "nobody strikes before he is met")
	check(["GUARD", "STRIKE", "LEAP", "ROLL"].all(func(w: String) -> bool: return DuelTrial.TOUCH.play.buttons.any(func(b: Array) -> bool: return b[1] == w)), "fingers can guard, strike, leap and roll")


## Who asks Odo is left alone by the other one.
func _far_from_each_other() -> void:
	for i in 120:
		if trial.odo.is_near(trial.hero, 1.2):
			break
		await _go(1, ActInput.LEFT)
	check(trial.odo.is_near(trial.hero, DuelTrial.ASKS), "Odo is a few steps away")
	trial._said["bot"] = true
	await _go(10)
	check(trial.odo.moves.ready_ and not trial.odo.foe.duel.stop, "asked, he lifts his stick")


## Plays until `done`, and says the widest gap between the weapons at a repel.
func _plays(p: DuelPartner, done: Callable, most: int, gaps: Dictionary) -> void:
	var bot := CmbDuelBot.new(trial.stage.scene, p.foe, "duel", 5)
	bot.slips = 0.0
	bot.shakes = 0.5
	for i in most:
		if done.call():
			return
		bits = bot.bits()
		await physics_frame
		if is_instance_valid(p.foe) and trial.hero.st == "repel" and trial.hero.t == 0:
			var gap := p.moves.meets.gap(p.skin.body.solve, trial.hero.guard.at, p.foe)
			gaps[p.moves.last.id] = maxf(gaps.get(p.moves.last.id, 0.0), gap)
	bits = 0


func _meets(who: String, gaps: Dictionary, least: int) -> void:
	check(gaps.size() >= least and gaps.values().all(func(g: float) -> bool: return g <= NEAR), "%s: weapon meets pencil in %d kinds of blows: %s" % [who, gaps.size(), gaps])


func _odo() -> void:
	var gaps := {}
	var taught := [0]
	trial.odo.foe.duel.taught.connect(func() -> void: taught[0] += 1)
	for lesson in 2:
		await _plays(trial.odo, func() -> bool: return taught[0] > lesson, 1600, gaps)
		check(taught[0] == lesson + 1 and trial.odo.foe.st == "dizzy", "lesson %d: three in a row, and he goes down on his knee" % (lesson + 1))
		await _plays(trial.odo, func() -> bool: return trial.odo.foe.st == "rise", 300, gaps)
		check(trial.odo.foe.duel.lamps == 1 and trial.over == "", "one tap on the cap, and nothing is lost or won")
		await _go(140)
		check(trial.odo.foe.st == "move", "he stands again")
	_meets("odo", gaps, 2)
	check(trial.keeper.foe.duel.stop, "all the while the toll keeper has waited")


func _keeper() -> void:
	trial.odo.rests()
	trial._said.clear()
	trial._puts()
	trial.hero.god = true
	var f := trial.keeper.foe
	for i in 200:
		if not f.duel.stop:
			break
		await _go(1, ActInput.RIGHT)
	check(not f.duel.stop and trial.hud.foe == f, "near his gate the toll keeper stops him, and his balance is shown")
	var gaps := {}
	await _plays(trial.keeper, func() -> bool: return f.duel.lamps == 1, 60 * 90, gaps)
	check(f.st == "rise" and trial.keeper.lamps.out == 1 and trial.over == "", "the first lamp is out, he rises")
	await _go(100)
	check(f.duel.part == 1 and trial.keeper.moves.low() == "low_", "and stands as another")
	await _plays(trial.keeper, func() -> bool: return f.st == "dead", 60 * 90, gaps)
	check(f.duel.lamps == 0 and trial.over == "won", "the second lamp is out: won")
	_meets("toll_keeper", gaps, 5)
	await _go(200)
	check(is_instance_valid(f) and f.st == "dead" and trial._slip.visible, "he kneels there and stays, and the slip asks: once more?")


func _again() -> void:
	trial.again()
	await _go(20)
	check(trial.over == "" and trial.keeper.foe.duel.lamps == 2 and trial.hero.hp == trial.hero.feel.max_hp and not trial._slip.visible, "one press, and everybody is whole")
	check(trial.hero.final_stroke.get_connections().filter(func(c: Dictionary) -> bool: return c.callable.get_method() == "_tapped").size() == 1, "and nothing is told twice")


func _lost() -> void:
	trial.hero.hp = 1
	trial.hero.god = false
	trial.hero.hurt.safe = 0
	trial.hero.guard.wakes = 0              # Mote has woken him once already
	trial.hero.take({"name": "test", "damage": 50, "dir": -1, "kind": "blow", "weight": 3, "from": null, "at": trial.hero.middle()})
	await _go(100)
	check(trial.over == "lost" and trial._slip.visible, "without health it is lost, and the slip says so (%s, %d)" % [trial.hero.st, trial.hero.hp])
	trial.again()
	await _go(30)
	check(trial.hero.st == "stand" and trial.hero.hp == trial.hero.feel.max_hp and trial.over == "", "and he stands there again")
