extends RefCounted
## Boxes, barrels, shields, flags, balloons, everything to pick up, and the pieces all of it breaks into.

const B := preload("res://games/rungun/tools/run_brush.gd")
const RIMS: Dictionary = {"h": B.STEEL, "s": B.RED, "f": [3, 4, 5, 6, 7], "r": B.OLIVE, "l": B.WATER, "g": B.BRASS}

static func paint(to: Object) -> void:
	_boxes(to)
	_pickups(to)
	_gear(to)
	_pieces(to)


static func _wood(c: SprCanvas, x: int, y: int, wide: int, high: int) -> void:
	c.rect(x, y, wide, high, 35)
	for q in range(0, high, 5):
		c.rect(x, y + q, wide, 1, 36)
		c.rect(x, y + q + 1, wide, 1, 34)
	for edge: Array in [[0, 0, 3, high], [wide - 3, 0, 3, high], [0, 0, wide, 3], [0, high - 3, wide, 3]]:
		c.rect(x + edge[0], y + edge[1], edge[2], edge[3], 35)
	c.line(Vector2(x + 3, y + high - 4), Vector2(x + wide - 4, y + 3), 34, 2)
	c.rect(x, y, wide, 1, 34)
	c.rect(x, y, 1, high, 34)
	c.rect(x + wide - 1, y, 1, high, 37)
	c.rect(x, y + high - 1, wide, 1, 37)
	for p: Vector2i in [Vector2i(1, 1), Vector2i(wide - 2, 1), Vector2i(1, high - 2), Vector2i(wide - 2, high - 2)]:
		c.put(x + p.x, y + p.y, 24)


static func _boxes(to: Object) -> void:
	for hurt in 3:
		var c := B.make(26, 26, 8)
		_wood(c, 1, 1, 24, 24)
		if hurt > 0:
			for q in hurt * 5:
				var p := Vector2(c.rng.randf_range(3, 22), c.rng.randf_range(3, 22))
				c.line(p, p + Vector2(c.rng.randf_range(-5, 5), c.rng.randf_range(-6, 6)), 37)
			c.poly([Vector2(8, 12), Vector2(12, 8), Vector2(16, 13), Vector2(12, 15 + hurt * 2)], 0)
		c.outline()
		to.add("crate", c, Vector2i(13, 25))
	for i in 2:                                 # red: it blows up
		var c := B.make(20, 26, 2)
		c.tube(1, 2, 18, 23, [25, 26, 26, 27, 28])
		for y: int in [2, 9, 17, 24]:
			c.rect(1, y, 18, 1, 28)
			c.rect(2, y + 1, 7, 1, 25)
		c.rect(1, 1, 18, 2, 25)
		c.poly([Vector2(10, 10), Vector2(15, 17), Vector2(5, 17)], 3 if i == 0 else 1)
		c.rect(9, 12, 2, 3, 0)
		c.put(9, 16, 0)
		c.outline()
		to.add("barrel", c, Vector2i(10, 25))
	var bags := B.make(44, 24, 4)
	for row in 3:
		for q in 4 - row:
			bags.ball(6.5 + q * 10 + row * 5, 20 - row * 6.5, 6.2, [44, 44, 34, 35, 36], 0.62)
	bags.outline()
	to.add("sandbags", bags, Vector2i(22, 23))
	var sign := B.make(34, 34)
	sign.rect(15, 14, 4, 20, 36)
	sign.rect(15, 14, 1, 20, 34)
	sign.poly([Vector2(1, 2), Vector2(24, 2), Vector2(33, 9), Vector2(24, 16), Vector2(1, 16)], 34)
	sign.rect(1, 15, 24, 1, 36)
	sign.rect(1, 2, 24, 1, 2)
	sign.stamp(5, 6, ["###..#...#", "#...#.#..#", "#.#.#.#..#", "#.#.#.#...", "###..#...#"], {"#": 37})
	sign.outline()
	to.add("sign", sign, Vector2i(17, 33))


## The sign of a gun: a drum skin with a coloured rim and an instrument on it. It rocks, and a light runs round the rim.
static func _pickups(to: Object) -> void:
	for id: String in RIMS:
		for i in 4:
			var c := B.make(24, 24)
			c.ball(12, 12, 10.5, RIMS[id])
			c.disc(12, 12, 8.6, 0)
			c.disc(12, 12, 7.9, 44)
			c.disc(11.5, 11.5, 7.2, 43)
			for q in 8:                         # the pegs of the rim, one of them lit
				var peg := Vector2(12, 12) + Vector2.from_angle(TAU * (q + 0.5) / 8.0) * 9.6
				c.put(int(peg.x), int(peg.y), 1 if q % 4 == i else 0)
			_instrument(c, id, [0, 1, 0, -1][i])
			c.outline()
			to.add("sign_" + id, c, Vector2i(12, 22))
	var note := [".....#..", "....###.", "....#.##", "....#..#", "....#...", ".####...", "######..", "######..", ".####..."]
	for spec: Array in [["note", 3, 21], ["note_big", 47, 48]]:
		for i in 4:
			var c := B.make(14, 14)
			c.stamp(2 + (1 if i == 1 else 0) - (1 if i == 3 else 0), 2, note, {"#": spec[1] if i % 2 == 0 else 1})
			c.outline()
			to.add(spec[0], c, Vector2i(6, 11))
	var fish := B.make(24, 14)
	fish.ball(10, 7, 7.5, [38, 39, 40, 41], 0.62)
	fish.poly([Vector2(16, 7), Vector2(22, 2), Vector2(22, 12)], 40)
	fish.rect(5, 5, 2, 2, 0)
	fish.outline()
	to.add("fish", fish, Vector2i(12, 12))
	var bun := B.make(22, 16)
	bun.ball(11, 9, 9, [34, 34, 35, 36], 0.8, 8)
	bun.rect(2, 8, 18, 2, 47)
	bun.rect(2, 10, 18, 2, 26)
	bun.rect(3, 12, 16, 3, 35)
	bun.put(8, 4, 2)
	bun.put(12, 3, 2)
	bun.put(15, 5, 2)
	bun.outline()
	to.add("bun", bun, Vector2i(11, 15))
	for i in 4:
		var c := B.make(16, 18)
		c.poly([Vector2(3, 1), Vector2(13, 1), Vector2(8, 9)], 26)
		c.rect(7, 1, 2, 7, 43)
		var wide: float = [5.0, 3.5, 1.2, 3.5][i]
		for y in 10:
			var half := wide * sin(PI * (y + 0.5) / 10.0)
			c.rect(roundi(8 - half), 7 + y, maxi(roundi(half * 2.0), 1), 1, 21 if y > 5 else 20)
		c.outline()
		to.add("medal", c, Vector2i(8, 17))


static func _instrument(c: SprCanvas, id: String, rock: int) -> void:
	match id:
		"h":                                    # a snare with two sticks that beat in turn
			c.line(Vector2(5, 5 + rock), Vector2(11, 9), 36, 1)
			c.line(Vector2(18, 5 - rock), Vector2(12, 9), 36, 1)
			c.rect(6, 10, 12, 8, 26)
			c.rect(6, 10, 3, 8, 25)
			for q in 4:
				c.line(Vector2(6 + q * 3, 12), Vector2(8 + q * 3, 16), 43)
			c.rect(5, 10, 14, 2, 21)
			c.rect(5, 17, 14, 1, 22)
		"s":                                    # a squeezebox that breathes
			var wide := 8 + rock
			var left := 12 - wide / 2
			for q in wide:
				c.rect(left + q, 8 + q % 2, 1, 9 - q % 2 * 2, 26 if q % 2 == 0 else 28)
			c.rect(left - 3, 7, 3, 11, 0)
			c.rect(left - 2, 8, 1, 9, 1)
			c.rect(left + wide, 7, 3, 11, 0)
			for q in 3:
				c.put(left + wide + 1, 9 + q * 3, 20)
		"f":                                    # a horn with a flame in its mouth
			c.disc(9, 13, 4.2, 22)
			c.disc(9, 13, 2.0, 43)
			c.line(Vector2(8, 9), Vector2(13, 9), 22, 2)
			c.poly([Vector2(12, 9), Vector2(16, 5), Vector2(16, 14), Vector2(12, 11)], 21)
			c.rect(16, 5, 1, 9, 20)
			c.poly([Vector2(17, 6), Vector2(20, 9 + rock), Vector2(17, 13)], 6)
			c.rect(17, 9, 2, 2, 3)
		"r":                                    # a trombone: a long slide and a wide mouth
			c.line(Vector2(5, 9), Vector2(16, 9), 22, 1)
			c.line(Vector2(7 + rock, 13), Vector2(18, 13), 22, 1)
			c.rect(4, 8, 2, 3, 0)
			c.rect(17, 9, 2, 5, 23)
			c.rect(7 + rock, 13, 2, 4, 23)
			c.line(Vector2(7 + rock, 16), Vector2(14, 16), 22, 1)
			c.poly([Vector2(13, 15), Vector2(17, 13), Vector2(19, 13), Vector2(19, 19), Vector2(17, 19), Vector2(13, 17)], 21)
		"l":                                    # a thin piccolo and its high note
			c.line(Vector2(5, 17 + rock), Vector2(16, 6 + rock), 42, 3)
			c.line(Vector2(5, 16 + rock), Vector2(15, 6 + rock), 40, 1)
			for q in 4:
				c.put(8 + q * 2, 14 - q * 2 + rock, 1)
			c.rect(15, 15, 2, 2, 27)
			c.rect(17, 11, 1, 5, 27)
			c.rect(17, 11, 2, 1, 27)
		"g":                                    # two cymbals: things to throw
			for q in 2:
				var x := 8.5 + q * 6 + rock * (1 - q * 2)
				c.disc(x, 12, 3.4, 23, 1.9)
				c.disc(x, 12, 2.4, 21, 2.2)
				c.disc(x, 12, 1.0, 20, 1.6)


static func _gear(to: Object) -> void:
	for hurt in 3:                              # the shield is a tin tea tray, taller than its man
		var c := B.make(14, 40, 6)
		c.plate(3, 1, 8, 37, B.STEEL, false)
		c.rect(1, 3, 3, 33, 9)
		c.rect(4, 4, 1, 31, 10)
		c.rect(6, 10, 3, 18, 27)
		c.rect(6, 10, 1, 18, 26)
		if hurt > 0:
			c.wreck(2.0 * hurt)
		c.outline()
		to.add("shield", c, Vector2i(6, 38))
	for i in 6:                                 # the white flag of the Hush has a finger on closed lips
		for spec: Array in [["flag", 43, 44, 26], ["flag_red", 26, 27, 43]]:
			var c := B.make(36, 24)
			for x in 32:
				var y := roundi(sin(x * 0.28 - i * TAU / 6.0) * (0.6 + x * 0.075)) + 4
				c.rect(x + 2, y, 1, 16, spec[1] if cos(x * 0.28 - i * TAU / 6.0) > -0.3 else spec[2])
				if (x - 9) * (x - 21) < 0 or x == 9 or x == 21:
					c.rect(x + 2, y + 7, 1, 2, spec[3])
				if x in [14, 15]:
					c.rect(x + 2, y + 3, 1, 9, spec[3])
			c.outline()
			to.add(spec[0], c, Vector2i(1, 11))
	for i in 2:                                 # balloon of the men who come from above
		var c := B.make(44, 52)
		c.ball(22, 20, 18, [25, 26, 26, 27, 28] if i == 0 else [43, 44, 34, 35, 36], 0.95)
		for k: float in [-0.5, 0.0, 0.5]:
			for y in range(4, 37):
				var half := sqrt(maxf(1.0 - pow((y - 20.0) / 17.0, 2.0), 0.0)) * 18.0
				c.put(roundi(22 + half * k), y, 28 if i == 0 else 36)
		c.poly([Vector2(19, 36), Vector2(25, 36), Vector2(27, 40), Vector2(17, 40)], 27 if i == 0 else 35)
		c.outline()
		to.add("balloon", c, Vector2i(22, 40))
	var arrow := B.make(30, 24)
	arrow.poly([Vector2(1, 8), Vector2(16, 8), Vector2(16, 1), Vector2(29, 12), Vector2(16, 23), Vector2(16, 16), Vector2(1, 16)], 26)
	arrow.poly([Vector2(3, 10), Vector2(18, 10), Vector2(18, 5), Vector2(26, 12), Vector2(18, 16), Vector2(18, 13), Vector2(3, 13)], 4)
	arrow.outline()
	to.add("arrow", arrow, Vector2i(15, 12))
	for spec: Array in [[26, 25, 43], [48, 47, 3]]:   # a life: the tall hat of each hero
		var c := B.make(12, 14)
		c.rect(3, 5, 6, 6, spec[0])
		c.rect(3, 5, 2, 6, spec[1])
		c.rect(2, 11, 8, 2, 0)
		c.rect(3, 9, 6, 1, 21)
		c.rect(5, 6, 2, 2, 20)
		c.rect(5, 1, 2, 4, spec[2])
		c.outline()
		to.add("life", c, Vector2i(0, 0))
	var ladder := B.make(14, 40)                # hooked over the edge of a roof
	for x: int in [2, 10]:
		ladder.rect(x, 1, 2, 38, 11)
		ladder.rect(x, 1, 1, 38, 9)
	for q in 6:
		ladder.rect(4, 6 + q * 6, 6, 1, 10)
		ladder.rect(4, 7 + q * 6, 6, 1, 13)
	ladder.outline()
	to.add("ladder", ladder, Vector2i(7, 12))
	var rope := B.make(24, 12)
	for q in 3:
		rope.line(Vector2(2, 3 + q * 3), Vector2(21, 2 + q * 3), 34, 1)
		rope.line(Vector2(2, 4 + q * 3), Vector2(21, 3 + q * 3), 36, 1)
	to.add("rope", rope, Vector2i(12, 6))


## What flies about when something breaks: they are drawn turned by quarters while they fall.
static func _pieces(to: Object) -> void:
	for i in 6:
		for spec: Array in [["bit_wood", B.WOOD], ["bit_steel", B.STEEL], ["bit_olive", B.OLIVE], ["bit_brass", B.BRASS], ["bit_red", B.RED]]:
			var c := B.make(18, 18, 11 + i)
			var ramp: Array = spec[1]
			var points: Array = []
			var many := 4 + i % 3
			var big := 3.0 + (i % 3) * 1.7
			var thin := 0.35 if spec[0] == "bit_wood" else 0.75
			for q in many:
				var a := TAU * q / many + c.rng.randf_range(-0.3, 0.3)
				points.append(Vector2(9 + cos(a) * big * c.rng.randf_range(0.8, 1.4), 9 + sin(a) * big * thin * c.rng.randf_range(0.7, 1.2)))
			c.poly(points, ramp[2])
			c.poly([points[0], points[1], Vector2(9, 9)], ramp[1])
			c.poly([points[1], points[2], Vector2(9, 9)], ramp[0])
			c.outline()
			to.add(spec[0], c, Vector2i(9, 9))
	for i in 2:
		var c := B.make(16, 12)
		c.ball(8, 7, 6.5, [15, 16, 17, 18, 19], 0.7, 7)
		c.rect(0, 7, 16, 2, 17)
		c.outline()
		to.add("helmet", c, Vector2i(8, 8))
	var wheel := B.make(16, 16)
	wheel.ball(8, 8, 7, B.STEEL)
	wheel.disc(8, 8, 3, 14)
	wheel.disc(8, 8, 1.5, 10)
	wheel.outline()
	to.add("wheel", wheel, Vector2i(8, 8))
