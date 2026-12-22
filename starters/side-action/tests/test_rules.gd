extends TestKit
## What must stay true however the numbers in GameData change: the hero does what the numbers say, blows are felt, the foe is fair, the settings work.

var game: GameMain
var room: GameRoom
var hero: GameHero
var held: int = 0


func run() -> void:
	GameMain.settings_file = "user://test_settings.cfg"
	DirAccess.remove_absolute(GameMain.settings_file)
	_data()
	game = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await _again()
	await _legs()
	await _blows()
	await _foe()
	await _look()
	await _pause()
	DirAccess.remove_absolute(GameMain.settings_file)


## A new room without foes near, the buttons in `held`.
func _again() -> void:
	held = 0
	game.start()
	room = game.room
	hero = room.hero
	hero.control = func() -> int: return held
	await frames(5)


func _data() -> void:
	check(ActMap.problems(GameData.ROOM).is_empty(), "the room can be read %s" % [ActMap.problems(GameData.ROOM)])
	check(GameData.feel().problems().is_empty(), "every blow is whole and every name in the chains exists %s" % [GameData.feel().problems()])
	check(GameData.HERO.specials.keys().all(func(key: String) -> bool: return key in GameHero.SPECIAL), "specials: only %s are buttons" % [GameHero.SPECIAL.keys()])
	check(ActPattern.problems(GameData.FOE.pattern).is_empty(), "the foe's attack is one a player can see coming %s" % [ActPattern.problems(GameData.FOE.pattern)])
	var map := ActMap.make(GameData.ROOM)
	check(map.spawns.has("G") and map.spawns.has("f") and map.spawns.has("1"), "the room has a goal G, a foe f and marks for the bot")
	check(map.spawn("G").distance_to(map.spawn("P")) < 320.0 and absf(map.spawn("G").y - map.spawn("P").y) < 130.0, "the goal is on the first picture")
	map.free()


func _legs() -> void:
	var from := hero.position
	held = ActInput.RIGHT
	await frames(2)
	check(hero.vel.x > 0.0 and hero.state().clip == "run", "two steps after the press the hero runs")
	await frames(20)
	near(hero.vel.x, hero.feel.run_speed, 0.01, "full speed")
	held = 0
	await frames(20)
	from = hero.position
	held = ActInput.JUMP
	var top := from.y
	for i in 90:
		await physics_frame
		top = minf(top, hero.position.y)
	near(from.y - top, hero.feel.jump_height, 1.5, "the jump is as high as the number")
	check(hero.on_floor and SndBox.count("land") > 0, "and comes down with a sound")
	held = 0
	await frames(5)
	from = hero.position
	held = ActInput.DASH
	await frames(hero.feel.dash_steps)
	check(hero.position.x - from.x > hero.feel.dash_speed * hero.feel.dash_steps * 0.8, "the dash carries as far as its numbers")
	check(hero.look.ghosts.size() > 1, "and leaves pictures behind")


## The whole chain on one foe that only stands there.
func _blows() -> void:
	await _again()
	var foe := room.foes[0]
	foe.place(hero.position + Vector2(24, 0))
	foe.rest_left = 999
	foe.hp = 999
	hero.facing = 1
	var names: Array[String] = []
	hero.connected_hit.connect(func(move: String, _r: String) -> void: names.append(move))
	SndBox.forget_counts()
	var stops: Array[int] = []
	var highest := 0.0
	for i in 110:
		held = ActInput.ATTACK if i % 6 < 2 and names.size() < 3 else 0
		var before := names.size()
		await physics_frame
		highest = maxf(highest, hero.position.y - foe.position.y)
		if names.size() > before:
			stops.append(ActStep.left())
			check(ActJuice.current.trauma > 0.0 and ActJuice.current.sparks.size() > 3 and foe.state().flash, "%s: shake, sparks, a white foe in the same step" % names[-1])
	check(names == Array(GameData.HERO.chain, TYPE_STRING, "", null), "the chain hits in its order: %s" % [names])
	check(stops.size() == 3 and stops[0] >= 2 and stops[2] > stops[0], "the world stops with every hit, longest with the last: %s" % [stops])
	check(highest > 30.0, "the last one throws the foe up: %.0f px" % highest)
	check(SndBox.count("whoosh") == 3 and SndBox.count("slash") == 3, "each blow has its swing and its hit")


func _foe() -> void:
	await _again()
	var foe := room.foes[0]
	foe.place(hero.position + Vector2(40, 0))
	foe.rest_left = 0
	var warned := 0
	var hp := hero.hp
	SndBox.forget_counts()
	for i in 150:
		await physics_frame
		warned += int(foe.st == "warn")
		if hero.hp < hp:
			break
	check(warned >= 15 and SndBox.count("growl") == 1 and hero.hp < hp, "the foe warns for %d steps, one can hear it, then it hurts who stands there" % warned)
	foe.take({"damage": 999, "dir": 1})
	await frames(int(foe.data.dead_steps) + 20)
	check(not is_instance_valid(foe) and room.foes_left() == room.foes.size() - 1, "a beaten foe is gone")


## What the motion viewer and the film tool ask for.
func _look() -> void:
	await _again()
	check(hero.is_in_group("look") and hero.look_body() is CanvasItem and hero.look_moves().size() >= 8, "the hero can be filmed")
	var still: Dictionary = hero.look_points()
	hero.look_play("combo")
	var far := 0.0
	var deepest := -99.0
	for i in 60:
		await physics_frame
		deepest = maxf(deepest, hero.look_points().tip.y - hero.position.y)
		far = maxf(far, hero.look_points().tip.distance_to(hero.look_points().hand))
	check(hero.look_points().has("feet") and far > 15.0 and hero.position.x > still.feet.x, "its blade, hand and feet have places in the world, and a move plays by itself")
	for special: String in GameHero.SPECIAL.keys().filter(func(key: String) -> bool: return hero.feel.specials.has(key)).map(func(key: String) -> String: return hero.feel.specials[key]):
		var seen := [false]
		hero.look_play(special)
		hero.attacked.connect(func(move: String) -> void: seen[0] = seen[0] or move == special)
		await frames(70)
		check(special in hero.look_moves() and seen[0], "'%s' plays by itself too, to be filmed" % special)
	check(deepest < 1.5, "the blade never goes into the ground: %.1f px" % deepest)


func _pause() -> void:
	await _again()
	await tap("game_pause")
	var clock := room.clock
	await frames(20)
	check(game.mode == GameMain.Mode.PAUSE and room.clock == clock, "pause holds the world")
	for i in 2:
		await tap("act_down")
		await frames(2)
	var loud := SndBox.volume("Sfx")
	await tap("act_left")
	check(SndBox.volume("Sfx") < loud, "left makes the sounds quieter")
	await frames(2)
	for i in 2:
		await tap("act_down")
		await frames(2)
	await tap("act_right")
	check(ActJuice.calm, "less motion can be chosen")
	ActJuice.shake(1.0)
	await frames(2)
	check(ActJuice.current.offset == Vector2i.ZERO, "then nothing shakes")
	var file := ConfigFile.new()
	file.load(GameMain.settings_file)
	var kept: Dictionary = file.get_value("game", "settings", {})
	check(kept.get("LESS MOTION") == 1 and kept.get("SOUND") == 7, "both are kept for the next time")
	ActJuice.calm = false
	await tap("game_pause")
	await frames(5)
	check(game.mode == GameMain.Mode.PLAY and room.clock > clock, "pause again goes on")
