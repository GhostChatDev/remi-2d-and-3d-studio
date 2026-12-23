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
	_drawn()
	_place()
	await _answers()
	await _hints()
	await _foe()
	await _there()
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
	check(GameData.HERO.specials.keys().all(func(key: String) -> bool: return key in ActHands.SPECIAL), "specials: only %s are buttons" % [ActHands.SPECIAL.keys()])
	check(ActPattern.problems(GameData.FOE.pattern).is_empty(), "the foe's attack is one a player can see coming %s" % [ActPattern.problems(GameData.FOE.pattern)])
	var tiles := Vector2i(GameData.ROOM[0].length(), GameData.ROOM.size()) * GameData.TILE
	check(tiles.x >= GameData.PICTURE.x and tiles.y >= GameData.PICTURE.y, "the room fills the picture: ROOM is %s px, PICTURE %s" % [tiles, GameData.PICTURE])
	var map := ActMap.make(GameData.ROOM)
	check(map.spawns.has("G") and map.spawns.has("f") and map.spawns.has("1"), "the room has a goal G, a foe f and marks for the bot")
	map.free()


## Everything fills the picture, whatever its size: here the one of the game and a larger one.
func _picture() -> void:
	var seen := Rect2(Vector2(room.camera.corner), room.get_viewport_rect().size)
	check(seen.grow(-8.0).has_point(room.goal), "the goal is on the first picture")
	check(game.view.small.size == GameData.PICTURE and room.camera.view().size == GameData.PICTURE, "the picture has the size that GameData says")
	check(room.place.view == Rect2i(room.camera.corner, GameData.PICTURE), "the place behind fills it, wherever the camera is (if not: bake it again, see place.gd): %s" % room.place.view)
	check(game.view.fills, "the picture fills every window, not only those of a whole multiple of its size")
	for size: Vector2i in [GameData.PICTURE, Vector2i(640, 360)]:
		game.view.small.size = size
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
	near(from.y - top, hero.feel.jump_height, 1.5 * maxf(1.0, hero.feel.jump_height / 138.0), "the jump is as high as the number")      # he stands on whole px: 1.5 of 138, in proportion for who jumps higher
	check(hero.on_floor and SndBox.count("land") > 0, "and comes down with a sound")
	held = 0
	await frames(5)
	from = hero.position
	held = ActInput.DASH
	await frames(hero.feel.dash_steps)
	check(hero.position.x - from.x > hero.feel.dash_speed * hero.feel.dash_steps * 0.8, "the dash carries as far as its numbers")
	check(_feel().ghosts.list.size() > 1, "and leaves pictures behind")
	held = 0
	await frames(40)


## What listens to the hero and shows light, sparks, dust and after-images.
func _feel() -> FxFeel:
	return hero.find_children("*", "FxFeel", false, false)[0]


## The bodies can be painted, the sheets are baked from them as they are now, and every picture the rules ask for is there.
func _drawn() -> void:
	for who: String in ["hero", "foe"]:
		var body := DrwBody.open("res://game/%s_body.gd" % who)
		var art := SprSheet.open("res://art/%s" % who)
		check(body.problems().is_empty() and art.problems.is_empty(), "%s_body.gd can be painted and art/%s opens %s %s" % [who, who, body.problems(), art.problems])
		check(art.made_from == body.mark(), "art/%s shows %s_body.gd as it is now (if not: bake it again, the first lines of that file say how)" % [who, who])
		check(art.missing.is_empty(), "%s: a picture for everything so far %s" % [who, art.missing])
		var high: int = hero.size.y if who == "hero" else int(GameData.FOE.size.y)
		check(absf(art.height_px - high) < high * 0.35, "%s: drawn about as tall (%d px) as its size in data.gd (%d)" % [who, art.height_px, high])
	var sheet := SprSheet.open("res://art/hero")
	var gone := hero.feel.attacks.values().filter(func(a: ActAttack) -> bool: return not sheet.has(a.clip, "active")).map(func(a: ActAttack) -> String: return a.clip)
	check(gone.is_empty(), "every blow has its picture %s (own_moves in hero_body.gd, or a clip that is there: %s)" % [gone, sheet.clips.keys()])


## The place is baked from place.gd and from ROOM as they are now, all of it opens, and what hangs in it hangs from something.
func _place() -> void:
	var made := StgBake.bake(load("res://game/place.gd").place())
	check(made.problems.is_empty() and room.place.problems.is_empty(), "place.gd can be painted and art/place opens %s %s" % [made.problems, room.place.problems])
	var other: Array[String] = []
	for file in StgBake.save(made, "user://test_place/place"):
		var baked := "res://art/" + file.get_file()
		if not FileAccess.file_exists(baked) or (FileAccess.get_file_as_string(baked).replace("\r\n", "\n") != FileAccess.get_file_as_string(file) if file.ends_with(".json")
				else Image.load_from_file(ProjectSettings.globalize_path(baked)).get_data() != Image.load_from_file(ProjectSettings.globalize_path(file)).get_data()):
			other.append(file.get_file())
	check(other.is_empty(), "art/place shows place.gd and ROOM as they are now %s (if not: bake it again, the first lines of place.gd say how)" % [other])
	var loose: Array = room.map.spawns.get("l", []) + room.map.spawns.get("w", [])
	loose = loose.map(func(at: Vector2) -> Vector2i: return Vector2i(at) / GameData.TILE - Vector2i(0, 1)).filter(func(c: Vector2i) -> bool: return room.map.kind(c.x, c.y - 1) == ActMap.AIR)
	check(loose.is_empty(), "every l and w of ROOM is right under a wall or a platform %s" % [loose])


## The room feels what happens in it: a hit moves what hangs near it, a great blow lights the stones, and one light falls on everybody.
func _answers() -> void:
	await _again()
	var things: Array = room.place.layers.filter(func(l: Dictionary) -> bool: return l.has("hang"))
	if not things.is_empty() and not things[0].node.things.is_empty():
		var thing: Dictionary = things[0].node.things[0]
		var speed: float = thing.speed[-1]
		hero.moved.emit("hit", {"at": things[0].node.world_of(thing) + Vector2(-20, 60), "weight": 2, "move": "", "result": "hit"})
		check(absf(thing.speed[-1] - speed) > 0.0005, "a hit near it makes the %s swing" % thing.kind)
	FxFeel.of(hero).lit.emit(hero.position, 1.0)
	check(room.place._pulse.w > 0.0, "the light of a great blow runs over the stones")
	check(room.foes.all(func(f: GameFoe) -> bool: return f.look_body().material is ShaderMaterial) and hero.look_body().material is ShaderMaterial, "hero and foes stand in the light of the place")
	await _again()


## Buttons as pictures, one at a time: for whoever stands there and does not know, gone once he did it.
func _hints() -> void:
	var over := func() -> Array: return hero.get_parent().get_children().filter(func(n: Node) -> bool: return n is ActHint and not n.is_queued_for_deletion() and n.visible).map(func(n: ActHint) -> Array: return n.actions)
	for letter: String in GameData.HINTS:
		check(room.map.spawns.has(letter) and GameData.HINTS[letter].press.all(func(b: String) -> bool: return ActInput.ACTIONS.has(b)), "hint %s has its place in ROOM, and its buttons exist" % letter)
	await _again()
	var known: Array = ["a", "b", "c", "d", "h"].filter(func(l: String) -> bool: return GameData.HINTS.has(l))      # e wants a wall: nobody presses that where he stands
	if known.is_empty():
		check(room.teaches and over.call().is_empty(), "no hint in HINTS: nothing hangs over his head")
		return
	var first: Dictionary = GameData.HINTS[known[0]]
	hero.place(room.map.spawn(known[0]))
	await frames(int(first.get("wait", 0)) + 10)
	check(over.call() == [first.press], "who only stands there sees what to press: %s" % [over.call()])
	held = first.press.reduce(func(bits: int, b: String) -> int: return bits | int(ActInput.ACTIONS[b][0]), 0)
	await frames(25)
	held = 0
	check(not first.press in over.call(), "he does it: it is gone")
	await frames(60)
	hero.place(room.map.spawn(known[0]))
	await frames(int(first.get("wait", 0)) + 10)
	check(not first.press in over.call(), "and does not come back")


## Turn, skid, the top of a jump and a deep landing have pictures of their own, and every foot that comes down is heard.
func _short_pictures() -> void:
	var seen: Dictionary = {}
	var see := func(n: int, buttons: int) -> void:
		held = buttons
		for i in n:
			await frames(1)
			seen[hero.state().clip] = true
	SndBox.forget_counts()
	var x := hero.position.x
	await see.call(40, ActInput.RIGHT)
	near(SndBox.count("step"), (hero.position.x - x) / hero.stride() * 2.0, 1.0, "two steps are heard in %.0f px" % hero.stride())
	await see.call(8, ActInput.LEFT)
	await see.call(20, ActInput.LEFT)
	await see.call(12, 0)
	await see.call(60, ActInput.JUMP)
	for i in 120:                          # a high or floaty jump takes longer
		if hero.on_floor:
			break
		await see.call(1, ActInput.JUMP)
	await see.call(8, 0)
	await see.call(2, ActInput.JUMP)       # a tap is a small hop: whoever jumps higher than two bodies always lands hard
	await see.call(60, 0)
	hero.place(hero.position - Vector2(0, hero.height() * 3.0))
	hero.go("air")
	await see.call(60, 0)
	check(["turn", "skid", "apex", "land", "land_hard"].all(func(clip: String) -> bool: return seen.has(clip)), "turn, skid, top, landing and deep landing are seen: %s" % [seen.keys()])
	check(seen.keys().all(func(clip: String) -> bool: return hero.has_clip.call(clip)), "and the sheet has a picture for each")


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
	var hands: ActHands = game.hands
	hands.look_play("combo")
	var swing: Dictionary = {}            # blow -> px the hand goes from the last picture before the contact to the contact
	var slide := 0.0                      # px that a foot which stands went between contact and end
	var hand: Vector2
	var foot := Vector2.INF
	var i := 0
	while i < 40 or (hands.look_busy() and i < 100 * chain.size()):
		i += 1
		await physics_frame
		var before := [hand, foot]
		hand = hero.look_points().hand - hero.position
		foot = hero.look_points().foot_l
		if hero.st == "attack" and hero.t == hero.attack.startup and not swing.has(hero.attack.name):
			swing[hero.attack.name] = hand.distance_to(before[0])
		elif hero.st == "attack" and hero.t > hero.attack.startup:
			slide += foot.distance_to(before[1]) if minf(foot.y, before[1].y) > hero.position.y - 0.5 else 0.0
		if stops.values().has(-1):
			stops[began[-1]] = ActStep.left()
			check(ActJuice.current.trauma > 0.0 and _feel().contact.sparks.size() > 3 and foe.state().flash, "%s: shake, sparks, a white foe in the same step" % began[-1])
	check(began == chain, "the chain comes in its order: %s" % [began])
	check(chain.all(func(move: String) -> bool: return move in stops), "every blow of the chain hits: %s (does one miss? More lunge for it, or less knock for the one before)" % [stops.keys()])
	check(stops.values().min() >= 1 and stops.get(chain[-1], 0) == stops.values().max(), "the world stops with every hit, longest with the last: %s (is the last not the heaviest? Then change the order of the chain, or the blow)" % [stops])
	check(swing.values().min() > hero.size.y * 0.4, "the hand waits and then goes far in one step: %s px (less feels soft: more way between wind-up and contact)" % [swing])
	check(slide < 1.0 * chain.size(), "a foot that stands stays there from the contact on: %.1f px in %d blows" % [slide, chain.size()])
	check(SndBox.count("swing") == chain.size() and SndBox.count("hit") >= chain.size(), "each blow has its swing and its hit")


func _foe() -> void:
	await _again()
	var foe := room.foes[0]
	foe.place(hero.position + Vector2(hero.size.y, 0))
	foe.rest_left = 0
	var warned := 0
	var hp := hero.hp
	SndBox.forget_counts()
	for i in 150:
		await physics_frame
		warned += int(foe.st == "warn")
		if hero.hp < hp:
			break
	check(warned >= 15 and SndBox.count("warn") == 1 and hero.hp < hp, "the foe warns for %d steps, one can hear it, then it hurts who stands there" % warned)
	foe.take({"damage": 999, "dir": 1})
	await frames(int(foe.data.dead_steps) + 20)
	check(not is_instance_valid(foe) and room.foes_left() == room.foes.size() - 1, "a beaten foe is gone")


## Every blow plays by its name, alone, to be filmed; the blade stays above the ground, and who is thrown up flies as high as the number says.
func _look() -> void:
	await _film("combo")
	check(game.hands.look_body() is CanvasItem and game.hands.look_moves().size() >= 8, "the hero can be filmed")
	check(["tip", "hand", "feet"].all(func(point: String) -> bool: return hero.look_points().has(point)), "its blade, hand and feet have places in the world")
	check(hero.look_smear() != null and hero.look_smear().is_inside_tree(), "the light of the blade is a picture of its own, not a part of the body")
	var feel := hero.feel
	for move: String in feel.chain + feel.air_chain + feel.specials.values():
		await _film(move)
		var hands: ActHands = game.hands
		var foe: GameFoe = game.straw
		var began: Array[String] = []
		var hits: Array[String] = []
		hero.attacked.connect(func(id: String) -> void: began.append(id))
		hero.connected_hit.connect(func(id: String, _r: String) -> void: hits.append(id))
		hands.look_play(move)
		var from := foe.position.y
		var highest := 0.0
		var deepest := -99.0
		var i := 0
		while i < 40 or (hands.look_busy() and i < 600):
			i += 1
			await physics_frame
			highest = maxf(highest, from - foe.position.y)
			if hero.on_floor:
				deepest = maxf(deepest, hero.look_points().tip.y - hero.position.y)
		check(move in hands.look_moves() and began == ([move] as Array[String]), "'%s' plays by its name: %s" % [move, began])
		check(deepest < 2.5, "'%s': the blade never goes into the ground: %.1f px" % [move, deepest])
		check(move in hits or move in feel.specials.values(), "'%s' hits the foe of the film (tools/look_stage.gd says where it stands)" % move)
		var up: float = feel.attacks[move].launch
		check(up <= 0.0 or not move in hits or highest > up * up / foe.data.pull * 0.25, "'%s' throws the foe up: launch %.1f, %.0f px" % [move, up, highest])
	game.free()
	game = load("res://game/main.tscn").instantiate()
	root.add_child(game)


## Whoever touches the flame is there, also in the middle of a jump, and nothing takes it away again.
func _there() -> void:
	await _again()
	var hero := game.room.hero
	hero.place(game.room.goal - Vector2(0, 130))
	hero.go("air")
	hero.vel = Vector2.ZERO
	await frames(2)
	check(game.mode == GameMain.Mode.PLAY and not hero.on_floor, "above the flame nothing is won yet")
	for i in 60:
		await physics_frame
		if game.mode != GameMain.Mode.PLAY:
			break
	check(game.mode == GameMain.Mode.WON and not hero.on_floor, "touching the flame wins, before he stands")
	check(hero.take({"damage": 99, "dir": 1}) == "miss" and hero.hp > 0 and game.mode == GameMain.Mode.WON, "and who has won is not hurt any more")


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
