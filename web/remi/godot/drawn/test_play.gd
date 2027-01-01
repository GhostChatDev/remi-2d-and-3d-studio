extends TestKit
## A bot plays the drawn room with the buttons of a player, from the title to the light, on the way that Remi Game Studio found (way.json).
## First past foes who see nobody: that has to work. Red after a change of the room or of the jump: the way can not be gone any more. Draw it easier, or open
## remi.json in Remi Game Studio again: it finds a new way and saves it.
## Then against everybody who stands there, three goes. How hard a room is, is a matter of taste: when the bot wins none of them, that is only told.

const MOST: int = 60 * 90               # steps for one go

var game: GameMain
var bot: WayBot


func run() -> void:
	game = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await frames(30)
	check(game.mode == GameMain.Mode.TITLE and game.room.hero.position == game.room.map.spawn("P"), "the title waits, the hero behind it too")
	await tap("act_jump")
	check(game.mode == GameMain.Mode.PLAY, "jump starts the game, and only that")
	await frames(60)
	check(game.mode == GameMain.Mode.PLAY and not game.room.reached(), "standing still wins nothing")

	SndBox.forget_counts()
	var way: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/way.json"))
	check(not way.is_empty(), "somebody found a way through this room (if not: open remi.json in Remi Game Studio, it looks for one)")
	for foe in game.room.foes:
		foe.data = foe.data.merged({"sight": -1}, true)
	print(await _go(way, false))
	check(game.mode == GameMain.Mode.WON, "it reaches the light within a minute and a half, past foes who see nobody")
	for what in GameData.WAY_NEEDS:
		check(bot.seen.has(what), "the way needs '%s' (if it no longer shall: take that out of WAY_NEEDS in game/data.gd)" % what)
	check(SndBox.count("level_up") > 0, "and it is heard")
	for i in 120:                           # he may have touched it high in the air
		await frames(1)
		if game.room.hero.state().clip == "cheer":
			break
	check(game.room.hero.state().clip == "cheer", "and he dances there")
	await tap("act_jump")
	check(game.mode == GameMain.Mode.PLAY and game.room.foes_left() == game.room.foes.size() and game.room.coins.has() == 0, "jump starts it again from the beginning")

	var told := PackedStringArray()
	for go in 3:                            # as a person: who falls, tries again
		game.start()
		await frames(20 + go * 23)
		told.append(await _go(way, true))
		if game.mode == GameMain.Mode.WON:
			check(true, "it wins against everybody in the room too, in go %d: %s" % [go + 1, told[-1]])
			return
	print("NOT CHECKED: a plain bot wins none of three goes against the %d foes of this room. Is it too hard? Try it yourself. %s" % [game.room.foes.size(), " | ".join(told)])


func _go(way: Array, fights: bool) -> String:
	bot = WayBot.new(game.room, way)
	bot.fights = fights
	game.room.hero.control = bot.think
	for i in MOST:
		await physics_frame
		if game.mode != GameMain.Mode.PLAY:
			break
	return "%s after %.1f s, health %d of %d, at %s on the way to %s, looked for the way %d times, did %s" % [GameMain.Mode.find_key(game.mode), bot.steps / 60.0,
		game.room.hero.hp, game.room.hero.feel.max_hp, game.room.hero.position, bot.marks[bot.at], bot.lost, bot.seen.keys()]
