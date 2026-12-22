class_name MurBackdrop
extends RefCounted
## Painted backgrounds: the places where battles happen and the title picture. Few colours, mixed by a checker of pixels.

const W: int = 240
const FIELD_H: int = 112
## The bright moon and the tower of the title picture: no words may lie on them.
const MOON := Rect2(174, 56, 27, 27)
const TOWER := Rect2(175, 28, 24, 80)
## sky from top to bottom, far hills, near hills, ground, ground dark, light spots
const SETS: Dictionary = {
	"field": [["#78b4dc", "#98cce0", "#c0e4dc", "#e8f4d0"], "#8cc08c", "#6cac64", "#a4cc74", "#84b45c", "#c4e08c"],
	"cave": [["#1c1830", "#28203c", "#362c4c", "#44385c"], "#2c2440", "#382e50", "#5c5074", "#4a4062", "#7c7094"],
	"inside": [["#7c5444", "#8c6048", "#9c6c50", "#a8785a"], "#6c4840", "#7c5444", "#dcb582", "#bc8c5e", "#f0dcb0"],
	"tower": [["#2e2a4c", "#7c3c5c", "#c4604c", "#e8a45c"], "#5c3c64", "#46406a", "#8882a4", "#646088", "#aea8bc"]}

static var _kept: Dictionary = {}


static func field(look: String) -> Texture2D:
	if not _kept.has(look):
		_kept[look] = ImageTexture.create_from_image(_field(SETS[look], look))
	return _kept[look]


static func title() -> Texture2D:
	if not _kept.has("title"):
		_kept["title"] = ImageTexture.create_from_image(_title())
	return _kept["title"]


static func _sky(img: Image, colours: Array, high: int) -> void:
	var c := colours.map(func(s: String) -> Color: return Color(s))
	for y in high:
		var f := float(y) / high * (c.size() - 1)
		for x in W:
			var near := f - floorf(f)
			var up: bool = near > [0.2, 0.7, 0.95, 0.45][(x % 2) + 2 * (y % 2)]
			img.set_pixel(x, y, c[mini(int(f) + (1 if up else 0), c.size() - 1)])


static func _hills(img: Image, base: float, tall: float, seed_n: float, colour: Color, to: int) -> void:
	for x in W:
		var h := base - tall * (0.5 + 0.3 * sin(x * 0.031 + seed_n) + 0.2 * sin(x * 0.083 + seed_n * 2.7))
		for y in range(int(h), to):
			img.set_pixel(x, y, colour.lightened(0.14) if y < int(h) + 2 else colour)


static func _field(s: Array, look: String) -> Image:
	var img := Image.create_empty(W, FIELD_H, false, Image.FORMAT_RGBA8)
	_sky(img, s[0], 60)
	if look == "inside":      # panels of a wall instead of hills
		for x in range(0, W, 24):
			img.fill_rect(Rect2i(x, 0, 2, 54), Color(s[1]))
			img.fill_rect(Rect2i(x + 2, 0, 1, 54), Color("#b88a66"))
		img.fill_rect(Rect2i(0, 40, W, 3), Color(s[1]))
	elif look == "cave":
		for x in W:
			var h := 6 + int(10 * absf(sin(x * 0.09)) + 8 * absf(sin(x * 0.23 + 1.0)))
			img.fill_rect(Rect2i(x, 0, 1, h), Color(s[1]))
		_hills(img, 56, 22, 2.0, Color(s[2]), 60)
	elif look == "tower":
		_hills(img, 58, 12, 4.0, Color(s[1]), 60)
		img.fill_rect(Rect2i(0, 50, W, 6), Color("#d4cec8"))
		img.fill_rect(Rect2i(0, 56, W, 4), Color(s[2]))
	else:
		_hills(img, 56, 26, 1.0, Color(s[1]), 60)
		_hills(img, 62, 18, 3.4, Color(s[2]), 62)
	var ground := Color(s[3])
	img.fill_rect(Rect2i(0, 58, W, FIELD_H - 58), ground)
	for y in range(58, FIELD_H):
		var stripe := int(sqrt(float(y - 58)) * 1.7)
		if stripe % 2 == 1:
			img.fill_rect(Rect2i(0, y, W, 1), ground.lerp(Color(s[4]), 0.45))
	_platform(img, Vector2(186, 68), Vector2(50, 11), s)
	_platform(img, Vector2(60, 113), Vector2(68, 15), s)
	return img


static func _platform(img: Image, at: Vector2, r: Vector2, s: Array) -> void:
	for y in range(int(at.y - r.y), int(at.y + r.y) + 3):
		for x in range(int(at.x - r.x), int(at.x + r.x) + 1):
			if x < 0 or y < 0 or x >= W or y >= FIELD_H:
				continue
			var top := ((Vector2(x, y) - at) / r).length()
			var low := ((Vector2(x, y - 3) - at) / r).length()
			if top <= 1.0:
				var c := Color(s[5]) if top < 0.82 else Color(s[4]).lerp(Color(s[5]), 0.5)
				if (x * 7 + y * 13) % 23 == 0 and top < 0.8:
					c = Color(s[4])
				img.set_pixel(x, y, c)
			elif low <= 1.0:
				img.set_pixel(x, y, Color(s[4]).darkened(0.25))


## Evening over the vale, the tower with the bell on its hill.
static func _title() -> Image:
	var img := Image.create_empty(W, 160, false, Image.FORMAT_RGBA8)
	_sky(img, ["#241c48", "#4c2f68", "#a04c68", "#e88858", "#f8c878"], 120)
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for n in 34:
		img.set_pixel(r.randi_range(0, W - 1), r.randi_range(0, 50), Color("#f8e8c8"))
	for y in range(54, 84):
		for x in range(172, 202):
			if Vector2(x - 187, y - 69).length() < 13.0:
				img.set_pixel(x, y, Color("#fff0c0"))
	_hills(img, 112, 34, 0.6, Color("#6c3c6c"), 160)
	var dark := Color("#2c1f48")
	img.fill_rect(Rect2i(178, 58, 18, 50), dark)
	img.fill_rect(Rect2i(175, 54, 24, 5), dark)
	img.fill_rect(Rect2i(177, 40, 3, 14), dark)
	img.fill_rect(Rect2i(194, 40, 3, 14), dark)
	for n in 12:
		img.fill_rect(Rect2i(175 + n, 40 - n, 24 - n * 2, 1), dark)
	for n in 9:
		img.fill_rect(Rect2i(187 - 2 - n / 2, 43 + n, 5 + (n / 2) * 2 - 1, 1), Color("#5c3a50"))
	img.fill_rect(Rect2i(184, 70, 4, 7), Color("#f0b850"))
	_hills(img, 134, 26, 2.2, Color("#462c5c"), 160)
	_hills(img, 152, 20, 5.1, dark, 160)
	return img
