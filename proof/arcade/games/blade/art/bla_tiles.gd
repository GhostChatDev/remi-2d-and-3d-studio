class_name BlaTiles
extends RefCounted
## Ground tiles of the four stages: 16 edges in the order of SprPaint.coords, and the things with names (NAMES), 8 x 4 tiles.
## Kept as art/tiles_<stage>.png, made by tools/paint.gd.

const SIZE: int = 16
const NAMES: Dictionary = {
	"plank_left": Vector2i(4, 0), "plank": Vector2i(5, 0), "plank_right": Vector2i(6, 0), "plank_single": Vector2i(7, 0),
	"spikes": Vector2i(4, 1), "weak": Vector2i(5, 1), "belt": Vector2i(6, 1), "press": Vector2i(7, 1),
	"deco_a": Vector2i(4, 2), "deco_b": Vector2i(5, 2), "deco_c": Vector2i(6, 2), "lamp": Vector2i(7, 2),
	"inner_a": Vector2i(4, 3), "inner_b": Vector2i(5, 3), "inner_c": Vector2i(6, 3), "chain": Vector2i(7, 3)}
## Colours are places in the palette of the stage (BlaPainter.PALETTES).
const STYLES: Dictionary = {
	"foundry": {"body": "plate", "face": 11, "light": 12, "dark": 10, "deep": 0, "cap": [13, 12, 11], "wood": [13, 12, 11, 0], "metal": [13, 12, 11, 0], "lamp": [8, 7], "hot": [9, 8, 7, 6]},
	"spires": {"body": "brick", "face": 13, "light": 14, "dark": 12, "deep": 11, "cap": [8, 9, 10], "wood": [7, 8, 9, 11], "metal": [6, 14, 13, 11], "lamp": [6, 7], "hot": [6, 14, 13, 11]},
	"garden": {"body": "block", "face": 2, "light": 3, "dark": 1, "deep": 0, "cap": [6, 5, 4], "wood": [6, 5, 4, 0], "metal": [13, 12, 11, 8], "lamp": [7, 15], "hot": [13, 12, 11, 10]},
	"dusk": {"body": "block", "face": 11, "light": 12, "dark": 10, "deep": 0, "cap": [8, 7, 6], "wood": [8, 7, 6, 1], "metal": [14, 13, 12, 0], "lamp": [8, 7], "hot": [14, 13, 12, 0]},
}
static var _open: Dictionary = {}


static func file(stage: String) -> String:
	return "res://games/blade/art/tiles_%s.png" % stage


static func texture(stage: String) -> Texture2D:
	if not _open.has(stage):
		_open[stage] = load(file(stage)) if ResourceLoader.exists(file(stage)) else ImageTexture.create_from_image(paint(stage))
	return _open[stage]


static func paint(stage: String) -> Image:
	var s: Dictionary = STYLES[stage]
	var colors := BlaPainter.colors(stage)
	var out := Image.create_empty(8 * SIZE, 4 * SIZE, false, Image.FORMAT_RGBA8)
	out.blit_rect(SprPaint.tiles16(SprTiles.drawing(s).image(colors)), Rect2i(0, 0, 64, 64), Vector2i.ZERO)
	for name: String in NAMES:
		var c := SprCanvas.new(SIZE, SIZE, hash(name) % 1000)
		c.solid_sides = true
		_named(name, c, s, stage)
		out.blit_rect(c.image(colors), Rect2i(0, 0, SIZE, SIZE), NAMES[name] * SIZE)
	return out


static func _named(name: String, c: SprCanvas, s: Dictionary, stage: String) -> void:
	var hot: Array = s.hot
	match name:
		"spikes":
			if stage == "foundry":           # a trough of molten iron
				c.rect(0, 6, 16, 10, hot[3])
				c.rect(0, 6, 16, 3, hot[2])
				c.rect(0, 6, 16, 1, hot[0])
				for p: Vector2i in [Vector2i(3, 4), Vector2i(10, 3), Vector2i(13, 5)]:
					c.rect(p.x, p.y, 2, 2, hot[1])
				c.dots(0, 9, 16, 7, 5, 0.4)
			else:
				for k in 3:
					var x := k * 5 + 3
					var tip := 3 + (k % 2) * 3
					c.poly([Vector2(x - 3, 16), Vector2(x, tip), Vector2(x + 3, 16)], hot[3])
					c.poly([Vector2(x - 2, 16), Vector2(x, tip + 1), Vector2(x + 1, 16)], hot[1])
					c.line(Vector2(x, tip), Vector2(x - 1, 15), hot[0])
		"weak":
			c.rect(0, 0, 16, 16, s.face)
			c.rect(0, 0, 16, 2, s.light)
			c.rect(0, 14, 16, 2, s.dark)
			for l: Array in [[8, 0, 4, 6], [4, 6, 11, 9], [11, 9, 7, 16], [4, 6, 0, 9], [11, 9, 16, 6]]:
				c.line(Vector2(l[0], l[1]), Vector2(l[2], l[3]), s.deep, 2)
			for p: Vector2i in [Vector2i(3, 3), Vector2i(12, 4), Vector2i(3, 12), Vector2i(12, 12)]:
				c.rect(p.x, p.y, 1, 1, (s.cap as Array)[0])
		"belt":
			c.rect(0, 0, 16, 16, s.dark)
			c.rect(0, 0, 16, 6, s.deep)
			c.rect(0, 0, 16, 1, s.light)
			c.rect(0, 5, 16, 1, s.light)
			c.disc(8, 11, 4, s.light)
			c.disc(8, 11, 2, s.deep)
		"press":
			c.rect(0, 0, 16, 16, s.face)
			c.rect(0, 0, 2, 16, s.light)
			c.rect(14, 0, 2, 16, s.dark)
			for y in range(0, 16, 8):
				c.rect(0, y, 16, 1, s.deep)
				c.rect(6, y + 3, 4, 2, s.light)
		"inner_a", "inner_b", "inner_c":      # quiet stone deep inside, so big walls are not a pattern
			c.rect(0, 0, 16, 16, s.dark)
			if name == "inner_a":
				c.dots(0, 0, 16, 16, s.deep, 0.35)
			elif name == "inner_b":
				c.rect(2, 3, 12, 1, s.deep)
				c.rect(2, 10, 7, 1, s.deep)
				c.dots(0, 0, 16, 16, s.deep, 0.2)
			else:
				c.rect(4, 4, 8, 8, s.deep)
				c.rect(4, 4, 8, 1, s.face)
				c.dots(5, 5, 6, 6, s.face, 0.2)
		"deco_a", "deco_b", "deco_c":
			_deco(name, c, s, stage)
		_:
			SprTiles._named(name, c, s)


static func _deco(name: String, c: SprCanvas, s: Dictionary, stage: String) -> void:
	match stage + name:
		"foundrydeco_a":
			c.tube(2, 8, 12, 8, [13, 12, 11, 10])
			c.rect(1, 7, 14, 2, 12)
			c.disc(8, 5, 2, 7)
			c.disc(8, 4, 1, 9)
		"foundrydeco_b":
			for k in 5:
				c.disc(2 + k * 3, 14 - (k % 2) * 3, 2.6, [1, 2, 5, 2, 1][k])
			c.put(6, 11, 8)
			c.put(9, 14, 8)
		"foundrydeco_c":
			c.rect(6, 2, 4, 14, 11)
			c.rect(6, 2, 1, 14, 13)
			c.rect(3, 2, 10, 6, 5)
			c.rect(4, 3, 8, 4, 7)
			c.rect(5, 4, 2, 2, 9)
		"spiresdeco_a":
			for k in 7:
				c.rope(Vector2(1 + k * 2, 15), Vector2(1 + k * 2 + (k % 3), 15 - 4 - (k * 5) % 6), -1.0, 15)
			c.disc(5, 7, 1.6, 9)
			c.disc(12, 9, 1.6, 7)
		"spiresdeco_b":
			c.rect(7, 0, 1, 16, 11)
			c.poly([Vector2(8, 1), Vector2(16, 4), Vector2(8, 8)], 9)
			c.poly([Vector2(8, 1), Vector2(16, 4), Vector2(8, 4)], 8)
		"spiresdeco_c":
			c.stamp(2, 3, [".aaaaaaaaa.", "abbbbbbbbbc", "abbbbbbbbbc", ".aaaaaaaac.", ".ddddddddd.", ".dbbdddbbd.", ".dbbdddbbd.", ".ddddddddd.", ".eeeeeeeee.", "..ddddddd..", "..ddddddd..", "..ccccccc.."], {"a": 7, "b": 8, "c": 10, "d": 9, "e": 7})
		"gardendeco_a":
			for k in 5:
				var x := 2 + k * 3
				c.poly([Vector2(x - 2, 16), Vector2(x + (k % 3) - 1, 6 + (k * 7) % 6), Vector2(x + 2, 16)], [3, 10, 4, 14, 11][k])
				c.put(x + (k % 3) - 1, 7 + (k * 7) % 6, 6)
		"gardendeco_b":
			c.rope(Vector2(8, 16), Vector2(9, 7), -2, 14)
			for a in 5:
				c.disc(9 + cos(TAU * a / 5) * 3.4, 6 + sin(TAU * a / 5) * 3.4, 2, 12)
			c.disc(9, 6, 1.6, 15)
		"gardendeco_c":
			c.rect(6, 5, 4, 11, 3)
			c.rect(6, 5, 1, 11, 5)
			c.disc(8, 4, 4, 5)
			c.disc(7, 3, 2, 7)
		"duskdeco_a":
			c.poly([Vector2(3, 16), Vector2(8, 3), Vector2(13, 16)], 12)
			c.poly([Vector2(3, 16), Vector2(8, 3), Vector2(8, 16)], 7)
		"duskdeco_b":
			c.rect(7, 4, 2, 12, 7)
			c.disc(8, 4, 3, 6)
			c.disc(8, 4, 1.5, 9)
		"duskdeco_c":
			c.rect(1, 12, 14, 4, 11)
			c.rect(3, 4, 10, 8, 12)
			c.rect(3, 4, 10, 1, 8)
			c.rect(6, 6, 4, 4, 5)
