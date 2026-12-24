extends RefCounted
## Explosions in three sizes, muzzle fire, flames, smoke, splashes, and all shots.

const B := preload("res://games/rungun/tools/run_brush.gd")


static func paint(to: Object) -> void:
	for spec: Array in [["boom_s", 13, 11, 8], ["boom_m", 27, 15, 13], ["boom_l", 48, 19, 20]]:
		var r: int = spec[1]
		var size := int(r * 3.0)
		for i in int(spec[2]):
			var c := B.make(size, size + r / 2, 5)
			c.blast(size / 2.0, size * 0.62, r, float(i) / (spec[2] - 1), spec[3])
			to.add(spec[0], c, Vector2i(size / 2, int(size * 0.62)))
	_smoke(to)
	_flames(to)
	_flashes(to)
	_shots(to)
	_water(to)


static func _smoke(to: Object) -> void:
	for i in 8:
		var k := i / 7.0
		var c := B.make(20, 20, 3)
		c.disc(10, 10, 3.0 + 4.0 * k, [31, 30, 30, 30, 31, 31, 32, 32][i])
		c.disc(9, 8.5, 1.5 + 2.6 * k, [30, 29, 29, 29, 30, 30, 31, 31][i])
		c.disc(12.5, 11, 1.5 + 2.0 * k, 32)
		for y in 20:
			for x in 20:
				if not SprCanvas.dot(x, y, 1.25 - k * 1.1):
					c.put(x, y, -1)
		to.add("puff", c, Vector2i(10, 10))
	for i in 5:
		var c := B.make(26, 10, 4)
		for q in 5:
			c.disc(4 + q * 4.4 + (q - 2) * i * 0.4, 7 - i * 0.5 - (q % 2), maxf(2.8 - i * 0.45, 0.6), 29 if q % 2 else 30)
		to.add("dust", c, Vector2i(13, 9))


## flame: what the flame thrower blows, from a small white tongue to a red cloud. fire: burns on the ground and on people.
static func _flames(to: Object) -> void:
	for i in 9:
		var k := i / 8.0
		var c := B.make(40, 40, 20 + i)
		var r := 3.0 + 10.5 * sin(minf(k * 1.25, 1.0) * PI * 0.5) * (1.0 - 0.5 * maxf(k - 0.7, 0.0) / 0.3)
		for layer: Array in [[1.0, [6, 5, 5, 6, 6, 7, 7, 8, 33][i]], [0.74, [4, 4, 4, 5, 5, 6, 6, 7, 32][i]], [0.48, [2, 3, 3, 3, 4, 4, 5, 6, 31][i]], [0.24, [1, 1, 2, 2, 3, 3, 4, 5, 30][i]]]:
			for q in 7:
				var a := TAU * q / 7.0 + i * 0.7
				c.disc(20 + cos(a) * r * 0.42 * layer[0], 20 + sin(a) * r * 0.42 * layer[0], r * 0.62 * layer[0], layer[1])
		if k > 0.75:
			for y in 40:
				for x in 40:
					if not SprCanvas.dot(x, y, 1.0 - (k - 0.75) * 2.4):
						c.put(x, y, -1)
		to.add("flame", c, Vector2i(20, 20))
	for i in 6:
		var c := B.make(16, 24, 3)
		for layer: Array in [[1.0, 6], [0.76, 5], [0.52, 4], [0.28, 2]]:
			for y in 22:
				var up := y / 21.0
				var wide: float = 6.4 * sin(PI * pow(1.0 - up, 0.62) * 0.86 + 0.25) * layer[0] * (1.0 - up * (1.0 - layer[0]))
				var sway := sin(up * 5.0 + i * TAU / 6.0) * up * 3.0
				if up < layer[0] * (0.86 + 0.14 * sin(i * TAU / 6.0)):
					c.rect(roundi(8 + sway - wide), 23 - y, roundi(wide * 2.0), 1, layer[1])
		to.add("fire", c, Vector2i(8, 23))


static func _star(c: SprCanvas, at: Vector2, long: float, wide: float, ends: int, turn: float, color: int) -> void:
	var points: Array = []
	for i in ends * 2:
		var a := TAU * i / (ends * 2) + turn
		points.append(at + Vector2.from_angle(a) * (long if i % 2 == 0 else wide))
	c.poly(points, color)


static func _flashes(to: Object) -> void:
	for i in 3:                                    # a small star
		var c := B.make(24, 24)
		var r: float = [6.0, 9.0, 6.0][i]
		_star(c, Vector2(12, 12), r, r * 0.42, 5, i * 0.5, [3, 4, 5][i])
		_star(c, Vector2(12, 12), r * 0.62, r * 0.3, 5, i * 0.5, 1)
		to.add("flash_s", c, Vector2i(9, 12))
	for i in 4:                                    # a long tongue with side flames, for the big guns
		var c := B.make(48, 32)
		var long: float = [16.0, 30.0, 24.0, 12.0][i]
		for layer: Array in [[1.0, 5], [0.78, 4], [0.52, 1]]:
			var k: float = layer[0]
			c.poly([Vector2(6, 16 - 5 * k), Vector2(6 + long * 0.45, 16 - 7 * k), Vector2(6 + long * k, 16), Vector2(6 + long * 0.45, 16 + 7 * k), Vector2(6, 16 + 5 * k)], layer[1])
			for side: float in [-1.0, 1.0]:
				c.poly([Vector2(5, 16), Vector2(8 + long * 0.34 * k, 16 + side * (5 + long * 0.32) * k), Vector2(13, 16)], layer[1])
		to.add("flash_g", c, Vector2i(6, 16))
	for i in 5:                                    # the wide cone of the scatter gun
		var c := B.make(72, 56, 9 + i)
		var k := i / 4.0
		for q in 22:
			var a := c.rng.randf_range(-0.42, 0.42)
			var far := c.rng.randf_range(0.2, 1.0) * (26.0 + 36.0 * minf(k * 1.8, 1.0))
			var p := Vector2(6, 28) + Vector2(cos(a), sin(a)) * far
			var r := (4.5 + 3.0 * c.rng.randf()) * (1.0 - k * 0.75)
			c.disc(p.x, p.y, r, [4, 5, 6, 7, 32][i])
			c.disc(p.x - 0.5, p.y - 0.5, r * 0.6, [2, 3, 4, 5, 31][i])
			if k < 0.6:
				c.disc(p.x - 1, p.y - 1, r * 0.3, 1)
		to.add("flash_w", c, Vector2i(6, 28))
	for i in 4:                                    # where a shot lands
		var c := B.make(18, 18)
		_star(c, Vector2(9, 9), [3.0, 6.5, 8.0, 5.0][i], [2.0, 2.4, 1.6, 0.7][i], 4, i * 0.4, [2, 3, 4, 5][i])
		c.disc(9, 9, [2.5, 2.6, 1.6, 0.0][i], 1)
		to.add("spark", c, Vector2i(9, 9))
	for i in 3:                                    # both ends of the laser
		var c := B.make(22, 22)
		c.disc(11, 11, 8.0 + i, 40)
		c.disc(11, 11, 6.0 + i, 39)
		_star(c, Vector2(11, 11), 10.0 + i * 0.5, 4.0, 6, i * 0.35, 38)
		c.disc(11, 11, 4.0, 1)
		to.add("laser_end", c, Vector2i(11, 11))


static func _shots(to: Object) -> void:
	for spec: Array in [["pea", 9, 3, [4, 3, 1]], ["bullet", 13, 3, [5, 3, 1]], ["pellet", 9, 5, [6, 4, 2]]]:
		var c := B.make(spec[1] + 2, 9)
		for k in 3:
			var n: float = [1.0, 0.72, 0.42][k]
			var half: float = spec[2] * 0.5 * n
			c.poly([Vector2(1 + spec[1] * (1.0 - n) * 0.8, 4.5), Vector2(1 + spec[1] * 0.7, 4.5 - half), Vector2(1 + spec[1] * (0.8 + 0.2 * n), 4.5), Vector2(1 + spec[1] * 0.7, 4.5 + half)], spec[3][k])
		to.add(spec[0], c, Vector2i(spec[1] - 2, 4))
	for i in 4:                                    # slow and round with a dark edge: these are dangerous
		for spec: Array in [["orb", 3.4], ["orb_big", 6.0]]:
			var r: float = spec[1]
			var c := B.make(20, 20)
			c.disc(10, 10, r + 1.5, 28)
			c.disc(10, 10, r + 0.5, [26, 25, 45, 25][i])
			c.disc(10, 10, r * 0.72, [45, 2, 1, 2][i])
			c.disc(9.4, 9.4, r * 0.38, 1)
			to.add(spec[0], c, Vector2i(10, 10))
	for i in 2:
		var c := B.make(26, 12)
		c.tube(5, 3, 14, 6, [9, 10, 12, 13], true)
		c.poly([Vector2(19, 3), Vector2(25, 6), Vector2(19, 9)], 26)
		c.poly([Vector2(5, 3), Vector2(1, 0), Vector2(9, 3)], 27)
		c.poly([Vector2(5, 9), Vector2(1, 12), Vector2(9, 9)], 27)
		c.rect(12, 3, 2, 6, 21)
		c.rect(0 if i else 2, 5, 5, 2, 3)
		c.outline()
		to.add("rocket", c, Vector2i(13, 6))
	for i in 8:
		var a := TAU * i / 8.0
		var c := B.make(17, 17)                    # the grenade of the heroes: a small cymbal bell with a fuse
		c.ball(8.5, 8.5, 4.2, B.BRASS)
		c.line(Vector2(8, 8) + Vector2.from_angle(a) * 4.0, Vector2(8, 8) + Vector2.from_angle(a) * 6.0, 12, 1)
		c.disc(8.5 + cos(a) * 6.5, 8.5 + sin(a) * 6.5, 1.5, [1, 3, 5][i % 3])
		c.outline()
		to.add("grenade", c, Vector2i(8, 8))
		c = B.make(17, 17)                         # the Hush throw stuffed socks
		var d := Vector2.from_angle(a)
		c.line(Vector2(8, 8) - d * 4.0, Vector2(8, 8) + d * 3.0, 26, 3)
		c.line(Vector2(8, 8) + d * 3.0, Vector2(8, 8) + d * 3.0 + d.orthogonal() * 3.0, 43, 3)
		c.outline()
		to.add("sock", c, Vector2i(9, 9))
		c = B.make(19, 19)
		c.ball(9.5, 9.5, 6.0, B.DARK)
		c.disc(9.5 + cos(a) * 6.5, 9.5 + sin(a) * 6.5, 1.6, 4 if i % 2 else 2)
		c.outline()
		to.add("ball", c, Vector2i(9, 9))
	for i in 2:
		var c := B.make(22, 8)                     # harpoon of the divers
		c.rect(1, 3, 15, 2, 11)
		c.rect(1, 3, 15, 1, 9)
		c.poly([Vector2(15, 0), Vector2(22, 4), Vector2(15, 8)], 21)
		c.outline()
		to.add("harpoon", c, Vector2i(11, 4))
	for i in 4:
		var c := B.make(7, 7)                      # empty shells that hop on the floor
		var d := Vector2.from_angle(PI * i / 4.0)
		c.line(Vector2(3, 3) - d * 1.6, Vector2(3, 3) + d * 1.6, 21, 1)
		c.put(roundi(3 + d.x * 1.8), roundi(3 + d.y * 1.8), 2)
		to.add("shell", c, Vector2i(3, 3))


static func _water(to: Object) -> void:
	for i in 8:
		var k := i / 7.0
		var c := B.make(40, 36, 7)
		for q in 15:
			var a := -PI * (0.12 + 0.76 * q / 14.0)
			var fast := 1.0 + 0.5 * float((q * 7) % 5) / 4.0
			var t := k * 1.5
			var p := Vector2(20 + cos(a) * 11.0 * t * fast, 32 + sin(a) * 29.0 * t * fast + 25.0 * t * t)
			if p.y < 33:
				c.disc(p.x, p.y, 2.5 * (1.0 - k * 0.7), 39 if q % 2 else 38)
		c.rect(int(20 - 6 - 11 * k), 32, int(12 + 22 * k), 1, 38 if i < 5 else 39)
		if i < 4:
			c.poly([Vector2(14, 33), Vector2(17, 33 - 15 * sin(PI * (k + 0.2))), Vector2(20, 33 - 22 * sin(PI * (k + 0.2))), Vector2(24, 33 - 13 * sin(PI * (k + 0.2))), Vector2(26, 33)], 39)
			c.poly([Vector2(17, 33), Vector2(20, 33 - 17 * sin(PI * (k + 0.2))), Vector2(23, 33)], 38)
		to.add("splash", c, Vector2i(20, 33))
