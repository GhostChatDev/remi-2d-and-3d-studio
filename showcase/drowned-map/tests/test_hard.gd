extends TestKit
## Five difficulties: three are open, the fourth and fifth are won. Higher ones have tougher and more foes.

var game: MapGame


func run() -> void:
	MapKeys.file = "user://test_hard_keys.cfg"
	MapSettings.file = "user://test_hard.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_hard_"
	await frames(3)
	await _new_game(5)
	check(MapHard.of(game.tale) == 3, "five is not open yet, so he gets three: %d" % MapHard.of(game.tale))
	await _new_game(2)
	check(MapHard.of(game.tale) == 2, "a lower one may be chosen")
	await _new_game(3)
	_more_of_them()
	await _tougher()
	await _duel_blows()
	_opening()
	await _the_sheet()
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


func _new_game(chosen: int) -> void:
	MapHard.pending = chosen
	game.screens.start("new", 1)
	await frames(3)
	while game.screens.top != null:
		game.screens.close()
	game.whisper.hush()
	await frames(3)


func _more_of_them() -> void:
	var t := game.tale
	var wave := ["nibbler", "nibbler_small", "nibbler_long", "nibbler", "nibbler_small"]
	var counts: Array = []
	for n in range(1, 6):
		t.now["hard"] = n
		counts.append(MapHard.more(wave, t).size())
	check(counts[0] == 5 and counts[1] == 5 and counts[2] == 5 and counts[3] > 5 and counts[4] > counts[3], "more come on four and five: %s" % [counts])
	t.now["hard"] = 5
	var great := MapHard.more(["rusthull"], t)
	check(great.count("rusthull") == 1 and great.size() > 1, "a bodyguard is never copied: %s" % [great])
	t.now["hard"] = 3


func _tougher() -> void:
	var t := game.tale
	var base := int(MapFoe.book().kinds.nibbler.health)
	var seen: Array = []
	for n: int in [1, 3, 5]:
		t.now["hard"] = n
		var f := MapFoe.put(game.stage.scene, "nibbler", game.stage.stands(1500.0))
		MapHard.welcomes(f, t)
		seen.append(f.hp)
		f.queue_free()
		await frames(2)
	check(seen[1] == base and seen[0] < base and seen[2] > base, "the same nibbler is weaker on one and stronger on five: %s" % [seen])
	t.now["hard"] = 3
	t.now["fell_in_" + str(t.now.room)] = 2
	check(MapHard.helps(t) == 1.0, "two falls in a room change nothing")
	t.now["fell_in_" + str(t.now.room)] = 5
	check(MapHard.helps(t) < 0.7, "after more the foes there bite less: %.2f" % MapHard.helps(t))
	t.now["hard"] = 4
	check(MapHard.helps(t) == 1.0, "not on the hard ones")
	t.now["hard"] = 3
	t.now["fell_in_" + str(t.now.room)] = 0


## A duelist's blow is as hard as was chosen too.
func _duel_blows() -> void:
	var t := game.tale
	var lost: Array = []
	for n: int in [3, 5]:
		t.now["hard"] = n
		var p := DuelPartner.make(game.stage.scene, "bailiff", MapFoe.at_home("art/bailiff"), game.stage.stands(1500.0))
		p.foe.duel.stop = true
		p.foe.set_meta("bite", MapHard.bite(t))
		var remi := game.stage.remi
		remi.hp = 100
		remi.hurt.safe = 0
		await frames(2)
		remi.take({"name": "crash", "damage": 20, "dir": 1, "kind": "blow", "weight": ActWeight.HEAVY, "from": p.foe, "at": remi.middle()})
		lost.append(100 - remi.hp)
		p.foe.queue_free()
		await frames(150)                                  # up again, and whole, before the next one
		remi.place(game.stage.stands(1100.0))
		await frames(20)
	check(lost[1] > lost[0] and lost[0] > 0, "a duelist hits harder on five: %s" % [lost])
	t.now["hard"] = 3


func _opening() -> void:
	var t := game.tale
	MapSettings.now["opened"] = 3
	t.now["hard"] = 2
	check(not MapHard.finished(t) and MapHard.opened() == 3, "winning on two opens nothing")
	t.now["hard"] = 3
	check(MapHard.finished(t) and MapHard.opened() == 4, "winning on three opens four")
	check(not MapHard.finished(t), "once")
	t.now["hard"] = 4
	check(MapHard.finished(t) and MapHard.opened() == 5, "winning on four opens five")
	MapSettings.now = MapSettings.USUAL.duplicate()
	MapSettings.read()
	check(MapHard.opened() == 5, "and that is kept")
	MapSettings.now["opened"] = 3
	MapSettings.save()


func _the_sheet() -> void:
	game.screens.open("title")
	await frames(3)
	var title := game.screens.top as MapTitle
	title._to("hard")
	await frames(3)
	var rows: Array = title.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.name.begins_with("hard_") or str(b.get_meta("id", "")).begins_with("hard_"))
	check(rows.size() == 5, "five to choose from: %d" % rows.size())
	check(rows.filter(func(b: Button) -> bool: return b.disabled).size() == 2, "two of them are locked")
	while game.screens.top != null:
		game.screens.close()
