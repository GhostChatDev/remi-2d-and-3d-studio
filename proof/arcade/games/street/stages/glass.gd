extends RefCounted
## Kolar's glassworks at midnight: a furnace that breathes, shelves of coloured glass, rain on the tall windows.

const TITLE: String = "KOLAR GLASSWORKS"
const HAZE := Color(0.06, 0.10, 0.15, 0.62)      # the dark of the hall, over the people who look on
const LAYERS: Array = [["sky", 0.10], ["mid", 0.42], ["near", 0.70], ["floor", 1.0]]
##                       0 line 1..4 cold blue-green           5..8 brick          9..12 fire             13 iron 14 violet glass 15 green glass
const COLORS: String = "0a0c18 10202e 1b3a48 347080 86c8c4 2e1420 52202c 843a36 b4603c 8a1e2a e4502a ff9c3a fff0a8 3a3a50 8a5ac8 4ac880"
const FIRE := Vector2(338, 176)       # the mouth of the furnace in the middle layer


static func paint(layer: String, c: SprCanvas) -> void:
	match layer:
		"sky": _windows(c)
		"mid": _mid(c)
		"near": _near(c)
		"floor": _floor(c)


## The outer wall: tall windows with the town in the rain behind them.
static func _windows(c: SprCanvas) -> void:
	c.rect(0, 0, c.w, c.h, 5)
	c.bricks(0, 0, c.w, 240, 16, 8, 5, 6, 0, 1)
	for i in 5:
		var x := 14 + i * 102
		c.rect(x - 4, 52, 74, 160, 0)
		c.disc(x + 33, 54, 37, 0, 0.8)
		c.rect(x, 54, 66, 154, 1)
		c.disc(x + 33, 56, 33, 1, 0.8)
		for y in range(30, 208):                           # dim light of the town, rising from below
			for xx in range(x, x + 66):
				if c.at(xx, y) == 1 and SprCanvas.dot(xx, y, clampf((y - 60) / 170.0, 0, 0.9)):
					c.put(xx, y, 2)
		for k in 5:
			var hx := x + k * 14
			var hy := 178 - c.rng.randi_range(0, 34)
			c.rect(hx, hy, 13, 208 - hy, 1)
			for w in 4:
				if c.rng.randf() < 0.5:
					c.rect(hx + 3 + w % 2 * 5, hy + 5 + w / 2 * 9, 3, 4, 11 if c.rng.randf() < 0.4 else 3)
		for bar in range(0, 67, 22):
			c.rect(x + bar - 1, 34, 3, 176, 13)
			c.rect(x + bar - 1, 34, 1, 176, 3)
		for bar in range(64, 208, 28):
			c.rect(x, bar, 66, 2, 13)
			c.rect(x, bar, 66, 1, 3)
		c.rect(x - 6, 208, 78, 5, 7)
		c.rect(x - 6, 208, 78, 1, 8)
	c.dots(0, 216, c.w, 90, 0, 0.6)


static func _shelf(c: SprCanvas, x: int, y: int, wide: int) -> void:
	c.rect(x, y, wide, 3, 7)
	c.rect(x, y, wide, 1, 11)
	c.rect(x, y + 3, wide, 2, 0)
	var at := x + 3
	while at < x + wide - 10:
		var kind := c.rng.randi() % 5
		var tone: int = [4, 14, 15, 11, 3][c.rng.randi() % 5]
		var dark: int = {4: 3, 14: 9, 15: 2, 11: 10, 3: 2}[tone]
		match kind:
			0:                                             # a round flask
				c.disc(at + 5, y - 6, 5.5, tone)
				c.disc(at + 6, y - 5, 4, dark)
				c.disc(at + 5, y - 6, 3.4, tone)
				c.rect(at + 4, y - 17, 3, 8, tone)
				c.rect(at + 3, y - 18, 5, 1, 4)
			1:                                             # a tall bottle
				c.rect(at + 1, y - 15, 7, 15, tone)
				c.rect(at + 6, y - 15, 2, 15, dark)
				c.rect(at + 3, y - 21, 3, 6, tone)
			2:                                             # a bowl
				c.poly([Vector2(at, y - 9), Vector2(at + 13, y - 9), Vector2(at + 9, y - 1), Vector2(at + 4, y - 1)], tone)
				c.rect(at, y - 9, 13, 1, 12)
			3:                                             # a vase
				for k in 18:
					var half := 2 + roundi(2.4 * sin(k * 0.27 + 0.5))
					c.rect(at + 5 - half, y - 18 + k, half * 2, 1, tone)
					c.rect(at + 4 + half, y - 18 + k, 1, 1, dark)
			4:                                             # a glass bird
				c.disc(at + 6, y - 6, 4, tone, 0.8)
				c.disc(at + 9, y - 10, 2.4, tone)
				c.line(Vector2(at + 2, y - 7), Vector2(at - 1, y - 11), tone)
				c.put(at + 12, y - 10, 11)
		c.put(at + 3, y - 9, 12)
		c.put(at + 3, y - 8, 12)
		at += c.rng.randi_range(13, 18)


static func _mid(c: SprCanvas) -> void:
	for x: int in [26, 214, 452, 598]:                     # iron columns with rivets and arches between them
		c.tube(x, 0, 13, 250, [3, 13, 13, 2, 1, 0])
		for y in range(12, 230, 22):
			c.rect(x - 2, y, 17, 5, 13)
			c.rect(x - 2, y, 17, 1, 3)
			c.put(x + 2, y + 2, 4)
			c.put(x + 9, y + 2, 4)
	for pair: Array in [[39, 214], [227, 452], [465, 598]]:
		for k in 60:
			var t := k / 59.0
			var y := 44 - sin(PI * t) * 30
			c.rect(int(lerpf(pair[0], pair[1], t)), int(y), 5, 5, 13)
			c.rect(int(lerpf(pair[0], pair[1], t)), int(y), 5, 1, 3)
		c.rect(pair[0], 40, 4, 10, 13)
	var f := Vector2i(FIRE)                                # the furnace: a round tower of brick with an iron mouth
	for y in range(78, 246):
		var half := 62 + maxi(0, (y - 78) / 7) if y > 96 else 40 + int((y - 78) * 1.25)
		for xx in range(f.x - half, f.x + half):
			var row := y / 7
			var side := float(xx - f.x) / half
			var brick := absi(hash(Vector2i(int((xx + (6 if row % 2 else 0)) / 12.0), row))) % 5
			var tone: int = [7, 7, 6, 7, 8][brick]
			if y % 7 == 0 or (xx + (6 if row % 2 else 0)) % 12 == 0:
				tone = 5
			if absf(side) > 0.72 and SprCanvas.dot(xx, y, (absf(side) - 0.72) * 3.0):
				tone = 5 if absf(side) < 0.93 else 0
			c.put(xx, y, tone)
		c.put(f.x - half, y, 0)
		c.put(f.x + half, y, 0)
	c.tube(f.x - 17, -4, 34, 86, [8, 7, 7, 6, 5, 0])
	for band: int in [22, 60, 104, 214]:
		var half := 20 if band < 80 else 64 + (band - 78) / 7
		c.rect(f.x - half, band, half * 2, 5, 13)
		c.rect(f.x - half, band, half * 2, 1, 3)
		for k in range(4, half * 2, 13):
			c.put(f.x - half + k, band + 2, 4)
	c.disc(f.x, f.y, 37, 0)
	c.disc(f.x, f.y, 35, 13)
	c.disc(f.x - 1, f.y - 1, 34, 13)
	for k in 14:
		var a := TAU * k / 14.0
		c.disc(f.x + cos(a) * 32, f.y + sin(a) * 32, 1.6, 4)
	c.disc(f.x, f.y, 28, 0)
	c.disc(f.x, f.y + 1, 26, 9)
	for side: float in [-1.0, 1.0]:                        # light of the fire on the bricks
		c.glow(f.x + side * 44, f.y, 34, 10, 0.4, false)
	for shelf: Array in [[52, 92, 148], [52, 130, 148], [52, 168, 148], [478, 100, 112], [478, 140, 112], [478, 180, 112]]:
		c.rect(shelf[0], shelf[1] - 34, shelf[2], 36, 1)
		c.dots(shelf[0], shelf[1] - 34, shelf[2], 36, 2, 0.4)
		_shelf(c, shelf[0], shelf[1], shelf[2])
	for x: int in [48, 199, 474, 589]:
		c.rect(x, 58, 4, 180, 7)
		c.rect(x, 58, 1, 180, 8)
	c.rect(0, 212, c.w, 70, 0)
	c.dots(0, 206, c.w, 12, 0, 0.5)


static func _near(c: SprCanvas) -> void:
	for x: int in [26, 520]:                               # benches with tools
		c.rect(x, 200, 118, 6, 7)
		c.rect(x, 200, 118, 1, 11)
		c.rect(x + 4, 206, 5, 34, 6)
		c.rect(x + 108, 206, 5, 34, 6)
		c.rect(x + 4, 222, 108, 3, 6)
		c.rect(x + 14, 208, 44, 12, 13)
		c.rect(x + 14, 208, 44, 1, 3)
		for k in 4:
			c.rect(x + 18 + k * 10, 213, 6, 1, 4)
		_shelf(c, x + 62, 200, 52)
		c.line(Vector2(x + 8, 198), Vector2(x + 56, 192), 13, 2)
		c.line(Vector2(x + 8, 198), Vector2(x + 56, 192), 4)
		c.disc(x + 58, 191, 5, 11)
		c.disc(x + 57, 190, 3, 12)
	for x: int in [176, 470]:                              # chains with hooks
		for y in range(0, 122, 5):
			c.rect(x, y, 3, 4, 13)
			c.put(x, y, 4)
			c.rect(x + 1, y + 1, 1, 2, 0)
		c.line(Vector2(x + 1, 122), Vector2(x + 1, 132), 13, 2)
		c.line(Vector2(x + 1, 132), Vector2(x - 6, 135), 13, 2)
		c.line(Vector2(x - 6, 135), Vector2(x - 7, 128), 13, 2)
	for tub: int in [226, 420]:                            # tubs with water and long pipes
		c.tube(tub, 212, 30, 26, [8, 7, 7, 6, 5, 0])
		c.rect(tub - 1, 217, 32, 2, 13)
		c.rect(tub - 1, 231, 32, 2, 13)
		c.rect(tub + 1, 211, 28, 2, 3)
		for k in 4:
			var top := Vector2(tub + 2 + k * 9 - 6, 158 + k * 5 % 11)
			c.line(top, Vector2(tub + 8 + k * 5, 212), 13, 2)
			c.line(top, Vector2(tub + 8 + k * 5, 212), 4)
			c.disc(top.x + 1, top.y, 3.4, [11, 4, 14, 15][k])
			c.put(int(top.x), int(top.y) - 1, 12)
	c.rect(0, 238, c.w, 70, 0)


## Iron plates with rivets; the light of the furnace lies across them.
static func _floor(c: SprCanvas) -> void:
	var mid := c.w / 2.0
	var rows: Array[int] = [0, 7, 18, 34, 58, 90]
	for r in rows.size() - 1:
		for y in range(rows[r], mini(rows[r + 1], c.h)):
			var f := StrStage.row_factor(StrStage.FLOOR_TOP + y)
			for x in c.w:
				var ground := (x - mid) / f + (24.0 if r % 2 else 0.0)
				var inside := fposmod(ground, 48.0) * f
				var kind := absi(hash(Vector2i(floori(ground / 48.0), r))) % 4
				var tone: int = [13, 1, 13, 2][kind]
				if y == rows[r] or inside < 1.0:
					tone = 0
				elif y == rows[r] + 1:
					tone = 3
				elif (x + y * 2) % 8 == 0 and kind != 1:
					tone = 2
				var d := Vector2((x - mid - 20.0) / (150.0 * f), (y - 12) / 50.0).length()
				if tone != 0 and SprCanvas.dot(x, y, 0.75 * (1.0 - d)):
					tone = 7 if d > 0.6 else 10 if d > 0.28 else 11
				elif tone != 0 and SprCanvas.dot(x, y, 0.5 * (1.0 - d)):
					tone = 6
				c.put(x, y, tone)
		for k in range(-12, 13):
			var f := StrStage.row_factor(StrStage.FLOOR_TOP + rows[r] + 3)
			c.rect(roundi(mid + (k * 48.0 + 4.0 - (24.0 if r % 2 else 0.0)) * f), rows[r] + 2, 1 + r / 2, 1 + r / 3, 4)
	c.dots(0, 0, c.w, 4, 0, 0.6)


static func live(s: StrStage, layer: String, at: Vector2) -> void:
	match layer:
		"sky":
			for i in 70:                                    # rain, only behind the glass
				var x := i % 5 * 102 + 14 + absi(hash(i)) % 64
				var y := fmod(absi(hash(i * 7)) % 150 + s.step * (3.0 + i % 3), 150.0) + 54.0
				var p := (at + Vector2(x, y)).floor()
				s.draw_rect(Rect2(p, Vector2(1, 4 + i % 3)), Color(0.53, 0.78, 0.77, 0.5))
			if s.step % 640 in [0, 1, 2, 8, 9, 10, 11] and not s.calm:
				for i in 5:
					s.draw_rect(Rect2(at + Vector2(14 + i * 102, 52), Vector2(66, 156)), Color(0.8, 0.95, 1.0, 0.45))
		"mid":
			var breath := 0.5 + 0.5 * sin(s.step * 0.045)
			var p := (at + FIRE).floor()
			s.draw_circle(p + Vector2(0, 1), 25.0, Color("e4502a"))
			for i in 13:                                    # tongues of fire
				var a := i / 12.0
				var high := 18.0 + 15.0 * sin(s.step * (0.09 + i % 4 * 0.02) + i * 2.1) * (0.6 + 0.4 * breath)
				var x := (a - 0.5) * 44.0
				var room := sqrt(maxf(0.0, 576.0 - x * x))
				var top := minf(high + 6.0, room)
				var foot := p + Vector2(x, room * 0.94)
				s.draw_colored_polygon([foot + Vector2(-5, 0), foot + Vector2(sin(s.step * 0.13 + i) * 3.0, -top), foot + Vector2(5, 0)], Color("ff9c3a"))
				if i % 2 == 0:
					s.draw_colored_polygon([foot + Vector2(-4, 0), foot + Vector2(sin(s.step * 0.13 + i) * 2.0, -top * 0.6), foot + Vector2(4, 0)], Color("fff0a8"))
			s.light(p, 58.0 + breath * 6.0, Color("ff9c3a"), 0.22 + breath * 0.10)
			for i in 14:                                    # sparks fly up the chimney side
				var t := fmod(s.step * (0.006 + i % 4 * 0.002) + i * 0.173, 1.0)
				var spark := p + Vector2(sin(t * 7.0 + i * 2.0) * (14.0 + 30.0 * t) + (i - 7) * 2.0, 10 - t * 150)
				s.draw_rect(Rect2(spark.floor(), Vector2(1 + i % 2, 1 + i % 2)), Color("fff0a8") if t < 0.4 else Color("e4502a"))
		"near":
			for q: Array in [["isolde_vane", 158, 1, false], ["oda_ferrin", 200, 6, false], ["tobias_reed", 270, 4, false], ["greta_stahl", 404, 3, true], ["bruno_kaz", 500, 7, true], ["pip_arlo", 652, 2, true], ["mara_sol", 10, 9, false]]:
				s.person(q[0], at + Vector2(q[1], 238), q[2], q[3])
			for hook: int in [177, 471]:
				s.light(at + Vector2(hook, 60), 16.0, Color("86c8c4"), 0.10)
