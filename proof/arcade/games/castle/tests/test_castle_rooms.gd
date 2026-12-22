extends TestKit
## The rooms as text: well formed, doors meet, and from every door the real jumps of the hero reach every other place.
## The House is walked in every order of its four abilities; nowhere can one get stuck.

var rooms: Dictionary
var grid: Dictionary
var reach: Dictionary = {}


func run() -> void:
	rooms = CasRooms.load_file(CasHouse.FILE)
	grid = CasRooms.cells(rooms)
	for p in CasRooms.problems(rooms, true) + CasRooms.problems(CasPlan.templates(), false):
		check(false, p)
	check(rooms.size() >= 28 and rooms.size() <= 40, "the House has %d rooms" % rooms.size())
	check(CasPlan.templates().size() >= 40, "the Turning House has %d hand-made rooms" % CasPlan.templates().size())
	_limits()
	_house()
	_turning()


func _limits() -> void:
	for w: Array in [["hunter", "jump", 44, 50], ["hunter", "double", 80, 90], ["hunter", "rise", 144, 160], ["runner", "jump", 52, 56], ["runner", "double", 90, 102]]:
		var m := CasReach.measure(w[0], w[1])
		check(m.y >= w[2] and m.y <= w[3], "%s %s rises %d px and goes %d px far" % [w[0], w[1], m.y, m.x])


## Everything reached with these skills: "room:cell" -> true. `back` turns all ways round.
func _walk(skills: int, start: Array) -> Dictionary:
	var seen := {}
	var open: Array = []
	for s: Array in start:
		seen["%s:%d" % s] = s
		open.append(s)
	while not open.is_empty():
		var now: Array = open.pop_back()
		var r: CasReach = reach[now[0]]
		var next: Array = []
		for e: Dictionary in r.edges(now[1]):
			if e.need & ~skills == 0:
				next.append([now[0], e.to])
		for d in _through(now[0], now[1]):
			next.append(d)
		for n: Array in next:
			var key := "%s:%d" % n
			if not seen.has(key):
				seen[key] = n
				open.append(n)
	return seen


func _through(id: String, cell: int) -> Array:
	var r: CasRooms.Room = rooms[id]
	var w: CasReach = reach[id]
	for side: int in [-1, 1]:
		for k: int in (r.left if side < 0 else r.right):
			if w.door(side, k) == cell:
				var to := CasRooms.behind(rooms, grid, r, side, k)
				return [[to.id, (reach[to.id] as CasReach).door(-side, to.k)]]
	return []


func _place(id: String, sign: String) -> int:
	return (reach[id] as CasReach).below(rooms[id].find(sign)[0])


func _house() -> void:
	for id: String in rooms:
		reach[id] = CasReach.new(rooms[id], "hunter")
	var homes := {}
	for id: String in rooms:
		if not rooms[id].opts.get("ability", []).is_empty():
			homes[rooms[id].opts.ability[0]] = [id, _place(id, "a")]
	var orders: Array = []
	_orders(homes, 0, [], orders)
	print("orders of abilities: ", orders)
	check(orders.size() >= 4, "%d orders of the abilities are possible" % orders.size())
	for want: String in CasReach.SKILLS:
		check(orders.any(func(o: Array) -> bool: return want in o), "%s is found in some order" % want)
	var all := _walk(15, [["h1", _place("h1", "P")]])
	for id: String in rooms:
		var r: CasRooms.Room = rooms[id]
		for sign: String in ["i", "a", "n", "s", "w", "l", "B"]:
			for cell in r.find(sign):
				check(all.has("%s:%d" % [id, (reach[id] as CasReach).below(cell)]), "%s: the %s at %s can be reached in the end" % [id, sign, cell])
	var none := _walk(0, [["h1", _place("h1", "P")]])
	check(not none.has("a10:%d" % _place("a10", "B")), "the last table is out of reach without abilities")
	print("cells without abilities %d, with all %d" % [none.size(), all.size()])


## Goes on with every ability that can be taken next; at each stage nobody may be stuck.
func _orders(homes: Dictionary, skills: int, so_far: Array, out: Array) -> void:
	var start := [["h1", _place("h1", "P")]]
	var seen := _walk(skills, start)
	var stuck := _stuck(seen, skills)
	check(stuck.is_empty(), "with %s nobody gets stuck %s" % [so_far, stuck.slice(0, 4)])
	if so_far.size() == homes.size():
		check(seen.has("a10:%d" % _place("a10", "B")), "%s leads to the Host" % [so_far])
		out.append(so_far)
		return
	var next := homes.keys().filter(func(a: String) -> bool: return a not in so_far and seen.has("%s:%d" % homes[a]))
	check(not next.is_empty(), "after %s there is something new to find: %s" % [so_far, next])
	for a: String in next:
		_orders(homes, skills | int(CasReach.SKILLS[a]), so_far + [a], out)


## Places from which there is no way back to the first room.
func _stuck(seen: Dictionary, skills: int) -> Array:
	var before := {}
	for key: String in seen:
		var now: Array = seen[key]
		var next: Array = _through(now[0], now[1])
		for e: Dictionary in (reach[now[0]] as CasReach).edges(now[1]):
			if e.need & ~skills == 0:
				next.append([now[0], e.to])
		for n: Array in next:
			before.get_or_add("%s:%d" % n, []).append(key)
	var home := "h1:%d" % _place("h1", "P")
	var good := {home: true}
	var open: Array = [home]
	while not open.is_empty():
		for key: String in before.get(open.pop_back(), []):
			if not good.has(key):
				good[key] = true
				open.append(key)
	return seen.keys().filter(func(k: String) -> bool: return not good.has(k))


## Each hand-made room of the runs: from every door to every other door and to all that lies there.
func _turning() -> void:
	for t: CasRooms.Room in CasPlan.templates().values():
		var w := CasReach.new(t, "runner")
		var ends: Array[int] = []
		for side: int in [-1, 1]:
			for k: int in (t.left if side < 0 else t.right):
				ends.append(w.door(side, k))
		var goals := ends.duplicate()
		for sign: String in ["P", "T", "S", "A", "H", "K", "B"]:
			for cell in t.find(sign):
				goals.append(w.below(cell))
		var bad: Array = []
		for a in goals:
			var seen := w.reach(a, 0)
			for b in goals:
				if not seen.has(b):
					bad.append("%d,%d to %d,%d" % [a % w.cols, a / w.cols, b % w.cols, b / w.cols])
		check(bad.is_empty() and not ends.is_empty(), "%s (%s): every place leads to every other %s" % [t.id, t.name, bad])
