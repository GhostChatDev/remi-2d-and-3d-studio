class_name CasPlan
extends RefCounted
## One floor of the Turning House: a graph of rooms chosen by a seed and laid on a grid of cells so that doors meet.
##   start - fight - (branch) - fight - (branch) - ... - ante - lord        a branch leads up or down to a small way:
##   one ends at the key of the ante's lock, one at a treasure, one at the trader.
## The rules never trust the layout: check() walks through it like a player, with and without the key.

const FILE: String = "res://games/castle/data/turning.txt"
const KINDS: Array[String] = ["start", "fight", "treasure", "shop", "up", "down", "key", "ante", "lord"]
const TRIES: int = 60

static var _all: Dictionary = {}

var rooms: Dictionary = {}            # id -> CasRooms.Room with its place
var grid: Dictionary = {}
var order: Array[String] = []         # the main way
var foes: Dictionary = {}             # room id -> Array of [kind, cell]
var loot: Dictionary = {}             # room id -> Array of things for T and S
var floor_i: int = 0
var tries: int = 0
var _dice := RandomNumberGenerator.new()
var _used: Dictionary = {}


static func templates() -> Dictionary:
	if _all.is_empty():
		_all = CasRooms.load_file(FILE)
	return _all


static func of_kind(kind: String) -> Array:
	return templates().values().filter(func(r: CasRooms.Room) -> bool: return r.zone == kind)


static func make(seed_: int, floor_: int, pool: Dictionary, more_foes: float = 0.0) -> CasPlan:
	for i in TRIES:
		var p := CasPlan.new()
		p.floor_i = floor_
		p.tries = i + 1
		p._dice.seed = hash("%d/%d/%d" % [seed_, floor_, i])
		if p._lay() and p.check().is_empty():
			p._fill(pool, more_foes)
			return p
	push_error("CasPlan: no floor for seed %d" % seed_)
	return null


func _lay() -> bool:
	var sides: Array = ["key", "treasure", "shop"]
	for i in 2:                                     # a fair shuffle with our own dice
		var j := _dice.randi_range(i, 2)
		var keep: String = sides[i]
		sides[i] = sides[j]
		sides[j] = keep
	var at := Vector2i.ZERO                         # the cell where the next room's left door must be
	at = _put("start", at, -1)
	for side: String in sides:
		for n in (2 if _dice.randf() < 0.4 else 1):
			at = _put("fight", at, -1)
		var way := "up" if _dice.randf() < 0.5 else "down"
		at = _branch(way, side, at)
		if at == Vector2i.MAX:
			at = _branch("down" if way == "up" else "up", side, _last_at)
		if at == Vector2i.MAX:
			return false
	at = _put("fight", at, -1)
	at = _put("ante", at, -1)
	at = _put("lord", at, -1)
	return at != Vector2i.MAX


var _last_at := Vector2i.ZERO


## The branch room, its small way of one or two rooms, and back to the main way.
func _branch(way: String, end: String, at: Vector2i) -> Vector2i:
	_last_at = at
	if at == Vector2i.MAX:
		return at
	var kept := [rooms.duplicate(), grid.duplicate(), order.duplicate()]
	var next := _put(way, at, 1 if way == "up" else 0, true)
	if next != Vector2i.MAX:
		var hub: CasRooms.Room = rooms[order[-1]]
		var side := hub.at + Vector2i(hub.size.x, 0 if way == "up" else 1)
		var deep := _dice.randf() < 0.45
		if deep:
			side = _put("fight", side, -1, false, false, true)
		if side != Vector2i.MAX and _put(end, side, -1, false, false) != Vector2i.MAX:
			return next
	rooms = kept[0]
	grid = kept[1]
	order.assign(kept[2])
	return Vector2i.MAX


## Puts a room of this kind so that its left door is in cell `at`. Gives the cell behind its right door (row `out`, or its only one).
func _put(kind: String, at: Vector2i, out: int, _hub: bool = false, main: bool = true, small: bool = false) -> Vector2i:
	if at == Vector2i.MAX:
		return at
	var list := of_kind(kind)
	var from := _dice.randi_range(0, list.size() - 1)
	for i in list.size():
		var t: CasRooms.Room = list[(from + i) % list.size()]
		if (_used.has(t.id) and _used[t.id] >= (1 if list.size() > 6 else 9)) or (small and t.size.x > 2):
			continue
		var k := 0 if kind == "start" else t.left[0]
		var place := at - Vector2i(0, k)
		if not _free(Rect2i(place, t.size)):
			continue
		var id := "%s_%d" % [t.id, rooms.size()]
		var r := t.copy(id, kind, place)
		rooms[id] = r
		_used[t.id] = _used.get(t.id, 0) + 1
		for y in r.size.y:
			for x in r.size.x:
				grid[place + Vector2i(x, y)] = id
		if main:
			order.append(id)
		if t.right.is_empty():
			return at
		return place + Vector2i(t.size.x, out if out >= 0 else t.right[0])
	return Vector2i.MAX


## No other room there, and nobody whose closed side would stand before a door is a problem: doors only look at their own cell.
func _free(r: Rect2i) -> bool:
	for y in r.size.y:
		for x in r.size.x:
			if grid.has(r.position + Vector2i(x, y)):
				return false
	return true


func doors(id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var r: CasRooms.Room = rooms[id]
	for side: int in [-1, 1]:
		for k: int in (r.left if side < 0 else r.right):
			out.append({"side": side, "k": k, "to": CasRooms.behind(rooms, grid, r, side, k)})
	return out


## Everything one can walk to from the start. The right side of the ante is locked without the key.
func reach(with_key: bool) -> Dictionary:
	var seen := {order[0]: true}
	var open: Array[String] = [order[0]]
	while not open.is_empty():
		var id: String = open.pop_front()
		for door in doors(id):
			if door.to.is_empty() or seen.has(door.to.id):
				continue
			if rooms[id].zone == "ante" and door.side > 0 and not with_key:
				continue
			seen[door.to.id] = true
			open.append(door.to.id)
	return seen


func first(kind: String) -> String:
	for id: String in rooms:
		if rooms[id].zone == kind:
			return id
	return ""


func check() -> Array[String]:
	var out: Array[String] = []
	for kind: String in ["start", "key", "treasure", "shop", "ante", "lord"]:
		if first(kind) == "":
			out.append("there is no room of the kind %s" % kind)
	if not out.is_empty():
		return out
	var without := reach(false)
	if not without.has(first("key")):
		out.append("the key lies behind its own lock")
	if without.has(first("lord")):
		out.append("there is a way around the lock")
	var all := reach(true)
	if all.size() != rooms.size():
		out.append("%d of %d rooms can be reached" % [all.size(), rooms.size()])
	for id: String in rooms:
		for door in doors(id):
			if door.to.is_empty() and rooms[id].zone != "lord":
				out.append("%s has a door into nothing" % id)
	return out


## Who stands where, and what lies where, from the same dice.
func _fill(pool: Dictionary, more: float) -> void:
	var who: Dictionary = CasFoes.FLOORS[floor_i]
	for id: String in rooms:
		var r: CasRooms.Room = rooms[id]
		foes[id] = []
		for sign: String in ["1", "2", "3", "4"]:
			for cell in r.find(sign):
				var kinds: Array = who[sign]
				foes[id].append([kinds[_dice.randi_range(0, kinds.size() - 1)], cell])
				if _dice.randf() < more:
					foes[id].append([who["1"][_dice.randi_range(0, who["1"].size() - 1)], cell])
		loot[id] = []
		for cell in r.find("T"):
			loot[id].append(CasAffix.roll(_dice, pool.arms if _dice.randf() < 0.55 else pool.thrown, floor_i, 1))
		for i in r.find("S").size():
			loot[id].append(_other(loot[id].map(func(x: Dictionary) -> String: return x.id), pool.arms if i % 2 == 0 else pool.thrown, 1 if i == 2 else 0))
	# The first room behind the start always holds a present, so every run begins with a choice.
	loot[order[0]] = [_other(["blade"], pool.arms, 0), _other(["taper"], pool.thrown, 0)]


## A thing whose kind is not in this list yet.
func _other(there: Array, from: Array, sure: int) -> Dictionary:
	var left := from.filter(func(x: String) -> bool: return not x in there)
	return CasAffix.roll(_dice, left if not left.is_empty() else from, floor_i, sure)


## Short words that differ when the floor differs.
func mark() -> String:
	var out: PackedStringArray = []
	for id: String in rooms:
		out.append("%s@%d,%d%s%s" % [id, rooms[id].at.x, rooms[id].at.y, foes[id], loot[id]])
	return ";".join(out).md5_text()
