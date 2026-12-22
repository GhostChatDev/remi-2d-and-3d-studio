class_name BlaPainter
extends RefCounted
## Paints the four places of the game on SprCanvas: a foundry that glows from below, towers in the high wind,
## a garden of glass at night, and the tower under the black sun. Each has 16 colours of its own.

const PALETTES: Dictionary = {
	"foundry": ["#120a16", "#24122a", "#3a1a38", "#5a2440", "#863040", "#b8423a", "#e8682e", "#ffa63a", "#ffe07a", "#fff8d8", "#2c2c44", "#46506c", "#6c7c94", "#a4b4bc", "#1c4450", "#3c8a84"],
	"spires": ["#1c2444", "#2c4474", "#3c6ca0", "#5c9cc4", "#8cc8d8", "#c4ecdc", "#f8fce0", "#ffe8a0", "#ffbc6c", "#e8785c", "#a83c5c", "#5c2c54", "#7c6c84", "#b4a0a0", "#e4d4b8", "#2c7c74"],
	"garden": ["#0a0c20", "#141c40", "#1c3464", "#28588c", "#3c8cb0", "#6cc8cc", "#b4f4e0", "#f4fff4", "#281440", "#4c2068", "#8038a0", "#c05cc8", "#f89ce0", "#ffd8f0", "#1c5454", "#f8dc7c"],
	"dusk": ["#0c0812", "#1e1024", "#381838", "#5c2044", "#8c2c44", "#c44838", "#ec7c38", "#ffb850", "#ffe898", "#fffbe4", "#241c40", "#3c3464", "#605890", "#948cb8", "#ccc8dc", "#4c1430"],
}


static func colors(which: String) -> PackedColorArray:
	return SprPalette.colors(PALETTES[which])


## All layers of a place under each other.
static func place(which: String) -> Image:
	var out := Image.create_empty(BlaPlace.WIDE, BlaPlace.HIGH * BlaPlace.FACTORS.size(), false, Image.FORMAT_RGBA8)
	for i in BlaPlace.FACTORS.size():
		var c := SprCanvas.new(BlaPlace.WIDE, BlaPlace.HIGH, 40 + i)
		match which:
			"foundry": _foundry(c, i)
			"spires": _spires(c, i)
			"garden": _garden(c, i)
			"dusk": _dusk(c, i)
		out.blit_rect(c.image(colors(which)), Rect2i(0, 0, c.w, c.h), Vector2i(0, i * BlaPlace.HIGH))
	return out


static func gear(c: SprCanvas, at: Vector2, r: float, teeth: int, body: int, light: int, hole: int, turn: float = 0.0) -> void:
	for k in teeth:
		var a := TAU * k / teeth + turn
		var d := Vector2.from_angle(a)
		var s := d.orthogonal() * r * 0.13
		c.poly([at + d * r * 0.85 - s * 1.3, at + d * r * 1.14 - s * 0.8, at + d * r * 1.14 + s * 0.8, at + d * r * 0.85 + s * 1.3], body)
	c.disc(at.x, at.y, r, light)
	c.disc(at.x + 1, at.y + 1, r - 0.5, body)
	c.disc(at.x, at.y, r * 0.72, hole)
	for k in 5:
		var d := Vector2.from_angle(TAU * k / 5 + turn)
		c.line(at + d * r * 0.15, at + d * r * 0.8, body, maxi(2, int(r * 0.16)))
	c.disc(at.x, at.y, r * 0.26, body)
	c.disc(at.x - 1, at.y - 1, r * 0.12, light)


static func _foundry(c: SprCanvas, i: int) -> void:
	var h := c.h
	match i:
		0:
			c.sky(0, h, [0, 0, 1, 2, 3, 4, 5, 6], 0.3)
			for k in 26:
				var x := c.rng.randi() % c.w
				c.dots(x, 0, c.rng.randi_range(4, 16), h, 1, 0.25)
			for k in 60:
				c.put(c.rng.randi() % c.w, c.rng.randi_range(70, h - 40), 6 if k % 3 else 7)
		1:      # the great hall far away: ribs, vats that glow, chimneys
			for k in 8:
				var x := k * 80
				c.poly([Vector2(x, 0), Vector2(x + 14, 0), Vector2(x + 8, h), Vector2(x - 2, h)], 1)
				c.rect(x, 0, 1, h, 3)
				c.rope(Vector2(x + 8, 14), Vector2(x + 80, 14), -12, 1, 5)
				c.rope(Vector2(x + 8, 13), Vector2(x + 80, 13), -12, 3)
			for k in 4:
				var x := 40 + k * 160
				var y := 118 + (k % 2) * 16
				c.glow(x, y, 62, 6, 0.7)
				c.glow(x, y, 34, 7, 0.8)
				c.poly([Vector2(x - 30, y), Vector2(x + 30, y), Vector2(x + 21, y + 34), Vector2(x - 21, y + 34)], 2)
				c.poly([Vector2(x - 30, y), Vector2(x - 20, y), Vector2(x - 14, y + 34), Vector2(x - 21, y + 34)], 4)
				c.disc(x, y, 30, 7, 0.16)
				c.disc(x, y, 25, 8, 0.12)
				c.rect(x + 8, y + 1, 4, h, 7)
				c.rect(x + 9, y + 1, 2, h, 9)
				c.rect(x - 32, y - 26, 2, 28, 3)
				c.rect(x + 31, y - 26, 2, 28, 3)
				c.rect(x - 32, y - 28, 65, 3, 3)
				c.rect(x, 0, 2, y - 26, 3)
			c.sky(h - 34, h, [5, 6, 7], 0.2)
			var top := c.hills(16, 6, 0.6)
			c.fill_hills(h - 22, top, 5, 7)
		2:      # wheels and pipes
			for k in 4:
				gear(c, Vector2(60 + k * 160, 78 + (k % 2) * 50), 36 - (k % 2) * 9, 12, 2, 5, SprCanvas.NONE, k * 0.3)
				gear(c, Vector2(110 + k * 160, 118 - (k % 2) * 62), 20, 9, 1, 4, SprCanvas.NONE, k * 0.5)
			for k in 5:
				var x := k * 128 + 6
				c.tube(x, 0, 16, h, [12, 11, 10, 10, 1])
				for y in range(20, h, 52):
					c.tube(x - 3, y, 22, 6, [13, 12, 11, 10, 1])
				c.tube(x + 16, 150 - (k % 2) * 90, 112, 9, [12, 11, 10, 1], true)
				c.rect(x + 60, 150 - (k % 2) * 90 - 2, 5, 13, 11)
			for k in 9:
				var x := 30 + k * 71
				c.rope(Vector2(x, 0), Vector2(x + 48, 0), 26 + (k % 3) * 9, 10, 2)
		3:      # dark things near the eye
			c.rect(0, 0, c.w, 20, 0)
			c.rect(0, 20, c.w, 2, 3)
			for x in range(0, c.w, 16):
				c.rect(x + 3, 23, 9, 4, 0)
			for k in 4:
				var x := 90 + k * 160
				c.rect(x, 0, 20, h, 0)
				c.rect(x, 0, 2, h, 4)
				c.rect(x + 18, 0, 1, h, 1)
				for y in range(26, h, 22):
					c.line(Vector2(x + 2, y), Vector2(x + 17, y + 14), 2, 2)
					c.rect(x + 4, y - 3, 2, 2, 3)
			for k in 5:
				var x := 26 + k * 128
				var long := 46 + (k * 37) % 60
				for y in range(22, long, 6):
					c.rect(x, y, 2, 4, 3)
					c.rect(x - 1, y + 4, 4, 1, 1)
				c.line(Vector2(x, long), Vector2(x - 6, long + 9), 3, 3)
				c.line(Vector2(x - 6, long + 9), Vector2(x + 2, long + 13), 3, 3)
			c.fill_hills(h - 10, c.hills(14, 9, 0.7), 0, 5)


static func cloud(c: SprCanvas, x: float, y: float, s: float, tones: Array) -> void:
	for pass_ in 3:
		for k in 7:
			var a := (k - 3) / 3.0
			var r := s * (1.0 - absf(a) * 0.55) * (1.0 - pass_ * 0.24)
			c.disc(x + a * s * 2.3 - pass_ * s * 0.12, y - r * 0.5 - pass_ * s * 0.16, r, tones[pass_], 0.62)
	c.rect(int(x - s * 2.6), int(y), int(s * 5.2), 2, tones[0])


static func _tower(c: SprCanvas, x: int, top: int, wide: int, tones: Array, roof: Array, window: int) -> void:
	c.tube(x, top, wide, c.h - top, tones)
	c.poly([Vector2(x - 4, top), Vector2(x + wide * 0.5, top - wide * 1.5), Vector2(x + wide + 4, top)], roof[0])
	c.poly([Vector2(x - 4, top), Vector2(x + wide * 0.5, top - wide * 1.5), Vector2(x + wide * 0.4, top)], roof[1])
	c.rect(x - 4, top, wide + 8, 2, roof[0])
	for y in range(top + 10, c.h, 26):
		c.rect(x + wide / 2 - 2, y, 4, 8, window)
		c.rect(x + wide / 2 - 1, y - 1, 2, 1, window)
		c.rect(x - 1, y + 14, wide + 2, 2, tones[1])


static func _spires(c: SprCanvas, i: int) -> void:
	var h := c.h
	match i:
		0:
			c.sky(0, 185, [2, 3, 3, 4, 5, 6, 7, 8], 0.35)
			c.rect(0, 180, c.w, h, 8)
			for sun: Array in [[44, 7, 0.5], [30, 7, 0.9]]:
				c.glow(236, 118, sun[0], sun[1], sun[2])
			c.disc(236, 118, 17, 6)
			for k in 12:
				var x := c.rng.randi() % c.w
				var y := c.rng.randi_range(12, 120)
				c.rect(x, y, c.rng.randi_range(20, 70), 1, 5 if y > 60 else 4)
		1:
			for k in 9:
				cloud(c, k * 71 + 20, 60 + (k * 53) % 110, 11 + (k * 7) % 12, [4, 5, 6] if k % 2 else [5, 6, 6])
			for k in 6:
				_tower(c, 30 + k * 106, 130 - (k * 47) % 60, 12, [4, 4, 3, 3], [3, 4], 7)
			for k in 11:
				cloud(c, k * 58, h - 8 + (k % 3) * 5, 22, [4, 5, 6])
		2:
			for k in 4:
				var x := 20 + k * 160
				var top := 84 - (k % 2) * 34
				_tower(c, x, top, 24, [14, 14, 13, 12, 12], [10, 9], 1)
				_tower(c, x + 40, top + 48, 16, [14, 13, 12, 12], [15, 3], 1)
				c.rect(x + 22, top + 66, 22, 5, 12)
				c.rect(x + 22, top + 66, 22, 1, 14)
				var hub := Vector2(x + 12, top + 22)          # a wind wheel
				for a in 4:
					var d := Vector2.from_angle(TAU * a / 4 + 0.35 + k)
					var s := d.orthogonal()
					c.line(hub, hub + d * 30, 11, 1)
					c.poly([hub + d * 8, hub + d * 30, hub + d * 30 + s * 8, hub + d * 8 + s * 5], 6 if a % 2 else 7)
					c.line(hub + d * 16, hub + d * 16 + s * 6, 13)
					c.line(hub + d * 23, hub + d * 23 + s * 7, 13)
				c.disc(hub.x, hub.y, 3, 10)
				c.rope(Vector2(x + 24, top + 8), Vector2(x + 160, 92 - ((k + 1) % 2) * 34), 24, 11)
				for f in range(1, 9):                          # flags on the rope
					var t := f / 9.0
					var p := Vector2(x + 24, top + 8).lerp(Vector2(x + 160, 92 - ((k + 1) % 2) * 34), t) + Vector2(0, 96 * t * (1 - t))
					c.poly([p, p + Vector2(6, 0), p + Vector2(3, 8)], [9, 7, 15, 10][f % 4])
		3:
			for k in 5:
				cloud(c, k * 128 + 40, h - 2, 30, [5, 6, 6])
			for k in 2:
				var x := 60 + k * 320
				c.rect(x, 0, 6, h, 11)
				c.rect(x, 0, 1, h, 10)
				for y in range(8, h, 40):
					c.poly([Vector2(x + 6, y), Vector2(x + 34, y + 5), Vector2(x + 26, y + 11), Vector2(x + 34, y + 18), Vector2(x + 6, y + 22)], 10)
					c.poly([Vector2(x + 6, y), Vector2(x + 34, y + 5), Vector2(x + 30, y + 8), Vector2(x + 6, y + 6)], 9)
					c.rect(x + 12, y + 9, 5, 5, 7)


static func _shard(c: SprCanvas, foot: Vector2, tip: Vector2, wide: float, tones: Array) -> void:
	var d := (tip - foot).normalized()
	var s := d.orthogonal() * wide
	var neck := foot.lerp(tip, 0.78)
	c.poly([foot - s, neck - s, tip, neck + s, foot + s], tones[0])
	c.poly([foot - s * 0.1, neck - s * 0.2, tip, neck + s, foot + s], tones[1])
	c.line(foot + s * 0.4, neck + s * 0.45, tones[2])
	c.line(neck + s, tip, tones[2])


static func _garden(c: SprCanvas, i: int) -> void:
	var h := c.h
	match i:
		0:
			c.sky(0, h, [0, 0, 1, 2, 9, 10], 0.35)
			for k in 170:
				c.put(c.rng.randi() % c.w, c.rng.randi() % 150, [3, 5, 7, 11][k % 4])
			for m: Array in [[56, 3, 0.7], [38, 4, 0.6]]:
				c.glow(86, 58, m[0], m[1], m[2])
			c.disc(86, 58, 23, 6)
			c.disc(82, 55, 20, 7)
			c.disc(94, 50, 17, 2)
			c.glow(94, 50, 17, 1, 0.6)
		1:      # the great glass house: ribs and panes
			for k in 4:
				var mid := 80 + k * 160
				for ring: int in [74, 73]:
					for a in 200:
						var p := Vector2(mid, 128) - Vector2.from_angle(PI * a / 200.0) * Vector2(ring, ring * 1.25)
						c.rect(int(p.x), int(p.y), 2, 2, 3 if ring == 74 else 2)
				for a in range(1, 8):
					var p := Vector2(mid, 128) - Vector2.from_angle(PI * a / 8.0) * Vector2(73, 91)
					c.line(p, Vector2(p.x, h), 2)
					c.line(p, Vector2(mid, 128), 1)
				c.rect(mid - 74, 128, 150, 2, 3)
				c.rect(mid - 74, 170, 150, 1, 2)
				c.dots(mid - 70, 60, 34, h, 3, 0.14)
				c.disc(mid, 34, 4, 5)
			c.fill_hills(h - 26, c.hills(24, 5, 0.6), 1, 2)
		2:      # crystal plants
			for k in 13:
				var x := k * 49 + 10
				var far := 60 + (k * 61) % 80
				var tones: Array = [[2, 3, 5], [9, 10, 12], [2, 14, 5]][k % 3]
				_shard(c, Vector2(x, h), Vector2(x - 26, h - far * 0.7), 6, tones)
				_shard(c, Vector2(x + 6, h), Vector2(x + 26, h - far * 0.8), 7, tones)
				_shard(c, Vector2(x + 2, h), Vector2(x + 3, h - far * 1.15), 9, tones)
			for k in 7:      # flowers of light
				var x := 42 + k * 91
				var y := 92 + (k * 43) % 60
				c.rope(Vector2(x, y), Vector2(x + 14, h), -6, 14, 2)
				c.glow(x, y, 26, 11, 0.55)
				for a in 6:
					var d := Vector2.from_angle(TAU * a / 6 + 0.3)
					c.poly([Vector2(x, y), Vector2(x, y) + d.rotated(-0.35) * 8, Vector2(x, y) + d * 13, Vector2(x, y) + d.rotated(0.35) * 8], 11 if a % 2 else 12)
				c.disc(x, y, 3, 15)
		3:
			for k in 6:
				var x := 40 + k * 107
				for v in 3:
					var long := 40 + (k * 31 + v * 23) % 60
					var at := Vector2(x + v * 13, 0)
					c.rope(at, at + Vector2(5, long), 2, 8, 2)
					for y in range(8, long, 9):
						c.poly([at + Vector2(1, y), at + Vector2(8 if y % 2 else -7, y + 3), at + Vector2(1, y + 6)], 14)
						c.put(int(at.x) + (7 if y % 2 else -6), y + 3, 5)
					c.disc(at.x + 5, long + 2, 2.4, 6)
					c.glow(at.x + 5, long + 2, 9, 4, 0.5)
			for k in 9:
				_shard(c, Vector2(k * 71, h + 10), Vector2(k * 71 + (14 if k % 2 else -16), h - 34 - (k * 17) % 22), 8, [8, 9, 11])


static func _dusk(c: SprCanvas, i: int) -> void:
	var h := c.h
	match i:
		0:
			c.sky(0, 190, [0, 1, 2, 3, 4, 5, 6, 7], 0.3)
			c.rect(0, 186, c.w, h, 7)
			c.glow(160, 78, 92, 6, 0.75)
			c.glow(160, 78, 66, 7, 0.95)
			c.disc(160, 78, 43, 8)
			c.disc(160, 78, 40, 0)
			c.glow(160, 78, 38, 1, 0.6)
			for a in 28:
				var d := Vector2.from_angle(TAU * a / 28)
				c.line(Vector2(160, 78) + d * 46, Vector2(160, 78) + d * (54 + 12 * (a % 3)), 8)
			for k in 60:
				c.put(c.rng.randi() % c.w, c.rng.randi() % 70, 13)
		1:
			for k in 10:
				cloud(c, k * 64 + 12, 100 + (k * 47) % 90, 10 + (k * 5) % 9, [2, 3, 5])
			for k in 12:
				cloud(c, k * 54, h - 4 + (k % 3) * 4, 20, [3, 4, 6])
		2:      # rings of the great clock
			for k in 4:
				gear(c, Vector2(70 + k * 160, 60 + (k % 2) * 90), 42 - (k % 2) * 14, 16, 10, 12, SprCanvas.NONE, k * 0.2)
				gear(c, Vector2(134 + k * 160, 128 - (k % 2) * 76), 22, 10, 1, 11, SprCanvas.NONE, k)
			for k in 4:
				var x := 6 + k * 160
				c.tube(x, 0, 22, h, [12, 11, 10, 10, 1, 1])
				for y in range(10, h, 44):
					c.rect(x - 3, y, 28, 4, 11)
					c.rect(x - 3, y, 28, 1, 7)
					c.poly([Vector2(x + 11, y + 12), Vector2(x + 16, y + 21), Vector2(x + 11, y + 30), Vector2(x + 6, y + 21)], 6)
					c.poly([Vector2(x + 11, y + 15), Vector2(x + 14, y + 21), Vector2(x + 11, y + 27), Vector2(x + 8, y + 21)], 8)
		3:
			for k in 4:
				var x := 100 + k * 160
				c.rect(x, 0, 14, h, 0)
				c.rect(x, 0, 1, h, 6)
				c.rect(x + 13, 0, 1, h, 3)
				c.poly([Vector2(x - 12, 0), Vector2(x + 26, 0), Vector2(x + 14, 26), Vector2(x, 26)], 0)
				c.line(Vector2(x - 12, 0), Vector2(x, 26), 6)
				for y in range(40, h, 50):
					c.poly([Vector2(x, y), Vector2(x - 18, y + 4), Vector2(x, y + 9)], 0)
					c.line(Vector2(x, y), Vector2(x - 18, y + 4), 5)
			c.fill_hills(h - 8, c.hills(10, 14, 0.8), 0, 5)
