extends CasTour
## The first half of the House, from the title: the Doorman, the second breath, Mother Tallow, the low bow,
## the first torn name in the ossuary, the chair in the library.

const WAY: Array = [["h7", "B"], ["h10", "a"], ["c5", "B"], ["c6", "a"], ["c9", "n"], ["l4", "s", "use"]]


func run() -> void:
	check(await tour(WAY, {}), "the bot walked the first half")
	var d: Dictionary = CasSave.read().get("house", {})
	check(d.get("beaten", []) == ["doorman", "tallow"] and d.get("abilities", []) == ["air_jump", "slide"], "two lords beaten, two doors opened, and the chair has written it down: %s %s" % [d.get("beaten"), d.get("abilities")])
	check(d.get("chair", "") == "l4" and int(d.get("level", 0)) >= 4, "it would wake up in the library at level %d" % int(d.get("level", 0)))
	check(lacks(NIGHT_2) == [], "and all the next part starts with: lacks %s" % [lacks(NIGHT_2)])
	await done()
