extends TestKit
## Every creature has real pixel art: at most 16 colours, front and back, two pictures that differ, a shape of its own.

func run() -> void:
	var book := MonData.from_files(["res://games/monsters/data/rules.json", "res://games/monsters/data/creatures.json"])
	var shapes := {}
	for kind: String in book.creatures:
		if not MurCreatures.ART.has(kind):
			check(false, "%s has no picture" % kind)
			continue
		var pictures: Array[Image] = [MurCreatures.image(kind), MurCreatures.image(kind, false, 1), MurCreatures.image(kind, true), MurCreatures.image(kind, true, 1)]
		var colours := {}
		var filled := 0
		var shape := {}
		for y in 64:
			for x in 64:
				var c := pictures[0].get_pixel(x, y)
				colours[c] = true
				if c.a > 0.0:
					filled += 1
					shape[y * 64 + x] = true
		var box := pictures[0].get_used_rect().size
		check(colours.size() <= 16 and colours.size() >= 9, "%s uses %d colours" % [kind, colours.size()])
		check(filled > 600 and box.y >= 40 and box.x >= 34, "%s is %d x %d with %d pixels" % [kind, box.x, box.y, filled])
		check(pictures[0].get_data() != pictures[1].get_data() and pictures[2].get_data() != pictures[3].get_data(), "%s moves in both views" % kind)
		check(pictures[0].get_data() != pictures[2].get_data(), "%s has a back" % kind)
		shapes[kind] = shape
	var twins: Array[String] = []
	for a: String in shapes:
		for b: String in shapes:
			if a < b:
				var both := 0
				for p: int in shapes[a]:
					both += 1 if shapes[b].has(p) else 0
				if float(both) / (shapes[a].size() + shapes[b].size() - both) > 0.82:
					twins.append(a + "/" + b)
	check(twins.is_empty(), "no two creatures have the same black shape %s" % [twins])
