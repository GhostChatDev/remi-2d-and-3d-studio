extends TestKit
## Every warden in its own hall: each pattern warns before anything hurts, the right skill breaks it open, the last move comes under a third.

var stage: BlaStage
var bits: int = 0


func hall(id: String) -> BlaBoss:
	if stage != null:
		stage.free()
	stage = BlaStage.make(id, BlaFeel.SKILLS, 0)
	stage.hero.control = func() -> int: return bits
	root.add_child(stage)
	stage.hero.place(Vector2(stage.hall.position.x + 70, stage.hall.end.y))
	stage.hero.god = true
	for i in 30:
		if stage.boss == null:
			await physics_frame
	return stage.boss


func run() -> void:
	for id: String in BlaStages.ALL:
		await _patterns(id)
		await _weak(id)
	await _falls()


func _patterns(id: String) -> void:
	var b := await hall(id)
	check(b != null and b.st == "sleep", "%s waits in the hall until the names are shown" % id)
	b.start()
	var seen: Dictionary = {}
	var order: Array[String] = []
	var early := 0
	var warned := 0
	var ring := 0
	stage.hero.was_hurt.connect(func(_d: int) -> void: ring += 1)
	var last := ""
	for i in 7000:
		if i in [1600, 3200]:
			b.hp = int(b.data.hp * (0.6 if i == 1600 else 0.3))
			b.take({"damage": 1, "name": "test", "dir": 1, "from": stage.hero})
		stage.hero.hurt.safe = 0
		bits = ActInput.RIGHT if (i / 70) % 2 == 0 else ActInput.LEFT
		if b.st == "warn":
			warned += 1
		if b.st == "attack" and last != "attack":
			var name_: String = b.data.patterns.find_key(b.pattern) if b.data.patterns.find_key(b.pattern) != null else b.pattern.type
			seen[b.pattern.type] = true
			order.append(b.pattern.type)
			if warned < int(b.pattern.warn) - 1:
				early += 1
				print("  %s came after %d steps of %d" % [name_, warned, b.pattern.warn])
		if b.st not in ["warn", "attack"]:
			warned = 0
		last = b.st
		await physics_frame
	var all: Array = b.data.patterns.values().map(func(p: Dictionary) -> String: return p.type)
	check(all.all(func(t: String) -> bool: return seen.has(t)), "%s shows all its %d patterns in a fight: %s" % [b.data.name, all.size(), seen.keys()])
	check(early == 0, "%s warns before every one of %d attacks" % [b.data.name, order.size()])
	var stays := Rect2(stage.hall).grow(4).has_point(b.middle())
	check(stays, "%s stays in the hall" % b.data.name)


func _weak(id: String) -> void:
	var b := await hall(id)
	if b.data.weak == "":
		return
	b.start()
	bits = 0
	for i in 60:
		await physics_frame
	var opened: Array[int] = [0]
	b.broken_open.connect(func() -> void: opened[0] += 1)
	while b.st != "move":
		await physics_frame
	var hp := b.hp
	b.take({"damage": 4, "name": "slash_1", "dir": 1, "from": stage.hero})
	var plain := hp - b.hp
	hp = b.hp
	b.take({"damage": 4, "name": b.data.weak, "dir": 1, "from": stage.hero})
	check(hp - b.hp == plain * 2 and opened[0] == 1 and b.st == "dizzy", "%s: '%s' counts double (%d to %d) and breaks it open" % [b.data.name, b.data.weak, hp - b.hp, plain])
	for i in 80:
		await physics_frame
	b.take({"damage": 4, "name": b.data.weak, "dir": 1, "from": stage.hero})
	check(opened[0] == 1, "%s: but not again at once" % b.data.name)


func _falls() -> void:
	var b := await hall("garden")
	b.start()
	var fell: Array[int] = [0]
	stage.boss_fell.connect(func(_b: BlaBoss) -> void: fell[0] += 1)
	for i in 100:
		await physics_frame
	b.hp = 1
	b.take({"damage": 5, "name": "slash_3", "dir": 1, "from": stage.hero})
	for i in 200:
		await physics_frame
	check(fell[0] == 1 and stage.hero.st != "dead", "a warden falls once, and she can not be hurt after that")
	stage.hero.god = false
	stage.again()
	for i in 5:
		await physics_frame
	check(stage.boss == null and not stage.hall_on, "starting again clears the hall")
