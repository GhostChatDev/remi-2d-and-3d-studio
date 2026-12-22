extends RefCounted
## The machines: the padded tank, the gyro, the boat, the wall gun, the walker of the heroes, and the cars of the train.

const B := preload("res://games/rungun/tools/run_brush.gd")


static func paint(to: Object) -> void:
	_tank(to)
	_gyro(to)
	_boat(to)
	_turret(to)
	_walker(to)
	_train(to)


static func tracks(c: SprCanvas, x: int, y: int, wide: int, high: int, step: int) -> void:
	c.disc(x + high / 2.0, y + high / 2.0, high / 2.0, 14)
	c.disc(x + wide - high / 2.0, y + high / 2.0, high / 2.0, 14)
	c.rect(x + high / 2, y, wide - high, high, 14)
	var n := maxi((wide - high) / 11, 2)
	for i in n + 1:
		c.ball(x + high / 2.0 + (wide - high) * float(i) / n, y + high / 2.0, high * 0.32, B.STEEL)
		var a := -step * PI / 8.0 + i
		c.put(roundi(x + high / 2.0 + (wide - high) * float(i) / n + cos(a) * high * 0.2), roundi(y + high / 2.0 + sin(a) * high * 0.2), 0)
	for q in range(-1, wide / 4 + 1):
		var at := q * 4 + step
		if at > high / 3 and at < wide - high / 3:
			c.rect(x + at, y - 1, 2, 2, 12)
			c.rect(x + wide - at, y + high - 1, 2, 2, 12)


## Quilted like a winter coat, so that nobody hears it come. Three states: whole, hurt, nearly done.
static func _tank(to: Object) -> void:
	for hurt in 3:
		for i in 4:
			var c := B.make(74, 52, 4)
			c.tube(2, 8, 5, 18, B.DARK)                    # exhaust
			c.rect(1, 6, 7, 3, 12)
			c.poly([Vector2(5, 26), Vector2(12, 18), Vector2(58, 18), Vector2(71, 29), Vector2(68, 38), Vector2(5, 38)], 17)
			for row in 2:                                   # cushions
				for q in 6 - row:
					c.ball(11 + q * 10.5 + row * 4, 32 - row * 9, 6.4, B.OLIVE, 0.78)
			c.line(Vector2(12, 18), Vector2(58, 18), 15)
			c.plate(54, 25, 12, 10, B.STEEL)
			c.rect(57, 28, 6, 3, 0)
			c.rect(58, 29, 2, 1, 3)
			c.rect(4, 36, 66, 3, 19)
			tracks(c, 3, 37, 67, 13, i)
			if hurt > 0:
				c.wreck(1.6 * hurt)
			c.outline()
			to.add("tank%d" % hurt, c, Vector2i(36, 50))
		var top := B.make(46, 30, 7)
		top.ball(21, 22, 18, B.OLIVE, 0.86, 22)
		top.rect(3, 21, 37, 4, 18)
		top.rect(3, 21, 37, 1, 16)
		for q in 3:                                         # a button in every cushion
			top.ball(11 + q * 9, 15 - (q % 2) * 3, 1.8, B.BRASS)
		top.rect(15, 2, 13, 3, 12)                          # the lid
		top.rect(15, 2, 13, 1, 9)
		if hurt > 0:
			top.wreck(1.4 * hurt)
		top.outline()
		to.add("tank_top%d" % hurt, top, Vector2i(21, 24))
	var gun := B.make(34, 14)
	gun.tube(0, 3, 24, 7, [9, 10, 11, 12, 13], true)
	gun.tube(22, 1, 10, 11, [15, 16, 17, 18, 19], true)     # a padded muzzle
	gun.rect(31, 4, 2, 5, 0)
	gun.outline()
	to.add("tank_gun", gun, Vector2i(3, 7))
	var lid := B.make(20, 8)
	lid.ball(10, 6, 9, B.STEEL, 0.5, 6)
	lid.rect(1, 5, 18, 2, 12)
	lid.outline()
	to.add("tank_lid", lid, Vector2i(18, 7))


static func _gyro(to: Object) -> void:
	for hurt in 2:
		var c := B.make(66, 40, 9)
		c.poly([Vector2(2, 14), Vector2(8, 12), Vector2(30, 17), Vector2(30, 23)], 17)       # tail
		c.line(Vector2(2, 14), Vector2(30, 18), 15)
		c.poly([Vector2(1, 4), Vector2(8, 6), Vector2(10, 16), Vector2(3, 16)], 26)
		c.line(Vector2(1, 4), Vector2(3, 16), 25)
		c.ball(42, 20, 15, B.OLIVE, 0.8)
		c.ball(49, 17, 9, B.WATER, 0.86)
		c.rect(43, 16, 1, 9, 19)
		c.line(Vector2(40, 23), Vector2(57, 21), 19)
		c.rect(39, 3, 4, 6, 12)
		c.rect(30, 32, 28, 2, 12)
		c.rect(30, 32, 28, 1, 9)
		c.line(Vector2(36, 30), Vector2(34, 33), 13, 2)
		c.line(Vector2(50, 30), Vector2(52, 33), 13, 2)
		c.stamp(33, 18, ["#...#", ".###."], {"#": 3})
		if hurt > 0:
			c.wreck(2.4)
		c.outline()
		to.add("gyro%d" % hurt, c, Vector2i(42, 20))
	for i in 3:
		var c := B.make(80, 8)
		var half: int = [37, 26, 12][i]
		c.rect(40 - half, 3, half * 2, 2, 10 if i == 0 else 11)
		c.rect(40 - half, 3, half * 2, 1, 9)
		c.dots(3, 2, 74, 4, 11, 0.24)
		c.rect(38, 2, 4, 5, 13)
		to.add("rotor", c, Vector2i(40, 5))
	var bomb := B.make(12, 18)
	bomb.ball(6, 11, 5, B.RED, 1.15)
	bomb.poly([Vector2(2, 1), Vector2(10, 1), Vector2(6, 7)], 13)
	bomb.outline()
	to.add("bomb", bomb, Vector2i(6, 10))


static func _boat(to: Object) -> void:
	for hurt in 2:
		var c := B.make(120, 46, 5)
		c.poly([Vector2(2, 20), Vector2(118, 14), Vector2(106, 44), Vector2(8, 44)], 12)
		c.poly([Vector2(5, 32), Vector2(111, 32), Vector2(106, 44), Vector2(8, 44)], 27)
		c.dots(8, 24, 100, 8, 13, 0.5)
		c.line(Vector2(2, 20), Vector2(118, 14), 9, 2)
		c.line(Vector2(4, 32), Vector2(111, 32), 43)
		for q in 5:
			c.lamp(22 + q * 15, 26, 2.4, q != 2)
		c.plate(12, 2, 34, 17, B.STEEL)
		c.rect(16, 6, 25, 6, 0)
		c.rect(17, 7, 23, 4, 40)
		c.rect(17, 7, 23, 1, 38)
		if hurt > 0:
			c.wreck(3.0)
		c.outline()
		to.add("boat%d" % hurt, c, Vector2i(60, 34))


static func _turret(to: Object) -> void:
	for hurt in 2:
		var c := B.make(30, 30, 3)
		c.plate(1, 20, 28, 9, B.STEEL)
		c.ball(15, 20, 12, B.STEEL, 1.0, 20)
		c.lamp(15, 14, 3.4, hurt == 0, [25, 26, 27])
		if hurt > 0:
			c.wreck(4.0)
		c.outline()
		to.add("turret%d" % hurt, c, Vector2i(15, 28))
	var gun := B.make(22, 10)
	gun.tube(0, 2, 20, 6, B.STEEL, true)
	gun.rect(16, 1, 4, 8, 12)
	gun.rect(16, 1, 4, 1, 9)
	gun.outline()
	to.add("turret_gun", gun, Vector2i(2, 5))


## A drum on two legs: the walker of the band. The rider looks out of the top, the horn is its gun.
static func _walker(to: Object) -> void:
	for hurt in 2:
		var c := B.make(50, 40, 12)
		c.tube(4, 9, 40, 26, [25, 26, 26, 27, 28])
		for q in 6:                                     # the cords of the drum
			c.line(Vector2(6 + q * 7, 11), Vector2(9 + q * 7, 32), 43)
			c.line(Vector2(13 + q * 7, 11), Vector2(10 + q * 7, 32), 44)
		c.tube(2, 6, 44, 5, B.BRASS, true)
		c.tube(2, 32, 44, 5, B.BRASS, true)
		c.rect(10, 4, 26, 3, 28)
		c.ball(24, 21, 6.5, B.BRASS)
		c.stamp(21, 17, ["..#..", "..##.", "..#..", "###..", "###.."], {"#": 24})
		if hurt > 0:
			c.wreck(3.0)
		c.outline()
		to.add("walker%d" % hurt, c, Vector2i(24, 36))
	var up := B.make(12, 26)
	up.tube(2, 2, 8, 21, B.STEEL)
	up.ball(6, 4, 4.4, B.BRASS)
	up.ball(6, 21, 4.4, B.BRASS)
	up.outline()
	to.add("walker_thigh", up, Vector2i(6, 4))
	var low := B.make(12, 24)
	low.tube(3, 1, 6, 19, B.STEEL)
	low.rect(3, 8, 6, 2, 26)
	low.outline()
	to.add("walker_shin", low, Vector2i(6, 2))
	var foot := B.make(28, 12)
	foot.poly([Vector2(2, 11), Vector2(4, 4), Vector2(14, 1), Vector2(26, 7), Vector2(27, 11)], 21)
	foot.line(Vector2(4, 4), Vector2(14, 1), 20)
	foot.rect(2, 9, 25, 2, 23)
	foot.outline()
	to.add("walker_foot", foot, Vector2i(11, 10))
	var horn := B.make(38, 22)
	horn.tube(0, 8, 24, 6, B.BRASS, true)
	horn.poly([Vector2(20, 8), Vector2(35, 1), Vector2(35, 21), Vector2(20, 14)], 21)
	horn.poly([Vector2(20, 8), Vector2(35, 1), Vector2(35, 7), Vector2(20, 10)], 20)
	horn.poly([Vector2(20, 12), Vector2(35, 16), Vector2(35, 21), Vector2(20, 14)], 23)
	horn.rect(34, 1, 3, 20, 20)
	horn.rect(5, 6, 3, 10, 22)
	horn.outline()
	to.add("walker_horn", horn, Vector2i(4, 11))


## Cars of the train: the roof is the floor of the stage, so each picture hangs under it.
static func _train(to: Object) -> void:
	for kind in 3:
		var c := B.make(260, 74, 30 + kind)
		var ramp: Array = [B.RED, B.OLIVE, B.STEEL][kind]
		c.plate(2, 0, 254, 54, ramp, false)
		for q in range(0, 254, 8):                          # boards
			c.rect(2 + q, 6, 1, 46, ramp[-1])
			c.rect(3 + q, 6, 1, 46, ramp[0] if q % 24 == 0 else ramp[1])
		c.rect(0, 0, 258, 6, 13)
		c.rect(0, 0, 258, 1, 9)
		c.rect(0, 1, 258, 2, 11)
		for q in range(6, 256, 12):
			c.put(q, 3, 9)
			c.put(q + 1, 4, 0)
		if kind == 2:                                       # rows of cells, cloth over the bars
			for q in 5:
				c.rect(14 + q * 48, 14, 34, 26, 0)
				for k in 7:
					c.rect(16 + q * 48 + k * 5, 14, 2, 26, 10)
				c.poly([Vector2(13 + q * 48, 13), Vector2(49 + q * 48, 13), Vector2(47 + q * 48, 19 + q % 2 * 4), Vector2(15 + q * 48, 22)], 44)
		else:
			for q in 3:
				c.rect(20 + q * 80, 10, 50, 36, ramp[-1])
				c.plate(22 + q * 80, 12, 46, 32, ramp, false)
				c.line(Vector2(24 + q * 80, 40), Vector2(65 + q * 80, 15), ramp[0], 2)
				c.rect(62 + q * 80, 26, 3, 7, 21)
		c.rect(2, 50, 254, 5, 14)
		c.rect(2, 50, 254, 1, 12)
		for q in [26, 58, 198, 230]:
			c.ball(q, 63, 10, B.STEEL)
			c.disc(q, 63, 6, 14)
			c.ball(q, 63, 3, B.BRASS)
		for q: int in [28, 200]:
			c.rect(q, 61, 32, 3, 11)
			c.rect(q, 61, 32, 1, 9)
		to.add("car", c, Vector2i(2, 0))
	var link := B.make(24, 12)
	link.rect(0, 3, 24, 4, 13)
	link.rect(0, 3, 24, 1, 10)
	link.ball(12, 5, 4, B.STEEL)
	to.add("link", link, Vector2i(0, 0))
	for i in 4:                                             # the engine, with its bell packed in cloth
		var c := B.make(200, 92, 40)
		c.tube(70, 18, 118, 42, [10, 11, 12, 13, 14, 0], true)
		for q in 4:
			c.rect(78 + q * 28, 18, 3, 42, 22)
			c.rect(78 + q * 28, 18, 1, 42, 20)
		c.plate(4, 4, 68, 66, B.RED)
		c.rect(0, 0, 76, 6, 13)
		c.rect(0, 0, 76, 1, 9)
		c.rect(14, 14, 20, 20, 0)
		c.rect(16, 16, 16, 16, 4)
		c.rect(16, 16, 16, 3, 2)
		c.rect(42, 14, 20, 20, 0)
		c.rect(44, 16, 16, 16, 4)
		c.tube(158, 0, 16, 20, B.DARK)
		c.rect(154, 0, 24, 4, 12)
		c.ball(116, 16, 9, [43, 44, 34, 35], 0.9, 18)
		c.rect(107, 17, 18, 2, 26)
		c.lamp(190, 30, 5.5)
		c.poly([Vector2(176, 88), Vector2(182, 66), Vector2(199, 88)], 26)
		c.rect(4, 66, 184, 6, 14)
		for q in [22, 54, 92, 122, 152]:
			c.ball(q, 78, 12, B.RED)
			c.disc(q, 78, 8, 14)
			for k in 4:
				var a := TAU * k / 4.0 + i * TAU / 16.0
				c.line(Vector2(q, 78), Vector2(q, 78) + Vector2.from_angle(a) * 8, 26)
			c.ball(q, 78, 3, B.BRASS)
		var crank := Vector2.from_angle(i * TAU / 4.0) * 5.0
		c.line(Vector2(92, 78) + crank, Vector2(152, 78) + crank, 9, 3)
		c.outline()
		to.add("engine", c, Vector2i(0, 0))
