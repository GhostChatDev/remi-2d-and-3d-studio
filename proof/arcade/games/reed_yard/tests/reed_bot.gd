extends RefCounted
## The bot that plays Reed Yard for films (kit/look/play.sh). kind: a way of CmbBot, "mixed" when nothing is named.

static func play(game: Node, kind: String) -> void:
	var g := game as ReedGame
	for i in 40:
		await g.get_tree().physics_frame
	g.begin()
	g.s.play(kind if kind in CmbBot.WAYS else "mixed", 4)
