extends RefCounted
## The night market of Lantern Row: roofs under a moon, shuttered houses, stalls with warm lamps, wet cobbles.

const TITLE: String = "THE NIGHT MARKET"
const HAZE := Color(0.06, 0.04, 0.16, 0.64)      # the violet night, over the people who look on
const LAYERS: Array = [["sky", 0.04], ["far", 0.18], ["mid", 0.42], ["near", 0.70], ["floor", 1.0]]
##                          0 line 1..4 night            5..7 violet walls    8..11 lamp light           12,13 wood    14 green 15 red
const COLORS: String = "0d0a1c 171433 25245a 3d4488 7f93c8 2f1c46 4c2c62 744580 a8442e e87a2c ffb84a fff0b4 4a2a2c 86502e 2f6a62 c23a48"
const LAMPS: Array[Vector2] = [Vector2(40, 92), Vector2(98, 104), Vector2(158, 108), Vector2(220, 102), Vector2(284, 92), Vector2(344, 104), Vector2(404, 108), Vector2(466, 101), Vector2(530, 91), Vector2(590, 103)]


static func paint(layer: String, c: SprCanvas) -> void:
	match layer:
		"sky": _sky(c)
		"far": _far(c)
		"mid": _mid(c)
		"near": _near(c)
		"floor": _floor(c)


static func _sky(c: SprCanvas) -> void:
	c.sky(0, 230, [0, 1, 1, 2, 2, 5, 6, 7], 0.35)
	for i in 90:
		c.put(c.rng.randi() % c.w, c.rng.randi() % 120, [3, 4, 4, 11][c.rng.randi() % 4])
	var moon := Vector2(352, 74)
	c.glow(moon.x, moon.y, 62, 3, 0.55)
	c.disc(moon.x, moon.y, 23, 4)
	c.disc(moon.x - 1, moon.y - 1, 21, 11)
	for spot: Array in [[-8, -6, 4], [5, 4, 6], [-4, 9, 3], [9, -9, 3]]:
		c.disc(moon.x + spot[0], moon.y + spot[1], spot[2], 4)
	for i in 7:
		var x := c.rng.randi() % c.w - 60
		var y := 58 + i * 17
		var long := c.rng.randi_range(80, 180)
		for k in long:
			var thick := roundi(sin(PI * k / long) * (2.5 + 1.8 * sin(k * 0.13 + i)))
			if thick > 0:
				c.rect(x + k, y - thick, 1, thick + 1, 2 if i < 4 else 6)
				c.put(x + k, y - thick, 3 if i < 4 else 7)


## Roofs of the town and the tower with the great lamp nobody has lit yet.
static func _far(c: SprCanvas) -> void:
	var x := -10
	while x < c.w:
		var wide := c.rng.randi_range(30, 62)
		var top := 168 - c.rng.randi_range(0, 34)
		var peak := c.rng.randi_range(9, 20)
		c.rect(x, top, wide, 130, 1)
		c.poly([Vector2(x - 4, top + 1), Vector2(x + wide * 0.5, top - peak), Vector2(x + wide + 4, top + 1)], 2)
		c.line(Vector2(x - 4, top), Vector2(x + wide * 0.5, top - peak), 3)
		if c.rng.randf() < 0.6:
			var chimney := x + int(wide * 0.7)
			c.rect(chimney, top - peak - 3, 5, peak, 1)
			c.rect(chimney - 1, top - peak - 4, 7, 2, 3)
		for wy in range(top + 9, 215, 14):
			for wx in range(x + 6, x + wide - 6, 10):
				if c.rng.randf() < 0.42:
					c.rect(wx, wy, 4, 6, 9 if c.rng.randf() < 0.7 else 10)
					c.rect(wx, wy + 5, 4, 1, 8)
				else:
					c.rect(wx, wy, 4, 6, 0)
		x += wide + c.rng.randi_range(-4, 5)
	var t := Vector2i(int(c.w * 0.26), 46)
	c.rect(t.x - 13, t.y + 30, 27, 160, 2)
	c.rect(t.x - 13, t.y + 30, 3, 160, 3)
	c.rect(t.x + 9, t.y + 30, 5, 160, 1)
	for y in range(t.y + 48, 190, 22):
		c.rect(t.x - 3, y, 6, 10, 0)
		c.rect(t.x - 3, y, 6, 1, 3)
	c.rect(t.x - 18, t.y + 26, 37, 5, 3)
	c.rect(t.x - 18, t.y + 30, 37, 2, 1)
	for post: int in [-14, 0, 13]:
		c.rect(t.x + post, t.y + 8, 2, 18, 3)
	c.poly([Vector2(t.x - 20, t.y + 9), Vector2(t.x + 1, t.y - 14), Vector2(t.x + 22, t.y + 9)], 2)
	c.line(Vector2(t.x - 20, t.y + 8), Vector2(t.x + 1, t.y - 14), 4)
	c.disc(t.x + 1, t.y + 18, 6, 1)
	c.disc(t.x, t.y + 17, 4, 5)


static func _house(c: SprCanvas, x: int, wide: int, top: int, wall: int, light: int, dark: int, kind: int) -> void:
	c.rect(x, top, wide, 200, wall)
	for i in wide * 5:
		c.put(x + c.rng.randi() % wide, top + c.rng.randi() % 130, light if c.rng.randf() < 0.4 else dark)
	c.rect(x, top, 2, 200, light)
	c.rect(x + wide - 5, top, 5, 200, dark)
	for row in 3:                                        # tiles of the roof, each row a little wider
		c.rect(x - 5 - row * 3, top - 12 + row * 5, wide + 10 + row * 6, 5, 1)
		for k in range(0, wide + 10 + row * 6, 6):
			c.rect(x - 5 - row * 3 + k, top - 12 + row * 5, 5, 3, 3 if (k + row) % 4 else 2)
	c.rect(x - 11, top + 3, wide + 22, 3, 0)
	var many := wide / 34
	for k in many:
		var wx := x + (wide - many * 34) / 2 + k * 34 + 7
		var lit := (k + kind) % 3 != 1
		c.rect(wx - 2, top + 20, 24, 34, 12)
		c.rect(wx, top + 22, 20, 30, 9 if lit else 0)
		if lit:
			c.dots(wx, top + 22, 20, 16, 10, 0.7)
			c.dots(wx + 4, top + 24, 12, 10, 11, 0.45)
			if (k + kind) % 2 == 0:                        # someone behind the curtain
				c.disc(wx + 11, top + 36, 4, 8)
				c.rect(wx + 6, top + 40, 11, 12, 8)
		c.rect(wx + 9, top + 22, 2, 30, 12)
		c.rect(wx, top + 36, 20, 2, 12)
		c.rect(wx - 9, top + 20, 7, 34, 14 if kind % 2 else 15)
		c.rect(wx + 22, top + 20, 7, 34, 14 if kind % 2 else 15)
		for y in range(top + 23, top + 52, 4):
			c.rect(wx - 8, y, 5, 1, 0)
			c.rect(wx + 23, y, 5, 1, 0)
		c.rect(wx - 5, top + 54, 30, 4, 12)
		c.rect(wx - 5, top + 54, 30, 1, 13)
		for f in 7:                                       # flowers in the box
			c.disc(wx - 2 + f * 4, top + 52 - f % 2, 2, 14)
			c.put(wx - 2 + f * 4, top + 50 - f % 2, 15 if f % 2 else 10)


static func _mid(c: SprCanvas) -> void:
	_house(c, -14, 120, 74, 6, 7, 5, 0)
	_house(c, 118, 92, 96, 5, 6, 1, 1)
	_house(c, 222, 146, 66, 6, 7, 5, 2)
	_house(c, 380, 104, 90, 5, 6, 1, 3)
	_house(c, 496, 130, 72, 6, 7, 5, 4)
	c.rect(105, 90, 13, 200, 0)
	c.rect(369, 84, 11, 200, 0)
	for sign_at: Array in [[108, 140, 15], [372, 134, 14]]:   # signs that hang into the lanes
		c.rect(sign_at[0] - 2, sign_at[1] - 4, 22, 2, 13)
		c.rect(sign_at[0], sign_at[1], 18, 26, sign_at[2])
		c.rect(sign_at[0], sign_at[1], 18, 1, 10)
		c.disc(sign_at[0] + 9, sign_at[1] + 10, 5, 10)
		c.disc(sign_at[0] + 9, sign_at[1] + 10, 3, sign_at[2])
		c.rect(sign_at[0] + 4, sign_at[1] + 19, 10, 2, 10)
	for i in LAMPS.size() - 1:
		c.rope(LAMPS[i] + Vector2(0, 24), LAMPS[i + 1] + Vector2(0, 24), 5, 0)
	c.rect(0, 214, c.w, 60, 0)


static func _stall(c: SprCanvas, x: int, wide: int, stripes: Array, goods: int) -> void:
	var top := 142
	c.rect(x + 4, top + 14, wide - 8, 78, 0)              # the dark inside, warm at the top
	c.dots(x + 4, top + 14, wide - 8, 34, 8, 0.6)
	c.dots(x + 14, top + 14, wide - 28, 22, 9, 0.5)
	for post: int in [2, wide - 7]:
		c.rect(x + post, top + 6, 5, 92, 12)
		c.rect(x + post, top + 6, 1, 92, 13)
	for k in wide + 12:                                   # striped cloth with a scalloped edge
		var stripe := k / 11 % 2
		var hang := 18 + roundi(3.0 * absf(sin(PI * (k % 11) / 11.0)))
		c.rect(x - 6 + k, top, 1, hang, stripes[stripe])
		c.put(x - 6 + k, top, 11 if stripe == 1 else 10)
		c.rect(x - 6 + k, top + hang - 5, 1, 5, stripes[stripe + 2])
	c.rect(x - 6, top - 2, wide + 12, 2, 13)
	c.rect(x - 2, top + 64, wide + 4, 5, 13)              # the counter
	c.rect(x - 2, top + 64, wide + 4, 1, 10)
	c.rect(x, top + 69, wide, 32, 12)
	for k in range(0, wide, 9):
		c.rect(x + k, top + 69, 1, 32, 0)
		c.rect(x + k + 1, top + 69, 1, 32, 13)
	for k in range(4, wide - 8, 13):                      # what it sells
		var at := Vector2i(x + k, top + 64)
		match goods:
			0:                                             # baskets of fruit
				c.rect(at.x, at.y - 5, 11, 5, 13)
				for f in 5:
					c.disc(at.x + 2 + f * 2, at.y - 6 - f % 2 * 2, 2, [9, 15, 10][(k / 13) % 3])
				c.put(at.x + 4, at.y - 9, 11)
			1:                                             # jars and bottles
				c.tube(at.x + 1, at.y - 13, 7, 13, [[4, 3, 2], [10, 9, 8], [4, 14, 1]][(k / 13) % 3])
				c.rect(at.x + 2, at.y - 16, 5, 3, 13)
				c.put(at.x + 2, at.y - 10, 11)
			2:                                             # kites on the wall and paper wheels
				var m := Vector2(at.x + 5, at.y - 24 - (k / 13) % 2 * 6)
				c.poly([m + Vector2(0, -9), m + Vector2(7, 0), m + Vector2(0, 12), m + Vector2(-7, 0)], [15, 10, 3][(k / 13) % 3])
				c.line(m + Vector2(0, -9), m + Vector2(0, 11), 11)
				c.line(m + Vector2(-6, 0), m + Vector2(6, 0), 11)
				c.line(m + Vector2(0, 12), m + Vector2(3, 19), 9)


static func _near(c: SprCanvas) -> void:
	_stall(c, 22, 108, [15, 11, 8, 10], 2)
	_stall(c, 268, 116, [14, 11, 1, 10], 0)
	_stall(c, 540, 112, [3, 11, 2, 4], 1)
	for x: int in [176, 470]:                             # street lamps
		c.glow(x + 3, 96, 34, 9, 0.5)
		c.glow(x + 3, 96, 18, 10, 0.6)
		c.rect(x, 108, 6, 128, 0)
		c.rect(x, 108, 1, 128, 3)
		c.rect(x - 4, 226, 14, 12, 0)
		c.rect(x - 4, 226, 14, 1, 3)
		c.poly([Vector2(x - 7, 88), Vector2(x + 3, 79), Vector2(x + 13, 88)], 0)
		c.poly([Vector2(x - 5, 88), Vector2(x + 11, 88), Vector2(x + 8, 107), Vector2(x - 2, 107)], 10)
		c.rect(x, 91, 6, 12, 11)
		c.rect(x + 2, 88, 1, 19, 0)
		c.rect(x - 3, 106, 12, 3, 0)
	for box: Array in [[148, 26], [402, 30], [424, 22], [506, 26], [666, 28]]:   # crates
		var s: int = box[1]
		var y := 238 - s
		c.rect(box[0], y, s, s, 13)
		c.rect(box[0], y, s, 1, 10)
		for k in range(5, s, 6):
			c.rect(box[0], y + k, s, 1, 12)
		c.rect(box[0], y, 3, s, 12)
		c.rect(box[0] + s - 3, y, 3, s, 12)
		c.line(Vector2(box[0] + 3, y + s - 4), Vector2(box[0] + s - 5, y + 2), 12, 2)
	c.rect(0, 236, c.w, 70, 0)


## Cobbles: rows that get higher and stones that get wider towards the eye, all aimed at one point; puddles hold the lamps.
static func _floor(c: SprCanvas) -> void:
	var mid := c.w / 2.0
	c.rect(0, 0, c.w, c.h, 1)
	var y := 0.0
	var row := 0
	while y < c.h:
		var f := StrStage.row_factor(StrStage.FLOOR_TOP + int(y))
		var high := 3.2 * f * f + 1.2
		var wide := 20.0 * f
		for k in range(-40, 41):
			var from := mid + (k + 0.5 * (row % 2)) * wide
			var tone: int = [2, 2, 5, 2, 6, 5][absi(hash(Vector2i(k, row))) % 6]
			c.rect(roundi(from) + 1, roundi(y), roundi(wide) - 1, maxi(1, roundi(high) - 1), tone)
			c.rect(roundi(from) + 2, roundi(y), roundi(wide) - 3, 1, 3 if tone != 5 else 6)
			if absi(hash(Vector2i(row, k))) % 9 == 0:
				c.dots(roundi(from) + 2, roundi(y), roundi(wide) - 4, maxi(1, roundi(high) - 1), 7, 0.5)
		y += high
		row += 1
	for lamp: Array in [[0.24, 9], [0.52, 14], [0.79, 10]]:   # long shine of the lamps on the wet stone
		for yy in c.h:
			var half := 26.0 - absf(yy - 22) * 0.35 + sin(yy * 1.3) * 5.0
			for xx in range(int(c.w * lamp[0] - half), int(c.w * lamp[0] + half)):
				var d := absf(xx - c.w * lamp[0]) / half
				if SprCanvas.dot(xx, yy, 0.62 * (1.0 - d)) and c.at(xx, yy) in [3, 6, 7]:
					c.put(xx, yy, 9 if d > 0.35 else 10)
				elif SprCanvas.dot(xx, yy, 0.45 * (1.0 - d)):
					c.put(xx, yy, 8)
	c.dots(0, 0, c.w, 5, 0, 0.6)


static func live(s: StrStage, layer: String, at: Vector2) -> void:
	match layer:
		"far":
			if s.lit > 0.0:                                 # the last flame stands in the tower again
				var top := (at + Vector2(140, 63)).floor()
				s.light(top, 70.0 + sin(s.step * 0.07) * 4.0, Color("ffb84a"), 0.8 * s.lit)
				s.light(top, 26.0, Color("fff0b4"), 1.0 * s.lit)
				s.draw_circle(top, 5.0, Color(1.0, 0.95, 0.72, s.lit))
			var smoke := at + Vector2(250, 112)
			for i in 6:
				var t := fmod(s.step * 0.004 + i / 6.0, 1.0)
				s.draw_circle((smoke + Vector2(sin(t * 5.0 + i) * 5.0 + t * 16.0, -t * 46.0)).floor(), 1.0 + t * 5.0, Color(0.30, 0.32, 0.55, 0.35 * (1.0 - t)))
		"mid":
			for i in LAMPS.size():                          # paper lamps swing on their rope
				var swing := sin(s.step * 0.028 + i * 1.3) * 2.0
				var p := (at + LAMPS[i] + Vector2(swing, 30)).floor()
				var color: Color = [Color("e87a2c"), Color("c23a48"), Color("ffb84a")][i % 3]
				s.light(p + Vector2(0, 5), 20.0 + sin(s.step * 0.11 + i) * 1.5, color, 0.34)
				s.draw_rect(Rect2(p + Vector2(-1, -5), Vector2(2, 4)), Color("0d0a1c"))
				s.draw_rect(Rect2(p + Vector2(-4, -1), Vector2(9, 12)), color)
				s.draw_rect(Rect2(p + Vector2(-5, 1), Vector2(11, 8)), color)
				s.draw_rect(Rect2(p + Vector2(-2, 1), Vector2(5, 7)), Color("fff0b4"))
				s.draw_rect(Rect2(p + Vector2(-3, -2), Vector2(7, 1)), Color("4a2a2c"))
				s.draw_rect(Rect2(p + Vector2(-3, 11), Vector2(7, 1)), Color("4a2a2c"))
		"near":
			for p: Array in [["ren_hale", 158, 1, false], ["mara_sol", 226, 4, false], ["oda_ferrin", 250, 3, true], ["tobias_reed", 414, 6, false], ["greta_stahl", 446, 9, true], ["pip_arlo", 512, 2, true], ["ren_hale", 668, 5, true], ["mara_sol", 6, 8, false]]:
				s.person(p[0], at + Vector2(p[1], 238), p[2], p[3])
			for i in 7:                                     # steam from the pots
				var t := fmod(s.step * 0.008 + i / 7.0, 1.0)
				s.draw_circle((at + Vector2(330 + sin(t * 6.0 + i * 2.0) * 6.0, 200 - t * 60.0)).floor(), 2.0 + t * 7.0, Color(0.95, 0.85, 0.85, 0.20 * (1.0 - t)))
			for i in 5:                                     # moths round the lamps
				var c := at + Vector2(179 if i % 2 else 473, 96)
				var a := s.step * (0.05 + i * 0.011) + i * 2.0
				s.draw_rect(Rect2((c + Vector2(cos(a) * (13 + i * 2), sin(a * 1.7) * 9)).floor(), Vector2(2, 1) if s.step / 3 % 2 else Vector2(1, 1)), Color("fff0b4"))
