extends CmbDuelBench
## One who duels: rows with a rhythm, wards off strokes and answers, three warnings with three answers, its balance, the final stroke, lamps; small foes too; one strikes at a time.


func run() -> void:
	_the_balance()
	await _the_row()
	await _no_blow_twice()
	await _wards()
	await _open_for_strokes()
	await _thrust()
	await _sweep()
	await _grab()
	await _its_balance()
	await _final()
	await _lamps()
	await _small()
	await _one_at_a_time()
	await _off_the_picture()
	await _room_for_blades()
	s.clear()


func _the_balance() -> void:
	var b := CmbBalance.make({"most": 50, "back": 30, "waits": 10, "low": 0.0})
	var told := [0]
	b.broken.connect(func() -> void: told[0] += 1)
	check(not b.add(20.0) and b.part() == 0.4, "it falls")
	for i in 10:
		b.step()
	check(b.now == 20.0, "for a while nothing comes back")
	for i in 20:
		b.step()
	near(b.now, 10.0, 0.6, "then half a unit a step")
	b.quiet = 99
	var before := b.now
	b.step(0.0)
	check(b.now == before, "who has no health left gets nothing back")
	check(not b.add(500.0, false) and b.now == 49.0, "it may leave the last bit")
	check(b.add(1.0) and told[0] == 1 and b.is_broken and not b.add(5.0) and told[0] == 1, "the last bit breaks it, and it says so once")
	b.mend(0.5)
	check(not b.is_broken and b.now == 25.0, "mended by half")


## Each blow lands in its step; between the two so many steps as the beat says.
func _the_row() -> void:
	await ring_yard()
	var f := one()
	s.hero.god = true
	var lands: Array[int] = []
	f.moved.connect(func(what: String, _how: Dictionary) -> void:
		if what == "swing":
			lands.append(f.duel.row.s))
	f.duel.begin(BOOK.duelists.one.rows[0])
	check(f.st == "warn" and f.duel.coming()["in"] == 30, "it winds up for 30 steps")
	for i in 80:
		await go([[0, 1]])
	check(lands == [30, 52], "the blows land at 30 and 52: %s" % [lands])
	check(heard.count("hurt") == 1, "who is hit has a moment of peace: %s" % [heard])
	CmbGuard.way = "story"
	f.duel.begin(BOOK.duelists.one.rows[0])
	check(f.duel.coming()["in"] > 38, "in the story way it gives more time: %d" % f.duel.coming()["in"])
	CmbGuard.way = "duel"


func _no_blow_twice() -> void:
	await ring_yard()
	var f := one()
	f.duel.begin(BOOK.duelists.one.rows[0])
	for i in 2:
		await until(f, 4)
		await go([[G, 2], [0, 14]])
	check(heard == ["repelled", "repelled"] and chains == [1, 2] and s.hero.hp == 100, "two blows, two repels, each counted once: %s %s" % [heard, chains])
	near(f.duel.balance.now, 32.0, 2.0, "each took from its balance")
	check(f.duel.flung, "after the last one its arm hangs wide")


func _wards() -> void:
	await ring_yard()
	var f := one(0.85)
	var bright := []
	f.warded.connect(func(_f: CmbFoe, _count: int, b: bool, _at: Vector2) -> void: bright.append(b))
	await go([[A, 2], [0, 12], [A, 2], [0, 8]])
	check(bright == [false, true], "it wards off two strokes, the second with a brighter clack: %s" % [bright])
	check(f.hp == 200 and f.duel.balance.now > 0.0, "that costs no health, only a little balance: %.1f" % f.duel.balance.now)
	for i in 12:
		if f.st == "warn":
			break
		await go([[0, 1]])
	check(f.st == "warn" and int(f.duel.coming()["in"]) >= 15, "and its answer comes at once, still long enough to be seen: %s" % [f.duel.coming().get("in")])
	await go([[G, 1]])
	check(s.hero.st == "guard", "he is ready for it in the very next step")


func _open_for_strokes() -> void:
	await ring_yard()
	var f := one(0.85)
	f.go("recover")
	f.pattern = {"type": "duel", "recover": 90, "warn": 20}
	await go([[A, 2], [0, 12], [A, 2], [0, 8]])
	check(f.hp < 200 and f.duel.balance.now >= 4.0, "while it stands open strokes land: health %d, balance %.1f" % [f.hp, f.duel.balance.now])
	f.take({"damage": 5000, "dir": 1, "weight": 2, "from": s.hero, "at": f.middle()})
	check(f.hp == 1 and f.st != "dead", "its health never ends it")
	var now := f.duel.balance.now
	f.st = "move"
	await go([[L, 60], [0, 60]])
	check(now - f.duel.balance.now < 6.0, "and with no health hardly any balance comes back: %.1f" % (now - f.duel.balance.now))


func _warn(what: String, far: float = 1.0) -> CmbFoe:
	await ring_yard()
	var f := one(far)
	var told := []
	f.danger_shown.connect(func(_f: CmbFoe, kind: String, steps: int) -> void: told.append([kind, steps]))
	f.duel.begin(ONE[what])
	check(told == [[what, 44]] and f.duel.danger == what, "the %s is announced: %s" % [what, told])
	return f


func _thrust() -> void:
	var f := await _warn("thrust")
	await until(f, 5)
	await go([[ROLL | R, 2], [0, 6]])
	check(heard == ["thrust"] and s.hero.st == "stand_on" and s.hero.hp == 100, "he steps into the thrust and stands on it: %s %s" % [heard, s.hero.st])
	check(f.duel.balance.now >= 30.0 and f.st == "stun", "that takes a great part of its balance: %.0f" % f.duel.balance.now)
	f = await _warn("thrust")
	await until(f, 5)
	await go([[ROLL | L, 2], [0, 12]])
	check(not "thrust" in heard, "rolling away from it is no answer")


func _sweep() -> void:
	var f := await _warn("sweep", 0.8)
	await until(f, 10)
	await go([[J, 6], [0, 6]])
	check(s.hero.hp == 100, "a leap goes over the sweep")
	await go([[J, 2], [0, 4]])
	check(heard == ["sweep"] and s.hero.vel.y < 0.0 and s.hero.air_jumps == 1, "jump again near its head: he kicks off it: %s" % [heard])
	check(f.duel.balance.now >= 30.0, "that takes a great part of its balance: %.0f" % f.duel.balance.now)
	f = await _warn("sweep", 0.8)
	await until(f, 4)
	await go([[G, 2], [0, 10]])
	check(heard == ["hurt"], "no guard helps against it: %s" % [heard])


func _grab() -> void:
	var f := await _warn("grab", 0.9)
	await until(f, 14)
	await go([[ROLL | L, 2], [L, 24]])
	check(s.hero.hp == 100 and f.duel.balance.now >= 20.0 and f.st == "stun", "who gets away makes it stumble: %.0f %s" % [f.duel.balance.now, f.st])
	f = await _warn("grab", 0.9)
	await until(f, 4)
	await go([[G, 2], [0, 10]])
	check("hurt" in heard, "a repel does not help against it")


func _its_balance() -> void:
	await ring_yard()
	var f := one()
	var told := [0]
	f.opened.connect(func(_f: CmbFoe) -> void: told[0] += 1)
	f.duel.balance.now = 50.0
	f.duel.begin(BOOK.duelists.one.rows[0])
	await until(f, 4)
	await go([[G, 2], [0, 20]])
	check(told[0] == 1 and f.is_open(), "the last bit is gone: it kneels")
	for i in 200:
		if f.st != "dizzy":
			break
		await go([[0, 1]])
	check(not f.is_open() and f.st == "move" and f.duel.balance.part() > 0.2 and f.duel.balance.part() <= 0.5, "nobody ended it: up again, half mended: %.2f" % f.duel.balance.part())
	f.duel.stop = true
	await go([[L, 160]])
	check(f.duel.balance.now < 10.0, "who runs away lets it recover: %.0f" % f.duel.balance.now)


func _kneeling(far: float = 1.2) -> CmbFoe:
	await ring_yard()
	var f := one(far)
	f.duel.balance.add(999.0)
	f.duel._breaks()
	await thaw()
	return f


func _final() -> void:
	var f := await _kneeling()
	var wishes := []
	s.hero.camera_wish.connect(func(what: String, _at: Vector2, steps: int) -> void: wishes.append([what, steps]))
	await go([[A, 1]])
	check(s.hero.st == "final_stroke" and wishes.size() == 1, "one stroke at who kneels is the final stroke; the camera is asked: %s" % [wishes])
	check(blow() == "miss", "nobody strikes into it")
	await go([[0, 16]])
	check("final" in heard and not ActStep.running(), "it lands, and the time stands still: %s" % [heard])
	check(f.st == "dead" and f.duel.lamps == 0, "its last lamp is out")
	await go([[0, 90]])
	check(s.hero.st == "stand", "and he stands there")
	f = await _kneeling(2.4)
	await go([[A, 2]])
	check(s.hero.st == "attack", "too far away it is only a stroke")


func _lamps() -> void:
	var f := await _kneeling()
	f.duel.lamps = 2
	var left := []
	f.lamp_out.connect(func(_f: CmbFoe, n: int) -> void: left.append(n))
	await go([[A, 1], [0, 60]])
	check(left == [1] and f.st != "dead" and f.hp == 200 and f.duel.balance.now == 0.0 and f.duel.part == 1, "one lamp out, the next one burns: %s" % [left])


## A small one: the first repel makes it reel, the second one kneel, one stroke ends it.
func _small() -> void:
	await ring_yard()
	var f := s.foe("grunt", at(0.8))
	check(f.balance == null and not f.state().has("balance"), "nothing to see before it is touched")
	f.go("attack")
	f.was_repelled({"weight": 2}, 1)
	check(f.st == "stun" and f.balance.part() > 0.4, "it reels: %.2f" % f.balance.part())
	f.was_repelled({"weight": 2}, 2)
	check(f.is_open(), "it kneels")
	await thaw()
	await go([[A, 1], [0, 40]])
	check(f.st == "dead" and "final" in heard, "and one stroke ends it")
	await ring_yard()
	f = s.foe("grunt", at(0.8))
	await go([[A, 2], [0, 9], [A, 2], [0, 20]])
	check(f.balance == null and f.hp == 64, "who never guards never sees a balance, and combos are as they were: %d" % f.hp)


## While the duel is on the small ones wait.
func _one_at_a_time() -> void:
	await ring_yard()
	s.hero.god = true
	var f := one()
	s.foe("grunt", at(-1.2))
	s.foe("grunt", at(-1.8))
	f.rest_left = 40
	var worst := 0
	var struck := 0
	for i in 900:
		await go([[0, 1]])
		var many := CmbFoe.all.filter(func(x: CmbFoe) -> bool: return x.st in ["attack"]).size()
		worst = maxi(worst, many)
		struck += int(f.st == "attack")
	check(worst <= 2 and struck > 0, "of a crowd 2 at most strike at a time: %d, and it had its turn" % worst)


func _off_the_picture() -> void:
	await ring_yard()
	var f := one(4.0)
	f.rest_left = 0
	s.camera = ActCamera.new()
	s.world.add_child(s.camera)
	s.camera.follow(s.hero)
	await go([[0, 2]])
	f.place(Vector2(ActWorld.view().end.x + 400, f.position.y))
	check(not f.on_picture(), "it stands outside of the picture")
	f.duel.begin(ONE.thrust)
	await go([[0, 1]])
	check(f.st == "move", "from there no blow comes")


## Two who fight never stand inside each other, in the open and with its back at a wall.
func _room_for_blades() -> void:
	for wall: bool in [false, true]:
		await ring_yard()
		var f := one(0.5)
		if wall:
			f.pushed(Vector2i(100000, 0))
			s.hero.place(f.position - Vector2(0.5 * s.tall, 0))
		await go([[0, 90]])
		check(f.duel.far() >= 0.9 and f.duel.far() < 1.6, "it makes room for blades%s: %.2f" % [", he does at a wall" if wall else "", f.duel.far()])
		for i in 8:
			await go([[A, 2], [0, 14]])
		check(f.duel.far() > 0.6, "also after eight strokes: %.2f" % f.duel.far())
