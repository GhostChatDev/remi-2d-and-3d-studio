extends TestKit
## Reed Village played by a bot with the buttons of a person: three jobs, one coat, two areas; saved, the game thrown away, loaded: the same state.

var game: VillageGame


func open() -> void:
	game = (load("res://games/reed_village/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.tale.slots.folder = "user://test_village_"
	game.screens.top.rebuild()               # the title looks at these files
	await frames(5)


func run() -> void:
	await open()
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	check(game.tale.book.told.is_empty() and TalCheck.run(game.tale.book).problems.is_empty(), "the data has no slip")
	check(game.screens.top is TalTitle and game.s == null, "the title waits")
	var bot := VillageBot.new(game)
	await bot.new_game()
	check(game.tale.now.room == "street" and game.s != null, "a new game stands in the street")
	await bot.nets()
	_job(bot, "nets")
	await bot.coat()
	_job(bot, "coat")
	check(game.tale.now.wears.get("coat", "") == "reed_coat" and game.s.hero.feel.max_hp == game.tale.most_health(), "the coat is made and worn, she can take %d" % game.tale.most_health())
	await bot.bell()
	_job(bot, "bell")
	check(bot.told.is_empty(), "nothing went wrong on the way %s" % [bot.told])
	check(game.tale.map.percent() > 60, "%d %% of the world found, level %d, %d coins, %d falls, %d min" % [game.tale.map.percent(), game.tale.now.level, game.tale.now.coins, bot.falls, game.tale.now.steps / 3600])
	await _saves(bot)
	await _falls()
	game.free()
	await frames(2)
	check(not paused and CmbFoe.all.is_empty(), "nothing stays behind it")
	for n in [1, 2, 3]:
		MonSave.remove("user://test_village_reed_village_%d.save" % n)


func _job(bot: VillageBot, id: String) -> void:
	check(game.tale.quests.is_in(id, "done"), "the job \"%s\" is done %s" % [id, bot.told])


## All but the clock that runs on. In which order the names stand in a list of names does not matter.
func _same(a: Dictionary, b: Dictionary) -> Array:
	var out := []
	for word: String in TalGame.empty():
		if not word in ["steps", "clock"] and JSON.stringify(a[word], "", true) != JSON.stringify(b[word], "", true):
			out.append("%s: %s, %s" % [word, a[word], b[word]])
	return out


func _saves(bot: VillageBot) -> void:
	await bot.use("T")
	var kept: Dictionary = game.tale.now.duplicate(true)
	await bot.click("answer_0")
	game.free()
	await frames(3)
	await open()
	bot = VillageBot.new(game)
	await bot.click("load")
	await bot.click("slot_1")
	await frames(5)
	kept.dice = game.tale.now.dice
	check(game.tale.now.room == "street" and game.s != null and game.tale.now.letter == "T", "loaded: she stands at the stone")
	check(_same(kept, game.tale.now).is_empty(), "and everything is as it was %s" % [_same(kept, game.tale.now)])
	check(game.tale.quests.log().size() == 3 and game.tale.quests.log().all(func(q: Dictionary) -> bool: return q.done), "three jobs in the log, all done")


## A fall costs nothing but the way; To the title keeps the game.
func _falls() -> void:
	game.tale.enter("reeds", "W")
	game.build()
	await frames(20)
	var coins: int = game.tale.now.coins
	game.s.hero.hurt.safe = 0
	game.s.hero.take({"damage": 9999, "kind": "blow"})
	await frames(5)
	check(game.s.hero.st == "dead", "she can fall")
	await frames(VillageGame.LIES + 10)
	check(game.s.hero.st != "dead" and game.s.hero.hp == game.tale.most_health() and game.tale.now.coins == coins and game.tale.now.letter == "T", "she wakes at the last stone, whole, with all she had")
	game.screens.open("settings")
	await frames(4)
	game.screens.top.choose("leave")
	await tap("act_jump")
	await frames(6)
	check(game.screens.top is TalTitle and game.s == null and game.tale.slots.look(1).is == "good", "To the title: saved, and the title again")
	check(game.screens.top.by_id("go_on") != null, "with Go on at the top")
