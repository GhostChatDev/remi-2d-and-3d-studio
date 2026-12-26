extends TestKit
## The castle while somebody plays it and turns dials beside it: what he has found is still his, the seat where he wakes, the coins, the map and the time too,
## also after a fall and in the pause menu; and what somebody takes out of the castle he has no longer. Run by tests/godot.js.

const Choices := preload("res://remi/choices.gd")

var game: RemiBridge
var limits := Choices.new()
var castle: Dictionary


func run() -> void:
	game = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames(10)
	castle = limits.clean({"kind": "castle"})
	await _fresh()
	var room := game.room as GameCastle
	check(room != null and room.camera.rooms.size() > 6 and room.hero is GameClimber, "the castle stands there, with %d rooms" % room.camera.rooms.size())
	await _found()
	await _playing()
	await _paused()
	await _fallen()
	await _less()
	await _anew()
	game.queue_free()


func _choose(more: Dictionary) -> void:
	castle = limits.clean(castle.merged(more, true))
	game.hear(JSON.stringify({"do": "choose", "choices": castle}))
	await frames(6)


func _dial(what: String, n: int) -> void:
	await _choose({"halls": castle.halls.merged({what: n}, true)})


func _fresh() -> void:
	game.hear(JSON.stringify({"do": "choose", "choices": castle}))
	game.hear('{"do": "title"}')
	game.hear('{"do": "play"}')
	game.hear('{"do": "again"}')
	await frames(6)
	(game.room as GameCastle).hero.control = func() -> int: return 0


func _knows() -> Dictionary:
	var room := game.room as GameCastle
	return {"skills": (room.hero as GameClimber).skills.duplicate(), "seat": room.seat, "coins": room.coins.has(), "rooms": room.seen.size()}


## He touches the wings, sits, takes a coin: the page hears of the first two.
func _found() -> void:
	var room := game.room as GameCastle
	game.said.clear()
	room.hero.place(room.lies.j)
	await frames(40)
	room.hero.place(room.coins.lie[0] + Vector2(0, 12))
	await frames(6)
	room.hero.place(room.seats[1])
	await frames(40)
	check(game.said.any(func(w: Dictionary) -> bool: return w.e == "skill" and w.sign == "j") and game.said.any(func(w: Dictionary) -> bool: return w.e == "seat"), "the page hears that he has found wings, and a seat")
	var now := _knows()
	check(now.skills == ["j"] and now.seat == 1 and now.coins >= 1 and now.rooms >= 2, "he has wings, a seat, a coin and has seen rooms: %s" % now)


func _playing() -> void:
	var before := _knows()
	var clock := game.clock
	for i in 8:                                      # a slider that is pulled
		await _dial("foes", 10 + i * 5)
	check(game.mode == GameMain.Mode.PLAY and _knows() == before, "eight dials while he plays, and all of it is still his: %s" % [_knows()])
	check(game.clock >= clock and game.clock < clock + 200, "and the time goes on as before: %d, then %d steps" % [clock, game.clock])
	check(is_equal_approx(GameHalls.TIMES.foes, limits.times(castle.halls, limits.all.games.castle.halls).foes) and game.room.foes.all(func(f: GameFoe) -> bool: return f.data.hp <= GameData.FOE.hp), "and the foes have the new health")


func _paused() -> void:
	var before := _knows()
	await tap("game_pause")
	check(game.mode == GameMain.Mode.PAUSE, "he pauses")
	await _dial("wings", 60)
	await _dial("wings", 70)
	game.hear('{"do": "play"}')
	await frames(6)
	check(_knows() == before, "two dials in the pause menu, and all of it is still his: %s" % [_knows()])


func _fallen() -> void:
	var before := _knows()
	var clock := game.clock
	game.room.hero.control = func() -> int: return 0
	game.room.hero.take({"damage": 9999, "dir": 1})
	for i in 200:
		await frames(1)
		if game.mode == GameMain.Mode.LOST:
			break
	check(game.mode == GameMain.Mode.LOST, "he falls")
	for n: int in [40, 50, 60]:
		await _dial("harm", n)
	game.hear('{"do": "play"}')
	await frames(20)
	var room := game.room as GameCastle
	check(_knows() == before and room.hero.position.distance_to(room.seats[1]) < 6.0, "three dials after a fall, then he wakes on his seat with all he had: %s" % [_knows()])
	check(game.clock >= clock and game.clock < clock + 400, "and with his time: %d, then %d steps" % [clock, game.clock])


## Without wings in the castle nobody has wings. The seat goes, and he begins at the door.
func _less() -> void:
	await _choose({"room": castle.room.map(func(line: String) -> String: return line.replace("j", "."))})
	check(_knows().skills.is_empty() and not game.room.hero.feel.has("air_jump"), "the wings are taken out of the castle, and he has none")
	await _choose({"room": castle.room.map(func(line: String) -> String: return line.replace("s", "."))})
	check(_knows().seat == -1, "and without seats he has no seat")


func _anew() -> void:
	castle = limits.clean({"kind": "castle"})
	await _fresh()
	(game.room.hero as GameClimber).learn("k")
	game.hear('{"do": "again"}')
	await frames(6)
	check(_knows().skills.is_empty(), "the round arrow begins from the door, without skills")
	(game.room.hero as GameClimber).learn("k")
	await _choose({"room": limits.all.games.castle.starts.towers.game.room})
	check(_knows().skills.is_empty(), "and another castle begins from its own")
