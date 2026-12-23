class_name StgFloors
extends RefCounted
## The storeys of an ActMap, for whoever puts things into it: a hall is one, a tower has many. Every stretch of ground with air enough above it to stand
## and jump is one; ground that goes up or down by at most three tiles from one column to the next is still the same.
##   for s in StgFloors.of(map): s.from, s.to, s.floor (its lowest ground), s.heads and s.grounds (for each column), s.home (the hero starts here)
##   StgFloors.head(s, x, half)         how low the ceiling is there         StgFloors.ground(s, x)      px of the ground there. All in px of the map

const AIR: int = 64                    # px of air over ground, or it is no storey
const WIDE: int = 96                   # px it has at least
const STEP: int = 3

## Without a map: one storey as wide as the room.
static func plain(wide: int, floor_y: int) -> Dictionary:
	return {"from": 0, "to": wide, "floor": floor_y, "tile": wide, "first": 0, "heads": PackedInt32Array([0]), "grounds": PackedInt32Array([floor_y]), "home": true}


static func of(map: ActMap) -> Array[Dictionary]:
	var done: Array[Dictionary] = []
	var open: Array[Dictionary] = []
	for x in map.cols:
		var next: Array[Dictionary] = []
		for run in _runs(map, x):
			var into: Dictionary = {}
			for s in open:
				if absi(s.last.y - run.y) <= STEP and s.last.x < run.y and run.x < s.last.y and (into.is_empty() or absi(s.last.y - run.y) < absi(into.last.y - run.y)):
					into = s
			if into.is_empty():
				into = {"first": x, "tile": map.tile, "heads": PackedInt32Array(), "grounds": PackedInt32Array()}
			open.erase(into)
			into.last = run
			into.heads.append(run.x * map.tile)
			into.grounds.append(_top(map, x, run.y))
			next.append(into)
		done.append_array(open)
		open = next
	done.append_array(open)
	var out: Array[Dictionary] = []
	var start := map.spawn("P") - map.position if map.spawns.has("P") else Vector2(-1, -1)
	for s in done:
		s.from = s.first * map.tile
		s.to = s.from + s.heads.size() * map.tile
		if s.to - s.from < WIDE:
			continue
		var sorted := Array(s.grounds)
		sorted.sort()
		s.floor = sorted[sorted.size() - 1 - mini(64 / map.tile, sorted.size() / 5)]           # a pit is not its floor
		s.home = start.x >= s.from and start.x < s.to and absf(ground(s, start.x) - start.y) <= map.tile
		out.append(s)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.floor > b.floor)
	if not out.is_empty() and not out.any(func(s: Dictionary) -> bool: return s.home):
		out[0].home = true
	return out


## The air of a column, from above: [first open row, row of the ground under it].
static func _runs(map: ActMap, x: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var from := 0
	for y in map.rows:
		var k := map.kind(x, y)
		if k in [ActMap.SOLID, ActMap.WEAK] or (k >= ActMap.RISE and k < ActMap.STAIR):
			if (y - from) * map.tile >= AIR:
				out.append(Vector2i(from, y))
			from = y + 1
	return out


static func _top(map: ActMap, x: int, row: int) -> int:
	var t := map.tile
	return map.floor_at(x * t + t / 2 + int(map.position.x), row * t + int(map.position.y)) - int(map.position.y)


static func _column(s: Dictionary, x: float) -> int:
	return clampi(int(x) / int(s.tile) - int(s.first), 0, s.heads.size() - 1)


static func ground(s: Dictionary, x: float) -> int:
	return s.grounds[_column(s, x)]


static func head(s: Dictionary, x: float, half: float = 0.0) -> int:
	var low := 0
	for c in range(_column(s, x - half), _column(s, x + half) + 1):
		low = maxi(low, s.heads[c])
	return low
