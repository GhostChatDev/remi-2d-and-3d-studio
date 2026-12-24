extends TestKit
## The Held Moon in parts: who does nothing, the picture of the twelfth blow, pause, practice, once more.

const WORDS: Array[String] = ["ONCE MORE", "PRACTICE", "LEAVE"]

var game: HmGame


func run() -> void:
	SndBand.follow = false
	await _open("none")
	await _nothing()
	await _open("good")
	await _picture()
	await _pause()
	await _practice()
	game.free()


func _open(kind: String) -> void:
	if game != null:
		game.free()
		await frames(2)
	game = load("res://games/held_moon/main.tscn").instantiate()
	root.add_child(game)
	HmBot.play(game, kind)


func _until(done: Callable, most: int) -> int:
	var n := 0
	while not done.call() and n < most:
		await physics_frame
		n += 1
	return n


func _shown() -> Array:
	return game.hints.filter(func(h: Variant) -> bool: return is_instance_valid(h) and h.visible).map(func(h: ActHint) -> Array: return h.actions)


func _nothing() -> void:
	await frames(40)
	check(game.title.visible and not game.porters[0].visible and not game.hero.visible, "in the black there is only the name")
	await _until(func() -> bool: return game.beat == "free", 400)
	check(game.porters[0].visible, "with the light the porter is seen in his niche")
	check(game.hero.on_floor and game.steps < 300, "she stands in the hall after %.1f s, and the buttons are hers" % (game.steps / 60.0))
	await frames(100)
	check(_shown() == [["act_right"]], "who does nothing sees the arrow: %s" % [_shown()])
	await _until(func() -> bool: return game.beat == "first", 400)
	check(game.beat == "first", "the porter comes by itself")
	await frames(120)
	check(_shown() == [["act_attack"]], "... and now the button of the blade: %s" % [_shown()])
	await frames(1200)
	check(game.beat == "first" and game.hero.hp == game.hero.feel.max_hp and game.hero.st != "dead", "twenty seconds under his fists, and nothing is lost")


## Where the moon stands on the picture when the twelfth blow falls, and what became of the light before.
func _picture() -> void:
	for wave in 2:
		var least := [9.0]
		var blow := [Vector2.ZERO, Vector2.ZERO, 0]
		var look := func(at: Vector2, _dir: int) -> void: blow.assign([at, _moon(), game.steps])
		game.clock.struck.connect(look, CONNECT_ONE_SHOT)
		await _until(func() -> bool:
			least[0] = minf(least[0], game.room.light.power) if game.hero.attack != null and game.hero.attack.name == "final" and game.hero.connected == false else least[0]
			return blow[2] > 0, 2400)
		var seen: Vector2 = blow[0] - Vector2(game.camera.corner)
		check(absf(blow[0].x - blow[1].x) < 84.0, "blow %d: the moon is behind it: %d px beside it" % [wave + 1, absf(blow[0].x - blow[1].x)])
		check(seen.x > 60 and seen.x < 420, "blow %d: far from the edges of the picture: x %d" % [wave + 1, seen.x])
		check(blow[1].x > 772 + 40 and blow[1].x < 1204 - 40, "blow %d: no pier of the near arch covers the moon: x %d" % [wave + 1, blow[1].x])
		check(least[0] < 0.65, "blow %d: before it the light drew back to %.2f" % [wave + 1, least[0]])
		await frames(30)
		check(game.porters.size() == wave, "blow %d: it breaks one porter, %d stand" % [wave + 1, game.porters.size()])
	check(game.porters[0].st == "dizzy", "and the other one reels")
	await _until(func() -> bool: return game.clock.burning == 0, 200)
	check(game.clock.hours == 6, "six hours go on burning for it: %d" % game.clock.hours)


func _moon() -> Vector2:
	return game.room.light.place + Vector2((game.camera.corner.x - game.room.light.data.home) * 0.1, 0)


func _pause() -> void:
	await tap("act_pause")
	await frames(3)
	var at := game.steps
	check(paused and game.menu.is_pause(), "pause")
	await frames(20)
	check(game.steps == at, "the minute stands still")
	game.menu.at = game.menu.words.find("START AGAIN")
	await tap("ui_accept")
	await frames(3)
	check(not paused and game.beat == "black" and game.beaten == 0 and game.camera.view().has_point(Vector2i(HmGame.START_X, 200)), "start again: from the black")
	await _until(func() -> bool: return not game.menu.words.is_empty(), 3000)
	check(game.beat == "end" and game.menu.words == WORDS and game.dial.lit > 0, "at the end the dial burns, and it asks")


func _practice() -> void:
	game.menu.at = 1
	await tap("ui_accept")
	await _until(func() -> bool: return game.beaten >= 3, 3600)
	check(game.beat == "practice" and game.beaten >= 3, "practice: %d twelfth blows, and it goes on" % game.beaten)
	await _until(func() -> bool: return game.porters.size() == 2, 900)
	check(game.porters.size() == 2, "from the third on two come at a time")
	check(HmThings.ARENA.has_point(Vector2i(game.hero.position)), "the hall stays closed")
