class_name CasRoute
extends RefCounted
## Which door leads to the next goal. Rooms have doors only at the left and the right, so "it lies over there" is often the
## wrong way; this walks through the doors. What can be reached inside a room of the House, and with which skills, is
## worked out once with the real jumps (tools/make_ways.gd, about 10 s) and kept in data/ways.txt:
##   <room> <from> <to> <skills>,<skills>      from and to: L0, R2 = a door and its cell from the top; P s w a B = a place
## In the Turning House every place of a room leads to every other (see test_castle_rooms.gd).

const FILE: String = "res://games/castle/data/ways.txt"
const STARTS: Array[String] = ["P", "s", "w"]           # one can wake up or arrive at these
const ENDS: Array[String] = ["a", "B"]                  # a goal is one of these

static var _ways: Dictionary = {}                       # room -> {"L0 R0": [needed skills as bits, ...]}


static func ways() -> Dictionary:
	if _ways.is_empty():
		for line in FileAccess.get_file_as_string(FILE).split("\n", false):
			var p := line.split(" ")
			var needs: Array = []
			for n in p[3].split(","):
				needs.append(int(n))
			_ways.get_or_add(p[0], {})[p[1] + " " + p[2]] = needs
	return _ways


static func door(side: int, k: int) -> String:
	return ("L%d" if side < 0 else "R%d") % k


static func doors(r: CasRooms.Room) -> Array[String]:
	var out: Array[String] = []
	for k in r.left:
		out.append(door(-1, k))
	for k in r.right:
		out.append(door(1, k))
	return out


## The lines of ways.txt for one room.
static func measure(r: CasRooms.Room) -> Array[String]:
	var w := CasReach.new(r, "hunter")
	var cells := {}
	for d in doors(r):
		cells[d] = w.door(-1 if d[0] == "L" else 1, int(d.substr(1)))
	for sign: String in STARTS + ENDS:
		if not r.find(sign).is_empty():
			cells[sign] = w.below(r.find(sign)[0])
	var out: Array[String] = []
	for from: String in cells:
		if from in ENDS:
			continue
		var least := _least(w, cells[from])
		for to: String in cells:
			if to != from and to not in STARTS and least.has(cells[to]):
				out.append("%s %s %s %s" % [r.id, from, to, ",".join(least[cells[to]].map(func(n: int) -> String: return str(n)))])
	return out


## cell -> the smallest sets of skills that lead there.
static func _least(w: CasReach, from: int) -> Dictionary:
	var out := {from: [0]}
	var open: Array = [[from, 0]]
	while not open.is_empty():
		var now: Array = open.pop_front()
		if now[1] not in out[now[0]]:
			continue                                     # a cheaper way was found since
		for e: Dictionary in w.edges(now[0]):
			var need: int = now[1] | int(e.need)
			var here: Array = out.get_or_add(e.to, [])
			if here.any(func(n: int) -> bool: return n & need == n):
				continue
			out[e.to] = here.filter(func(n: int) -> bool: return n & need != need) + [need]
			open.append([e.to, need])
	for cell: int in out:
		out[cell].sort()
	return out


static func _open(id: String, from: String, to: String, skills: int) -> bool:
	return from == to or ways().get(id, {}).get(from + " " + to, []).any(func(n: int) -> bool: return n & ~skills == 0)


## The door to take next: {"side", "k", "rooms" (how many are still to come)}. {"rooms": 0}: it is in this room. {}: no way yet.
## `sign`: the place in the last room. skills < 0: every place of a room leads to every other.
static func next(rooms: Dictionary, grid: Dictionary, here: String, from: String, to: String, sign: String, skills: int) -> Dictionary:
	var open: Array = [[here, from, {}, 0]]
	var seen := {here + " " + from: true}
	while not open.is_empty():
		var now: Array = open.pop_front()
		if now[0] == to and (skills < 0 or _open(to, now[1], sign, skills)):
			return (now[2] as Dictionary).merged({"rooms": now[3]})
		var r: CasRooms.Room = rooms[now[0]]
		for d in doors(r):
			var side := -1 if d[0] == "L" else 1
			var k := int(d.substr(1))
			var there := CasRooms.behind(rooms, grid, r, side, k)
			if there.is_empty() or not (skills < 0 or _open(r.id, now[1], d, skills)):
				continue
			var into: String = door(-side, there.k)
			if not seen.has(there.id + " " + into):
				seen[there.id + " " + into] = true
				open.append([there.id, into, now[2] if not now[2].is_empty() else {"side": side, "k": k}, now[3] + 1])
	return {}
