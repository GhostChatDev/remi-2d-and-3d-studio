extends RefCounted
## The two big ones, in parts that move by themselves and break off: the scrap crab of the yard and the Great Hush.

const B := preload("res://games/rungun/tools/run_brush.gd")


static func paint(to: Object) -> void:
	_crab(to)
	_hush(to)


## A bar with joints at both ends, the first joint is the pivot; `long` px between the joints.
static func limb(to: Object, name_: String, long: int, thick: int, ramp: Array, joint: Array, hurt: float = 0.0) -> void:
	var r := thick / 2 + 2
	var c := B.make(thick + 10, long + r * 2 + 4, long)
	var mid := (thick + 10) / 2
	c.tube(mid - thick / 2, r + 1, thick, long, ramp)
	for y in range(r + 9, long + r - 5, 11):
		c.rect(mid - thick / 2, y, thick, 1, ramp[-1])
		c.rect(mid - thick / 2, y + 1, thick, 1, ramp[0])
	c.ball(mid, r + 1, r, joint)
	c.ball(mid, long + r + 1, r, joint)
	c.disc(mid, r + 1, 2, joint[-1])
	c.disc(mid, long + r + 1, 2, joint[-1])
	if hurt > 0.0:
		c.wreck(hurt)
	c.outline()
	to.add(name_, c, Vector2i(mid, r + 1))


static func _crab(to: Object) -> void:
	for hurt in 3:
		var c := B.make(150, 84, 21)
		c.ball(74, 50, 62, [20, 21, 22, 23, 24, 28], 0.62, 56)           # the back: a dome of old car doors
		for q in 5:
			c.line(Vector2(24 + q * 24, 54), Vector2(50 + q * 12, 14), 24)
			c.line(Vector2(25 + q * 24, 54), Vector2(51 + q * 12, 14), 20)
		for q in 9:
			c.put(22 + q * 13, 49, 2)
			c.put(23 + q * 13, 50, 0)
		c.plate(10, 52, 128, 15, B.STEEL)
		for x in range(14, 134):                                          # look out
			for y in range(55, 60):
				c.put(x, y, 0 if posmod(x + y, 12) < 6 else 21)
		c.poly([Vector2(20, 66), Vector2(128, 66), Vector2(112, 79), Vector2(36, 79)], 13)
		c.line(Vector2(20, 66), Vector2(128, 66), 11)
		c.ball(106, 34, 17, B.WATER, 0.9)                                 # the driver sits behind glass
		c.disc(104, 38, 7, 42)
		c.ball(104, 37, 5.5, [48, 48, 35, 36], 1.0)
		c.ball(104, 32, 6.0, B.OLIVE, 0.6, 33)
		c.rect(98, 33, 13, 1, 17)
		c.rect(101, 36, 2, 2, 0)
		c.rect(106, 36, 2, 2, 0)
		c.line(Vector2(96, 24), Vector2(102, 20), 1, 2)
		for q in 3:
			c.tube(26 + q * 11, 4 - q, 7, 22, B.DARK)
			c.rect(25 + q * 11, 3 - q, 9, 3, 12)
		if hurt > 0:
			c.wreck(1.5 * hurt)
		c.outline()
		to.add("crab%d" % hurt, c, Vector2i(74, 60))
	limb(to, "crab_thigh", 38, 11, B.BRASS, B.STEEL)
	limb(to, "crab_shin", 44, 8, B.STEEL, B.BRASS)
	limb(to, "crab_arm", 46, 13, B.BRASS, B.STEEL)
	var foot := B.make(26, 14)
	foot.poly([Vector2(2, 13), Vector2(9, 1), Vector2(17, 1), Vector2(24, 13)], 11)
	foot.line(Vector2(9, 1), Vector2(2, 13), 9)
	foot.rect(2, 11, 22, 2, 13)
	foot.outline()
	to.add("crab_foot", foot, Vector2i(13, 5))
	for hurt in 2:
		for spec: Array in [["claw_top", -1.0], ["claw_low", 1.0]]:
			var c := B.make(62, 40, 6)
			var s: float = spec[1]
			c.poly([Vector2(2, 20), Vector2(8, 20 + s * 15), Vector2(34, 20 + s * 17), Vector2(59, 20 + s * 3), Vector2(38, 20 + s * 6), Vector2(18, 20)], 26)
			c.poly([Vector2(8, 20 + s * 15), Vector2(34, 20 + s * 17), Vector2(59, 20 + s * 3), Vector2(36, 20 + s * 12)], 25 if s < 0 else 27)
			for q in 4:
				c.poly([Vector2(20 + q * 9, 20 + s * (2 + q * 1.4)), Vector2(24 + q * 9, 20 - s * 2), Vector2(28 + q * 9, 20 + s * (3 + q * 1.2))], 9)
			c.ball(8, 20, 7, B.STEEL)
			if hurt > 0:
				c.wreck(3.0)
			c.outline()
			to.add("%s%d" % [spec[0], hurt], c, Vector2i(8, 20))
	for hurt in 2:
		var c := B.make(44, 30, 14)
		c.tube(4, 4, 36, 14, [25, 26, 26, 27, 28], true)
		c.rect(4, 16, 9, 12, 26)
		c.rect(31, 16, 9, 12, 26)
		c.rect(4, 23, 9, 5, 9)
		c.rect(31, 23, 9, 5, 9)
		c.rect(18, 0, 8, 6, 12)
		if hurt > 0:
			c.wreck(4.0)
		c.outline()
		to.add("magnet%d" % hurt, c, Vector2i(22, 3))
	var gun := B.make(40, 18)
	gun.tube(0, 4, 32, 10, B.STEEL, true)
	gun.tube(28, 2, 9, 14, B.BRASS, true)
	gun.rect(36, 5, 2, 8, 0)
	gun.outline()
	to.add("crab_gun", gun, Vector2i(4, 9))
	var bale := B.make(34, 30, 8)                                         # pressed scrap: falls from the magnet
	bale.plate(1, 1, 32, 28, B.STEEL, false)
	for q in 26:
		var p := Vector2(bale.rng.randf_range(2, 31), bale.rng.randf_range(2, 27))
		bale.line(p, (p + Vector2(bale.rng.randf_range(-9, 9), bale.rng.randf_range(-6, 6))).clamp(Vector2(2, 2), Vector2(31, 27)), [9, 13, 22, 26, 40, 14][q % 6], 1 + q % 2)
	bale.rect(9, 1, 2, 28, 0)
	bale.rect(23, 1, 2, 28, 0)
	bale.outline()
	to.add("bale", bale, Vector2i(17, 29))


static func _hush(to: Object) -> void:
	for hurt in 4:                                                        # the face, as high as the picture
		var c := B.make(176, 172, 77)
		c.ball(88, 86, 80, [9, 10, 11, 12, 12, 13, 14, 0], 1.02)
		c.rect(10, 96, 156, 60, -1)
		c.tube(14, 90, 148, 56, [10, 11, 12, 12, 13, 13, 14, 0])
		for y: int in [38, 90, 118]:
			c.rect(0, y, 176, 0, 0)
			for x in 176:
				if c.at(x, y) != -1:
					c.put(x, y, 0)
					c.put(x, y + 1, 10)
		for x in range(20, 160, 9):
			for y: int in [42, 94]:
				if c.at(x, y) != -1:
					c.put(x, y, 9)
					c.put(x + 1, y + 1, 0)
		c.rect(84, 8, 8, 82, 22)                                          # crest
		c.rect(84, 8, 2, 82, 20)
		c.rect(91, 8, 1, 82, 24)
		c.poly([Vector2(28, 50), Vector2(82, 62), Vector2(82, 70), Vector2(26, 60)], 13)     # brows
		c.poly([Vector2(148, 50), Vector2(94, 62), Vector2(94, 70), Vector2(150, 60)], 13)
		c.line(Vector2(28, 50), Vector2(82, 62), 9, 2)
		c.line(Vector2(94, 62), Vector2(148, 50), 9, 2)
		for x: int in [54, 122]:                                          # sockets
			c.disc(x, 76, 15, 0)
			c.disc(x, 76, 13, 14)
		c.poly([Vector2(88, 70), Vector2(76, 106), Vector2(100, 106)], 12)
		c.line(Vector2(88, 70), Vector2(76, 106), 9, 2)
		c.line(Vector2(89, 70), Vector2(100, 106), 14, 2)
		c.rect(34, 112, 108, 40, 0)                                       # the mouth: behind the jaw is the fire
		c.rect(32, 110, 112, 3, 21)
		if hurt > 0:
			c.wreck(0.9 * hurt)
			c.line(Vector2(70, 20), Vector2(60 - hurt * 4, 34 + hurt * 6), 0, 2)
			c.line(Vector2(110, 14), Vector2(120, 26 + hurt * 7), 0, 1 + hurt / 2)
		c.outline()
		to.add("hush%d" % hurt, c, Vector2i(88, 86))
	for i in 5:                                                           # eyes: shut, half, open, angry, broken
		var c := B.make(30, 30)
		if i == 4:
			c.disc(15, 15, 12, 32)
			c.disc(15, 15, 9, 33)
			c.line(Vector2(8, 7), Vector2(20, 22), 0, 2)
			c.line(Vector2(21, 8), Vector2(10, 20), 0)
		else:
			c.ball(15, 15, 12, [2, 3, 4, 5] if i < 3 else [2, 25, 26, 27])
			c.disc(15, 15, 5, 28 if i == 3 else 24)
			c.disc(15, 15, 3, 0)
			c.rect(10, 9, 3, 3, 1)
			if i < 2:
				for y in range(2, 22 if i == 0 else 12):
					for x in 30:
						if c.at(x, y) != -1:
							c.put(x, y, 11 if y < (20 if i == 0 else 10) else 13)
		to.add("hush_eye", c, Vector2i(15, 15))
	for hurt in 2:
		var c := B.make(124, 46, 31)                                      # the jaw: a grate
		c.poly([Vector2(3, 3), Vector2(121, 3), Vector2(112, 42), Vector2(12, 42)], 12)
		c.rect(3, 3, 118, 3, 9)
		c.dots(14, 30, 96, 12, 13, 0.6)
		for q in 9:
			c.rect(12 + q * 12, 8, 7, 22, 0)
			c.rect(12 + q * 12, 8, 7, 1, 13)
			c.rect(20 + q * 12, 8, 1, 22, 10)
		c.poly([Vector2(3, 3), Vector2(121, 3), Vector2(118, 8), Vector2(6, 8)], 21)
		c.rect(3, 3, 118, 1, 20)
		if hurt > 0:
			c.wreck(3.0)
		c.outline()
		to.add("hush_jaw%d" % hurt, c, Vector2i(62, 4))
		c = B.make(58, 76, 17)                                            # one giant ear muff
		c.ball(28, 38, 27, [25, 26, 26, 27, 27, 28], 1.3)
		for q in 9:                                                       # stitches
			var a := TAU * q / 9.0
			c.line(Vector2(28, 38) + Vector2(cos(a) * 13, sin(a) * 17), Vector2(28, 38) + Vector2(cos(a) * 24, sin(a) * 31), 28)
			c.line(Vector2(29, 38) + Vector2(cos(a) * 13, sin(a) * 17), Vector2(29, 38) + Vector2(cos(a) * 24, sin(a) * 31), 25)
		c.ball(28, 38, 12, B.BRASS, 1.3)
		c.disc(28, 38, 5, 24, 1.3)
		if hurt > 0:
			c.wreck(4.0, 43)
		c.outline()
		to.add("hush_muff%d" % hurt, c, Vector2i(28, 38))
		c = B.make(64, 58, 23)                                            # the fist
		c.ball(33, 27, 25, B.STEEL, 0.96)
		for q in 4:
			c.ball(9 + q * 14, 43, 8.5, [9, 10, 11, 12, 13], 1.3)
			c.line(Vector2(16 + q * 14, 34), Vector2(16 + q * 14, 54), 0)
		c.rect(13, 0, 38, 11, 21)
		c.rect(13, 0, 38, 2, 20)
		c.rect(13, 9, 38, 2, 24)
		for q in 4:
			c.disc(18 + q * 9, 5, 1.6, 24)
		if hurt > 0:
			c.wreck(4.0)
		c.outline()
		to.add("hush_fist%d" % hurt, c, Vector2i(32, 6))
		c = B.make(60, 40, 29)                                            # the other hand is a gun with three mouths
		c.tube(0, 8, 34, 24, B.OLIVE, true)
		for q in 3:
			c.tube(28, 3 + q * 12, 28, 10, B.STEEL, true)
			c.rect(52, 2 + q * 12, 5, 12, 21)
			c.rect(56, 5 + q * 12, 3, 6, 0)
		if hurt > 0:
			c.wreck(4.0)
		c.outline()
		to.add("hush_gun%d" % hurt, c, Vector2i(6, 20))
	limb(to, "hush_arm", 46, 17, [9, 10, 11, 12, 13, 14], B.BRASS)
	for i in 4:                                                           # the heart: a stove that can be hit
		var c := B.make(46, 44, 3)
		c.ball(23, 22, 20, [22, 23, 24, 28])
		c.disc(23, 22, 15, 0)
		var r: float = 11.0 + [0.0, 1.5, 3.0, 1.5][i]
		c.disc(23, 22, r, 6)
		c.disc(23, 23, r * 0.75, 5)
		c.disc(23, 24, r * 0.5, 3)
		c.disc(23, 24, r * 0.25, 1)
		for q in 3:
			c.rect(14 + q * 8, 7, 2, 30, 0)
		c.outline()
		to.add("hush_heart", c, Vector2i(23, 22))
	var seat := B.make(48, 40, 2)                                         # where the Marshal sits
	seat.ball(24, 30, 22, B.STEEL, 1.0, 34)
	seat.disc(24, 26, 15, 0)
	seat.rect(2, 32, 44, 6, 21)
	seat.rect(2, 32, 44, 1, 20)
	seat.outline()
	to.add("hush_seat", seat, Vector2i(24, 36))
