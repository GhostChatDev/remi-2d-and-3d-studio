class_name CasDecor
extends RefCounted
## Big old things that stand behind the play, so no two halls of one part look the same. Each part of the house has four,
## painted once in its own 16 colours. They stand on real floor and are darker than whatever moves or can be used.

const HIGH: int = 64
const WIDE: int = 48
const KINDS: Dictionary = {"hall": ["armour", "clock", "portrait", "table"], "cellar": ["pot", "rack", "sacks", "press"], "library": ["globe", "steps", "bust", "pile"], "attic": ["cage", "trunk", "doll", "spare"]}
const DIM := Color(0.66, 0.66, 0.74)

static var _made: Dictionary = {}


static func picture(zone: String, kind: String) -> Texture2D:
	var key := zone + kind
	if not _made.has(key):
		var c := SprCanvas.new(WIDE, HIGH, hash(key) % 1000)
		c.solid_sides = false
		new().call("_" + kind, c)
		_made[key] = ImageTexture.create_from_image(c.image(CasPlaces.palette(zone)))
	return _made[key]


## Where they stand: [{"kind", "at" (middle of the foot), "flip"}]. The same room always looks the same.
static func plan(r: CasRooms.Room, zone: String) -> Array[Dictionary]:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(r.id + r.name)
	var out: Array[Dictionary] = []
	var kinds: Array = KINDS[zone]
	var first := dice.randi() % kinds.size()
	for storey in r.size.y:
		var x := dice.randi_range(3, 7)
		while x < r.size.x * CasRooms.CELL.x - 4:
			var foot := _floor(r, x, storey)
			if foot > 0 and _free(r, x, foot):
				out.append({"kind": kinds[(first + out.size()) % kinds.size()], "at": Vector2(x * 16 + 8, foot * 16), "flip": dice.randi() % 2 == 0})
				x += dice.randi_range(7, 11)
			else:
				x += 1
	return out


## The first floor of stone under the middle of a storey that is four tiles clear above and three wide; 0: none.
static func _floor(r: CasRooms.Room, x: int, storey: int) -> int:
	for y in range(storey * CasRooms.CELL.y + 5, (storey + 1) * CasRooms.CELL.y):
		if r.lines[y][x] == "#":
			for dx: int in [-1, 0, 1]:
				if r.lines[y][x + dx] != "#":
					return 0
				for up in range(1, 5):
					if r.lines[y - up][x + dx] in "#%^|-+":
						return 0
			return y
	return 0


## Nothing one can use, take or put out may stand in front of it.
static func _free(r: CasRooms.Room, x: int, foot: int) -> bool:
	for y in range(foot - 4, foot):
		for dx in range(-2, 3):
			var at := x + dx
			if at >= 0 and at < r.lines[y].length() and r.lines[y][at] in "PcCLswliaunBTSAHKD+":
				return false
	return true


static func draw(on: CanvasItem, zone: String, list: Array[Dictionary]) -> void:
	for d in list:
		var tex := picture(zone, d.kind)
		on.draw_texture_rect(tex, Rect2(d.at - Vector2(WIDE / 2.0, HIGH), Vector2(-WIDE if d.flip else WIDE, HIGH)), false, DIM)


# ---- the pictures: 48 x 64, the foot is the lower edge

func _foot(c: SprCanvas, wide: int, tone: int) -> void:
	c.rect(24 - wide / 2, 59, wide, 5, tone)
	c.rect(24 - wide / 2, 59, wide, 1, tone + 1)


func _armour(c: SprCanvas) -> void:
	_foot(c, 24, 2)
	c.line(Vector2(39, 4), Vector2(39, 60), 11, 2)
	c.poly([Vector2(39, 0), Vector2(44, 9), Vector2(39, 14), Vector2(34, 9)], 5)
	for x: int in [17, 25]:
		c.tube(x, 40, 6, 19, [5, 4, 3, 2])
		c.rect(x - 1, 48, 8, 2, 5)
	c.disc(24, 28, 10, 3, 1.1)
	c.disc(22, 26, 7, 4, 1.1)
	c.rect(16, 37, 17, 4, 11)
	for x: int in [13, 34]:
		c.disc(x, 21, 4, 5)
		c.tube(x - 2, 23, 5, 16, [5, 4, 3, 2])
	c.tube(19, 7, 11, 12, [5, 4, 4, 3, 2])
	c.rect(19, 12, 11, 2, 0)
	c.rect(24, 2, 2, 6, 10)


func _clock(c: SprCanvas) -> void:
	c.tube(14, 14, 20, 50, [12, 11, 11, 7, 0])
	c.poly([Vector2(11, 14), Vector2(24, 2), Vector2(37, 14)], 11)
	c.disc(24, 21, 8, 13)
	c.disc(24, 21, 6, 6)
	c.line(Vector2(24, 21), Vector2(24, 16), 0)
	c.line(Vector2(24, 21), Vector2(28, 22), 0)
	c.rect(19, 33, 11, 24, 0)
	c.rect(24, 33, 1, 14, 12)
	c.disc(24, 48, 3, 13)


func _portrait(c: SprCanvas) -> void:
	c.rect(8, 2, 32, 44, 12)
	c.rect(8, 2, 32, 1, 13)
	c.rect(11, 5, 26, 38, 1)
	c.poly([Vector2(13, 43), Vector2(18, 29), Vector2(30, 29), Vector2(35, 43)], 8)
	c.disc(24, 21, 6, 5, 1.2)
	c.rect(18, 13, 13, 4, 7)
	c.rect(21, 20, 2, 1, 0)
	c.rect(26, 20, 2, 1, 0)
	c.rect(6, 54, 36, 2, 11)
	for x: int in [8, 38]:
		c.rect(x, 46, 2, 18, 11)


func _table(c: SprCanvas) -> void:
	c.rect(2, 40, 44, 4, 10)
	c.rect(2, 40, 44, 1, 13)
	c.poly([Vector2(3, 44), Vector2(45, 44), Vector2(43, 54), Vector2(33, 50), Vector2(24, 55), Vector2(14, 50), Vector2(5, 54)], 9)
	for x: int in [7, 38]:
		c.rect(x, 52, 3, 12, 11)
	for x: int in [12, 24, 35]:
		c.rect(x, 34, 1, 6, 5)
		c.rect(x - 2, 29, 5, 5, 4)
	c.disc(18, 37, 4, 12, 0.6)


func _pot(c: SprCanvas) -> void:
	c.line(Vector2(24, 0), Vector2(24, 22), 3, 2)
	c.line(Vector2(24, 22), Vector2(10, 32), 3)
	c.line(Vector2(24, 22), Vector2(38, 32), 3)
	c.disc(24, 42, 16, 1, 0.8)
	c.disc(21, 40, 11, 2, 0.8)
	c.rect(7, 31, 34, 4, 3)
	c.rect(7, 31, 34, 1, 5)
	for i in 5:
		c.disc(12 + i * 6, 61, 3, [9, 10, 13, 10, 9][i])


func _rack(c: SprCanvas) -> void:
	for x: int in [4, 41]:
		c.rect(x, 8, 3, 56, 11)
	for row in 3:
		c.rect(4, 22 + row * 18, 40, 3, 12)
		for i in 4:
			var x := 9 + i * 9
			c.disc(x + 1, 16 + row * 18, 4, [4, 15, 9, 3][(i + row) % 4])
			c.rect(x, 9 + row * 18, 3, 4, 5)


func _sacks(c: SprCanvas) -> void:
	for p: Array in [[13, 54, 12], [34, 55, 11], [23, 38, 11]]:
		c.disc(p[0], p[1], p[2], 3, 0.85)
		c.disc(p[0] - 2, p[1] - 2, p[2] - 4, 4, 0.85)
		c.rect(p[0] - 3, p[1] - p[2] - 1, 6, 4, 5)
	c.rect(0, 63, 48, 1, 0)


func _press(c: SprCanvas) -> void:
	c.rect(6, 6, 5, 58, 11)
	c.rect(37, 6, 5, 58, 11)
	c.rect(4, 6, 40, 6, 12)
	c.rect(22, 0, 4, 30, 4)
	for y in range(2, 30, 3):
		c.rect(21, y, 6, 1, 5)
	c.rect(12, 30, 24, 4, 3)
	c.tube(12, 38, 24, 20, [12, 12, 11, 11, 7])
	c.rect(12, 43, 24, 2, 4)
	c.rect(4, 58, 40, 6, 11)


func _globe(c: SprCanvas) -> void:
	c.disc(24, 26, 18, 12)
	c.disc(24, 26, 16, 3)
	c.disc(20, 22, 10, 4)
	c.poly([Vector2(12, 20), Vector2(22, 14), Vector2(26, 22), Vector2(18, 31)], 15)
	c.poly([Vector2(27, 28), Vector2(36, 25), Vector2(33, 37)], 15)
	c.line(Vector2(24, 44), Vector2(24, 58), 12, 3)
	c.line(Vector2(24, 54), Vector2(10, 63), 11, 3)
	c.line(Vector2(24, 54), Vector2(38, 63), 11, 3)


func _steps(c: SprCanvas) -> void:
	c.line(Vector2(12, 63), Vector2(26, 8), 12, 2)
	c.line(Vector2(38, 63), Vector2(28, 8), 11, 2)
	for i in 5:
		c.rect(13 + i * 3, 54 - i * 10, 21 - i * 4, 2, 13)
	for i in 3:
		c.rect(18, 5 - i * 2, 16 - i * 2, 2, [9, 15, 8][i])


func _bust(c: SprCanvas) -> void:
	c.tube(14, 38, 20, 26, [5, 4, 3, 2, 1])
	c.rect(11, 36, 26, 4, 4)
	c.rect(11, 60, 26, 4, 3)
	c.poly([Vector2(12, 36), Vector2(18, 25), Vector2(30, 25), Vector2(36, 36)], 4)
	c.disc(24, 16, 8, 4, 1.2)
	c.disc(22, 14, 5, 5, 1.2)
	c.rect(30, 16, 3, 4, 4)


func _pile(c: SprCanvas) -> void:
	for i in 13:
		var wide := 14 + c.rng.randi() % 8
		var x := (3 if i < 8 else 25) + c.rng.randi() % 4
		var y := 60 - (i if i < 8 else i - 8) * 5
		var tone: int = [8, 9, 3, 11, 15, 10][(i * 5) % 6]
		c.rect(x, y, wide, 4, tone)
		c.rect(x + wide - 1, y + 1, 1, 2, 6)
		c.rect(x + 3, y, 1, 4, 13)


func _cage(c: SprCanvas) -> void:
	c.line(Vector2(24, 0), Vector2(24, 12), 12)
	for i in 7:
		var x := 9 + i * 5
		c.line(Vector2(24, 12), Vector2(x, 26), 12)
		c.rect(x, 26, 1, 28, 12)
	c.rect(8, 26, 32, 2, 13)
	c.rect(7, 54, 34, 4, 12)
	c.rect(19, 45, 11, 1, 11)
	c.rect(11, 58, 3, 6, 11)
	c.rect(35, 58, 3, 6, 11)


func _trunk(c: SprCanvas) -> void:
	c.rect(3, 42, 42, 22, 11)
	c.rect(3, 42, 42, 1, 13)
	c.rect(5, 30, 38, 12, 12)
	c.rect(5, 30, 38, 1, 13)
	for x: int in [9, 36]:
		c.rect(x, 30, 3, 34, 4)
	c.rect(22, 40, 5, 6, 13)
	c.rect(12, 20, 24, 10, 9)
	c.rect(12, 20, 24, 1, 10)


func _doll(c: SprCanvas) -> void:
	c.rect(23, 38, 3, 22, 12)
	_foot(c, 20, 11)
	c.poly([Vector2(15, 16), Vector2(33, 16), Vector2(29, 28), Vector2(34, 42), Vector2(14, 42), Vector2(19, 28)], 9)
	c.poly([Vector2(16, 17), Vector2(23, 17), Vector2(21, 28), Vector2(22, 41), Vector2(15, 41), Vector2(20, 28)], 10)
	c.rect(22, 9, 5, 7, 12)
	c.disc(24, 8, 4, 13)


func _spare(c: SprCanvas) -> void:
	for g: Array in [[17, 44, 18, 4], [36, 53, 10, 12]]:
		for i in 12:
			c.line(Vector2(g[0], g[1]), Vector2(g[0], g[1]) + Vector2.from_angle(TAU * i / 12.0) * (g[2] + 1), g[3], 3)
		c.disc(g[0], g[1], g[2] - 2, g[3])
		c.disc(g[0], g[1], g[2] * 0.6, 1)
		c.disc(g[0], g[1], g[2] * 0.25, g[3] + 1)
