extends TestKit
## Reed Village treated badly: screens opened in the middle of a fight, held buttons, a fall while a screen is open, a tap in the air, a stone beside foes.

var game: VillageGame


func run() -> void:
	game = (load("res://games/reed_village/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.tale.slots.folder = "user://test_village_odd_"
	await frames(4)
	game.screens.start("new", 1)
	await frames(10)
	await _tap_in_the_air()
	await _comes_from()
	await _stone()
	await _in_a_fight()
	await _fall()
	game.free()
	await frames(2)
	MonSave.remove("user://test_village_odd_reed_village_1.save")


func _at(room: String, letter: String) -> void:
	game.tale.enter(room, letter)
	game.build()
	await frames(20)


## The words for the button are a button, too: it asks the same as the button does.
func _tap_in_the_air() -> void:
	await _at("street", "D")
	game.s.hero.velocity.y = -900
	game.s.hero.position.y -= 80
	await frames(3)
	check(not game.s.hero.on_floor and game.screens.hud._offer.visible, "in the air beside Dorrit the words are there")
	game.screens.hud._offer.pressed.emit()
	await frames(2)
	check(not game.screens.is_open(), "but a tap on them does nothing yet")
	await frames(70)
	game.screens.hud._offer.pressed.emit()
	await frames(2)
	check(game.screens.top is TalTalkBox, "on the ground it does")
	game.screens.close()
	await frames(4)


## Who wakes or loads at a stone has a moment of peace.
func _stone() -> void:
	for room: String in game.tale.book.rooms:
		for letter: String in game.tale.book.rooms[room].stones:
			await _at(room, letter)
			await frames(30)
			check(not game.is_fighting(), "nobody comes while she stands at the stone %s.%s" % [room, letter])


func _in_a_fight() -> void:
	await _at("reeds", "1")
	await frames(30)
	check(game.is_fighting(), "in the reeds they come")
	game.s.hero.hurt.safe = 100000
	game.s.hero.spin.meter = 10.0
	game.s.hero.spark_kind = game.s.hero.sparks_known[-1]
	game.screens.open("bag")
	await frames(20)
	game.screens.close()
	check(game.s.hero.spin.meter < 12.0, "a look into the bag does not fill the spin: %.0f" % game.s.hero.spin.meter)
	check(game.s.hero.spark_kind == game.s.hero.sparks_known[-1], "and the sparks stay those she chose")
	var before := _first_blow()
	game.tale.now.free = 5
	for i in 5:
		game.tale.levels.spend("attack")
	game.screens.open("level")
	await frames(2)
	game.screens.close()
	check(_first_blow() > before and game.s.hero.spin.meter < 12.0, "points for Attack count at once: %d, then %d" % [before, _first_blow()])
	Input.action_press("act_jump")
	game.screens.open("bag")
	await frames(10)
	game.screens.close()
	await frames(6)
	check(game.s.hero.on_floor, "a button held through a screen is no jump")
	Input.action_release("act_jump")


func _first_blow() -> int:
	return int(game.s.hero.list.data.moves.values()[0].damage)


func _fall() -> void:
	game.tale.now.health = 5
	game.s.hero.hurt.safe = 0
	game.s.hero.take({"damage": 9999, "kind": "blow"})
	await frames(3)
	game.tale.ask_for("talk", "nets_button")
	for f in game.s.crowd.alive():
		f.take({"damage": 9999, "kind": "blow"})                 # the last of them falls with her
	game.screens.open("bag")
	await frames(5)
	game.screens.close()
	await frames(50)
	check(game.s.hero.st == "dead" and game.s.hero.hp <= 0, "a screen does not wake her")
	check(not game.screens.is_open(), "and nobody talks to her while she lies there")
	await frames(VillageGame.LIES + 60)
	check(game.s.hero.st != "dead" and game.s.hero.hp == game.tale.most_health(), "she wakes whole")
	check(game.screens.top is TalTalkBox, "and hears then what waited")
	game.screens.close()


## Foes come in from outside of the picture and stand on the ground, wherever she is in whatever room.
func _comes_from() -> void:
	for spot: Array in [["reeds", "1"], ["reeds", "2"], ["old_ferry", "1"]]:
		game.tale.enter(spot[0], spot[1])
		game.build()
		await frames(4)
		var x := game.s.hero.position.x
		var wide: float = game.s.map.cols * VillageGame.TILE
		var middle := clampf(x, 960.0, wide - 960.0)
		var foes := game.s.crowd.alive()
		var seen := foes.filter(func(f: CmbFoe) -> bool: return absf(f.position.x - middle) < 960.0)
		var stuck := foes.filter(func(f: CmbFoe) -> bool: return game.s.map.kind(int(f.position.x / 64), int((f.position.y - 5.0) / 64)) == ActMap.SOLID)
		check(not foes.is_empty() and stuck.is_empty() and (seen.is_empty() or wide < 2400.0), "%s.%s: %d foes, %d of them in sight at once" % [spot[0], spot[1], foes.size(), seen.size()])
