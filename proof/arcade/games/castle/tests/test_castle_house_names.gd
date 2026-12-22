extends CasTour
## The second part of the way to the better end: the Archivist, the updraft, the smoke, the other two torn names where they
## lie, and the librarian who hears all three.

const WAY: Array = [["l7", "B"], ["l8", "a"], ["a7", "a"], ["a11", "n"], ["l9", "i"], ["l9", "n"], ["l4", "l", "use"], ["l4", "s", "use"]]


func run() -> void:
	check(await tour(WAY, from(NIGHT_2)), "the bot found the names and told them")
	check(lacks(NIGHT_3) == [], "it has all the next part starts with: lacks %s" % [lacks(NIGHT_3)])
	await done()
