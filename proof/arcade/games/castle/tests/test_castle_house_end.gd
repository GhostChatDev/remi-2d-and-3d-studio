extends CasTour
## The second half of the House, from "go on" in the title: the Archivist, the updraft, the smoke, the Host, the end in the chair.

const WAY: Array = [["l7", "B"], ["l8", "a"], ["a7", "a"], ["a9", "s", "use"], ["a10", "B"]]


func run() -> void:
	var d := CasHouse.fresh()                       # what somebody carries who looked around in the first half
	d.merge({"room": "l4", "chair": "l4", "level": 8, "hp": 95, "beaten": ["doorman", "tallow"], "abilities": ["air_jump", "slide"], "taken": ["h3:0:heart", "h9:1:heart", "h8:0:oilskin", "h10:a:air_jump", "c6:a:slide"], "gear": ["oilskin"], "coat": "oilskin"}, true)
	await tour(WAY, d)
	check(saw_end, "the bot reached an end of the House")
	var best: Dictionary = game.saved.get("house_best", {})
	check(best.get("ending", "") == "chair", "without the three names it is the end in the chair")
	check(int(best.get("percent", 0)) > 20, "the best result is kept: %s" % best)
	await done()
