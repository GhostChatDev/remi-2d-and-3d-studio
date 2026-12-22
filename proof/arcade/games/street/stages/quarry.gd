extends RefCounted
## Oxley's quarry in the white light of noon: steps cut into a mountain, a crane that swings its block, dust and birds.

const TITLE: String = "OXLEY'S QUARRY"
const HAZE := Color(0.70, 0.50, 0.42, 0.62)      # stone dust in the sun, over the people who look on
const LAYERS: Array = [["sky", 0.04], ["far", 0.16], ["mid", 0.40], ["near", 0.70], ["floor", 1.0]]
##                       0 line 1..4 sky                 5..9 stone from shade to light       10,11 far hills  12,13 wood  14 green 15 red
const COLORS: String = "2a1a2e 3f8fc8 74bfe0 b4e2ec f2f6e4 5c3f4e 8e5c56 c08a68 e4b98a fbe3b8 7f9fc0 a9c4d2 5e3a34 9a6240 6f8a4c c8482f"


static func paint(layer: String, c: SprCanvas) -> void:
	match layer:
		"sky": _sky(c)
		"far": _far(c)
		"mid": _mid(c)
		"near": _near(c)
		"floor": _floor(c)


static func _sky(c: SprCanvas) -> void:
	c.sky(0, 240, [1, 1, 2, 2, 3, 3, 4], 0.35)
	c.glow(118, 62, 66, 4, 0.8)
	c.disc(118, 62, 17, 4)
	for cloud: Array in [[250, 120, 1.0], [392, 92, 0.8], [40, 152, 0.75], [460, 166, 1.1], [330, 178, 0.6]]:
		var k: float = cloud[2]
		for puff: Array in [[-38, 4, 13], [-20, -6, 18], [2, -14, 23], [24, -5, 17], [42, 4, 12], [8, 4, 17], [-10, 6, 15]]:
			c.disc(cloud[0] + puff[0] * k, cloud[1] + puff[1] * k + 3, puff[2] * k, 3, 0.8)
		for puff: Array in [[-38, 3, 11], [-20, -7, 16], [2, -15, 21], [24, -6, 15], [42, 3, 10]]:
			c.disc(cloud[0] + puff[0] * k - 1, cloud[1] + puff[1] * k, puff[2] * k, 4, 0.8)
		c.clear(int(cloud[0] - 60 * k), int(cloud[1] + 12 * k), 0, 0)


static func _far(c: SprCanvas) -> void:
	c.fill_hills(206, c.hills(62, 2, 0.55), 11, 3, 2)
	var near := c.hills(40, 3, 0.5)
	c.fill_hills(214, near, 10, 11, 2)
	for i in 130:
		var x := c.rng.randi() % c.w
		c.rect(x, 214 - near[x] + c.rng.randi_range(3, 26), c.rng.randi_range(3, 12), 1, 11)
	for y in range(186, 230):
		c.dots(0, y, c.w, 1, 3, (y - 186) / 50.0)


## One cut wall of stone: beds of rock, cracks, drill marks, light on the edge.
static func _wall(c: SprCanvas, x: int, wide: int, top: int, low: int, light: int, face: int, shade: int, dark: int) -> void:
	c.rect(x, top, wide, low - top, face)
	var y := top + 6
	while y < low:                                        # beds of rock run a little downhill
		var high := c.rng.randi_range(5, 13)
		var tone: int = [face, shade, face, light][c.rng.randi() % 4]
		for k in wide:
			var yy := y + int(k * 0.06) + roundi(sin(k * 0.09 + y) * 1.2)
			if yy < low:
				c.rect(x + k, yy, 1, mini(high / 2, low - yy), tone)
				c.put(x + k, yy + high / 2, shade if tone != shade else dark)
		y += high
	for i in wide / 9:
		var at := Vector2(x + c.rng.randi() % wide, top + 4 + c.rng.randi() % maxi(1, low - top - 20))
		for k in c.rng.randi_range(6, 26):
			at += Vector2([-1, 0, 0, 1][c.rng.randi() % 4], 1)
			if at.x > x and at.x < x + wide and at.y < low:
				c.put(int(at.x), int(at.y), dark)
				if k % 5 == 0:
					c.put(int(at.x) + 1, int(at.y), light)
	for k in range(5, wide - 3, 11):                      # drill marks
		c.rect(x + k, top + 3, 1, mini(18, low - top - 3), shade)
	c.rect(x, top, wide, 3, light)
	c.rect(x, top + 3, wide, 1, shade)
	c.rect(x + wide - 6, top + 3, 6, low - top - 3, shade)
	c.rect(x + wide - 2, top + 3, 2, low - top - 3, dark)


static func _mid(c: SprCanvas) -> void:
	_wall(c, -10, 176, 96, 250, 9, 8, 7, 6)
	_wall(c, 440, 190, 82, 250, 9, 8, 7, 6)
	_wall(c, -10, 238, 146, 250, 9, 8, 7, 6)
	_wall(c, 372, 250, 136, 250, 9, 8, 7, 6)
	_wall(c, 210, 176, 184, 250, 8, 7, 6, 5)
	_wall(c, -10, 130, 196, 250, 8, 7, 6, 5)
	_wall(c, 470, 150, 190, 250, 8, 7, 6, 5)
	for i in 26:                                          # bushes on the edges
		var spot: Array = [[c.rng.randi() % 160, 96], [450 + c.rng.randi() % 170, 82], [170 + c.rng.randi() % 50, 146], [378 + c.rng.randi() % 60, 136]][i % 4]
		c.disc(spot[0], spot[1] - 1, c.rng.randi_range(2, 5), 14, 0.7)
		c.put(spot[0] - 1, spot[1] - 4, 9)
	var foot := Vector2(300, 186)                         # the crane, its arm reaches over the pit
	for side: float in [-1.0, 1.0]:
		c.line(foot + Vector2(side * 20, 0), foot + Vector2(side * 5, -104), 12, 3)
		c.line(foot + Vector2(side * 20, 0), foot + Vector2(side * 5, -104), 13)
	for k in 7:
		var half := 20.0 - k * 2.2
		c.line(foot + Vector2(-half, -k * 15), foot + Vector2(half - 2, -k * 15 - 15), 12)
		c.line(foot + Vector2(half, -k * 15), foot + Vector2(-half + 2, -k * 15 - 15), 12)
	c.line(foot + Vector2(-52, -92), foot + Vector2(92, -126), 0, 5)
	c.line(foot + Vector2(-52, -92), foot + Vector2(92, -126), 13, 4)
	c.line(foot + Vector2(-52, -92), foot + Vector2(92, -126), 9)
	c.rect(int(foot.x) - 64, int(foot.y) - 94, 20, 18, 5)
	c.rect(int(foot.x) - 64, int(foot.y) - 94, 20, 2, 7)
	c.line(foot + Vector2(0, -128), foot + Vector2(-52, -92), 0)
	c.line(foot + Vector2(0, -128), foot + Vector2(92, -126), 0)
	c.rect(int(foot.x) - 2, int(foot.y) - 130, 5, 28, 12)
	for y in range(100, 196, 7):                          # ladders
		c.rect(420, y + 40, 11, 1, 12)
	c.rect(420, 134, 1, 60, 12)
	c.rect(430, 134, 1, 60, 12)
	c.dots(0, 206, c.w, 46, 8, 0.45)


static func _block(c: SprCanvas, x: int, low: int, wide: int, high: int, deep: int) -> void:
	c.poly([Vector2(x, low - high), Vector2(x + deep, low - high - deep * 0.5), Vector2(x + wide + deep, low - high - deep * 0.5), Vector2(x + wide, low - high)], 9)
	c.poly([Vector2(x + wide, low - high), Vector2(x + wide + deep, low - high - deep * 0.5), Vector2(x + wide + deep, low - deep * 0.5), Vector2(x + wide, low)], 6)
	c.rect(x, low - high, wide, high, 8)
	c.rect(x, low - high, wide, 1, 4)
	c.dots(x, low - high / 2, wide, high / 2, 7, 0.5)
	for i in wide * high / 26:
		c.put(x + c.rng.randi() % wide, low - 1 - c.rng.randi() % (high - 2), [7, 9, 7, 6][c.rng.randi() % 4])
	for k in range(4, wide - 2, 9):
		c.rect(x + k, low - high + 2, 1, high / 3, 7)
	c.rect(x, low - 1, wide + deep / 2, 2, 5)


static func _near(c: SprCanvas) -> void:
	_block(c, 14, 236, 62, 42, 14)
	_block(c, 30, 194, 46, 28, 12)
	_block(c, 92, 238, 40, 24, 10)
	_block(c, 566, 236, 72, 50, 14)
	_block(c, 584, 186, 44, 26, 12)
	_block(c, 524, 238, 34, 20, 10)
	_block(c, 300, 237, 46, 18, 12)
	for x: int in [196, 430]:                             # posts with a rope and a small flag
		c.rect(x, 194, 5, 44, 12)
		c.rect(x, 194, 1, 44, 13)
		c.rect(x - 1, 192, 7, 3, 13)
		c.poly([Vector2(x + 5, 195), Vector2(x + 20, 199), Vector2(x + 5, 204)], 15)
	c.rope(Vector2(200, 206), Vector2(432, 206), 13, 12, 2)
	c.rope(Vector2(200, 205), Vector2(432, 205), 13, 13)
	var cart := Vector2i(456, 238)                        # a cart full of rubble
	c.poly([Vector2(cart.x - 4, cart.y - 30), Vector2(cart.x + 50, cart.y - 30), Vector2(cart.x + 42, cart.y - 8), Vector2(cart.x + 4, cart.y - 8)], 12)
	for k in 4:
		c.rect(cart.x, cart.y - 28 + k * 5, 45, 1, 13)
	for k in 11:
		c.disc(cart.x + 2 + k * 4.4, cart.y - 33 - sin(k * 0.31) * 7, 4, [8, 7, 9][k % 3])
	for wx: int in [cart.x + 9, cart.x + 36]:
		c.disc(wx, cart.y - 5, 7, 0)
		c.disc(wx, cart.y - 5, 5, 13)
		c.disc(wx, cart.y - 5, 2, 0)
	for i in 60:
		var at := Vector2i(c.rng.randi() % c.w, 230 + c.rng.randi() % 9)
		c.disc(at.x, at.y, c.rng.randi_range(1, 3), 7, 0.7)
		c.put(at.x - 1, at.y - 1, 9)
	c.rect(0, 238, c.w, 70, 8)


## Great slabs, joints aimed at one point, chips and dust.
static func _floor(c: SprCanvas) -> void:
	var mid := c.w / 2.0
	c.rect(0, 0, c.w, c.h, 8)
	var rows: Array[int] = [0, 5, 13, 25, 42, 66]
	for r in rows.size() - 1:
		for y in range(rows[r], rows[r + 1]):
			var f := StrStage.row_factor(StrStage.FLOOR_TOP + y)
			for x in c.w:
				var ground := (x - mid) / f + (31.0 if r % 2 else 0.0)
				var slab := floori(ground / 62.0)
				var inside := fposmod(ground, 62.0) * f
				var kind := absi(hash(Vector2i(slab, r))) % 5
				var tone: int = [8, 8, 9, 8, 7][kind]
				if y == rows[r] or inside < 1.0:
					tone = 6
				elif y == rows[r] + 1 or inside < 2.0:
					tone = 9 if kind != 2 else 4
				elif SprCanvas.dot(x, y, 0.16) and kind % 2 == 0:
					tone = 7
				c.put(x, y, tone)
	for i in 150:
		var y := c.rng.randi() % c.h
		var x := c.rng.randi() % c.w
		c.rect(x, y, 1 + y / 22, 1, 6)
		c.rect(x, y - 1, 1 + y / 22, 1, 9)
	c.dots(0, 0, c.w, 4, 6, 0.4)


static func live(s: StrStage, layer: String, at: Vector2) -> void:
	match layer:
		"far":
			for i in 5:                                     # birds in a wide circle
				var a := s.step * 0.006 + i * 0.45
				var p := (at + Vector2(330 + cos(a) * (90 + i * 6), 92 + sin(a * 2.0) * 14 + i * 5)).floor()
				var up := sin(s.step * 0.16 + i) > 0.0
				for side: float in [-1.0, 1.0]:
					s.draw_line(p, p + Vector2(side * 4, -2 if up else 2), Color("2a1a2e"), 1.0)
		"mid":
			var tip := at + Vector2(384, 64)                # the block on its rope
			var swing := sin(s.step * 0.014) * 0.13
			var end := tip + Vector2(sin(swing), cos(swing)) * 72.0
			s.draw_line(tip, end, Color("2a1a2e"), 1.0)
			s.draw_line(end, end + Vector2(-14, 10), Color("2a1a2e"), 1.0)
			s.draw_line(end, end + Vector2(14, 10), Color("2a1a2e"), 1.0)
			var b := (end + Vector2(-17, 10)).floor()
			s.draw_rect(Rect2(b, Vector2(34, 22)), Color("2a1a2e"))
			s.draw_rect(Rect2(b + Vector2.ONE, Vector2(32, 20)), Color("e4b98a"))
			s.draw_rect(Rect2(b + Vector2.ONE, Vector2(32, 2)), Color("fbe3b8"))
			s.draw_rect(Rect2(b + Vector2(27, 3), Vector2(6, 18)), Color("c08a68"))
			for i in 3:                                     # dust runs down the wall
				var t := fmod(s.step * 0.006 + i * 0.37, 1.0)
				s.draw_circle((at + Vector2(140 + i * 190, 150 + t * 60)).floor(), 2.0 + t * 8.0, Color(0.98, 0.89, 0.72, 0.4 * (1.0 - t)))
		"near":
			for p: Array in [["greta_stahl", 152, 1, false], ["tobias_reed", 178, 6, false], ["bruno_kaz", 238, 4, false], ["pip_arlo", 288, 3, true], ["ren_hale", 384, 2, true], ["isolde_vane", 506, 7, true], ["oda_ferrin", 540, 5, true]]:
				s.person(p[0], at + Vector2(p[1], 238), p[2], p[3])
		"floor":
			for i in 9:                                     # dust in the light
				var t := fmod(s.step * 0.0022 + i * 0.31, 1.0)
				var p := Vector2(fposmod(i * 71.0 + t * 90.0 - s.cam.x, 480.0), 200 - t * 60 + sin(t * 9.0 + i) * 8)
				s.draw_rect(Rect2(p.floor(), Vector2(1 + i % 2, 1)), Color(1, 0.95, 0.8, 0.8 * sin(t * PI)))
