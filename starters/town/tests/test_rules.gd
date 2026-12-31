extends TestKit
## What must stay true however the numbers of GameData and the signs of game/town.json change.

var game: GameMain
var hold := {"way": Vector2.ZERO, "jump": false, "talk": false, "run": false}


func run() -> void:
	GameMain.comfort_file = "user://test_rules_comfort.cfg"
	DirAccess.remove_absolute(GameMain.comfort_file)
	var place := GameTown.read(GameData.PLACE)
	for rows: Array in [place.land, place.floor_, place.things]:
		check(rows.size() == place.size.y and rows.all(func(r: String) -> bool: return r.length() == place.size.x), "land, floor and things have rows of one length")
	var seen := place.reach(place.start())
	for h: Dictionary in place.houses:
		check(seen.has(GameTown.door(h)), "one gets to the door of %s on foot" % h.who)
		check(place.squares(h).all(func(p: Vector2i) -> bool: return place.level(p) == place.level(GameTown.door(h))), "the house of %s stands even" % h.who)
	check(not place.letters().is_empty() and not place.post().get("letter", false), "there are letters, and none for the post itself")
	check("".join(place.things).count("M") == 1, "one landmark")
	game = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await frames(30)
	for f in game.left:
		check(GameData.ROOFS.has(f.home.roof) and f.home.who in game.hint(f.home) and f.home.roof in game.hint(f.home), game.hint(f.home))
	game.start()
	var hero := GameMain.hero
	hero.control = func() -> Dictionary: return hold
	await frames(10)
	var ground := hero.position.y
	hold.jump = true
	var top := 0.0
	for i in 60:
		await physics_frame
		top = maxf(top, hero.position.y - ground)
	hold.jump = false
	check(absf(top - GameData.HERO.jump) < 0.15, "he jumps %.2f m, as written %.2f" % [top, GameData.HERO.jump])
	check(GameData.HERO.jump > GameTown.STEP * 1.1, "with a jump he gets up a step of the land: a short cut for who looks")
	await frames(30)
	var goal := game.left[0]
	hero.position = goal.position + Vector3(0, 0.1, 1.0)
	await frames(10)
	hold.talk = true
	await frames(3)
	hold.talk = false
	check(goal.got and not goal in game.left and hero.coins == 1 and goal.home.who in game.said, "he hands a letter over: %s" % game.said)
	await frames(3)
	hold.talk = true
	await frames(3)
	hold.talk = false
	check(hero.coins == 1, "nobody gets the same letter twice")
	for f in game.land.folk:
		if f.home.is_empty():
			hero.position = f.position + Vector3(0, 0.1, 1.2)
			await frames(10)
			hold.talk = true
			await frames(3)
			hold.talk = false
			check("roof" in game.said, "who knows the way says it: %s" % game.said)
			break
	var from := Vector3(hero.position)
	for z in place.size.y:
		var x: int = (place.land[z] as String).find("~")
		if x >= 0 and z > 0:
			hero.position = Vector3((x + 0.5) * GameTown.T, 0.0, (z + 0.5) * GameTown.T)
			await frames(20)
			check(hero.did.has("wet") and hero.position.distance_to(from) < 2.0, "out of the water he stands where he stood")
			break
	GameComfort.easy = true
	var clock := game.clock
	await frames(20)
	check(game.clock == clock, "easy: the night waits")
	GameComfort.easy = false
	for clip: String in ["idle", "run", "jump", "fall", "lift_light"]:
		check(hero.moves.has_animation(clip), "the hero has the move %s" % clip)
	check(hero.model.find_children("arm_*", "MeshInstance3D", true, false).is_empty(), "nobody in this town carries a blade")
	game.queue_free()
