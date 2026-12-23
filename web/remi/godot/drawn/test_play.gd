extends TestKit
## A bot plays the drawn room with the buttons of a player, from the title to the light, on the way that Remi Studio found (way.json).
## Red after a change of the room or of the jump: that way can not be gone any more. Draw it easier, or open remi.json in Remi Studio again:
## it finds a new way and saves it.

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
	check(not way.is_empty(), "somebody found a way through this room (if not: open remi.json in Remi Studio, it looks for one)")
	bot = WayBot.new(game.room, way)
	game.room.hero.control = bot.think
	for i in 60 * 90:
		await physics_frame
		if game.mode != GameMain.Mode.PLAY:
			break
	print("the bot: %.1f s, health %d of %d, was at %s on the way to %s, looked for the way again %d times, did %s" % [bot.steps / 60.0, game.room.hero.hp,
		game.room.hero.feel.max_hp, game.room.hero.position, bot.marks[bot.at], bot.lost, bot.seen.keys()])
	check(game.room.hero.hp > 0, "the bot lives (if not: too many foes or spikes for a plain player)")
	check(game.mode == GameMain.Mode.WON, "it reaches the light within a minute and a half")
	for what in GameData.WAY_NEEDS:
		check(bot.seen.has(what), "the way needs '%s' (if it no longer shall: take that out of WAY_NEEDS in game/data.gd)" % what)
	check(SndBox.count("level_up") > 0, "and it is heard")

	await frames(30)
	check(game.room.hero.state().clip == "cheer", "and he dances there")
	await tap("act_jump")
	check(game.mode == GameMain.Mode.PLAY and game.room.foes_left() == game.room.foes.size() and game.room.coins.has() == 0, "jump starts it again from the beginning")
