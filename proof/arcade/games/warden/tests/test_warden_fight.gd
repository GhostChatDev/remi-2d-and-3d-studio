extends WarRing
## The fight as rules: chain, buffer, sticky reach, roll, parry window, shield, opening, tokens, bolts, the falling body.


func run() -> void:
	await make_ring()
	await _chain()
	await _roll_and_parry()
	await _shield()
	await _group()
	await _shots()
	await _fall()
	await _camera()


func _chain() -> void:
	var f: WarFoe = foe("tolman", Vector3(0, 100.05, -2.2))
	f.data = f.data.merged({"attacks": []}, true)
	var clips: Array = []
	var watch := func() -> void:
		if hero.st == "attack" and (clips.is_empty() or clips[-1] != hero.attack.clip):
			clips.append(hero.attack.clip)
	for i in 3:
		await press("war_light", 2)
		await go(20, watch)
	await go(30, watch)
	check(clips == ["sword_1", "sword_2", "sword_up"], "three presses are three different blows: %s" % [clips])
	near(f.hp_most - f.hp, 12 + 12 + 20, 0, "the chain does its damage")
	# one press while another blow still swings: kept and given
	await clear()
	await press("war_light", 2)
	await go(6)
	await press("war_light", 2)
	await go(16)
	check(hero.attack.clip == "sword_2" and hero.st == "attack", "a press during a blow is kept for the next")
	# a press during the hit pause is not lost
	await clear()
	ActStep.freeze(12)
	await go(2)
	await press("war_heavy", 2)
	await go(14)
	check(hero.attack.clip == "sword_3" and hero.st == "attack", "a press while the world stands still counts")
	# sticky: from 3.2 m away and 30 degrees off the first blow still lands
	await clear()
	f = foe("drowned", Vector3(1.7, 100.05, -2.6), false)
	f.data = f.data.merged({"sight": 0.0}, true)
	hero.yaw = 0.0
	await press("war_light", 2)
	await go(16)
	check(f.hp < f.hp_most, "the blade turns and steps to a foe a little too far away")
	check(hero.flat_to(f.global_position).length() > hero.radius + f.radius, "but never into him")
	# stamina: it runs out and comes back
	await clear()
	for i in 20:
		await press("war_heavy", 2)
		await go(34)
	check(count("tired") >= 1, "heavy blows without a rest use up the breath")
	await go(160)
	check(hero.stamina > 95.0, "it is back after a rest")


func _roll_and_parry() -> void:
	var hits: Dictionary = {}
	var cut: Dictionary = WarData.FOES.drowned.attacks[0]
	var blow: Dictionary = cut.merged({"way": Vector3(0, 0, 1)})
	# every step of the roll gets a blow
	var open: Array[int] = []
	for n in 24:
		await clear()
		await press("war_roll", 1)
		await go(n)
		var how: String = hero.take(blow)
		if how == "missed":
			open.append(n)
		hits[n] = how
	check(open.size() >= 12 and open.size() <= 15, "%d steps of the roll are without harm" % open.size())
	check(hits[20] == "hit", "the end of the roll is not")
	var good: int = 0
	for n in 20:
		await clear()
		await press("war_parry", 1)
		await go(n)
		good += 1 if hero.take(blow) == "parry" else 0
	near(good, WarData.HERO.parry_to - WarData.HERO.parry_from + 1, 1, "steps in which a parry works")
	await clear()
	await press("war_parry", 1)
	await go(6)
	check(hero.take(blow.merged({"way": Vector3(0, 0, -1)}, true)) == "hit", "a parry does not cover the back")
	# a real foe, a real parry, and the opening hurts more
	await clear()
	var f: WarFoe = foe("drowned", Vector3(0, 100.05, -2.0))
	make_strike(f, cut)
	while f.t < int(cut.startup) - 4:
		await go(1)
	await press("war_parry", 1)
	await go(24)
	check(f.st == "open" and hero.hp == hero.hp_most, "parried: the foe stands open and she is not hurt")
	var before: int = f.hp
	await press("war_light", 2)
	await go(16)
	near(before - f.hp, 12 * WarData.OPEN_FACTOR, 1, "a light blow into the opening")


func _shield() -> void:
	await clear()
	var f: WarFoe = foe("bulwark", Vector3(0, 100.05, -1.9))
	f.data = f.data.merged({"attacks": []}, true)
	await press("war_light", 2)
	await go(16)
	check(f.hp == f.hp_most and count("blocked") > 0, "a light blow stops at the shield")
	await go(40)
	await press("war_heavy", 2)
	await go(40)
	check(f.st == "open" and f.hp == f.hp_most, "a heavy one breaks the guard")
	await clear()
	f = foe("bulwark", Vector3(0, 100.05, -1.9))
	check(f.take({"damage": 12, "poise": 5, "knock": 1.0, "way": -f.ahead() * -1.0}) == "hit", "from behind there is no shield")


## Six at once: they take turns, they do not stand in each other, the hero is never struck by more than two.
func _group() -> void:
	await clear()
	for i in 6:
		var a: float = TAU * i / 6.0
		foe(["drowned", "reaver"][i % 2], Vector3(sin(a) * 6.0, 100.05, -cos(a) * 6.0))
	var close: Array = [INF, 0]
	var watch := func() -> void:
		hero.hp = hero.hp_most
		for f: WarActor in fight.foes:
			for o: WarActor in fight.foes:
				if f != o:
					close[0] = minf(close[0], f.global_position.distance_to(o.global_position))
	await go(900, watch)
	check(fight.most_seen <= WarData.TOKENS and fight.most_seen >= 1, "%d attack at the same time, never more than %d" % [fight.most_seen, WarData.TOKENS])
	check(count("swing_foe") >= 6, "and they do attack: %d blows in 15 s" % count("swing_foe"))
	check(close[0] > 0.5, "they keep apart: %.2f m at the closest" % close[0])
	var warned: int = count("warn")
	check(warned >= count("swing_foe") - 6, "%d blows were announced" % warned)


func _shots() -> void:
	await clear()
	var f: WarFoe = foe("witch", Vector3(0, 100.05, -8.0))
	f.data = f.data.merged({"attacks": []}, true)
	var blow: Dictionary = {"damage": 16, "knock": 5.0, "shake": 0.2, "freeze": 4, "by": f, "name": "x"}
	shots.bolt(Vector3(0, 101.2, -7.0), Vector3(0, 0, 1), hero, blow)
	await go(90)
	check(hero.hp < hero.hp_most, "a bolt hurts")
	await clear()
	f = foe("witch", Vector3(0, 100.05, -8.0))
	f.data = f.data.merged({"attacks": []}, true)
	blow.by = f
	shots.bolt(Vector3(0, 101.2, -7.0), Vector3(0, 0, 1), hero, blow)
	while shots.shots.size() > 0 and shots.shots[0].at.z < -1.5:
		await go(1)
	await press("war_parry", 1)
	await go(60)
	check(hero.hp == hero.hp_most and f.hp < f.hp_most, "a parried bolt flies home")
	# the ring of a slam: stay and be hurt, or jump
	for jumps: bool in [false, true]:
		await clear()
		if jumps:
			await press("war_jump", 9)
		shots.ring(Vector3(0, 100.0, -3.0), 5.0, {"damage": 20, "knock": 5.0, "shake": 0.2, "freeze": 4})
		await go(30)
		check((hero.hp == hero.hp_most) == jumps, "the ring on the ground: %s" % ("jumped over" if jumps else "it hurts"))


func _fall() -> void:
	await clear()
	var f: WarFoe = foe("drowned", Vector3(0, 100.05, -2.0))
	await go(2)
	var doll: WarRagdoll = WarRagdoll.make(f.body, Vector3(0, 2.4, -5.0), world)
	var from: Vector3 = doll.middle()
	fight.foes.clear()
	f.queue_free()
	for i in 170:
		await go(1)
		doll.step()
	check(doll.middle().distance_to(from) > 0.8, "the fallen flies back: %.1f m" % doll.middle().distance_to(from))
	check(doll.middle().y > 100.0 and doll.middle().y < 100.7, "and lies on the floor, not in it: %.2f m" % (doll.middle().y - 100.0))
	doll.queue_free()


## The camera turns all the way round in a narrow corner and never looks out of a wall.
func _camera() -> void:
	await clear()
	block(Vector3(28, 102, -1.2), Vector3(8, 4, 0.6))
	block(Vector3(29.4, 102, 2), Vector3(0.6, 4, 8))
	block(Vector3(28, 103.4, 2), Vector3(8, 0.5, 8))
	hero.global_position = Vector3(28.4, 100.05, -0.3)
	var camera := WarCamera.new()
	world.add_child(camera)
	await go(3)
	camera.jump_to(hero)
	var bad: int = 0
	var longest: float = 0.0
	for i in 240:
		camera.feed(Vector2(20, sin(i * 0.1) * 12.0))
		camera.step(hero, Vector2.ZERO)
		await go(1)
		bad += 1 if camera.buried() else 0
		longest = maxf(longest, camera.far)
	check(bad == 0, "in a corner the camera was in a wall in %d of 240 pictures" % bad)
	check(longest > 2.0, "and still goes out where there is room: %.1f m" % longest)
	camera.queue_free()
	# a crate as high as her chest between her and the eye, and she kneels: the arm rises or comes in until she is seen again
	hero.global_position = Vector3(20, 100.05, -28)
	block(Vector3(20, 100.75, -26.4), Vector3(9, 1.5, 0.8))
	var over := WarCamera.new()
	world.add_child(over)
	hero.yaw = 0.0
	over.jump_to(hero)
	over.pitch = deg_to_rad(-9.0)
	var blind: int = 0
	var first: int = 0
	for i in 90:
		hero.show_pose("war_kneel", "loop", 0.5)
		over.step(hero, Vector2.ZERO)
		await go(1)
		first += int(i < 4 and over.hides(hero))
		blind += int(i > 24 and over.hides(hero))
	check(first > 0 and blind == 0, "behind a crate she is lost for a moment only (%d steps later than 24)" % blind)
