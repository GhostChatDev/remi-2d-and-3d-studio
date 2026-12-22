class_name CasReach
extends RefCounted
## Where a hero can get to inside one room. The arcs are not guessed: the real CasHero jumps once in an empty world and
## every step is written down. The search then flies these arcs through the tiles of the room. The same moves are the
## buttons of the bot, so what this says can be shown by playing it.
## A node is a cell in which the hero stands (or hangs on a ladder). An edge: {"to", "move", "dir", "need"}.

const AIR_JUMP: int = 1
const SLIDE: int = 2
const RISE: int = 4
const MIST: int = 8
const SKILLS: Dictionary = {"air_jump": AIR_JUMP, "slide": SLIDE, "rise": RISE, "mist": MIST}
const STEPS: int = 110
## name -> [skills it needs, from which step the stick is held, until which]
const MOVES: Dictionary = {
	"jump": [0, 0, 999], "jump_late": [0, 14, 999], "jump_short": [0, 0, 18], "hop": [0, 0, 999],
	"double": [AIR_JUMP, 0, 999], "double_late": [AIR_JUMP, 26, 999], "rise": [RISE, 14, 999], "rise_double": [RISE | AIR_JUMP, 20, 999],
}

static var _arcs: Dictionary = {}       # feel -> {"move/dir": PackedVector2Array}

var room: CasRooms.Room
var cols: int
var rows: int
var solid: PackedByteArray = []         # 1 solid, 2 one-way, 3 ladder, 4 spikes, 5 grate, 6 weak (counts as open: one can break it)
var arcs: Dictionary
var high: int = 28                      # px of the body
var free_skills: int = 0                # what this hero can do from the start
var known: Dictionary = {}              # cell index -> edges
var walls_open: bool = true


func _init(r: CasRooms.Room, which: String) -> void:
	room = r
	cols = r.lines[0].length()
	rows = r.lines.size()
	solid.resize(cols * rows)
	for y in rows:
		for x in cols:
			solid[y * cols + x] = {"#": 1, "-": 2, "|": 3, "^": 4, "+": 5, "%": 6}.get(r.lines[y][x], 0)
	arcs = learn(which)
	if which == "runner":
		free_skills = AIR_JUMP | SLIDE


# ---- the arcs of the real hero

## What the buttons do in step t of a move.
static func bits(move: String, dir: int, t: int) -> int:
	var m: Array = MOVES.get(move, [0, 0, 999])
	var out := 0
	if t >= m[1] and t < m[2]:
		out = ActInput.RIGHT if dir > 0 else (ActInput.LEFT if dir < 0 else 0)
	match move:
		"jump", "jump_late", "jump_short": out |= ActInput.JUMP
		"hop": out |= ActInput.JUMP if t < 3 else 0
		"double", "double_late": out |= ActInput.JUMP if t < 18 or t >= 21 else 0
		"rise": out |= (ActInput.UP | ActInput.DASH) if t < 2 else 0
		"rise_double": out |= (ActInput.UP | ActInput.DASH) if t < 2 else (ActInput.JUMP if t >= 20 else 0)
		"drop": out |= (ActInput.DOWN if t < 2 else 0) | (ActInput.JUMP if t == 1 else 0)
	return out


static func learn(which: String) -> Dictionary:
	if _arcs.has(which):
		return _arcs[which]
	var maps := ActWorld.maps
	var solids := ActWorld.solids
	ActWorld.maps = []
	ActWorld.solids = []
	var out := {}
	for move: String in MOVES.keys() + ["fall"]:
		for dir: int in [-1, 0, 1]:
			var h := CasHero.new()
			h.learn(which)
			for skill: String in SKILLS:
				h.feel.unlock(skill)
			h.place(Vector2.ZERO)
			h.st = "stand"
			h.on_floor = true
			var now := [0]
			h.control = func() -> int: return now[0]
			if move == "fall":
				h.on_floor = false
				h.vel.x = dir * h.feel.run_speed
				h.st = "air"
				h.air_jumps = 0
			var arc := PackedVector2Array([Vector2.ZERO])
			for t in STEPS:
				now[0] = bits(move, dir, t)
				for b: int in h.buf:
					h.buf[b] = maxi(h.buf[b] - 1, 0)
				h._listen()
				h._step()
				arc.append(h.position)
			out["%s/%d" % [move, dir]] = arc
			h.free()
	ActWorld.maps = maps
	ActWorld.solids = solids
	_arcs[which] = out
	return out


## The highest point of a move in px, and how far it goes until it is down again.
static func measure(which: String, move: String) -> Vector2:
	var arc: PackedVector2Array = learn(which)[move + "/1"]
	var top := 0.0
	var far := 0.0
	for p in arc:
		top = minf(top, p.y)
	for i in range(8, arc.size()):
		if arc[i].y >= 0.0:
			far = arc[i].x
			break
	return Vector2(far, -top)


# ---- tiles

func at(x: int, y: int) -> int:
	if x < 0 or x >= cols:
		return 1
	return 0 if y < 0 or y >= rows else solid[y * cols + x]


func _hard(k: int) -> bool:
	return k == 1 or k == 5 or (k == 6 and not walls_open)


## Does the body with its feet at (x, y) px touch a wall?
func _blocked(x: float, y: float) -> bool:
	for cy in range(floori((y - high) / 16.0), floori((y - 1) / 16.0) + 1):
		for cx in range(floori((x - 6) / 16.0), floori((x + 5) / 16.0) + 1):
			if _hard(at(cx, cy)):
				return true
	return false


func _pricks(x: float, y: float) -> bool:
	return at(floori(x / 16.0), floori((y - 1) / 16.0)) == 4


func _holds(x: int, y: int) -> bool:
	var k := at(x, y)
	return _hard(k) or k == 6 or k == 2 or (k == 3 and at(x, y - 1) != 3)


func stands(x: int, y: int) -> bool:
	return y < rows - 1 and y > 0 and x >= 0 and x < cols and _holds(x, y + 1) and not _hard(at(x, y)) and not _hard(at(x, y - 1)) and at(x, y) != 4


func _node(x: int, y: int) -> bool:
	return stands(x, y) or at(x, y) == 3


func index(cell: Vector2i) -> int:
	return cell.y * cols + cell.x


## Where a move ends: a cell index, or -1.
func fly(from: Vector2, move: String, dir: int) -> int:
	var arc: PackedVector2Array = arcs["%s/%d" % [move, dir]]
	var p := from
	var i := 1
	while i < 400:
		var d := arc[i] - arc[i - 1] if i < arc.size() else arc[-1] - arc[-2]
		i += 1
		if d.x != 0.0 and not _blocked(p.x + d.x, p.y):
			p.x += d.x
		if d.y < 0.0:
			if _blocked(p.x, p.y + d.y):
				arc = arcs["fall/%d" % dir]       # the head: down again
				i = 1
				continue
			p.y += d.y
		elif d.y > 0.0:
			var line := ceilf(p.y / 16.0)
			if p.y + d.y >= line * 16.0:
				for cx in range(floori((p.x - 6) / 16.0), floori((p.x + 5) / 16.0) + 1):
					if _holds(cx, int(line)):
						var here := floori(p.x / 16.0)
						for x: int in [here, cx]:
							if stands(x, int(line) - 1):
								return index(Vector2i(x, int(line) - 1))
						return -1
			p.y += d.y
		if _pricks(p.x, p.y) or p.y > rows * 16:
			return -1
	return -1


func edges(cell: int) -> Array:
	if known.has(cell):
		return known[cell]
	var out: Array = []
	known[cell] = out
	var x := cell % cols
	var y := cell / cols
	var feet := Vector2(x * 16 + 8, (y + 1) * 16)
	var on_floor := stands(x, y)
	if at(x, y) == 3 or at(x, y + 1) == 3:
		for d: int in [-1, 1]:
			if _node(x, y + d) and (at(x, y + d) == 3 or at(x, y) == 3):
				out.append({"to": index(Vector2i(x, y + d)), "move": "climb", "dir": d, "need": 0})
	if not on_floor:
		for dir: int in [-1, 1]:
			_add(out, cell, fly(feet, "jump_off", dir) if arcs.has("jump_off/1") else -1, "jump_off", dir, 0)
		return out
	for dir: int in [-1, 1]:
		var k := at(x + dir, y)
		if stands(x + dir, y):
			out.append({"to": index(Vector2i(x + dir, y)), "move": "walk", "dir": dir, "need": 0})
		elif not _hard(k) and not _hard(at(x + dir, y - 1)) and k != 4:
			_add(out, cell, fly(feet + Vector2(dir * 14, 0), "fall", dir), "walk", dir, 0)
			_add(out, cell, fly(feet + Vector2(dir * 14, 0), "fall", 0), "step_off", dir, 0)
		_tunnel(out, x, y, dir)
	if at(x, y + 1) == 2:
		_add(out, cell, fly(feet + Vector2(0, 1), "fall", 0), "drop", 0, 0)
	for move: String in MOVES:
		var need: int = int(MOVES[move][0]) & ~free_skills
		if need & RISE and free_skills != 0:
			continue
		for dir: int in [-1, 0, 1]:
			if dir == 0 and move not in ["jump", "double", "rise"]:
				continue
			_add(out, cell, fly(feet, move, dir), move, dir, need)
	return out


func _add(out: Array, from: int, to: int, move: String, dir: int, need: int) -> void:
	if to < 0 or to == from or out.any(func(e: Dictionary) -> bool: return e.to == to and e.need & need == e.need):
		return
	out.append({"to": to, "move": move, "dir": dir, "need": need})


## Ways that are one tile high (slide), and grates (mist).
func _tunnel(out: Array, x: int, y: int, dir: int) -> void:
	var need := 0
	var i := x + dir
	while i >= 0 and i < cols and i != x + dir * 24:
		if at(i, y) == 5:
			need |= MIST
		elif _hard(at(i, y)) or not _holds(i, y + 1):
			return
		elif _hard(at(i, y - 1)):
			need |= SLIDE
		else:
			break
		i += dir
	if need != 0 and stands(i, y):
		out.append({"to": index(Vector2i(i, y)), "move": "mist" if need & MIST else "slide", "dir": dir, "need": need & ~free_skills})


# ---- searching

## Everything that can be reached: cell -> [cell before, edge].
func reach(from: int, skills: int, goal: int = -1) -> Dictionary:
	var seen := {from: []}
	var open: Array[int] = [from]
	var i := 0
	while i < open.size():
		var now := open[i]
		i += 1
		if now == goal:
			break
		for e: Dictionary in edges(now):
			if not seen.has(e.to) and e.need & ~skills == 0:
				seen[e.to] = [now, e]
				open.append(e.to)
	return seen


## The moves from one cell to another; empty when there is no way (or no need).
func path(from: int, to: int, skills: int) -> Array:
	var seen := reach(from, skills, to)
	var out: Array = []
	if seen.has(to):
		var now := to
		while now != from:
			out.push_front(seen[now][1])
			now = seen[now][0]
	return out


func door(side: int, k: int) -> int:
	return index(Vector2i(0 if side < 0 else cols - 1, k * 12 + 10))


## The nearest cell to stand in below a sign of the text (things may hang in the air).
func below(cell: Vector2i) -> int:
	for y in range(cell.y, rows - 1):
		if _node(cell.x, y):
			return index(Vector2i(cell.x, y))
	return -1
