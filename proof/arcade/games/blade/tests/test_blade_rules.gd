extends TestKit
## Rules without a world: marks, style, saving, stages, trials, talks, and what every warden must have.


func run() -> void:
	_marks()
	_style()
	_save()
	_stages()
	_wardens()
	_feel()
	_words()


func _marks() -> void:
	var r := BlaRank.new()
	r.style = 9000
	var best := r.result(200.0, 210.0, 30, 30, 0)
	check(best.all == 100 and best.letter == "S", "a clean fast run is an S with 100 points: %s" % best)
	check(r.result(420.0, 210.0, 30, 30, 0).time == 0, "twice the time is worth nothing")
	r.was_hurt(20)
	var half := r.result(200.0, 210.0, 15, 30, 1)
	check(half.damage == 5 and half.foes == 13, "20 damage and one fall leave 5 of 25, half of the foes 13: %s" % half)
	check(BlaRank.better("A", "B") == "A" and BlaRank.better("", "C") == "C", "S A B C D in this order")
	check(BlaRank.clock(125.5) == "2:05.50", "times are written as 2:05.50")


func _style() -> void:
	var same := BlaRank.new()
	var mixed := BlaRank.new()
	for i in 6:
		same.hit("slash_1", false)
		mixed.hit(["slash_1", "rise", "air_slash", "gale", "anvil", "rush"][i], i > 1)
	check(mixed.style > same.style * 1.6, "changing blows is worth more than one blow again and again: %d to %d" % [mixed.style, same.style])
	check(mixed.hits == 6, "six hits in the counter")
	for i in BlaRank.GAP - 1:
		mixed.step()
	check(mixed.hits == 6, "the counter holds for %d steps" % (BlaRank.GAP - 1))
	mixed.step()
	check(mixed.hits == 0 and mixed.best_hits == 6, "then it falls to 0, the best stays")
	same.was_hurt(2)
	check(same.hits == 0, "being hurt breaks the counter")


func _save() -> void:
	BlaSave.path = "user://blade_test_rules.json"
	var s := BlaSave.new()
	check(s.add("skills", "anvil") and not s.add("skills", "anvil"), "a skill is won once")
	check(s.result("foundry", "B", 200.0), "a first result is a new best")
	check(not s.result("foundry", "C", 250.0), "a worse one is not")
	check(s.result("foundry", "C", 150.0) and s.data.best.foundry == {"letter": "B", "time": 150.0}, "the better letter and the better time are kept apart")
	s.write()
	var again := BlaSave.open()
	check(again.data.skills == ["anvil"] and again.data.best.foundry.time == 150.0, "all of it comes back from the disk")
	again.new_journey()
	check(again.skills().is_empty() and again.data.best.has("foundry"), "a new journey forgets skills, not best results")
	var f := FileAccess.open(BlaSave.path, FileAccess.WRITE)
	f.store_string("{\"skills\": 5, \"music\": ")
	f.close()
	check(BlaSave.open().data.skills == [], "a broken file is an empty journey, no crash")
	f = FileAccess.open(BlaSave.path, FileAccess.WRITE)
	f.store_string("{\"skills\": 5, \"music\": 0.3}")
	f.close()
	check(BlaSave.open().data.skills == [] and BlaSave.open().data.music == 0.3, "a value of the wrong kind is left out, the others stay")


func _stages() -> void:
	for id: String in BlaStages.ALL:
		var wrong := BlaStages.problems(id)
		check(wrong.is_empty(), "%s has all it needs %s" % [id, wrong])
		var s := BlaStage.make(id, [], 0)
		check(s.map.movers.size() <= (BlaStages.ALL[id].ways as Array).size(), "%s: every moving platform knows its way" % id)
		root.add_child(s)            # its parts come into the tree with it, so they go with it too
		s.free()
	check(BlaTrials.problems().is_empty() and BlaTrials.ALL.size() == 10, "ten trials without a fault %s" % [BlaTrials.problems()])


func _wardens() -> void:
	BlaMoves.sign_in()
	var weak: Array = []
	var skills: Array = []
	for id: String in BlaBoss.ALL:
		var b: Dictionary = BlaBoss.ALL[id]
		check(b.patterns.size() >= 5, "%s knows %d patterns" % [id, b.patterns.size()])
		var shortest := 999
		for p: String in b.patterns:
			shortest = mini(shortest, b.patterns[p].warn)
			check(ActPattern.extra.has(b.patterns[p].type) or b.patterns[p].type in ["strike", "aimed", "fan", "ring", "lob", "beam", "blink"], "%s: the pattern %s exists" % [id, p])
		check(shortest >= 18, "%s: the shortest warning is %d steps" % [id, shortest])
		var last: Dictionary = b.phases[-1]
		check(last.from <= 0.34 and not b.phases.slice(0, -1).any(func(ph: Dictionary) -> bool: return last.order[0] in ph.order), "%s keeps a last move under a third of the health: %s" % [id, last.order[0]])
		if b.skill != "":
			weak.append(b.weak)
			skills.append(b.skill)
			check(b.weak != b.skill, "%s does not give the skill that beats it" % id)
	weak.sort()
	skills.sort()
	check(weak == skills and weak.size() == 3, "three skills, each good against one other warden")


func _feel() -> void:
	var bare := BlaFeel.make()
	check(not bare.has("anvil") and not bare.has("gale") and not bare.has("rush") and bare.has("rise"), "the three skills must be won, the rising cut is there")
	var full := BlaFeel.make(BlaFeel.SKILLS, 3)
	check(full.has("anvil") and full.has("gale") and full.has("rush"), "won skills are open")
	check(full.max_hp == BlaFeel.MAX_HP + 6, "three hidden lamps are 6 health more")
	for blow in BlaFeel.BLOWS:
		if blow.name in ["slash_1", "slash_2", "air_slash"]:
			check(blow.startup <= 2, "%s cuts after %d steps" % [blow.name, blow.startup])


func _words() -> void:
	var book := BlaTalk.book()
	for id: String in book:
		if id == "names":
			continue
		for line: Array in book[id]:
			check(book.names.has(line[0]) and BlaTalk.face(line[0]) != null, "%s: %s has a name and a face" % [id, line[0]])
			var rows := SprFont.wrap(line[1], 218).split("\n").size()
			if rows > 3:
				check(false, "%s: a line of %d rows does not fit: %s" % [id, rows, line[1]])
	for id: String in BlaStages.ALL:
		check(book.has(id + "_0") and book.has(id + "_1") and book.has(id + "_end"), "%s has its three talks" % id)
