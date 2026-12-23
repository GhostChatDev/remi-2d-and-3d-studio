extends TestKit
## The whole minute, played with the buttons: by one who knows it, by one who hammers, by one who waits ten seconds first.

const SEC: int = 60
var game: HmGame


func run() -> void:
	SndBand.follow = false
	await _play("good", 1, 62 * SEC)
	check(_beat("silence") < 25 * SEC, "she who knows it sees the first twelfth blow after %.1f s" % (_beat("silence") / 60.0))
	await _play("slow", 1, 75 * SEC)
	for i in [1, 2, 3]:
		await _play("mash", i, 110 * SEC)


func _beat(name_: String) -> int:
	return game.marks.get(name_, 999999)


func _play(kind: String, seed_: int, most: int) -> void:
	if game != null:
		game.free()
		await frames(2)
	game = load("res://games/held_moon/main.tscn").instantiate()
	root.add_child(game)
	HmBot.play(game, kind, seed_)
	var unseen := 0
	while game.beat != "end" and game.steps < most:
		await physics_frame
		if game.beat != "black" and not game.camera.view().grow(8).encloses(Rect2i(game.hero.box())) and game.hero.position.y > 70:
			unseen += 1
	var told: Array = game.marks.keys().map(func(k: String) -> String: return "%s %.1f" % [k, game.marks[k] / 60.0])
	check(game.beat == "end", "%s %d: to the end in %.1f s (%s)" % [kind, seed_, game.steps / 60.0, ", ".join(told)])
	check(game.beaten >= 2, "%s %d: twelfth blows seen: %d" % [kind, seed_, game.beaten])
	check(unseen == 0, "%s %d: she is always in the picture (%d steps not)" % [kind, seed_, unseen])
	check(game.hero.st != "dead" and game.hero.hp == game.hero.feel.max_hp, "%s %d: nothing was taken from her" % [kind, seed_])
