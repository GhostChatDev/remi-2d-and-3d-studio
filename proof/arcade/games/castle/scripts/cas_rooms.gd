class_name CasRooms
extends RefCounted
## Reads the rooms of the castle from text. A room starts with a line
##   room <id> <zone or kind> <x>,<y> <w>x<h> <name> | word; key=value; key=a,b
## and has 12 rows of 20 signs for each cell. x, y, w, h count in cells, so doors find each other by their place:
## an opening of three tiles at the side of a cell (rows 8 to 10) is a door.
## Signs of ActMap (# - | ^ %) and: P start, c candle, C candle on the wall, L lamp, s place to rest, w mirror (travel), l librarian,
##   i thing (in the order of items=), a ability, u thing to throw, n torn name, + grate for mist, B lord of the house,
##   small letters of CasFoes: foes; in the turning house 1 light, 2 far, 3 flying, 4 heavy foe, T treasure, S shop, A altar, H fountain, K key, D lock

const CELL: Vector2i = Vector2i(20, 12)      # tiles
const TILE: int = 16
const DOOR_ROW: int = 8                      # first of the three rows of a door in its cell
const MARKS: String = "PcCLswliaun+BTSAHKD1234"


class Room:
	var id: String
	var zone: String                         # or its kind, in the turning house
	var name: String
	var at: Vector2i                         # cell
	var size: Vector2i                       # cells
	var lines: PackedStringArray = []
	var words: PackedStringArray = []        # moon, safe
	var opts: Dictionary = {}                # key -> PackedStringArray
	var left: Array[int] = []                # cells (from the top) that have a door on that side
	var right: Array[int] = []

	func area() -> Rect2i:
		return Rect2i(at, size)

	func list(key: String) -> PackedStringArray:
		return opts.get(key, PackedStringArray())

	func find(sign: String) -> Array[Vector2i]:
		var out: Array[Vector2i] = []
		for y in lines.size():
			for x in lines[y].length():
				if lines[y][x] == sign:
					out.append(Vector2i(x, y))
		return out

	func copy(new_id: String, new_zone: String, cell: Vector2i) -> Room:
		var r := Room.new()
		r.id = new_id
		r.zone = new_zone
		r.name = name
		r.at = cell
		r.size = size
		r.lines = lines
		r.words = words
		r.opts = opts.duplicate()
		r.left = left
		r.right = right
		return r


static func load_file(path: String) -> Dictionary:
	return parse(FileAccess.get_file_as_string(path))


static func parse(text: String) -> Dictionary:
	var out := {}
	var now: Room = null
	for line in text.split("\n"):
		if line.begins_with("room "):
			now = _head(line)
			out[now.id] = now
		elif line != "" and not line.begins_with("# ") and now != null:
			now.lines.append(line)
	for r: Room in out.values():
		_doors(r)
	return out


static func _head(line: String) -> Room:
	var r := Room.new()
	var parts := line.split(" | ")
	var words := parts[0].split(" ", false, 5)
	r.id = words[1]
	r.zone = words[2]
	r.at = Vector2i(int(words[3].get_slice(",", 0)), int(words[3].get_slice(",", 1)))
	r.size = Vector2i(int(words[4].get_slice("x", 0)), int(words[4].get_slice("x", 1)))
	r.name = words[5]
	if parts.size() > 1:
		for word in parts[1].split(";"):
			word = word.strip_edges()
			if "=" in word:
				r.opts[word.get_slice("=", 0)] = word.get_slice("=", 1).split(",")
			else:
				r.words.append(word)
	return r


static func _doors(r: Room) -> void:
	for k in r.size.y:
		var row := k * CELL.y + DOOR_ROW
		if row + 2 >= r.lines.size():
			continue
		if r.lines[row][0] != "#":
			r.left.append(k)
		if r.lines[row][-1] != "#":
			r.right.append(k)


## Which cell belongs to which room.
static func cells(rooms: Dictionary) -> Dictionary:
	var out := {}
	for r: Room in rooms.values():
		for y in r.size.y:
			for x in r.size.x:
				out[r.at + Vector2i(x, y)] = r.id
	return out


## The room behind a door, and the row of its own cell there: {"id", "k"}; empty: nobody is there.
static func behind(rooms: Dictionary, grid: Dictionary, r: Room, side: int, k: int) -> Dictionary:
	var cell := r.at + Vector2i(r.size.x if side > 0 else -1, k)
	if not grid.has(cell):
		return {}
	var other: Room = rooms[grid[cell]]
	var row := cell.y - other.at.y
	return {"id": other.id, "k": row} if row in (other.left if side > 0 else other.right) else {}


static func door_place(r: Room, side: int, k: int) -> Vector2:
	return Vector2(10 if side < 0 else r.size.x * CELL.x * TILE - 10, (k * CELL.y + DOOR_ROW + 3) * TILE)


## What is wrong with the rooms, in plain words. `joined`: they lie on one grid and every door needs its other half.
static func problems(rooms: Dictionary, joined: bool) -> Array[String]:
	var out: Array[String] = []
	var grid := cells(rooms)
	var known := ActMap.SIGNS.keys() + Array(MARKS.split("")) + CasFoes.LETTERS.keys()
	for r: Room in rooms.values():
		if r.lines.size() != r.size.y * CELL.y:
			out.append("%s has %d rows, its size needs %d" % [r.id, r.lines.size(), r.size.y * CELL.y])
			continue
		for y in r.lines.size():
			if r.lines[y].length() != r.size.x * CELL.x:
				out.append("%s row %d has %d signs, not %d" % [r.id, y, r.lines[y].length(), r.size.x * CELL.x])
			for c in r.lines[y]:
				if not c in known:
					out.append("%s row %d: nobody knows '%s'" % [r.id, y, c])
		if r.find("i").size() != r.list("items").size():
			out.append("%s has %d places for things and %d things" % [r.id, r.find("i").size(), r.list("items").size()])
		for cell in r.area().size.x * r.area().size.y:
			var at := r.at + Vector2i(cell % r.size.x, cell / r.size.x)
			if joined and grid.get(at) != r.id:
				out.append("%s lies on top of %s" % [r.id, grid.get(at)])
		if joined:
			for side: int in [-1, 1]:
				for k: int in (r.left if side < 0 else r.right):
					if behind(rooms, grid, r, side, k).is_empty():
						out.append("%s: the door on the %s of cell %d leads nowhere" % [r.id, "left" if side < 0 else "right", k])
	return out
