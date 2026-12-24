extends TestKit
## Proof that the duel is one: 30 duels each of four players made of rules against the toll keeper of data/duel.json. Who only strokes loses, who only blocks loses, who watches, repels and
## strokes wins in 25 to 60 seconds although he errs in 15 of 100, who presses wildly wins less than 1 in 10.
##   godot --headless --fixed-fps 60 -s res://game/tests/test_duel_bots.gd [-- way=duel duels=10 who=toll_keeper say=1]        no screen; 120 duels in under a minute

const FASTER: int = 60                     # steps of the rules in one picture: nobody looks
const MOST: int = 60 * 120                 # steps; who has not won by then has lost

var duels: int = 30
var who: String = "toll_keeper"
var say: bool = false
var home: String
var bits: Callable


## Each duel ends by itself after MOST steps, so nothing can hang; the usual limit of steps is for tests that don't fight for an hour.
func _watch() -> void:
	await frames(MOST * duels * 5 + 1000)
	check(false, "the duels did not end")
	finish()


func run() -> void:
	home = (get_script() as Script).resource_path.get_base_dir().get_base_dir()
	Engine.physics_ticks_per_second = 60 * FASTER
	Engine.max_physics_steps_per_frame = FASTER
	var only := ""
	for word in OS.get_cmdline_user_args():
		match word.get_slice("=", 0):
			"way": only = word.get_slice("=", 1)
			"duels": duels = int(word.get_slice("=", 1))
			"who": who = word.get_slice("=", 1)
			"say": say = true
	var began := Time.get_ticks_msec()
	var all := {}
	for way in CmbDuelBot.WAYS:
		if only == "" or way == only:
			all[way] = await _plays(way)
	if only != "":
		check(true, "only a look at one of them")
		return
	check(all.strokes.won == 0, "who only strokes never wins: %d of %d" % [all.strokes.won, duels])
	check(all.blocks.won == 0, "who only blocks never wins: %d of %d" % [all.blocks.won, duels])
	check(all.wild.won * 10 < duels, "who presses wildly wins less than 1 in 10: %d of %d" % [all.wild.won, duels])
	check(all.duel.won * 10 >= duels * 8, "who repels and strokes wins at least 8 of 10, with 15 mistakes in 100: %d of %d" % [all.duel.won, duels])
	check(all.duel.middle >= 25.0 and all.duel.middle <= 60.0, "and needs 25 to 60 seconds: %.1f in the middle" % all.duel.middle)
	check(all.duel.first >= 18.0 and all.duel.last <= 80.0, "and is never done at once nor for ever: %.1f to %.1f" % [all.duel.first, all.duel.last])
	CmbGuard.way = "story"
	duels = 10
	var child := await _plays("duel", 0.35, 4.5)
	CmbGuard.way = "duel"
	check(child.won >= 8, "and in the story way a child with an unsure hand, 35 mistakes in 100, wins at least 8 of 10: %d" % child.won)
	print("NUMBERS: %d duels in %.1f s of this machine" % [all.size() * 30 + 10, (Time.get_ticks_msec() - began) / 1000.0])


func _plays(way: String, slips: float = 0.15, shakes: float = 2.0) -> Dictionary:
	var won := 0
	var took: Array[float] = []
	var repels := [0, 0, 0, 0]
	for i in duels:
		var stage := Node2D.new()
		root.add_child(stage)
		var hero := RemiHero.new()
		var scene := CmbScene.make(stage, CmbScene.yard(48), {"feel": false, "camera": false, "hero": hero, "list": CmbList.open(home + "/data/hero.json"), "seed": i + 1})
		for idle: Node in [scene.mote, scene.show, scene.juice, scene.sparks, scene.counter, scene.crowd, scene.shots]:
			idle.process_mode = Node.PROCESS_MODE_DISABLED
		var foe := scene.duelist(who, hero.position + Vector2(3.0 * scene.tall, 0), {}, i + 1)
		foe.go("move")
		var bot := CmbDuelBot.new(scene, foe, way, i + 1)      # kept here: the hero only holds its hand
		bot.slips = slips
		bot.shakes = shakes
		hero.control = func() -> int: return bot.bits()
		hero.repelled.connect(func(_h: Dictionary, _c: int, _a: Vector2) -> void: repels[0] += 1)
		hero.guarded.connect(func(_h: Dictionary) -> void: repels[1] += 1)
		hero.was_hurt.connect(func(_d: int) -> void: repels[2] += 1)
		hero.answered.connect(func(_w: String, _f: CmbFoe, _a: Vector2) -> void: repels[3] += 1)
		var steps := 0
		while steps < MOST and hero.st != "dead" and foe.st != "dead":
			await physics_frame
			steps += 1
		var wins := foe.st == "dead"
		won += int(wins)
		if wins:
			took.append(steps / 60.0)
		if say:
			print("%s %d: %s after %.1f s, his health %d, its health %d, its balance %.2f" % [way, i + 1, "won" if wins else "lost", steps / 60.0, hero.hp, foe.hp, foe.duel.balance.part()])
		scene.clear()
		stage.free()
	took.sort()
	var out := {"won": won, "middle": took[took.size() / 2] if won > 0 else 0.0, "first": took[0] if won > 0 else 0.0, "last": took[-1] if won > 0 else 0.0}
	print("%s: won %d of %d, seconds %.1f (%.1f to %.1f), repels %.1f blocks %.1f hits %.1f answers %.1f a duel" % [way, won, duels, out.middle, out.first, out.last, repels[0] / float(duels), repels[1] / float(duels), repels[2] / float(duels), repels[3] / float(duels)])
	return out
