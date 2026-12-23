class_name ActMap
extends Node2D
## A level from lines of text. One sign is one tile:
##   #  solid      -  one-way platform      |  ladder      ^  spikes on the floor      v  spikes under a ceiling
##   %  weak wall, breaks under blows       =  moving platform (a run of = is one platform, see `ways`)
##   /  \  slopes of 45 degrees            ,'  up and  ',  down: gentle ones, two tiles long and one high
##   .  or a space: air                     letters and digits: places for the game, see spawns (P is where the hero starts)
## A slope with ground behind and under it is a hill. One that hangs free is a stair: from below you go through it, down and jump goes through it again.
## var map := ActMap.make(["....P...", "########"]); world.add_child(map); hero.place(map.spawn("P"))

signal broke(cell: Vector2i)

## The last six are the slopes again, as stairs.
enum { AIR, SOLID, ONE_WAY, LADDER, SPIKES, SPIKES_DOWN, WEAK, RISE, FALL, RISE_LOW, RISE_HIGH, FALL_HIGH, FALL_LOW, STAIR }
const SIGNS: Dictionary = {"#": SOLID, "-": ONE_WAY, "|": LADDER, "^": SPIKES, "v": SPIKES_DOWN, "%": WEAK, ".": AIR, " ": AIR, "=": AIR, "/": RISE, "\\": FALL, ",": AIR, "'": AIR}
const ENDS: Array[Vector2i] = [Vector2i(0, 2), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 1), Vector2i(1, 0)]   # how high a slope is left and right, in halves of a tile
const NONE: int = 1000000        # floor_at: there is no ground
const LAYER_WORLD: int = 1       # physics layer value of the walls, for bodies that are not ActBody
const CHUNK: int = 24            # columns drawn as one picture, so far ones cost nothing
const WAY: Dictionary = {"by": Vector2i(64, 0), "steps": 120, "wait": 30}

var tile: int = 16
var cols: int = 0
var rows: int = 0
var cells: PackedByteArray = []
var spawns: Dictionary = {}      # letter -> Array[Vector2]: middle of the bottom edge of the tile
var movers: Array[ActSolid] = []
var sloped: bool = false         # it has slopes; a map without any is asked as ever
var weak_hp: int = 1
var hurts: Dictionary = {}       # cell -> damage a weak wall took
var colours: Dictionary = {"wall": Color("#3d4663"), "edge": Color("#8b9bc4"), "deep": Color("#2b3149"), "wood": Color("#b27a45"), "spike": Color("#d5dbe8"), "weak": Color("#6b5a6e")}
var painter: Callable = Callable()   # func(canvas: Node2D, map: ActMap, cell: Vector2i, kind: int, at: Vector2) -> bool; true: drawn
var _bodies: Array[StaticBody2D] = []
var _chunks: Array[Node2D] = []


## `ways`: one Dictionary for each run of = in reading order: {"by": Vector2i px, "steps": int, "wait": int}.
static func make(lines: Array, tile_px: int = 16, ways: Array = []) -> ActMap:
	var m := ActMap.new()
	m.tile = tile_px
	m.rows = lines.size()
	for line: String in lines:
		m.cols = maxi(m.cols, line.length())
	m.cells.resize(m.cols * m.rows)
	for y in m.rows:
		var line: String = lines[y]
		var run := 0
		for x in m.cols + 1:
			var c := line[x] if x < line.length() else "."
			if c == "=":
				run += 1
				continue
			if run > 0:
				var way: Dictionary = WAY.merged(ways[m.movers.size()] if m.movers.size() < ways.size() else {}, true)
				var plate := ActSolid.make(Rect2i((x - run) * tile_px, y * tile_px, run * tile_px, tile_px / 2), true)
				m.movers.append(plate.travel(way.by, way.steps, way.wait))
				run = 0
			if x == m.cols:
				break
			m.cells[y * m.cols + x] = SIGNS.get(c, AIR)
			if not SIGNS.has(c):
				if not m.spawns.has(c):
					m.spawns[c] = []
				m.spawns[c].append(Vector2(x * tile_px + tile_px / 2, (y + 1) * tile_px))
	m._know_slopes(lines)
	return m


## Which half of a gentle slope a sign is, and whether a slope is a hill or a stair.
func _know_slopes(lines: Array) -> void:
	for y in rows:
		var line: String = lines[y]
		for pair in _pairs(line):
			cells[y * cols + pair.x] = RISE_LOW if pair.y > 0 else FALL_HIGH
			cells[y * cols + pair.x + 1] = RISE_HIGH if pair.y > 0 else FALL_LOW
	var new := true
	while new:                           # one that becomes a stair may leave the next one open
		new = false
		for i in cells.size():
			var k := cells[i]
			if k < RISE or k >= STAIR:
				continue
			sloped = true
			var up := 1 if ENDS[k - RISE].y > ENDS[k - RISE].x else -1
			var x := i % cols
			var y := i / cols
			var from := x - up if k in [RISE_HIGH, FALL_HIGH] else x
			var last := from if k in [RISE, FALL] else from + up      # its high end
			if not (_is_ground(last + up, y) or _joins(last + up, y, up)) or not _is_ground(last, y + 1) or not _is_ground(from, y + 1):
				cells[i] += STAIR - RISE
				new = true


## The gentle slopes of a line: where one begins, and 1 if it goes up to the right, -1 if down.
static func _pairs(line: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var x := 0
	while x < line.length() - 1:
		var two := line.substr(x, 2)
		if two in [",'", "',"]:
			out.append(Vector2i(x, 1 if two == ",'" else -1))
			x += 1
		x += 1
	return out


## Ground, also below the map and beside it.
func _is_ground(x: int, y: int) -> bool:
	return x < 0 or x >= cols or y >= rows or (y >= 0 and cells[y * cols + x] in [SOLID, WEAK])


## A slope that falls from the top of one that rises: a peak.
func _joins(x: int, y: int, up: int) -> bool:
	return cells[y * cols + x] in ([FALL, FALL_HIGH] if up > 0 else [RISE, RISE_HIGH])


## What is wrong with the lines, in plain words.
static func problems(lines: Array) -> Array[String]:
	var out: Array[String] = []
	if lines.is_empty():
		return ["the level has no lines"]
	var wide: int = lines[0].length()
	var starts := 0
	for y in lines.size():
		var line: String = lines[y]
		if line.length() != wide:
			out.append("line %d has %d signs, line 1 has %d" % [y + 1, line.length(), wide])
		for x in line.length():
			var c := line[x]
			if c == "P":
				starts += 1
			elif not SIGNS.has(c) and not c.is_valid_ascii_identifier() and not c.is_valid_int():
				out.append("line %d, sign %d: nobody knows '%s'" % [y + 1, x + 1, c])
		for x in line.length():
			if line[x] in [",", "'"] and not _pairs(line).any(func(p: Vector2i) -> bool: return x - p.x in [0, 1]):
				out.append("line %d, sign %d: a gentle slope is two signs, ,' goes up to the right and ', goes down" % [y + 1, x + 1])
			if RegEx.create_from_string("^([/'][/,]|[\\\\,][\\\\'])").search(line.substr(x)) != null and not _pairs(line).any(func(p: Vector2i) -> bool: return x == p.x):
				out.append("line %d, sign %d: this slope and the next one do not meet; one of them belongs a line higher" % [y + 1, x + 1])
	if starts != 1:
		out.append("the hero needs one start P, there are %d" % starts)
	return out


func _enter_tree() -> void:
	ActWorld.maps.append(self)


func _exit_tree() -> void:
	ActWorld.maps.erase(self)


func _ready() -> void:
	for m in movers:
		if m.get_parent() == null:
			add_child(m)
	for i in ceili(float(cols) / CHUNK):
		var chunk := Node2D.new()
		chunk.draw.connect(_draw_chunk.bind(chunk, i))
		chunk.show_behind_parent = true
		add_child(chunk)
		_chunks.append(chunk)
	_build_bodies()


func area() -> Rect2i:
	return Rect2i(Vector2i(position), Vector2i(cols, rows) * tile)


func spawn(letter: String, n: int = 0) -> Vector2:
	var all: Array = spawns.get(letter, [])
	return position + (all[n] if n < all.size() else Vector2.ZERO)


## Air above and below the map. Its left and right end are walls, unless there are more maps to walk to.
func kind(x: int, y: int) -> int:
	if y < 0 or y >= rows:
		return AIR
	if x < 0 or x >= cols:
		return SOLID if ActWorld.maps.size() <= 1 else AIR
	return cells[y * cols + x]


func cell_at(p: Vector2) -> Vector2i:
	return Vector2i(((p - position) / tile).floor())


func _span(r: Rect2i) -> Rect2i:
	var at := r.position - Vector2i(position)
	var a := Vector2i(floori(float(at.x) / tile), floori(float(at.y) / tile))
	var b := Vector2i(floori(float(at.x + r.size.x - 1) / tile), floori(float(at.y + r.size.y - 1) / tile))
	return Rect2i(a, b - a + Vector2i.ONE)


func solid(r: Rect2i) -> bool:
	var s := _span(r)
	var ground := false
	var slope := false
	for y in range(s.position.y, s.end.y):
		for x in range(s.position.x, s.end.x):
			var k := kind(x, y)
			if k == SOLID or k == WEAK:
				if not sloped:
					return true
				ground = true
			elif k >= RISE:
				slope = true
	return _solid_on_slope(r, s) if slope else ground


# --- slopes: a body stands on one with the middle of its feet, so a corner of its box may be in the ground beside it ------

## px of a slope above the bottom of its tile, i px from its left side: 1 px higher in every px, or in every second one.
func _high(k: int, i: int) -> int:
	var e := ENDS[(k - RISE) % 6]
	return e.x * tile / 2 + 1 + i * (e.y - e.x) / 2 if e.y > e.x else e.x * tile / 2 - i * (e.x - e.y) / 2


## Ground that goes on from the middle of the feet without a step is no wall; everything else in the box is.
func _solid_on_slope(r: Rect2i, s: Rect2i) -> bool:
	var px := r.position.x + r.size.x / 2 - int(position.x)
	var feet := r.end.y - int(position.y)
	var col := floori(float(px) / tile)
	for y in range(s.position.y, s.end.y):
		var k := kind(col, y)
		if k == SOLID or k == WEAK or (k >= RISE and k < STAIR and feet > (y + 1) * tile - _high(k, px - col * tile)):
			return true
	var row := _row_under(col, px, feet, r.size.x / 2 + 1)
	for side: int in [-1, 1]:
		var k := kind(col, row) if row != NONE else AIR
		var end := (row * 2 + 2 - (ENDS[(k - RISE) % 6][int(side > 0)] if k >= RISE else 2)) if row != NONE else NONE     # in halves of a tile, from above
		var x := col + side
		while x >= s.position.x and x < s.end.x:
			var wall := s.end.y                 # above this row it is one
			if end != NONE:
				var high := floori((end - 1) / 2.0)
				var low := floori(end / 2.0)
				var a := kind(x, high)
				var b := kind(x, low)
				if a >= RISE and high * 2 + 2 - ENDS[(a - RISE) % 6][int(side < 0)] == end:
					end = high * 2 + 2 - ENDS[(a - RISE) % 6][int(side > 0)]
					wall = high
				elif b >= RISE and low * 2 + 2 - ENDS[(b - RISE) % 6][int(side < 0)] == end:
					end = low * 2 + 2 - ENDS[(b - RISE) % 6][int(side > 0)]
					wall = low
				elif b in [SOLID, WEAK, ONE_WAY] and end % 2 == 0 and not a in [SOLID, WEAK]:
					wall = low
				else:
					end = NONE
			for y in range(s.position.y, mini(wall, s.end.y)):
				if kind(x, y) in [SOLID, WEAK]:
					return true
			x += side
	return false


## The row of the ground under px, at the feet or up to `reach` px lower, or NONE.
func _row_under(col: int, px: int, feet: int, reach: int) -> int:
	for y in range(floori(float(feet - 1) / tile), floori(float(feet + reach) / tile) + 1):
		var k := kind(col, y)
		if k >= RISE and (y + 1) * tile - _high(k, px - col * tile) >= feet:
			return y
		if k in [SOLID, WEAK, ONE_WAY] and y * tile >= feet:
			return y
	return NONE


## Is there a slope in this place?
func has_slope(r: Rect2i) -> bool:
	if not sloped:
		return false
	var s := _span(r)
	for y in range(s.position.y, s.end.y):
		for x in range(s.position.x, s.end.x):
			if kind(x, y) >= RISE:
				return true
	return false


## The slope a foot at x, y stands on: 1 it goes up to the right, -1 to the left, 0 there is none. `stairs`: only free ones.
func lean(x: int, y: int, stairs: bool = false) -> int:
	if not sloped:
		return 0
	var at := Vector2i(x, y) - Vector2i(position)
	var col := floori(float(at.x) / tile)
	for row: int in [floori(float(at.y - 1) / tile), floori(float(at.y) / tile)]:
		var k := kind(col, row)
		if k >= (STAIR if stairs else RISE) and (row + 1) * tile - _high(k, at.x - col * tile) == at.y:
			return 1 if ENDS[(k - RISE) % 6].y > ENDS[(k - RISE) % 6].x else -1
	return 0


## The height of the ground under a foot at x, y in world px: y itself in the ground, else the first top below it, one-way ones too. NONE: there is none.
func floor_at(x: int, y: int) -> int:
	var at := Vector2i(x, y) - Vector2i(position)
	var col := floori(float(at.x) / tile)
	for row in range(maxi(floori(float(at.y) / tile), 0), rows):
		var k := kind(col, row)
		var top := row * tile if k in [SOLID, WEAK, ONE_WAY] else (row + 1) * tile - _high(k, at.x - col * tile) if k >= RISE else NONE
		if k in [SOLID, WEAK] or top >= at.y and top != NONE or (k >= RISE and k < STAIR):
			return maxi(top, at.y) + int(position.y)
	return NONE


func one_way(y: int, x0: int, x1: int) -> bool:
	var local := y - int(position.y)
	if sloped:
		var px := x0 + (x1 - x0) / 2 - int(position.x)
		var col := floori(float(px) / tile)
		var row := _row_under(col, px, local, (x1 - x0) / 2 + 1)
		if row != NONE and kind(col, row) >= RISE:      # a slope under the middle of the feet decides alone
			return kind(col, row) >= STAIR and (row + 1) * tile - _high(kind(col, row), px - col * tile) == local
	if posmod(local, tile) != 0:
		return false
	var row := local / tile
	for x in range(floori(float(x0 - int(position.x)) / tile), floori(float(x1 - 1 - int(position.x)) / tile) + 1):
		var k := kind(x, row)
		if k == ONE_WAY or (k == LADDER and kind(x, row - 1) != LADDER):
			return true
	return false


## The first cell of that kind that r touches, or (-1, -1).
func first(r: Rect2i, wanted: int) -> Vector2i:
	var s := _span(r)
	for y in range(s.position.y, s.end.y):
		for x in range(s.position.x, s.end.x):
			if kind(x, y) == wanted:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func touches(r: Rect2i, wanted: int) -> bool:
	return first(r, wanted).x >= 0


## The edges of the solid ground, for pictures of it: closed lines in world px, clockwise as seen on the screen, the ground on the right-hand side
## of the way, so a hole in it goes round the other way. Corner points only, the first is not repeated. Weak walls are left out: they can break.
func outline() -> Array[PackedVector2Array]:
	var ways: Dictionary = {}            # corner -> [the corners a line goes to from there]
	for y in rows:
		for x in cols:
			var k := cells[y * cols + x]
			if k == SOLID or (k >= RISE and k < STAIR):
				var p := _corners(Vector2i(x, y), k)
				for i in p.size():
					_edge(ways, p[i], p[(i + 1) % p.size()])
	var out: Array[PackedVector2Array] = []
	while not ways.is_empty():
		out.append(_round_trip(ways))
	return out


## Half a tile is one: so the sides of all shapes a tile can have are made of the same pieces.
func _corners(c: Vector2i, k: int) -> Array[Vector2i]:
	var a := c * 2
	var high := ENDS[k - RISE] if k >= RISE else Vector2i(2, 2)
	var out: Array[Vector2i] = [a + Vector2i(0, 2 - high.x), a + Vector2i(2, 2 - high.y)]
	if high.y > 1:
		out.append(a + Vector2i(2, 1))
	if high.y > 0:
		out.append(a + Vector2i(2, 2))
	if high.x > 0:
		out.append(a + Vector2i(0, 2))
	if high.x > 1:
		out.append(a + Vector2i(0, 1))
	return out


## An edge that two tiles share is gone.
func _edge(ways: Dictionary, from: Vector2i, to: Vector2i) -> void:
	if ways.has(to) and from in ways[to]:
		ways[to].erase(from)
		if ways[to].is_empty():
			ways.erase(to)
	elif ways.has(from):
		ways[from].append(to)
	else:
		ways[from] = [to]


## Where two pieces of ground touch with a corner only, it turns right: each keeps a line of its own.
func _round_trip(ways: Dictionary) -> PackedVector2Array:
	var start: Vector2i = ways.keys()[ways.values().find_custom(func(to: Array) -> bool: return to.size() == 1)]
	var at := start
	var way := Vector2i.ZERO
	var line: Array[Vector2i] = []
	while line.is_empty() or at != start:
		var next: Vector2i = ways[at][0]
		for to: Vector2i in ways[at]:
			if Vector2(way).angle_to(to - at) > Vector2(way).angle_to(next - at):
				next = to
		ways[at].erase(next)
		if ways[at].is_empty():
			ways.erase(at)
		way = next - at
		line.append(at)
		at = next
	var out := PackedVector2Array()
	for i in line.size():
		var into := line[i] - line[i - 1]
		if Vector2(into).cross(line[(i + 1) % line.size()] - line[i]) != 0.0:
			out.append(position + Vector2(line[i]) * tile * 0.5)
	return out


## Spikes are kind: only their inner half hurts.
func spikes(r: Rect2i) -> bool:
	var s := _span(r)
	for y in range(s.position.y, s.end.y):
		for x in range(s.position.x, s.end.x):
			var k := kind(x, y)
			if k == SPIKES or k == SPIKES_DOWN:
				var at := Vector2i(position) + Vector2i(x, y) * tile
				var core := Rect2i(at.x + 2, at.y + (tile / 2 if k == SPIKES else 0), tile - 4, tile / 2)
				if core.intersects(r):
					return true
	return false


## A blow against weak walls. Returns how many it touched.
func strike(r: Rect2i, damage: int) -> int:
	var n := 0
	var s := _span(r)
	for y in range(s.position.y, s.end.y):
		for x in range(s.position.x, s.end.x):
			if kind(x, y) == WEAK:
				n += 1
				var c := Vector2i(x, y)
				hurts[c] = int(hurts.get(c, 0)) + damage
				if hurts[c] >= weak_hp:
					change(c, AIR)
					ActJuice.burst(position + (Vector2(c) + Vector2(0.5, 0.5)) * tile, 6, colours.weak)
					broke.emit(c)
	return n


func change(c: Vector2i, to: int) -> void:
	cells[c.y * cols + c.x] = to
	_build_bodies.call_deferred()
	for i in _chunks.size():
		if absi(c.x - i * CHUNK - CHUNK / 2) <= CHUNK / 2 + 1:
			_chunks[i].queue_redraw()


## Walls for engine bodies (loose stones, rays): runs of tiles as few boxes as possible.
func _build_bodies() -> void:
	for b in _bodies:
		b.queue_free()
	_bodies.clear()
	if not is_inside_tree():
		return
	for way in 2:
		var body := StaticBody2D.new()
		body.collision_layer = LAYER_WORLD
		body.collision_mask = 0
		var open: Dictionary = {}    # (x, width) -> shape rect that may grow down
		for y in rows:
			var next: Dictionary = {}
			var x := 0
			while x < cols:
				var from := x
				while x < cols and (kind(x, y) == ONE_WAY if way == 1 else kind(x, y) in [SOLID, WEAK]):
					x += 1
				if x > from:
					var key := Vector2i(from, x - from)
					var r: Rect2i = open.get(key, Rect2i(from, y, x - from, 0)) if way == 0 else Rect2i(from, y, x - from, 0)
					r.size.y += 1
					next[key] = r
					open.erase(key)
				else:
					x += 1
			for r: Rect2i in open.values():
				_add_shape(body, r, way == 1)
			open = next
		for r: Rect2i in open.values():
			_add_shape(body, r, way == 1)
		for i in cells.size() if sloped else 0:
			if cells[i] >= RISE and (cells[i] >= STAIR) == (way == 1):
				_add_slope(body, Vector2(i % cols, i / cols) * tile, cells[i])
		add_child(body)
		_bodies.append(body)


func _add_shape(body: StaticBody2D, r: Rect2i, one_way_top: bool) -> void:
	var c := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(r.size) * tile
	if one_way_top:
		s.size.y = 4.0
	c.shape = s
	c.position = Vector2(r.position) * tile + s.size * 0.5
	c.one_way_collision = one_way_top
	body.add_child(c)


func _add_slope(body: StaticBody2D, at: Vector2, k: int) -> void:
	var c := CollisionShape2D.new()
	var s := ConvexPolygonShape2D.new()
	s.points = slope_shape(k)
	c.shape = s
	c.position = at
	c.one_way_collision = k >= STAIR
	body.add_child(c)


## A slope as a shape in its tile, in px, its upper edge first. A stair is a plank a quarter of a tile thick.
func slope_shape(k: int) -> PackedVector2Array:
	var e := ENDS[(k - RISE) % 6]
	var a := Vector2(0, tile - e.x * tile / 2)
	var b := Vector2(tile, tile - e.y * tile / 2)
	if k >= STAIR:
		return [a, b, b + Vector2(0, tile / 4), a + Vector2(0, tile / 4)]
	var out: PackedVector2Array = [a, b]
	if e.y > 0:
		out.append(Vector2(tile, tile))
	if e.x > 0:
		out.append(Vector2(0, tile))
	return out


func _draw_chunk(canvas: Node2D, i: int) -> void:
	for y in rows:
		for x in range(i * CHUNK, mini((i + 1) * CHUNK, cols)):
			var k := kind(x, y)
			var at := Vector2(x, y) * tile
			if k == AIR or (painter.is_valid() and painter.call(canvas, self, Vector2i(x, y), k, at)):
				continue
			_draw_tile(canvas, x, y, k, at)


func _draw_tile(canvas: Node2D, x: int, y: int, k: int, at: Vector2) -> void:
	var t := float(tile)
	match k:
		SOLID, WEAK:
			var hidden := func(dx: int, dy: int) -> bool: return kind(x + dx, y + dy) in [SOLID, WEAK] or y + dy < 0 or y + dy >= rows
			var inside: bool = hidden.call(0, -1) and hidden.call(1, 0) and hidden.call(-1, 0) and hidden.call(0, 1)
			canvas.draw_rect(Rect2(at, Vector2(t, t)), colours.weak if k == WEAK else (colours.deep if inside else colours.wall))
			if k == WEAK:
				canvas.draw_polyline([at + Vector2(t * 0.6, 0), at + Vector2(t * 0.35, t * 0.4), at + Vector2(t * 0.65, t * 0.6), at + Vector2(t * 0.4, t)], colours.deep, 1.0)
			elif (x * 7 + y * 13) % 5 == 0:
				canvas.draw_rect(Rect2(at + Vector2(t * 0.25, t * 0.5), Vector2(t * 0.4, 1)), colours.deep if not inside else colours.wall)
			if not hidden.call(0, -1):
				canvas.draw_rect(Rect2(at, Vector2(t, 2)), colours.edge)
			for side: int in [-1, 1]:
				if not hidden.call(side, 0):
					canvas.draw_rect(Rect2(at + Vector2(0.0 if side < 0 else t - 1.0, 0), Vector2(1, t)), (colours.edge as Color).darkened(0.35))
		ONE_WAY:
			canvas.draw_rect(Rect2(at, Vector2(t, 4)), (colours.wood as Color).darkened(0.3))
			canvas.draw_rect(Rect2(at, Vector2(t, 2)), colours.wood)
		LADDER:
			for side: float in [3.0, t - 5.0]:
				canvas.draw_rect(Rect2(at + Vector2(side, 0), Vector2(2, t)), (colours.wood as Color).darkened(0.2))
			for rung in range(2, tile, 5):
				canvas.draw_rect(Rect2(at + Vector2(3, rung), Vector2(t - 6, 1)), colours.wood)
		SPIKES, SPIKES_DOWN:
			var n := maxi(tile / 5, 2)
			for i in n:
				var w := t / n
				var tip := 3.0 if k == SPIKES else t - 3.0
				var foot := t if k == SPIKES else 0.0
				canvas.draw_colored_polygon([at + Vector2(i * w, foot), at + Vector2((i + 0.5) * w, tip), at + Vector2((i + 1) * w, foot)], colours.spike)
		_:
			var p := slope_shape(k)
			for i in p.size():
				p[i] += at
			canvas.draw_colored_polygon(p, colours.wall if k < STAIR else (colours.wood as Color).darkened(0.3))
			canvas.draw_line(p[0], p[1], colours.edge if k < STAIR else colours.wood, 2.0)
