extends TestKit
## ActMap.outline(): the edges of the ground as closed lines, the ground on the right-hand side of the way.

const HILL: Array = [
	"..........",
	".....##...",
	"#.........",
	".####.##..",
	".#.#....#.",
	".###......",
	"%%......#-",
	"##########",
]


func run() -> void:
	await frames(1)
	var one := _lines(["...", ".#.", "..."], 16)
	check(one.size() == 1 and one[0] == PackedVector2Array([Vector2(16, 16), Vector2(32, 16), Vector2(32, 32), Vector2(16, 32)]), "one tile is four corners, clockwise on the screen: %s" % [one])
	var wide := _lines(["####", "####"], 8)
	check(wide.size() == 1 and wide[0].size() == 4 and _area(wide[0]) == 32.0 * 16.0, "tiles that touch are one piece, with corner points only")
	var m := ActMap.make(HILL)
	m.position = Vector2(100, 40)
	var lines := m.outline()
	var sum := 0.0
	for l in lines:
		sum += _area(l)
	check(sum == 256.0 * _count(HILL, "#"), "the lines hold as much as the tiles: %d px" % sum)
	check(lines.filter(func(l: PackedVector2Array) -> bool: return _area(l) < 0.0).size() == 1, "the one hole goes round the other way")
	check(lines.size() == 7, "pieces that touch with a corner have a line each: %d" % lines.size())
	_test_sides(m, lines)
	m.free()
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	var bad := 0
	for n in 200:
		var rows: Array = []
		for y in 7:
			var line := ""
			for x in 9:
				line += "#" if dice.randf() < 0.55 else "."
			rows.append(line)
		var r := ActMap.make(rows)
		var all := 0.0
		for l in r.outline():
			all += _area(l)
			bad += int(l.size() < 4 or not _corners_only(l))
		bad += int(all != 256.0 * _count(rows, "#"))
		r.free()
	check(bad == 0, "200 maps by dice: every line closes, turns the right way and has corners only (%d wrong)" % bad)


func _lines(rows: Array, tile: int) -> Array[PackedVector2Array]:
	var m := ActMap.make(rows, tile)
	var out := m.outline()
	m.free()
	return out


static func _count(rows: Array, sign_: String) -> int:
	return "".join(rows).count(sign_)


## Above 0: clockwise on the screen.
static func _area(l: PackedVector2Array) -> float:
	var out := 0.0
	for i in l.size():
		out += l[i].cross(l[(i + 1) % l.size()]) * 0.5
	return out


static func _corners_only(l: PackedVector2Array) -> bool:
	for i in l.size():
		if (l[i] - l[i - 1]).cross(l[(i + 1) % l.size()] - l[i]) == 0.0:
			return false
	return true


func _test_sides(m: ActMap, lines: Array[PackedVector2Array]) -> void:
	var wrong := 0
	for l in lines:
		for i in l.size():
			var a := l[i]
			var b := l[(i + 1) % l.size()]
			var right := (b - a).normalized().rotated(PI * 0.5)       # y goes down, so this is the right hand
			var at := a.lerp(b, 0.5 / ((b - a).length() / 16.0))
			wrong += int(m.kind(m.cell_at(at + right).x, m.cell_at(at + right).y) != ActMap.SOLID)
			wrong += int(m.area().has_point(Vector2i((at - right).floor())) and m.kind(m.cell_at(at - right).x, m.cell_at(at - right).y) == ActMap.SOLID)
	check(wrong == 0, "the ground is on the right-hand side, air or a weak wall on the left")
