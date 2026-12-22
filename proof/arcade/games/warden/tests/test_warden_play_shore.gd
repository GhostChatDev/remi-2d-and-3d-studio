extends WarPlay
## The bot plays the first third through the real buttons: beach, hearth, chapel tower, first ember, over the tide, down into the deep.
## Also what belongs to every minute: pause, options, falling into the sea, dying and standing up again.


func run() -> void:
	await open(0)
	bot.tap("war_pause")
	await bot.wait(6)
	check(g.mode == WarGame.Mode.PAUSE and paused, "pause stops the world")
	var stood: int = g.save.steps
	await bot.wait(20)
	check(g.save.steps == stood, "and its clock")
	for i in 3:
		bot.tap("war_menu_down")
		await bot.wait(4)
	bot.tap("war_ok")
	await bot.wait(4)
	check(g.menu.page() == "options", "options are in the pause")
	var loud: float = g.save.options.music
	bot.tap("war_menu_left")
	await bot.wait(4)
	near(g.save.options.music, loud - 0.1, 0.001, "music goes down a step")
	near(SndBox.volume("Music"), loud - 0.1, 0.02, "and the kit has heard it")
	bot.tap("war_back")
	await bot.wait(4)
	bot.tap("war_pause")
	await bot.wait(6)
	check(g.mode == WarGame.Mode.PLAY and not paused, "and back in the game")
	# the sea: some life lost, back on firm ground
	await bot.wait(30)
	var before: Vector3 = g.hero.global_position
	g.hero.global_position = Vector3(0, -2.5, 46)
	await bot.wait(3)
	check(g.hero.hp == g.hero.hp_most - WarGame.FALL_HURT and g.hero.global_position.distance_to(before) < 6.0, "out of the sea with a little less life")
	report(0, await route.shore())
	# death: the hearth, all life, the foes stand again
	var awake: int = g.fight.foes.size()
	g.hero.lose(9999, "test")
	await bot.wait(WarGame.DEAD_STEPS + 20)
	check(g.mode == WarGame.Mode.PLAY and g.hero.hp == g.hero.hp_most and g.save.deaths >= 1, "after death she stands at the hearth")
	check(g.hero.global_position.distance_to(WarSpots.place(WarSpots.HEARTHS[1][1])) < 3.0, "at the last one she rested at")
	check(g.fight.foes.size() >= awake, "and the fallen stand up too")
	await close()
