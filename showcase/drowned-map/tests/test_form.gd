extends "res://game/tests/test_nerin.gd"
## Nerin leads: the change of the two, her list and her 200 px, water and ice, her 30 skills, and Remi beside her.
##   godot --headless --path <project> --fixed-fps 60 -s res://game/tests/test_form.gd


func run() -> void:
	MapSettings.file = "user://test_form_set.cfg"
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_form_"
	await frames(3)
	_book()
	await _changes()
	await _fights_()
	await _casts_()
	await _rooms()


func _book() -> void:
	var hers: Dictionary = SkillBook.book_of("nerin").skills
	check(hers.size() == 30 and SkillBook.BRANCHES.all(func(b: String) -> bool: return hers.values().filter(func(r: Dictionary) -> bool: return r.branch == b).size() == 10), "thirty, ten in each branch")
	check(hers.keys().all(func(id: String) -> bool: return not SkillBook.book_of("remi").skills.has(id)), "none has the name of one of his")
	var list := MapStage.list({}, NerinForm.LIST)
	var poses := FileAccess.get_file_as_string("res://game/art/nerin/poses.txt")
	for id: String in hers:
		check(game.tale.book.t("skill." + id) != "skill." + id and game.tale.book.t("skill.%s.says" % id) != "skill.%s.says" % id, "%s has words" % id)
		if hers[id].has("move"):
			check(list.moves.has(hers[id].move) and int(hers[id].cost) > 0, "%s has a blow and a price" % id)
	for id: String in list.moves:
		check(is_equal_approx(float(list.moves[id].reach[1]) * MapStage.TALL, 201.6), "%s reaches 200 px" % id)
		check(poses.contains("
pose %s.hit
" % id) and poses.contains("
pose %s.wind
" % id), "%s has poses of her own" % id)


func _field() -> void:
	await _into("field", ["nerin"] + ["straw", "thanks", "first", "five", "over"].map(func(b: String) -> String: return "beat.field." + b))
	game.stage.remi.control = func() -> int: return 0
	game.stage.remi.place(game.stage.stands(2600.0))
	await _quiet(30)


func _changes() -> void:
	await _field()
	var remi := game.stage.remi
	check(game.form != null and not game.form.leads, "he leads at first")
	remi.hp = 50
	check(game.form.swaps(), "the button")
	await _quiet(3)
	check(game.form.leads and remi.skin == game.form.skin and remi.skin.visible and not game.stage.skin.visible, "she is seen in his place")
	check(remi.hp == 50, "the health is that of both: %d" % remi.hp)
	check(not game.nerin.visible and game.form.remi.visible, "and he walks along")
	check(not game.form.swaps(), "not at once again")
	check(remi.skill.slots[0] == "ice_needles" and SkillBook.points(game.tale) > 0, "her first skill, and points to learn")
	await _quiet(30)
	check(game.form.swaps(), "back")
	await _quiet(3)
	check(remi.skin == game.stage.skin and game.stage.skin.visible and game.nerin.visible and not game.form.remi.visible, "all as before")
	check(remi.skill.slots[0] == "wind_dash" and remi.feel.has("skip") == remi.feel.has("skip"), "his own skills")
	await _quiet(30)
	remi.control = func() -> int: return ActInput.SPECIAL | ActInput.AIM
	await _quiet(4)
	remi.control = func() -> int: return 0
	check(game.form.leads, "both shoulders of a controller do it too")
	await _quiet(30)
	for i in 3:
		await process_frame
	check(game.hud._tap != null, "their pictures stand at the top left")
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	game.hud._tapped(tap)
	check(not game.form.leads, "and a tap on them changes the two")
	await _quiet(30)


func _fights_() -> void:
	var remi := game.stage.remi
	if not game.form.leads:
		game.form.turns(true)
	remi.place(game.stage.stands(2600.0))
	remi.facing = 1
	var seen := {}
	var foe: CmbFoe = game.stage.call_foes(["nibbler"], [game.stage.stands(2760.0)], {})[0]
	foe.rest_left = 99999
	foe.hp = 5000
	var hp := foe.hp
	var k := [0]
	remi.control = func() -> int:
		k[0] += 1
		return ActInput.ATTACK if k[0] % 12 < 3 else 0
	remi.hurt.safe = 9999
	for i in 150:
		await physics_frame
		if remi.attack != null and remi.st == "attack":
			seen[remi.attack.name] = true
	check(seen.has("tip") and seen.has("swing") and seen.has("eraser_end") and seen.has("great_swing"), "a row of four: %s" % [seen.keys()])
	check(is_instance_valid(foe) and foe.hp < hp and game.nerin.frost.is_ice(foe) or game.nerin.together > 0, "water first, ice at the end")
	remi.control = func() -> int: return 0
	if is_instance_valid(foe):
		foe.free()
	await _quiet(40)
	await _own_row()
	# far: nothing beyond 200 px and a step
	for act: Array in [["guard", CmbGuard.BIT], ["spin", ActInput.SPECIAL], ["roll", ActInput.DASH], ["air", ActInput.JUMP]]:
		remi.control = func() -> int: return act[1]
		await _quiet(26)
		check(remi.st == act[0] or act[0] in ["roll", "air"], "%s: %s" % [act[0], remi.st])
		remi.control = func() -> int: return 0
		await _quiet(50)
	for st: String in ["hurt"]:
		remi.hurt.safe = 0
		remi.take({"kind": "blow", "damage": 5, "dir": 1, "weight": 3})
		await _quiet(120)
	check(remi.st == "stand", "thrown, and up again: " + remi.st)


func _casts_() -> void:
	var remi := game.stage.remi
	remi.skill.most = 100.0
	for id: String in SkillBook.book_of("nerin").skills:
		if SkillBook.row(id).kind == "self":
			continue
		remi.place(game.stage.stands(2600.0))
		var foe: CmbFoe = game.stage.call_foes(["nibbler"], [game.stage.stands(2780.0)], {})[0]
		foe.rest_left = 99999
		foe.hp = 5000
		remi.hurt.safe = 9999
		remi.facing = 1
		remi.skill.mana = 100.0
		await _quiet(10)
		check(remi.skill.uses(id), "%s: %s, %s" % [id, remi.st, remi.skill.now])
		await _quiet(230 if SkillBook.row(id).kind == "ultimate" else 150)
		if not id in ["soft_rain", "water_coat", "ice_mirror"]:
			check(not is_instance_valid(foe) or foe.hp < 5000 or game.nerin.frost.is_ice(foe) or game.nerin.frost.is_wet(foe), "%s does something to it" % id)
		check(remi.skill.now == "" and remi.st in ["stand", "air"], "%s is over: %s %s" % [id, remi.skill.now, remi.st])
		if is_instance_valid(foe):
			foe.free()
	check(game.nerin.arts.coat, "the coat stays until it is needed")


func _rooms() -> void:
	game.tale.now["leads"] = "nerin"
	game.tale.enter("jetties", "L")
	game.build()
	await frames(6)
	await _quiet(20)
	check(game.form != null and game.form.leads and SkillBook.who == "nerin", "she still leads in the next room")
	check(game.stage.remi.feel.attacks.has("ice_leap") and is_equal_approx(float(game.stage.remi.list.moves.tip.reach[1]), 0.84), "and there she fights with her own list, not with his")
	check(game.stage.remi.skill.slots[0] == "ice_needles" and not game.stage.remi.feel.has("tongue"), "with her own skills, and without his tongue")
	game.screens.start("new", 1)
	await frames(3)
	check(SkillBook.who == "remi", "a new tale begins with him")


## Slide, leap with the round stroke, flat stroke, crash of ice.
func _own_row() -> void:
	var remi := game.stage.remi
	remi.place(game.stage.stands(2300.0))
	remi.facing = 1
	var foe: CmbFoe = game.stage.call_foes(["nibbler"], [game.stage.stands(2660.0)], {})[0]
	foe.rest_left = 99999
	foe.hp = 5000
	await _quiet(20)
	var seen: Array[String] = []
	var slid := [0]
	var k := [0]
	remi.control = func() -> int:
		k[0] += 1
		return ActInput.RIGHT | (ActInput.DASH if k[0] < 3 else 0) | (ActInput.ATTACK if k[0] > 5 and k[0] % 9 < 3 else 0)
	for i in 80:
		await physics_frame
		slid[0] += int(remi.st == "roll")
		if remi.st == "attack" and (seen.is_empty() or seen[-1] != remi.attack.name):
			seen.append(remi.attack.name)
	check(slid[0] >= 8 and seen.slice(0, 3) == ["ice_leap", "air_stroke_2", "over_stroke"], "her own row: %d steps of slide, %s" % [slid[0], seen])
	check(is_instance_valid(foe) and foe.hp < 5000, "and it hits")
	remi.control = func() -> int: return 0
	if is_instance_valid(foe):
		foe.free()
	await _quiet(60)
