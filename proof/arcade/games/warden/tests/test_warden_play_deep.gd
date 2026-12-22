extends WarPlay
## The bot plays the second third: the key stone out of the lake, the west gate, the Tolman, the second ember, up on the wind.


func run() -> void:
	await open(1)
	report(1, await route.deep())
	check(13 in g.save.fallen, "the Tolman has fallen for good")
	check(g.hero.flasks_most == 5, "the ember of noon gives two more draughts")
	await close()
