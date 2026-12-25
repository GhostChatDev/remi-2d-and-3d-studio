extends TestKit
## Rose's skills: all 30 are whole, points buy them in their order, each that works by itself is felt, mana comes from fighting and pays for the others.

var game: MapGame


func run() -> void:
	MapKeys.file = "user://test_skill_keys.cfg"
	MapSettings.file = "user://test_skill_set.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MapKeys.file))
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_skill_"
	_book()
	await _into()
	_order()
	await _felt()
	await _mana()
	await _three()
	await _page()


func _into() -> void:
	game.screens.start("new", 1)
	await frames(3)
	while game.screens.top != null:
		game.screens.close()
	game.whisper.hush()
	game.tale.now.flags.append_array(["feast", "dark", "odo_gone", "mote"])
	for r in ["landing", "field", "willow_bank"]:
		game.tale.now.seen[r] = []
		game.tale.now.cleared.append(r)
	game.tale.enter("field", "L")
	MapSaves.forget_place(game.tale)
	game.build()
	await frames(4)
	while game.screens.top != null:
		game.screens.close()


func _book() -> void:
	var all: Dictionary = SkillBook.book().skills
	check(all.size() == 30, "thirty skills: %d" % all.size())
	var moves: Dictionary = MapStage.list().moves
	for branch in SkillBook.BRANCHES:
		var ten := SkillBook.of_branch(branch)
		check(ten.size() == 10 and ten.filter(func(id: String) -> bool: return all[id].kind == "ultimate").size() == 1, branch + ": ten, and one of them is the ultimate")
	for id: String in all:
		var row: Dictionary = all[id]
		check(game.tale.book.words.has("skill." + id) and game.tale.book.words.has("skill." + id + ".says") and id in game.tale.book.book.skills, id + " has its words")
		if row.kind == "self":
			check(not (row.gives as Dictionary).is_empty(), id + " gives something")
		elif row.get("ready", true):
			check(moves.has(row.move) and int(row.cost) > 0, id + " has its move and its price")


func _order() -> void:
	var tale := game.tale
	tale.now.skills = []
	tale.now.free = 0
	check(not SkillBook.learn(tale, "quick_hands"), "without a point nothing is learned")
	tale.now.free = 30
	check(not SkillBook.learn(tale, "wind_dash"), "the third needs two before it")
	check(SkillBook.learn(tale, "quick_hands") and SkillBook.learn(tale, "light_feet") and SkillBook.learn(tale, "wind_dash"), "then it comes")
	check(tale.now.free == 27 and not SkillBook.learn(tale, "wind_dash"), "each costs a point, and only once")
	check(not SkillBook.may(tale, "leaf_step"), "what is not finished can't be bought")
	var before := tale.most_health()
	SkillBook.learn(tale, "thick_skin")
	check(tale.most_health() == before + 20, "thick skin is 20 more health: %d" % tale.most_health())


func _felt() -> void:
	var plain := MapStage.list()
	var quick := MapStage.list()
	SkillBook.arms(quick, {"haste": 0.16, "damage": 0.10})
	check(quick.moves.tip.recovery < plain.moves.tip.recovery and quick.moves.great_swing.damage > plain.moves.great_swing.damage, "quicker and heavier strokes")
	check(quick.problems().is_empty(), "and the list is still whole: %s" % [quick.problems()])
	var remi := game.stage.remi
	var run := remi.feel.run_speed
	game.tale.now.skills = ["light_feet", "long_roll", "deep_inkwell", "thrifty", "wide_guard", "firm_grip"]
	game._arm()
	await frames(2)
	var open: Array = remi.guard.n.window
	check(remi.feel.run_speed > 0 and remi.skill.most == 120.0 and is_equal_approx(remi.skill.cost("wind_dash"), 18.0), "feet, inkwell and thrift: %.1f %.1f, %.0f, %.1f" % [run, remi.feel.run_speed, remi.skill.most, remi.skill.cost("wind_dash")])
	game.tale.now.skills = []
	game._arm()
	check(float(open[1]) == float(remi.guard.n.window[1]) + 2.0, "two steps more to repel, and gone when it is not learned: %s %s" % [open, remi.guard.n.window])


func _mana() -> void:
	var s := game.stage.remi.skill
	s.slots.assign(["wind_dash", "ink_wave", "pencil_slam"])
	s.mana = 10.0
	check(not s.uses("wind_dash") and s.mana == 10.0, "without mana nothing happens, and nothing is taken")
	s.gain(500.0)
	check(s.mana == s.most, "never more than it holds")


func _three() -> void:
	var remi := game.stage.remi
	for one: Array in [["wind_dash", "skill_1"], ["ink_wave", "skill_2"], ["pencil_slam", "skill_3"]]:
		game.tale.now.skills = ["wind_dash", "ink_wave", "pencil_slam"]
		game.tale.now["slots"] = ["wind_dash", "ink_wave", "pencil_slam"]
		game._slots()
		for f in game.stage.scene.crowd.alive():
			f.free()
		remi.place(game.stage.stands(1500.0))
		remi.facing = 1
		remi.go("stand")
		await frames(12)
		var foes := game.stage.call_foes(["nibbler", "nibbler"], [game.stage.stands(1790.0)], {})
		for f: MapFoe in foes:
			f.rest_left = 999
		var hp: Array = foes.map(func(f: MapFoe) -> int: return f.hp)
		var x := remi.position.x
		remi.skill.mana = 100.0
		Input.action_press(one[1])
		await frames(2)
		Input.action_release(one[1])
		await frames(75)
		check(remi.skill.mana < 100.0 and remi.skill.now == "", "%s: its button spends mana and it ends: %.0f" % [one[0], remi.skill.mana])
		check(range(2).all(func(i: int) -> bool: return not is_instance_valid(foes[i]) or foes[i].hp < hp[i]), one[0] + ": both of them are hit")
		if one[0] == "wind_dash":
			check(remi.position.x > x + 400.0, "he is far behind them: %.0f" % (remi.position.x - x))
		check(remi.on_floor and remi.st == "stand", one[0] + ": he stands again")
	for f in game.stage.scene.crowd.alive():
		f.free()
	remi.skill.mana = 100.0
	Input.action_press("act_special")
	await frames(6)
	Input.action_press("act_attack")
	await frames(3)
	check(remi.skill.now == "wind_dash", "the whirl held and the stroke: skill 1, %s %s" % [remi.st, remi.skill.now])
	Input.action_release("act_attack")
	Input.action_release("act_special")
	await frames(60)


func _page() -> void:
	game.tale.now.skills = []
	game.tale.now.free = 2
	game.screens.open("tree")
	await frames(3)
	var page := game.screens.top as MapPageTree
	check(page != null and page._flowers.size() == 30, "Rose's page has thirty flowers")
	page._shows("quick_hands")
	page._at = -9.0
	page._press("quick_hands")
	check("quick_hands" in game.tale.now.skills and game.tale.now.free == 1, "shown, then pressed: learned")
	game.tale.now.skills.append("wind_dash")
	game.tale.now["slots"] = ["wind_dash", "", ""]
	page._shows("wind_dash")
	page._at = -9.0
	page._press("wind_dash")
	check(game.tale.now["slots"] == ["", "wind_dash", ""], "a skill goes to the next button: %s" % [game.tale.now["slots"]])
	game.screens.close()
	await frames(3)
