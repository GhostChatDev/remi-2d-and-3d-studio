extends WarPlay
## The bot plays the last third: the broken bridge, the belfry, the great gate, the last warden, the choice, the numbers at the end.


func run() -> void:
	await open(2)
	report(2, await route.crown())
	check(g.save.embers.size() == 3 and g.hero.burning, "three embers, and the heavy blow burns")
	check(g.mode == WarGame.Mode.ENDING and g.menu.page() == "choice", "the last warden is beaten: she may choose")
	bot.tap("war_ok")
	await bot.wait(60 + WarEnding.TURN * 3 + 60)
	check(g.ending == "end_stay" and WarEnding.page(g) == 3 and g.light.visible, "the beacon burns, the numbers are shown")
	check(not g.save.best.is_empty() and g.hud.new_best and not g.save.started(), "the best watch is kept and the run is over")
	bot.tap("war_ok")
	await bot.wait(6)
	check(g.mode == WarGame.Mode.TITLE and g.menu.items()[0] == "menu_new", "and the title offers a new watch")
	await close()
