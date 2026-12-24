extends WarPlay
## Off the main way: the bot finds the four hidden shards and opens the two short cuts, each from its nearest hearth.


func from_hearth(id: String) -> void:
	g.save.hearth = id
	WarRun.build(g)
	await bot.wait(4)


func run() -> void:
	await open(1)
	for goal: Array in [["stack", "ferry"], ["wreck", "ferry"], ["nook", "hall"], ["ledge", "crown"]]:
		await from_hearth(goal[1])
		check(await route.shard(goal[0]), "the shard '%s' can be reached" % goal[0])
	near(g.hero.hp_most, WarData.HERO.hp + 4 * WarData.HERO.shard_hp, 0, "four shards, more life")
	for goal: Array in [["east", "hall"], ["rift", "crown"]]:
		await from_hearth(goal[1])
		check(await route.lever(goal[0]), "the short cut '%s' can be opened" % goal[0])
	print("%.1f min of play, %d deaths" % [bot.steps / 3600.0, g.save.deaths])
	# not to the rim of the shaft: a step too far there and she falls down into the deep
	check(await bot.go(WarRoute.ground(-7.0, -91.0), 1.0, 2400), "over the new bridge back to the other side")
	seen()
	await close()
