extends TestKit
## While a hit stops the time, everyone looks at one picture for up to 16 steps. It must be the contact: the blade at the
## foe, the foe already hit. Not a blade overhead, and not the stance of the step before.


func run() -> void:
	_test_phases()
	await frames(2)
	await _test_held()
	await _test_foe()


## The first active step is the contact, t 0. No step before it shows it.
func _test_phases() -> void:
	var bad: Array[String] = []
	for startup in range(1, 13):
		for active in range(1, 9):
			var a := ActAttack.from({"name": "x", "startup": startup, "active": active, "recovery": 9})
			var last := -1.0
			for step in a.length():
				var p := a.phase_at(step)
				var u: float = {"startup": 0.0, "active": 1.0, "recovery": 2.0}[p.phase] + p.t
				if u <= last or p.t < 0.0 or p.t > 1.0 or (p.phase == "startup" and p.t > 0.96) or (step == startup and (p.phase != "active" or p.t != 0.0)):
					bad.append("%d / %d step %d: %s %.2f" % [startup, active, step, p.phase, p.t])
				last = u
	check(bad.is_empty(), "the active part starts at t 0 with the contact, every step a little later: %d wrong %s" % [bad.size(), bad.slice(0, 4)])


## Each blow of the presets, thrown at a block: where the placeholder's blade is while the time stands still.
func _test_held() -> void:
	for preset in ActFeel.names():
		var feel := ActFeel.preset(preset)
		for name: String in feel.attacks:
			var a: ActAttack = feel.attacks[name]
			if not ActDoll.MOVES.has(a.clip) or a.slam > 0.0 or a.box.size == Vector2i.ZERO:
				continue
			ActStep.reset()
			var hero := ActHero.new()
			root.add_child(hero)
			hero.set_feel(feel)
			hero.control = func() -> int: return 0
			hero.place(Vector2(100, 100))
			var place := ActAttack.turned(a.box, Vector2(100, 100), 1)
			var foe := ActBody.new()
			root.add_child(foe)
			foe.place(Vector2(place.end.x + 200, 100))
			var got: Array[Dictionary] = []
			var hurt := ActBox.make(foe, ActBox.FOE, func(_hit: Dictionary) -> String:
				got.append(hero.state())
				return "hit")
			foe.add_child(hurt)
			hero.start_attack(name)
			foe.position = Vector2(clampi(place.end.x - 4, 110, 126), hero.position.y)
			var seen: Array[Dictionary] = []
			for i in 40:
				await physics_frame
				if ActStep.left() > 0 and hero.attack != null:
					seen.append(hero.state())
			var ok := seen.size() >= 1 and seen.all(func(s: Dictionary) -> bool: return s.phase == "active" and s.t == 0.0)
			check(ok, "%s %s: %d steps held at the contact %s" % [preset, name, seen.size(), "" if ok or seen.is_empty() else str([seen[0].phase, seen[0].t])])
			if ok and a.clip != "jab_r":
				var tip: Vector2 = ActDoll.tip(seen[0], hero.size)
				check(tip.x > hero.size.x * 0.5 + 8.0 and tip.y < -4.0 and tip.y > -hero.size.y * 1.1, "%s %s: and the blade is at the foe in front of him: %s" % [preset, name, tip.round()])
			hero.free()
			foe.free()
			await frames(1)
	ActStep.reset()


## A foe that is hit after it has moved in this step shows it now, not when the time goes on.
func _test_foe() -> void:
	var foe := ActFoe.new()
	root.add_child(foe)
	foe.place(Vector2(50, 100))
	await frames(5)
	var drawn := [""]
	foe.draw.connect(func() -> void: drawn[0] = foe.st)
	ActStep.freeze(12)
	await frames(3)
	foe.take({"damage": 1, "dir": 1, "stun": 14, "weight": "mid"})
	for i in 6:
		await process_frame
	check(foe.st == "stun" and foe.t == 0 and drawn[0] == "stun", "a foe is drawn as hit while the time stands still ('%s')" % drawn[0])
	foe.free()
	ActStep.reset()
