extends WarRing
## The last warden alone: three phases, each with other attacks, no harm between them, and an end.


func run() -> void:
	await make_ring()
	var b := foe("boss", Vector3(0, 100.05, -4.0)) as WarBoss
	b.centre = Vector3(0, 100, 0)
	hero.hp_most = 100000
	var seen: Array[Dictionary] = [{}, {}, {}]
	var turns: Array[int] = []
	b.phase_changed.connect(func(n: int) -> void: turns.append(n))
	var watch := func() -> void:
		hero.hp = hero.hp_most
		if b.st == "attack" and b.attack.has("id"):
			seen[b.phase][b.attack.id] = true
	for phase in 3:
		for i in 14:
			await go(120, watch)
			# now near, now far: some attacks are only for one of them
			if hero.st in ["free", "hurt"]:
				hero.global_position = Vector3(0, 100.05, 0) + Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * (3.0 if i % 2 == 0 else 9.0)
		var use: Array = WarData.BOSS.phases[phase].use
		check(seen[phase].size() >= use.size() - 1, "phase %d shows %s" % [phase + 1, seen[phase].keys()])
		if phase < 2:
			while b.st in ["change", "open"]:
				await go(1)
			b.hp = int(b.hp_most * float(WarData.BOSS.phases[phase + 1].from)) + 5
			b.take({"damage": 20, "poise": 1, "knock": 0.0, "way": Vector3.FORWARD})
			check(b.phase == phase + 1 and b.st == "change", "phase %d begins" % (phase + 2))
			check(b.take({"damage": 50, "poise": 1, "knock": 0.0, "way": Vector3.FORWARD}) == "missed", "nobody can hurt him meanwhile")
	check(turns == [1, 2], "each phase once")
	while b.st == "change":
		await go(1)
	b.hp = 10
	b.take({"damage": 50, "poise": 1, "knock": 0.0, "way": Vector3.FORWARD})
	check(b.dead() and count("fall") == 1, "and he can fall")
	near(float(WarData.BOSS.phases[2].pace), 0.82, 0.001, "his last phase warns shorter, but")
	var least: int = 999
	for id: String in WarData.BOSS.phases[2].use:
		least = mini(least, int(int(WarData.BOSS.attacks[id].startup) * float(WarData.BOSS.phases[2].pace)))
	check(least >= 24, "never under 24 steps: %d" % least)
