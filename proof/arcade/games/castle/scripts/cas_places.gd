class_name CasPlaces
extends RefCounted
## The four parts of the house as painted layers and tiles, each in its own 16 colours. Painted by tools/make_places.gd
## into art/, because painting takes about two seconds a place. Layers: far (stands still), wall (0.35), near (0.7).

const VIEW: Vector2i = Vector2i(320, 180)
const LAYERS: Array[String] = ["sky", "wall", "near"]
const ZONES: Array[String] = ["hall", "cellar", "library", "attic"]
## 0 line, 1 to 6 stone from dark to light, 7 to 10 cloth, 11 to 14 wood to flame, 15 the odd one
const COLOURS: Dictionary = {
	"hall": "0d0b17 1a1830 2a2a4c 40446e 5f6a94 8f9fc0 cfdcea 2c1a2a 4a2633 7a2f3a b5443f 6b4a3a a87a48 e6b45a fff0a8 3f6f86",
	"cellar": "0a0f10 16221f 243a34 385a4e 5a8472 92b89c e2efcc 2a1216 4c1e1c 88341f cc642a 5c3a28 98663a e4a44a fff2a4 4a806a",
	"library": "0a0d15 121e2c 1c323e 2e4c54 4e7470 88a894 d8e2bc 23132c 432048 74346a ae5890 553628 90603a dcaa58 fff4b4 40b490",
	"attic": "0a0c1a 141a36 222e56 384a7a 5c78a8 98b4d6 e4f2fc 1b1628 382a42 604662 926c84 4a3a3a 84684e d2aa62 fff2bc 5fd2da"}
const STYLES: Dictionary = {
	"hall": {"body": "block", "face": 3, "light": 4, "dark": 2, "deep": 0, "cap": [6, 5, 4], "wood": [13, 12, 11, 7], "metal": [6, 5, 4, 0], "lamp": [14, 13]},
	"cellar": {"body": "brick", "face": 3, "light": 4, "dark": 2, "deep": 0, "cap": [6, 5, 4], "wood": [13, 12, 11, 7], "metal": [6, 5, 4, 0], "lamp": [14, 13]},
	"library": {"body": "block", "face": 11, "light": 12, "dark": 8, "deep": 0, "cap": [13, 12, 11], "wood": [13, 12, 11, 7], "metal": [6, 5, 4, 0], "lamp": [14, 15]},
	"attic": {"body": "plate", "face": 3, "light": 4, "dark": 2, "deep": 0, "cap": [6, 5, 4], "wood": [13, 12, 11, 7], "metal": [6, 5, 4, 0], "lamp": [14, 13]}}


## Barrels are darker than the planks one can stand on. The kitchens are green stone, so that all of wood, fur and copper stands out.
const OLD_WOOD: Array = [11, 11, 8, 8, 7, 7]


static func palette(zone: String) -> PackedColorArray:
	return SprPalette.colors(Array((COLOURS[zone] as String).split(" ")))


static func paint(zone: String) -> Image:
	var out := Image.create_empty(VIEW.x * 2, VIEW.y * 3, false, Image.FORMAT_RGBA8)
	for i in LAYERS.size():
		var c := SprCanvas.new(VIEW.x * (1 if i == 0 else 2), VIEW.y, 11 + i)
		if zone == "hall":
			(SprScene.PLACES["castle"] as GDScript).paint(LAYERS[i], c)
		else:
			match LAYERS[i]:
				"sky": {"cellar": _cellar_far, "library": _library_far, "attic": _attic_far}[zone].call(c)
				"wall": {"cellar": _cellar_wall, "library": _library_wall, "attic": _attic_wall}[zone].call(c)
				"near": {"cellar": _cellar_near, "library": _library_near, "attic": _attic_near}[zone].call(c)
		out.blit_rect(c.image(palette(zone)), Rect2i(0, 0, c.w, c.h), Vector2i(0, i * VIEW.y))
	return out


static func tiles(zone: String) -> Image:
	var s: Dictionary = STYLES[zone]
	var out := Image.create_empty(SprTiles.COLUMNS * 16, SprTiles.ROWS * 16, false, Image.FORMAT_RGBA8)
	out.blit_rect(SprPaint.tiles16(SprTiles.drawing(s).image(palette(zone))), Rect2i(0, 0, 64, 64), Vector2i.ZERO)
	for id: String in SprTiles.NAMES:
		var c := SprCanvas.new(16, 16, hash(id) % 1000)
		c.solid_sides = true
		SprTiles._named(id, c, s)
		out.blit_rect(c.image(palette(zone)), Rect2i(0, 0, 16, 16), SprTiles.NAMES[id] * 16)
	return out


## Rows of vaults that get lost in the smoke, and the mouth of the great oven.
static func _cellar_far(c: SprCanvas) -> void:
	c.sky(0, c.h, [0, 1, 1, 7, 8], 0.4)
	for row in 3:
		var step := [40, 64, 107][row] as int
		var top := [70, 48, 14][row] as int
		var tone := [7, 1, 0][row] as int
		for x in c.w:
			var dx := absf(posmod(x + row * 21, step) - step / 2.0) / (step / 2.0)
			var y := top + int((1.0 - sqrt(maxf(0.0, 1.0 - dx * dx))) * step * 0.55)
			c.rect(x, 0, 1, y, tone)
			c.put(x, y, tone + 1 if tone != 7 else 8)
			if dx > 0.84:
				c.rect(x, y, 1, c.h, tone)
	c.glow(196, 128, 74, 9, 0.7)
	c.glow(196, 132, 44, 10, 0.8)
	c.disc(196, 132, 27, 0)
	c.rect(169, 132, 54, 48, 0)
	c.disc(196, 134, 21, 9)
	c.disc(196, 138, 16, 10)
	c.disc(196, 144, 11, 13)
	c.rect(175, 134, 42, 46, 9)
	c.rect(181, 142, 30, 40, 10)
	c.rect(188, 150, 16, 30, 13)
	for x in range(172, 222, 7):
		c.rect(x, 116, 2, 64, 0)


static func _cellar_wall(c: SprCanvas) -> void:
	var step := c.w / 5
	var hole := func(x: int, y: int) -> bool:
		if posmod(x / step, 5) % 2 == 1:
			return false
		var dx := absf(posmod(x, step) - step / 2 + 0.5)
		return y > 58 and y < 140 and Vector2(dx, minf(y - 88.0, 0.0)).length() < 30.0
	c.bricks(0, 0, c.w, c.h, 14, 7, 2, 3, 1, 7, hole)
	c.dots(0, 0, c.w, 26, 1, 0.75)
	c.dots(0, 26, c.w, 22, 1, 0.4)
	for y in range(50, 146):
		for x in c.w:
			if not hole.call(x, y) and (hole.call(x + 4, y) or hole.call(x - 4, y) or hole.call(x, y + 4) or hole.call(x, y - 4)):
				c.put(x, y, 1 if (x + y * 2) % 11 == 0 else 4 if posmod(x, step) > step / 2 else 3)
	for k in 5:
		var mid := k * step + step / 2
		if k % 2 == 1:                       # a dark cupboard sunk into the wall: a frame all round, so nobody takes it for a plank to stand on
			c.rect(mid - 27, 80, 54, 62, 0)
			c.rect(mid - 25, 82, 50, 58, 7)
			for row in 3:
				var y := 99 + row * 19
				c.rect(mid - 25, y, 50, 1, 1)
				for i in 6:
					var x := mid - 23 + i * 8
					var tall := c.rng.randi_range(5, 10)
					var tone: int = [8, 2, 11, 3, 8][c.rng.randi() % 5]
					c.rect(x, y - tall, 5, tall, tone)
					c.rect(x, y - tall, 1, tall, 3 if tone != 3 else 4)
			for x: int in [mid - 28, mid - 1, mid + 26]:
				c.rect(x, 80, 2, 62, 2)
				c.rect(x, 80, 1, 62, 3)
			for y: int in [79, 141]:
				c.rect(mid - 28, y, 56, 2, 2)
			c.rect(mid - 36, 52, 72, 2, 4)
			for i in 5:
				var x := mid - 28 + i * 14
				c.rect(x, 54, 1, 6, 4)
				c.disc(x, 65, 5, 3)
				c.disc(x - 1, 64, 4, 12)
				c.put(x - 2, 62, 13)
		else:                                # barrels before the vault
			for b in 2:
				var x := mid - 25 + b * 26
				c.tube(x, 117, 24, 29, OLD_WOOD)
				for hoop in [120, 131, 142]:
					c.rect(x, hoop, 24, 2, 2)
					c.rect(x + 3, hoop, 7, 1, 4)
			c.tube(mid - 12, 91, 24, 26, OLD_WOOD)
			for hoop in [94, 104, 113]:
				c.rect(mid - 12, hoop, 24, 2, 2)
				c.rect(mid - 9, hoop, 7, 1, 4)
	c.rect(0, 146, c.w, 4, 4)
	c.rect(0, 146, c.w, 1, 5)
	c.rect(0, 150, c.w, 2, 0)
	c.bricks(0, 152, c.w, 28, 20, 9, 1, 2, 0)
	c.rect(0, 12, c.w, 5, 11)                # a pipe along the ceiling
	c.rect(0, 13, c.w, 1, 12)
	for x in range(20, c.w, 80):
		c.rect(x, 10, 6, 9, 12)
		c.rect(x, 10, 1, 9, 13)
		c.rect(x + 2, 0, 2, 10, 11)


static func _cellar_near(c: SprCanvas) -> void:
	var step := c.w / 3
	for x in c.w:
		var dx := absf(posmod(x, step) - step / 2.0) / (step / 2.0)
		var y := 10 + int((1.0 - sqrt(maxf(0.0, 1.0 - dx * dx))) * 52)
		c.rect(x, 0, 1, y, 0)
		c.rect(x, y - 7, 1, 6, 2 if (posmod(x, step) + (1 if dx > 0.7 else 0)) % 13 > 0 else 0)
		c.put(x, y - 7, 4)
	for k in 3:
		var x := k * step - 19
		c.bricks(x, 40, 38, 140, 13, 8, 2, 3, 0, 8)
		c.change(x + 26, 40, 12, 140, {2: 1, 3: 2, 8: 7}, 0.8)
		c.rect(x, 40, 1, 140, 4)
		c.rect(x - 4, 50, 46, 5, 4)
		c.rect(x - 4, 50, 46, 1, 6)
		c.rect(x - 4, 55, 46, 2, 0)
		c.rect(x - 5, 164, 48, 16, 3)
		c.rect(x - 5, 164, 48, 1, 5)
	for i in 6:                              # chains, hooks and hams
		var x := int(c.w * (0.075 + i * 0.158))
		var long := [46, 70, 38, 62, 52, 74][i] as int
		for y in range(0, long, 4):
			c.rect(x, y, 2, 3, 4 if (y / 4) % 2 else 3)
		if i % 2 == 0:
			c.disc(x + 1, long + 8, 7, 8, 1.35)
			c.disc(x - 1, long + 6, 4, 9, 1.5)
			c.rect(x, long + 17, 3, 5, 6)
		else:
			c.rope(Vector2(x - 3, long), Vector2(x + 5, long), 3, 5)


## Night through one very tall window, and the backs of more shelves.
static func _library_far(c: SprCanvas) -> void:
	c.sky(0, c.h, [0, 1, 1, 2, 3], 0.35)
	c.glow(98, 58, 62, 4, 0.7)
	c.disc(98, 58, 20, 5)
	c.disc(97, 57, 18, 6)
	for y in range(0, c.h):
		for x in c.w:
			if posmod(x, 21) < 2 or posmod(y, 26) < 1:
				c.put(x, y, 0)
	for k in 5:
		var x := 6 + k * 64
		c.rect(x, 60, 40, 120, 0)
		for row in 8:
			for b in 12:
				c.rect(x + 2 + b * 3, 64 + row * 14 + (b * 7 + row) % 4, 2, 11 - (b * 7 + row) % 4, [1, 7, 2, 1][(b * 3 + row) % 4])


static func _library_wall(c: SprCanvas) -> void:
	var step := c.w / 4
	c.rect(0, 0, c.w, c.h, 7)
	for k in 4:
		var x := k * step
		for y in range(16, 138):             # an open window every second bay
			if k % 2 == 1:
				for xx in range(x + 38, x + 82):
					var dx := absf(xx - x - 60 + 0.5)
					if y > 44 or Vector2(dx + 14, (y - 44) * 0.9).length() < 36:
						c.put(xx, y, SprCanvas.NONE if posmod(xx - x - 38, 11) > 0 and posmod(y, 17) > 0 else 11)
		for part in ([[4, 148]] if k % 2 == 0 else [[4, 30], [88, 66]]):
			var from: int = x + part[0]
			var wide: int = part[1]
			c.rect(from - 2, 14, wide + 4, 128, 11)
			c.rect(from - 2, 14, 1, 128, 12)
			c.rect(from, 18, wide, 122, 0)
			for row in 6:
				var low := 37 + row * 20
				var at := from + 1
				while at < from + wide - 2:
					var fat := c.rng.randi_range(2, 5)
					var tall := c.rng.randi_range(10, 16)
					var tone: int = [8, 9, 2, 3, 7, 11, 15, 8, 2, 10][c.rng.randi() % 10]
					if c.rng.randi() % 11 == 0:
						at += 5
						continue
					fat = mini(fat, from + wide - 1 - at)
					c.rect(at, low - tall, fat, tall, tone)
					c.rect(at + fat - 1, low - tall, 1, tall, 0)
					if fat > 2:
						c.rect(at, low - tall + 3, fat - 1, 1, 13 if c.rng.randi() % 3 == 0 else 12)
					at += fat
				c.rect(from, low, wide, 3, 7)      # no light on the edge: only what carries is lit
	c.rect(0, 0, c.w, 14, 8)
	c.rect(0, 10, c.w, 4, 11)
	c.rect(0, 10, c.w, 1, 13)
	c.dots(0, 14, c.w, 30, 0, 0.45)
	for x in range(0, c.w, 8):
		c.rect(x, 3, 4, 5, 7)
	c.rect(0, 142, c.w, 3, 12)
	c.rect(0, 142, c.w, 1, 13)
	for x in range(0, c.w, 10):              # the rail of a gallery
		c.rect(x + 3, 145, 3, 15, 11)
		c.rect(x + 3, 145, 1, 15, 12)
		c.rect(x + 2, 151, 5, 3, 11)
	c.rect(0, 160, c.w, 20, 7)
	c.rect(0, 160, c.w, 2, 11)
	for k in 2:                              # ladders on rails
		var x := 96 + k * 330
		c.line(Vector2(x, 24), Vector2(x - 14, 160), 12, 2)
		c.line(Vector2(x + 13, 24), Vector2(x - 1, 160), 12, 2)
		for r in 13:
			c.rect(x - r - 1, 32 + r * 10, 14, 1, 13)


static func _library_near(c: SprCanvas) -> void:
	var step := c.w / 4
	for k in 4:
		var x := k * step - 10
		c.tube(x, 0, 20, c.h, [12, 11, 11, 8, 7, 0])
		c.rect(x + 5, 20, 2, 140, 7)
		c.rect(x + 12, 20, 1, 140, 0)
		for y in [22, 100, 166]:
			c.tube(x - 3, y, 26, 6, [13, 12, 11, 8, 7])
			c.rect(x - 3, y, 26, 1, 13)
		for d in 2:                          # heavy curtains held to the side
			var side := 1 if d == 0 else -1
			for i in 26:
				var from := x + (20 + i if side > 0 else -1 - i)
				var long := int(96.0 * pow(1.0 - i / 26.0, 0.55)) + 6
				var fold := sin(i * 0.9)
				c.rect(from, 0, 1, long, 9 if fold > 0.4 else 7 if fold < -0.4 else 8)
				c.put(from, long, 13)
	c.rect(0, 0, c.w, 6, 7)
	c.rect(0, 5, c.w, 1, 12)
	for k in 4:                              # green lamps
		var mid := k * step + step / 2
		var y := 34 if k % 2 else 48
		c.rect(mid, 0, 1, y, 12)
		c.glow(mid, y + 9, 36, 15, 0.4)
		c.glow(mid, y + 9, 16, 14, 0.5)
		c.poly([Vector2(mid - 5, y), Vector2(mid + 6, y), Vector2(mid + 12, y + 8), Vector2(mid - 11, y + 8)], 15)
		c.rect(mid - 5, y, 11, 1, 5)
		c.rect(mid - 11, y + 8, 23, 1, 13)
		c.rect(mid - 4, y + 9, 9, 2, 14)


## The dial of the great clock from behind, with the moon on it.
static func _attic_far(c: SprCanvas) -> void:
	c.sky(0, c.h, [0, 1, 1, 2, 3], 0.4)
	for i in 70:
		c.put(c.rng.randi() % c.w, c.rng.randi() % 120, [3, 4, 5][c.rng.randi() % 3])
	var at := Vector2(160, 84)
	c.glow(at.x, at.y, 100, 3, 0.7)
	c.disc(at.x, at.y, 72, 0)
	c.disc(at.x, at.y, 69, 3)
	c.disc(at.x, at.y, 64, 4)
	c.glow(at.x - 16, at.y - 12, 52, 5, 1.3)
	c.glow(at.x - 16, at.y - 12, 26, 6, 1.1)
	for i in 60:
		var way := Vector2.from_angle(TAU * i / 60.0)
		if i % 5 == 0:
			c.line(at + way * 50, at + way * 62, 0, 3)
		else:
			c.put(int(at.x + way.x * 60), int(at.y + way.y * 60), 1)
	c.line(at, at + Vector2(-20, -40), 0, 3)
	c.line(at, at + Vector2(30, 6), 0, 4)
	c.disc(at.x, at.y, 5, 0)
	for x in [-72, 72]:
		c.rect(int(at.x) + x - 3, 0, 6, c.h, 0)
	c.rect(0, 162, c.w, 18, 0)


static func _gear(c: SprCanvas, at: Vector2, r: float, teeth: int, face: int, light: int, dark: int) -> void:
	for i in teeth:
		var way := Vector2.from_angle(TAU * i / teeth)
		c.line(at + way * (r - 3), at + way * (r + 4), face, maxi(int(r * 0.16), 3))
	c.disc(at.x, at.y, r + 0.5, dark)
	c.disc(at.x - 1, at.y - 1, r - 1, light)
	c.disc(at.x, at.y, r - 2, face)
	c.disc(at.x, at.y, r * 0.72, dark)
	c.disc(at.x, at.y, r * 0.70, SprCanvas.NONE)
	for i in 5:
		c.line(at, at + Vector2.from_angle(TAU * i / 5.0 + 0.4) * r * 0.8, face, maxi(int(r * 0.12), 2))
	c.disc(at.x, at.y, r * 0.24, face)
	c.disc(at.x - 1, at.y - 1, r * 0.17, light)
	c.disc(at.x, at.y, r * 0.08, 0)


static func _attic_wall(c: SprCanvas) -> void:
	for g: Array in [[70, 120, 44, 22], [142, 66, 30, 16], [250, 40, 36, 18], [330, 128, 50, 24], [414, 74, 26, 14], [520, 46, 40, 20], [590, 126, 38, 18]]:
		_gear(c, Vector2(g[0], g[1]), g[2], g[3], 2, 4, 1)
	for k in 8:                              # the ribs of the roof
		var x := k * 80
		c.rect(x - 5, 0, 10, c.h, 8)
		c.rect(x - 5, 0, 2, c.h, 9)
		c.rect(x + 4, 0, 1, c.h, 0)
		for y in range(12, c.h, 38):
			c.put(x, y, 13)
			c.put(x, y + 1, 11)
	for y in [20, 96, 158]:
		c.rect(0, y, c.w, 7, 11)
		c.rect(0, y, c.w, 1, 12)
		c.rect(0, y + 7, c.w, 1, 0)
		for x in range(13, c.w, 40):
			c.rect(x, y + 3, 9, 1, 8)
	for k in 8:
		var x := k * 80
		c.line(Vector2(x + 4, 62), Vector2(x + 40, 25), 11, 4)
		c.line(Vector2(x + 76, 62), Vector2(x + 40, 25), 11, 4)
		c.line(Vector2(x + 4, 61), Vector2(x + 40, 24), 12)


static func _attic_near(c: SprCanvas) -> void:
	var step := c.w / 3
	for k in 3:
		var x := k * step - 9
		c.tube(x, 0, 18, c.h, [12, 11, 11, 8, 7, 0])
		c.line(Vector2(x + 18, 60), Vector2(x + 70, 8), 11, 8)
		c.line(Vector2(x + 18, 59), Vector2(x + 70, 7), 12, 1)
		c.line(Vector2(x - 6, 60), Vector2(x - 58, 8), 8, 8)
		for y in [58, 132]:
			c.rect(x - 2, y, 22, 7, 3)
			c.rect(x - 2, y, 22, 1, 5)
			c.put(x + 2, y + 3, 6)
			c.put(x + 15, y + 3, 6)
	c.rect(0, 0, c.w, 10, 8)
	c.rect(0, 9, c.w, 1, 12)
	for k in 3:                              # bells on their ropes
		var mid := k * step + step / 2
		var y := [30, 48, 22][k] as int
		c.rect(mid - 1, 0, 3, y, 12)
		c.poly([Vector2(mid - 5, y), Vector2(mid + 6, y), Vector2(mid + 10, y + 16), Vector2(mid + 15, y + 24), Vector2(mid - 14, y + 24), Vector2(mid - 9, y + 16)], 12)
		c.poly([Vector2(mid - 4, y + 1), Vector2(mid - 1, y + 1), Vector2(mid - 5, y + 23), Vector2(mid - 12, y + 23)], 13)
		c.rect(mid - 14, y + 23, 29, 2, 11)
		c.disc(mid, y + 27, 3, 11)
		for y2 in range(y + 30, 150):
			c.put(mid + roundi(sin(y2 * 0.05) * 2.0), y2, 12 if y2 % 3 else 11)
