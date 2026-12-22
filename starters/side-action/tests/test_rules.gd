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
	await _picture()
	await _legs()
	await _again()
	await _short_pictures()
	await _foe()
	await _blows()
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
	var tiles := Vector2i(GameData.ROOM[0].length(), GameData.ROOM.size()) * 16
	check(tiles.x >= GameData.PICTURE.x and tiles.y >= GameData.PICTURE.y, "the room fills the picture: ROOM is %s px, PICTURE %s" % [tiles, GameData.PICTURE])
	var map := ActMap.make(GameData.ROOM)
	check(map.spawns.has("G") and map.spawns.has("f") and map.spawns.has("1"), "the room has a goal G, a foe f and marks for the bot")
	map.free()


## Everything fills the picture, whatever its size: here the one of the game and a larger one.
func _picture() -> void:
	var seen := Rect2(Vector2(room.camera.corner), room.get_viewport_rect().size)
	check(seen.grow(-8.0).has_point(room.goal), "the goal is on the first picture")
	check(game.view.small.size == GameData.PICTURE and room.camera.view().size == GameData.PICTURE, "the picture has the size that GameData says")
	for size: Vector2i in [GameData.PICTURE, Vector2i(480, 270)]:
		game.view.small.size = size
		seen = Rect2(Vector2(room.camera.corner), Vector2(size))
		check(room.behind().encloses(seen), "the wall far behind fills a picture of %s: %s" % [size, room.behind()])
		check(Rect2(Vector2.ZERO, size).encloses(game.hud.menu_box()) and game.hud.menu_box().get_center().is_equal_approx(Vector2(size) * 0.5), "the menu stands in its middle")
	await _again()


func _legs() -> void:
	var from := hero.position
	held = ActInput.RIGHT
	await frames(2)
	check(hero.vel.x > 0.0 and hero.state().clip == "start", "two steps after the press the hero sets off")
	await frames(20)
	near(hero.vel.x, hero.feel.run_speed, 0.01, "full speed")
	check(hero.state().clip == "run", "and runs")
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
	held = 0
	var front := -99.0
	for i in 40:
		await physics_frame
		front = maxf(front, (hero.look.scarf[-1].x - hero.look.scarf[0].x) * hero.facing)
	check(front < 0.0, "and when he stops the scarf never flies before his face: %.0f px" % front)


## Turn, skid, the top of a jump and a deep landing have pictures of their own, and every foot that comes down is heard.
func _short_pictures() -> void:
	var seen: Dictionary = {}
	var see := func(n: int, buttons: int) -> void:
		held = buttons
		for i in n:
			await frames(1)
			seen[hero.state().clip] = hero.look.pose.duplicate()
	SndBox.forget_counts()
	var x := hero.position.x
	await see.call(40, ActInput.RIGHT)
	near(SndBox.count("step"), (hero.position.x - x) / hero.stride() * 2.0, 1.0, "two steps are heard in %.0f px" % hero.stride())
	await see.call(8, ActInput.LEFT)
	await see.call(20, ActInput.LEFT)
	await see.call(12, 0)
	await see.call(60, ActInput.JUMP)
	hero.place(hero.position - Vector2(0, hero.height() * 3.0))
	hero.go("air")
	await see.call(60, 0)
	check(["turn", "skid", "apex", "land", "land_hard"].all(func(clip: String) -> bool: return seen.has(clip)), "turn, skid, top, landing and deep landing are seen: %s" % [seen.keys()])
	check(["turn", "skid", "land_hard"].all(func(clip: String) -> bool: return seen.has(clip) and hero.look.has_clip(clip)), "and the look has a pose for each")


## A new game on the stage of the films: a foe of straw stands in reach. Then that move plays by itself.
func _film(move: String) -> void:
	game.free()
	game = load("res://tools/look_stage.gd").new()
	game.look_for(move)
	root.add_child(game)
	room = game.room
	hero = room.hero
	await frames(20)
	SndBox.forget_counts()


## The whole chain, however long it is and whatever the blows are called.
func _blows() -> void:
	await _film("combo")
	var foe: GameFoe = game.straw
	var chain := hero.feel.chain
	var began: Array[String] = []
	var stops: Dictionary = {}            # blow -> steps the world stood still
	hero.attacked.connect(func(move: String) -> void: began.append(move))
	hero.connected_hit.connect(func(move: String, _r: String) -> void: stops[move] = stops.get(move, -1))
	hero.look_play("combo")
	var highest := 0.0
	var leap := 0.0                       # px of the hand in one step while a blow winds up, seen from the hero
	var slide := 0.0                      # px that the front foot went without being lifted
	var hand: Vector2
	var foot := Vector2.INF
	var i := 0
	while i < 40 or (hero.look_busy() and i < 100 * chain.size()):
		i += 1
		await physics_frame
		var before := [hand, foot]
		hand = hero.look_points().hand - hero.position
		foot = hero.position + Vector2(hero.look.pose[3], -hero.look.pose[4])
		if hero.st == "attack" and hero.state().phase == "startup" and began.size() > 1:
			leap = maxf(leap, hand.distance_to(before[0]))
			slide += foot.distance_to(before[1]) if maxf(foot.y, before[1].y) > hero.position.y - 0.5 and minf(foot.y, before[1].y) > hero.position.y - 0.5 else 0.0
		highest = maxf(highest, hero.position.y - foe.position.y)
		if stops.values().has(-1):
			stops[began[-1]] = ActStep.left()
			check(ActJuice.current.trauma > 0.0 and ActJuice.current.sparks.size() > 3 and foe.state().flash, "%s: shake, sparks, a white foe in the same step" % began[-1])
	check(began == chain, "the chain comes in its order: %s" % [began])
	check(chain.all(func(move: String) -> bool: return move in stops), "every blow of the chain hits: %s (does one miss? More lunge for it, or less knock for the one before)" % [stops.keys()])
	check(stops.values().min() >= 2 and stops.get(chain[-1], 0) == stops.values().max(), "the world stops with every hit, longest with the last: %s (is the last not the heaviest? Then change the order of the chain, or the blow)" % [stops])
	var up: float = hero.feel.attacks[chain[-1]].launch
	check(highest >= up * up, "the last one throws the foe as high as its number says: launch %.1f, %.0f px" % [up, highest])
	check(leap < hero.size.y * 0.5, "from blow to blow the arm swings over, it never jumps: at most %.0f px in one step" % leap)
	check(slide < 3.0, "the front foot stands or makes a step, it does not slide along: %.1f px" % slide)
	check(SndBox.count("whoosh") == chain.size() and SndBox.count("slash") >= chain.size(), "each blow has its swing and its hit")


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


## Every blow plays by its name, alone, to be filmed, and the blade stays above the ground.
func _look() -> void:
	check(hero.is_in_group("look") and hero.look_body() is CanvasItem and hero.look_moves().size() >= 8, "the hero can be filmed")
	check(["tip", "hand", "feet", "loose_scarf"].all(func(point: String) -> bool: return hero.look_points().has(point)), "its blade, hand, feet and scarf have places in the world")
	check(hero.look_smear().is_inside_tree() and hero.look_body().find_children("*", "CanvasItem", true, false).is_empty(), "the way of the blade is a picture of its own, not a part of the body")
	var feel := hero.feel
	for move: String in feel.chain + feel.air_chain + feel.specials.values():
		await _film(move)
		var began: Array[String] = []
		var hits: Array[String] = []
		hero.attacked.connect(func(id: String) -> void: began.append(id))
		hero.connected_hit.connect(func(id: String, _r: String) -> void: hits.append(id))
		hero.look_play(move)
		var deepest := -99.0
		var i := 0
		while i < 40 or (hero.look_busy() and i < 600):
			i += 1
			await physics_frame
			if hero.on_floor:
				deepest = maxf(deepest, hero.look_points().tip.y - hero.position.y)
		check(move in hero.look_moves() and began == ([move] as Array[String]), "'%s' plays by its name: %s" % [move, began])
		check(deepest < 1.5, "'%s': the blade never goes into the ground: %.1f px" % [move, deepest])
		check(move in hits or move in feel.specials.values(), "'%s' hits the foe of the film (tools/look_stage.gd says where it stands)" % move)
	game.free()
	game = load("res://game/main.tscn").instantiate()
	root.add_child(game)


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
