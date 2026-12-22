extends BlaHall
## Brasko and Ilvane in their halls; which skill breaks which warden open; how one falls. The other two: test_blade_wardens_two.gd.


func run() -> void:
	for id: String in BlaStages.ALL:
		await _weak(id)
	await _falls()
	for id: String in ["foundry", "spires"]:
		await patterns(id)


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
