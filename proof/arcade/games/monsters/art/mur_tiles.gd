class_name MurTiles
extends RefCounted
## All ground, trees, houses and rooms of Murmur Vale, 16 x 16 pixels each, painted by code from three sets of
## 16 colours (outside, cave, inside and tower). A tile looks at its neighbours, so edges and roofs fit by themselves.

const T: int = 16
const PALETTES: Dictionary = {
	"field": ["#1f2a33", "#2f5240", "#3c7048", "#5a9a50", "#7dbb58", "#a9d670", "#e2d49a", "#c4a86e", "#8d6d4c", "#5a4338", "#a39e96", "#716c74", "#3d6fa8", "#5aa2cf", "#b8e4ec", "#d8644a"],
	"cave": ["#161222", "#241e36", "#352e4c", "#4a4262", "#61587a", "#7d7494", "#a098b0", "#c8c0cc", "#2c4a6e", "#46789c", "#86c0cc", "#4c5a48", "#728460", "#c89850", "#e8d088", "#8a4a5a"],
	"inside": ["#241a28", "#4a3038", "#6e4640", "#96664c", "#bc8c5e", "#dcb582", "#f0dcb0", "#fff6dc", "#7c3c48", "#b45850", "#e08c68", "#38586c", "#5c8c94", "#a0c8b8", "#e8b84c", "#6c9850"],
	"tower": ["#1c1830", "#2e2a4c", "#46406a", "#646088", "#8882a4", "#aea8bc", "#d4cec8", "#f4e8c8", "#e8a45c", "#c4604c", "#7c3c5c", "#4c6c9c", "#7ca4c4", "#c8e0dc", "#d8a040", "#8a5a2c"]}
## letters that stand up and are drawn together with people, from the top down
const TALL: Dictionary = {"T": true, "S": true, "i": true}

static var _kept: Dictionary = {}
static var _pal: PackedColorArray
static var _img: Image


static func set_of(map: MonMap) -> String:
	return map.d.get("look", "field")


## The picture for one place. near: which neighbours (up 1, right 2, down 4, left 8) carry the same letter.
static func texture(map: MonMap, p: Vector2i, beat: int) -> Texture2D:
	var letter := map.letter(p)
	var near := 0
	var twins: String = {"D": "HOD", "H": "HOD", "O": "HOD", "M": "#M", "#": "#M", "x": "Cx", "b": "bw"}.get(letter, letter)
	for n in 4:
		var q: Vector2i = p + [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT][n]
		if not map.inside(q) or map.letter(q) in twins:
			near |= 1 << n
	var moves := letter in "wgpGLf"
	var kind := (p.x * 7 + p.y * 13 + (p.x * p.y) % 5) % 4
	if letter == "R":   # one house, one colour: it depends on where its roof begins
		var x := p.x
		while map.letter(Vector2i(x - 1, p.y)) == "R":
			x -= 1
		kind = (x / 2) % 2
	var key := [set_of(map), letter, near, kind if letter in ".,:cq_aCT#RSsvz" else (p.x % 3 + 3 * (p.y % 2) if letter == "G" else p.x % 2), beat if moves else 0, p.y if letter == "z" else mini(p.y, 2)]
	if not _kept.has(key):
		_kept[key] = ImageTexture.create_from_image(paint(key[0], letter, near, kind, beat if moves else 0, p))
	return _kept[key]


## The bare ground under something tall.
static func plain(map: MonMap, letter: String, p: Vector2i) -> Texture2D:
	var kind := (p.x * 7 + p.y * 13) % 4
	var key := [set_of(map), letter, "plain", kind]
	if not _kept.has(key):
		_kept[key] = ImageTexture.create_from_image(paint(key[0], letter, 15, kind, 0))
	return _kept[key]


static func paint(look: String, letter: String, near: int, kind: int, beat: int, p: Vector2i = Vector2i.ZERO) -> Image:
	_pal = PackedColorArray()
	for c: String in PALETTES[look]:
		_pal.append(Color(c))
	var tall: bool = letter == "T" or letter == "i"
	_img = Image.create_empty(T, 24 if tall else T, false, Image.FORMAT_RGBA8)
	match look:
		"field":
			_field(letter, near, kind, beat, p)
		"cave":
			_cave(letter, near, kind, beat)
		"inside":
			_inside(letter, near, kind, beat, p)
		"tower":
			_tower(letter, near, kind, beat, p)
	return _img


static func dot(x: int, y: int, c: int) -> void:
	if x >= 0 and y >= 0 and x < T and y < _img.get_height():
		_img.set_pixel(x, y, _pal[c])


static func box(x: int, y: int, w: int, h: int, c: int) -> void:
	_img.fill_rect(Rect2i(x, y, w, h), _pal[c])


## Rows of hex digits, "." leaves the pixel as it is.
static func rows(x: int, y: int, lines: Array) -> void:
	for j in lines.size():
		for i in lines[j].length():
			if lines[j][i] != ".":
				dot(x + i, y + j, lines[j][i].hex_to_int())


## A steady scatter of small marks; the same seed gives the same grass.
static func scatter(seed_n: int, count: int, lines: Array, area: Rect2i = Rect2i(0, 0, 13, 13)) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_n * 7919 + 11
	for n in count:
		rows(area.position.x + r.randi_range(0, area.size.x), area.position.y + r.randi_range(0, area.size.y), lines)


# ---------------------------------------------------------------- outside

static func _grass(kind: int) -> void:
	box(0, 0, T, T, 4)
	scatter(kind, 3, ["3.3", ".3."])
	scatter(kind + 9, 2, ["5", "."], Rect2i(0, 0, 15, 15))


static func _field(letter: String, near: int, kind: int, beat: int, p: Vector2i) -> void:
	_grass(kind)
	match letter:
		",":
			for at: Array in [[2 + kind, 3, "6"], [10 - kind, 9, "F"], [11, 2 + kind, "6"]]:
				rows(at[0], at[1], [".%s." % at[2], "%s7%s" % [at[2], at[2]], ".%s." % at[2], ".2."])
		":":
			_path(near, kind)
		"g":
			box(0, 0, T, T, 3)
			for y: int in [0, 5, 10]:
				for x: int in [0, 8]:
					var sway := beat if (x + y) % 3 == 0 else 0
					rows(x + (2 if y == 5 else 0) - sway, y, ["...5....", ".5.4..5.", ".4.45.4.", "245.4424", "24424442", "12242421", ".112211."])
		"T":
			_img.fill(Color(0, 0, 0, 0))
			box(6, 18, 4, 5, 8)
			box(6, 18, 1, 5, 9)
			box(9, 18, 1, 5, 9)
			rows(3, 22, ["1111111111", ".11111111."])
			rows(0, 0, [
				"......0000......", "....00444400....", "...0454544330...", "..045544433320..", "..044454333320..", ".04545443333220.",
				".04454433332320.", "0454443343322220", "0445433333232210", "0343433233322210", "0333343323222110", "0233333232221110",
				"0323332322221110", ".02332322221110.", ".02223222211110.", "..002222211100..", "....0011110.....", "......000......."])
			if kind % 2 == 1:
				rows(4, 5, ["F.", "..", "....F", "..", ".F"])
		"#":
			_cliff(near, kind)
		"M":
			_cliff(near, kind)
			rows(1, 1, ["...00000000...", "..0000000000..", ".000000000000.", ".000000000000."])
			box(1, 5, 14, 11, 0)
			rows(1, 1, ["...AAAAAAAA...", "..A........A..", ".A..........A.", "A............A"])
		"w":
			_water(near, beat, 12, 13, 14)
		"=":
			rows(0, 4, ["................", "0660000000000660", "0668777777777668", "0668888888888668", "0660000000000660", "0668777777777668", "0668888888888668", "0660000000000660", "0660........0660", ".00..........00."])
		"v":
			box(0, 6, T, 6, 8)
			for x in T:
				dot(x, 5, 5)
				dot(x, 6, 3 if (x + kind) % 3 else 5)
				dot(x, 7, 7 if (x * 5 + kind) % 4 else 3)
				dot(x, 11, 9)
				dot(x, 12, 2)
			scatter(kind + 3, 3, ["9", "9"], Rect2i(0, 8, 15, 1))
			if near & 8 == 0:
				box(0, 5, 1, 8, 9)
			if near & 2 == 0:
				box(15, 5, 1, 8, 9)
		"R":
			_roof(near, kind)
		"H", "O", "D":
			_wall(letter, near)
		"S":
			rows(1, 2, ["00000000000000", "07666666666670", "06000600060060", "06666666666660", "06006000060060", "07777777777770", "00000000000000", ".....0880.....", ".....0890.....", ".....0890.....", "....122221...."])
		"b":
			box(0, 0, T, T, 7)
			for y: int in [3, 7, 11, 15]:
				box(0, y, T, 1, 8)
				dot((y * 5) % 16, y - 2, 6)


static func _path(near: int, kind: int) -> void:
	box(0, 0, T, T, 6)
	scatter(kind + 21, 3, ["77"], Rect2i(1, 1, 12, 13))
	scatter(kind + 31, 1, ["7", "8"], Rect2i(2, 2, 11, 11))
	for n in T:
		var wave := 1 + (n * 7 + kind) % 3 / 2
		for depth in wave + 1:
			var c := 7 if depth == wave else 4
			if near & 1 == 0:
				dot(n, depth, c)
			if near & 4 == 0:
				dot(n, 15 - depth, c)
			if near & 8 == 0:
				dot(depth, n, c)
			if near & 2 == 0:
				dot(15 - depth, n, c)


static func _cliff(near: int, kind: int) -> void:
	if near & 4 == 0:   # the wall one sees from the front
		box(0, 0, T, T, 8)
		scatter(kind + 40, 5, ["777", "9.."], Rect2i(0, 2, 13, 10))
		for x: int in [3 + kind, 9 + kind % 3]:
			box(x, 3, 1, 10, 9)
		box(0, 0, T, 2, 7)
		box(0, 14, T, 1, 9)
		box(0, 15, T, 1, 2)
	else:
		box(0, 0, T, T, 3)
		scatter(kind + 50, 4, ["2.2", ".2."])
		scatter(kind + 60, 2, ["4"], Rect2i(0, 0, 15, 15))
		if near & 1 == 0:
			box(0, 0, T, 2, 5)
			box(0, 2, T, 1, 4)
	if near & 8 == 0:
		box(0, 0, 1, T, 9)
		box(1, 0, 1, T, 7)
	if near & 2 == 0:
		box(15, 0, 1, T, 9)


static func _water(near: int, beat: int, deep: int, mid: int, foam: int) -> void:
	box(0, 0, T, T, mid)
	for y: int in [3, 8, 13]:
		var x := (y * 5 + beat * 4) % 16
		for n in 5:
			dot((x + n) % T, y, foam)
			dot((x + n + 8) % T, y + 1, deep)
	if near & 1 == 0:
		box(0, 0, T, 2, 9 if deep == 12 else 3)
		box(0, 2, T, 2, deep)
		box(0, 4, T, 1, foam)
	if near & 8 == 0:
		box(0, 0, 1, T, 7 if deep == 12 else 4)
		box(1, 0, 1, T, foam)
	if near & 2 == 0:
		box(15, 0, 1, T, 7 if deep == 12 else 4)
		box(14, 0, 1, T, foam)
	if near & 4 == 0:
		box(0, 15, T, 1, 7 if deep == 12 else 4)
		box(0, 14, T, 1, foam)


static func _roof(near: int, kind: int) -> void:
	var c := [15, 8, 9, 7] if kind == 1 else [12, 11, 0, 13]
	box(0, 0, T, T, c[0])
	for y in T:
		for x in T:
			if y % 5 == 4:
				dot(x, y, c[1])
			elif (x + (y / 5) * 4) % 8 == 0:
				dot(x, y, c[1])
			elif y % 5 == 0 and (x + (y / 5) * 4) % 8 in [2, 3, 4]:
				dot(x, y, c[3])
	if near & 1 == 0:
		box(0, 0, T, 1, 0)
		box(0, 1, T, 2, c[3])
		box(0, 3, T, 1, c[1])
	if near & 4 == 0:
		box(0, 12, T, 2, c[1])
		box(0, 14, T, 2, c[2])
	if near & 8 == 0:
		box(0, 0, 1, T, 0)
		box(1, 0, 1, T, c[3])
	if near & 2 == 0:
		box(15, 0, 1, T, 0)
		box(14, 0, 1, T, c[1])


static func _wall(letter: String, near: int) -> void:
	box(0, 0, T, T, 6)
	box(0, 0, T, 3, 7)
	box(0, 12, T, 4, 10)
	for x: int in [3, 8, 13]:
		box(x, 12, 1, 4, 11)
	box(0, 12, T, 1, 11)
	box(0, 15, T, 1, 9)
	if near & 8 == 0:
		box(0, 0, 1, T, 0)
		box(1, 0, 2, T, 8)
	if near & 2 == 0:
		box(15, 0, 1, T, 0)
		box(13, 0, 2, T, 8)
	if letter == "O":
		rows(3, 3, ["0000000000", "08DDEE8DD0", "08DEED8DE0", "08EEDD8EE0", "0888888880", "08DDDD8DE0", "08DDDD8ED0", "0000000000", "0F5F5FF5F0"])
	if letter == "D":
		box(2, 1, 12, 15, 0)
		box(3, 2, 10, 14, 8)
		box(4, 3, 8, 13, 9)
		rows(4, 3, ["88888888", "8......8", "8.EE.E.8", "8.ED.E.8", "8......8", "88888888"])
		dot(11, 11, 7)
		box(3, 15, 10, 1, 10)


# ---------------------------------------------------------------- cave

static func _cave(letter: String, near: int, kind: int, beat: int) -> void:
	box(0, 0, T, T, 3)
	scatter(kind + 70, 3, ["22", ".2"])
	scatter(kind + 80, 2, ["4"], Rect2i(0, 0, 15, 15))
	match letter:
		"C":
			if near & 4 == 0:
				box(0, 0, T, T, 4)
				for x in T:
					var h := 3 + (x * 5 + kind * 3) % 4
					box(x, h, 1, 13 - h, 4 if (x + kind) % 5 else 2)
					box(x, 0, 1, 2, 6)
					dot(x, 2, 5)
					dot(x, 13, 2)
					dot(x, 14, 1)
				scatter(kind + 90, 4, ["55", "5.", "2."], Rect2i(0, 3, 13, 7))
				box(0, 15, T, 1, 1)
			else:
				box(0, 0, T, T, 1)
				scatter(kind + 95, 2, ["22", "0."])
				if near & 1 == 0:
					box(0, 0, T, 1, 5)
					box(0, 1, T, 2, 2)
			if near & 8 == 0:
				box(0, 0, 1, T, 5 if near & 4 else 6)
			if near & 2 == 0:
				box(15, 0, 1, T, 2)
		"q":
			scatter(kind + 100, 5, [".55.", "5442", "2220"], Rect2i(0, 0, 12, 12))
			scatter(kind + 101, 2, ["C", "B"], Rect2i(0, 0, 14, 13))
		"o":
			rows(1, 1, ["....000000....", "..0066665500..", ".006766555440.", "00676655554430", "06766555544430", "06665555444330", "05655554443320", "05555544443320", "04555444433220", "04444444332220", "00444333322200", ".0033322222 0.".replace(" ", "0"), "..0000000000.."])
		"p":
			_water(near, beat, 8, 9, 10)
		"x":
			box(0, 0, T, T, 14)
			box(0, 0, T, T, 6)
			for y in T:
				box(0, y, T, 1, [7, 14, 7, 6][y / 4])
			box(0, 0, 2, T, 0)
			box(14, 0, 2, T, 0)
		"S":
			rows(1, 2, ["00000000000000", "0DEEEEEEEEEED0", "0E000E000E00E0", "0EEEEEEEEEEEE0", "0E00E0000E00E0", "0DDDDDDDDDDDD0", "00000000000000", ".....0DD0.....", ".....0DD0.....", ".....0DD0....."])


# ---------------------------------------------------------------- rooms

static func _floor() -> void:
	box(0, 0, T, T, 5)
	for y: int in [3, 7, 11, 15]:
		box(0, y, T, 1, 4)
	for n in 4:
		dot((n * 9 + 3) % 16, n * 4, 4)
		dot((n * 9 + 3) % 16, n * 4 + 1, 4)
		dot((n * 9 + 3) % 16, n * 4 + 2, 4)


static func _inside(letter: String, near: int, kind: int, beat: int, p: Vector2i) -> void:
	_floor()
	match letter:
		"K":
			if near & 4 == 0:
				box(0, 0, T, T, 7)
				for x: int in [2, 6, 10, 14]:
					box(x, 0, 1, 11, 6)
				box(0, 0, T, 2, 2)
				box(0, 11, T, 1, 3)
				box(0, 12, T, 3, 4)
				box(0, 15, T, 1, 2)
			else:
				box(0, 0, T, T, 0)
		"s", "L", "P":
			if p.y <= 1:   # against the wall
				box(0, 0, T, T, 7)
				box(0, 0, T, 2, 2)
			if letter == "s":
				box(0, 0, T, T, 2)
				box(1, 1, 14, 6, 1)
				box(1, 8, 14, 6, 1)
				for n in 6:
					var c: int = [9, 12, 14, 15, 11, 10][(n + kind * 2 + p.x) % 6]
					box(2 + n * 2, 2 + (n * 3 + kind) % 2, 2, 5 - (n * 3 + kind) % 2, c)
					box(2 + n * 2, 9 + (n + kind) % 2, 2 if n % 3 else 1, 5 - (n + kind) % 2, [15, 10, 13, 9, 14, 12][(n + p.x) % 6])
				box(0, 0, T, 1, 4)
				box(0, 7, T, 1, 3)
				box(0, 14, T, 1, 3)
				box(0, 15, T, 1, 0)
			elif letter == "L":
				rows(3, 1, ["....00....", "...0EE0...", "..0E77E0..", "..0E77E0.." if beat else "..0E7EE0..", "..0EEEE0..", "...0EE0...", "....00....", "....23....", "....23....", "....23....", "...2333...", "..222222.."])
			else:
				rows(2, 0, ["....FF..F...", "..FFDF.FFF..", ".FFFFFFFDFF.", "FFDFFBFFFFF.", ".FFFBFFDFFF.", "..FFFFBFFF..", "...BFFFFB...", "....BFFB....", "...000000...", "...09AA90...", "...099A90...", "....0990....", "....0880....", "....0000...."])
		"k":
			box(0, 0, T, T, 4)
			box(0, 0, T, 9, 5)
			box(0, 1, T, 2, 6)
			box(0, 9, T, 1, 1)
			box(0, 10, T, 5, 3)
			for x: int in [3, 11]:
				box(x, 11, 2, 3, 2)
			box(0, 15, T, 1, 0)
			_sides(near, 1)
		"t":
			box(0, 0, T, T, 4)
			box(0, 0, T, 12, 5)
			if near & 1 == 0:
				box(0, 0, T, 2, 6)
			if near & 4 == 0:
				box(0, 11, T, 1, 2)
				box(0, 12, T, 3, 3)
				box(0, 15, T, 1, 1)
			else:
				box(0, 12, T, 4, 5)
			if near == 15 or near == 7:
				rows(4, 3, [".7777.", "777777", "711177", "777777"])
			_sides(near, 1)
		"B":
			box(1, 0, 14, T, 12)
			if near & 1 == 0:
				box(1, 0, 14, T, 3)
				box(2, 3, 12, 8, 7)
				box(3, 4, 10, 5, 6)
				box(1, 12, 14, 4, 13)
			else:
				box(1, 13, 14, 2, 2)
				box(4, 0, 2, 13, 13)
				box(10, 0, 2, 13, 13)
			box(0, 0, 1, T, 1)
			box(15, 0, 1, T, 1)
		"u":
			box(0, 0, T, T, 9)
			for y in T:
				for x in T:
					if (x + y) % 8 == 0 or (x - y + 32) % 8 == 0:
						dot(x, y, 10)
			for side: Array in [[1, 0, 0, T, 2], [4, 0, 14, T, 2], [8, 0, 0, 2, T], [2, 14, 0, 2, T]]:
				if near & side[0] == 0:
					box(side[1], side[2], side[3], side[4], 14)
		"m":
			box(0, 0, T, T, 8)
			box(1, 2, 14, 11, 9)
			box(3, 4, 10, 7, 14)
			box(4, 5, 8, 5, 9)
			box(0, 14, T, 2, 0)


static func _sides(near: int, c: int) -> void:
	if near & 8 == 0:
		box(0, 0, 1, T, c)
	if near & 2 == 0:
		box(15, 0, 1, T, c)


# ---------------------------------------------------------------- the bell tower

static func _tower(letter: String, near: int, kind: int, beat: int, p: Vector2i) -> void:
	box(0, 0, T, T, 4)
	for side: Array in [[0, 0, T, 1, 5], [0, 0, 1, T, 5], [0, 15, T, 1, 3], [15, 0, 1, T, 3]]:
		box(side[0], side[1], side[2], side[3], side[4])
	scatter(kind + 120, 2, ["3", ".3"])
	if kind == 3:
		rows(4, 3, ["3...", ".3..", ".33.", "...3", "...3"])
	match letter:
		"z":
			box(0, 0, T, T, 10)
			var top := clampi(p.y, 0, 12)
			for y in T:
				var h := (top * 16 + y) / 13
				var c: int = [1, 1, 2, 2, 10, 10, 9, 9, 8, 8, 8, 7, 7, 7, 7, 7][clampi(h, 0, 15)]
				for x in T:
					dot(x, y, c)
			if p.y < 4 and kind != 2:
				rows(3 + kind * 3, 5 + kind * 2, [".7.", "7D7", ".7."] if kind == 0 else ["D"])
			elif p.y > 5:
				scatter(kind + 130, 1, [".777.", "77777"], Rect2i(0, 3, 10, 9))
		"A":
			box(0, 0, T, T, 3)
			box(0, 0, T, 5, 6)
			box(0, 5, T, 1, 4)
			for y: int in [6, 11]:
				box(0, y, T, 1, 2)
				box((y * 3) % 16, y, 1, 5, 2)
				box((y * 3 + 8) % 16, y, 1, 5, 2)
			box(0, 15, T, 1, 1)
			_sides(near, 2)
		"i":
			_img.fill(Color(0, 0, 0, 0))
			rows(2, 0, [".0000000000.", "066665555440", "065555544430", ".0000000000.", "..06555440..", "..06555430..", "..06555430..", "..06554430..", "..06555430..", "..06555430..", "..06545430..", "..06555430..", "..06555430..", "..06554430..", "..06555430..", "..06555430..", "..06555430..", "..06555430..", ".0000000000.", "066665555440", "065555544430", "044444433330", "000000000000"])
		"G":
			_bell(p, beat)


## The Old Bell takes 3 x 2 places. It is painted once as 48 x 32 and cut.
static func _bell(p: Vector2i, _beat: int) -> void:
	var ox := posmod(p.x, 3) * T
	var oy := posmod(p.y, 2) * T
	for y in T:
		for x in T:
			var gx := ox + x - 24
			var gy := oy + y
			var half := 9.0 + pow(gy / 32.0, 3.0) * 11.0 if gy > 3 else 0.0
			if gy > 28:
				half = 21.0
			if absf(gx + 0.5) < half and gy < 31:
				var lit := (gx + half) / (2.0 * half)
				var c := 7 if lit < 0.22 and lit > 0.1 else (14 if lit < 0.6 else 15)
				if gy in [8, 9, 26]:
					c = 15
				if absf(gx + 0.5) > half - 1.2 or gy == 30 or gy == 4:
					c = 0
				dot(x, y, c)
			elif gy <= 4 and absf(absf(gx + 0.5) - 4.0) < 1.5 or (gy < 2 and absf(gx + 0.5) < 5.0):
				dot(x, y, 15)
