extends CasTour
## The last part: up to the Host with all three names told. He is called by his name, and the morning comes.

const WAY: Array = [["a9", "s", "use"], ["a10", "B"]]


func run() -> void:
	await tour(WAY, from(NIGHT_3))
	check(saw_end, "the bot reached an end of the House")
	var best: Dictionary = game.saved.get("house_best", {})
	check(best.get("ending", "") == "dawn", "with the three names told it is the morning: %s" % best)
	await done()
