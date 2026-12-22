extends WarPlay
## The bot plays the second third: the key stone out of the lake, the west gate, the Tolman, the second ember, up on the wind.


func run() -> void:
	await open(1)
	report(1, await route.deep())
	check(13 in g.save.fallen, "the Tolman has fallen for good")
	check(g.hero.flasks_most == 5, "the ember of noon gives two more draughts")
	await _falls()
	await close()


## Dying: she lies on the ground, wakes at the hearth with full life and keeps what she found.
func _falls() -> void:
	var deaths: int = g.save.deaths
	g.hero.safe = 0
	g.hero.take({"damage": 999, "way": Vector3.FORWARD, "knock": 5.0, "shake": 0.3, "by": null})
	await frames(90)
	check(g.mode == WarGame.Mode.DEAD and g.hero.body.joint("head").y - g.hero.global_position.y < 0.4, "she lies on the ground")
	await frames(WarGame.DEAD_STEPS)
	check(g.mode == WarGame.Mode.PLAY and g.hero.hp == g.hero.hp_most and g.save.deaths == deaths + 1, "she wakes with full life, one death is counted")
	var stone: Array = WarSpots.HEARTHS.filter(func(h: Array) -> bool: return h[0] == g.save.hearth)[0]
	check(g.hero.global_position.distance_to(WarSpots.place(stone[1])) < 5.0, "she wakes at the hearth")
	check("draught" in g.save.embers and 13 in g.save.fallen, "what she found and the great one she beat stay so")
