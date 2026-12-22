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
	_furniture()
	_title_and_credits()


## Lamps and plants stand on the floor, also along the back wall: the floor shows in all four corners of the tile.
func _furniture() -> void:
	for letter: String in ["L", "P"]:
		for y: int in [1, 5]:
			var tile := MurTiles.paint("inside", letter, 0, 0, 0, Vector2i(4, y))
			var ground := MurTiles.paint("inside", "_", 0, 0, 0, Vector2i(4, y))
			var bare := 0
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(15, 0), Vector2i(0, 15), Vector2i(15, 15), Vector2i(0, 7), Vector2i(15, 11)]:
				bare += 1 if tile.get_pixelv(corner) == ground.get_pixelv(corner) else 0
			check(bare == 6 and tile.get_data() != ground.get_data(), "%s in row %d stands on the floor (%d of 6)" % [letter, y, bare])


func _title_and_credits() -> void:
	var g := MurGame.new()
	var picture := MurBackdrop.title().get_image()
	var bright := Rect2i(120, 60, 0, 0)
	var begun := false
	for y in 160:
		for x in 240:
			if picture.get_pixel(x, y).is_equal_approx(Color("#fff0c0")):
				bright = bright.merge(Rect2i(x, y, 1, 1)) if begun else Rect2i(x, y, 1, 1)
				begun = true
	check(begun and MurBackdrop.MOON.encloses(Rect2(bright)), "the moon is where it says %s" % bright)
	for count: int in [2, 3]:
		var at := g.title_places(count)
		var names: Array = at.keys()
		for a: String in names:
			check(Rect2(0, 0, 240, 160).grow(2).encloses(at[a]), "title: %s is inside the picture" % a)
			for b: String in names:
				check(a >= b or not at[a].intersects(at[b]), "title: %s and %s do not touch" % [a, b])
		for words: String in ["keys", "subtitle"]:
			check(not at[words].intersects(MurBackdrop.MOON) and not at[words].intersects(MurBackdrop.TOWER), "title: %s stay off moon and tower" % words)
	for line in g.credits_lines():
		var half := MurFont.width(line) / 2.0
		check(MurGame.CREDITS_X - half > MurGame.CREDITS_BEAST.end.x and MurGame.CREDITS_X + half < 238, "credits: \"%s\" is beside the creature" % line)
	g.free()
