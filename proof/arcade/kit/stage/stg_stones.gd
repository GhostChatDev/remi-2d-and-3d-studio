class_name StgStones
extends RefCounted
## The stones of a StgGround: walls, rocks, earth, and the calm wall behind them. Nobody calls this alone; its words are told in StgGround.

const Q: int = 4                       # px of a cell in which depth is measured
const DARK: int = 0
const AROUND: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2)]

var map: ActMap
var about: Dictionary = {}
var seed_: int = 1
var problems: Array[String] = []
var _ink: StgInk
var _brush: StgStrokes
var _w: int
var _h: int
var _deep: PackedFloat32Array = []     # px from the open air, a cell each; light falls in from above farther than from below
var _qw: int
var _behind: Dictionary = {}           # while the wall behind is painted: its words
var _dice := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()


## The shape of the land, dark.
func _fill() -> void:
	var t := map.tile
	for i in map.cells.size():
		var k := map.cells[i]
		var x0 := i % map.cols * t
		var y0 := i / map.cols * t
		if k in [ActMap.SOLID, ActMap.WEAK]:
			_ink.lay(_ink.box(Rect2(x0, y0, t, t)), DARK, DARK)
		elif k >= ActMap.RISE and k < ActMap.STAIR:
			for x in t:
				var top := map.floor_at(x0 + x + int(map.position.x), y0 + int(map.position.y)) - int(map.position.y)
				_ink.lay(_ink.box(Rect2(x0 + x, top, 1, y0 + t - top)), DARK, DARK)


func _measure() -> void:
	_qw = _w / Q
	var qh := _h / Q
	_deep.resize(_qw * qh)
	for i in _deep.size():
		_deep[i] = 0.0 if _ink.left[(i / _qw * Q + Q / 2) * _w + i % _qw * Q + Q / 2] == StgInk.EMPTY else 999.0
	for y in qh:
		for x in _qw:
			var i := y * _qw + x
			if _deep[i] > 0.0:
				var d := _deep[i]
				if y > 0:
					d = minf(d, _deep[i - _qw] + 4.0)
					d = minf(d, minf(_deep[i - _qw - 1] if x > 0 else 999.0, _deep[i - _qw + 1] if x < _qw - 1 else 999.0) + 6.0)
				_deep[i] = minf(d, _deep[i - 1] + 5.5) if x > 0 else d
	for i in range(_deep.size() - 1, -1, -1):
		if _deep[i] > 0.0:
			var x := i % _qw
			var d := minf(_deep[i], _deep[i + 1] + 5.5) if x < _qw - 1 else _deep[i]
			_deep[i] = minf(d, _deep[i + _qw] + 9.0) if i + _qw < _deep.size() else d


func depth(x: int, y: int) -> float:
	return _deep[clampi(y / Q, 0, _h / Q - 1) * _qw + clampi(x / Q, 0, _qw - 1)]


## How light a stone is there: bright at the edge, fading into the dark in groups, never evenly.
func _light(x: int, y: int) -> float:
	if not _behind.is_empty():
		return float(_behind.tone) + _noise.get_noise_2d(x / 90.0 + 300.0, y / 60.0) * 0.8
	return float(about.light) - depth(x, y) / float(about.fade) + _noise.get_noise_2d(x / 52.0, y / 40.0) * 1.1


## In the dark only some groups are seen.
func _seen(x: int, y: int, light: float) -> bool:
	if not _behind.is_empty():
		return _noise.get_noise_2d(x / 64.0 + 500.0, y / 40.0) > 1.0 - 2.0 * float(_behind.show)
	return light >= 0.8 or (light > -3.0 and _noise.get_noise_2d(x / 70.0 + 90.0, y / 44.0) > 1.0 - float(about.hint) - maxf(light, 0.0) * 0.25)


# --- stones ------------------------------------------------------------------------------------------------------------------

## One stone out of rows [from, to, from, to, ...] beginning at y: lit from above and from the side of the light, dark below. `split`: rock has planes.
func _stone(y: int, r: PackedInt32Array, light: float, split: float = 0.0) -> void:
	var n := r.size() / 2
	var t := clampi(roundi(light), 1, 5)
	var hi := t + int(_behind.is_empty())
	var lo := t - 1
	var mx := (r[n - n % 2] + r[n - n % 2 + 1]) * 0.5
	for i in n:
		var a := r[i * 2]
		var b := r[i * 2 + 1]
		if y + i < 0 or y + i >= _h:
			continue
		var row := (y + i) * _w
		for x in range(maxi(a, 0), mini(b, _w)):
			if _ink.left[row + x] == StgInk.EMPTY:
				continue
			var l := t
			var g := t
			if i == n - 1 or x < r[i * 2 + 2] or x >= r[i * 2 + 3]:
				l = lo
				g = lo
			elif i == 0 or x < r[i * 2 - 2] or x >= r[i * 2 - 1]:
				l = hi
				g = hi
			elif x == a:
				l = hi
				g = lo
			elif x == b - 1:
				l = lo
				g = hi
			elif split > 0.0:
				var down := (i + 0.5) / n - 0.5
				var side := (x - mx) / (b - a + 6.0)
				l = t + int(down * 1.3 + side < -split) - int(down + side * 1.4 > split * 1.2)
				g = t + int(down * 1.3 - side < -split) - int(down - side * 1.4 > split * 1.2)
			_ink.left[row + x] = maxi(l, 0)
			_ink.right[row + x] = maxi(g, 0)


## Walls: courses run through the whole land, joints never meet. The first and the last stone of a course end at the edge.
func _rows() -> void:
	var s: Dictionary = about.stone
	var t := map.tile
	for row in map.rows:
		var courses := _courses(s.courses)
		var x := 0
		while x < map.cols:
			var from := x
			while x < map.cols and _ink.left[(row * t + t - 1) * _w + x * t + t / 2] != StgInk.EMPTY:
				x += 1
			if x > from:
				var y := row * t
				for high: int in courses:
					_course(from * t, x * t, y, high, s)
					y += high
			else:
				x += 1


## The heights of the courses in one row of tiles. They are told for tiles of 16 px; others are filled with as many as it takes.
func _courses(sets: Array) -> Array:
	var out: Array = sets[_dice.randi() % sets.size()]
	if out.reduce(func(sum: int, h: int) -> int: return sum + h, 0) == map.tile:
		return out
	out = []
	var left := map.tile
	while left > 0:
		var some: Array = sets[_dice.randi() % sets.size()]
		var high: int = some[_dice.randi() % some.size()]
		out.append(high if left - high >= 6 else left)
		left -= out[-1]
	return out


func _course(from: int, to: int, y: int, high: int, s: Dictionary) -> void:
	var x := from
	var stretch := maxf(high / 8.0, 0.8)
	while x < to:
		var wide := roundi(_dice.randf_range(s.w[0], s.w[1]) * stretch)
		if to - x - wide < s.w[0] * 0.7:
			wide = to - x
		var light := _light(x + wide / 2, y + high / 2)
		var chance := _dice.randf()
		var cut := _dice.randi()
		if _seen(x + wide / 2, y + high / 2, light):
			light = maxf(light, 1.0) - ((1.6 if _behind.is_empty() else 0.7) if chance < float(s.get("loose", 0.1)) else 0.0) + (0.8 if chance > 0.93 else 0.0)
			var r := PackedInt32Array()
			for i in high - 1:                             # a corner is off here and there
				var a := x + (1 + (cut & 1) if i == 0 else int(cut & 2 != 0) if i == 1 else 0) + (int(cut & 4 != 0) if i == high - 2 else 0)
				var b := x + wide - 1 - (1 + int(cut & 8 != 0) if i == 0 else int(cut & 16 != 0) if i == 1 else 0) - (int(cut & 32 != 0) if i == high - 2 else 0)
				r.append_array([a, maxi(b, a + 1)])
			_stone(y, r, light)
			if wide > 18 and _behind.is_empty():
				_stain(Rect2i(x + 2, y + 1, wide - 5, high - 3), clampi(roundi(light), 1, 5))
			_face(Rect2i(x, y, wide - 1, high - 1), light, s.get("face", ""))
		x += wide


## Rocks: every place belongs to the nearest of points thrown over the land.
func _cells() -> void:
	var s: Dictionary = about.stone
	var small := 1.0 if _behind.is_empty() else maxf(1.0, 18.0 / float(s.size[0]))      # the wall behind has no small gravel
	var sx: float = s.size[0] * small
	var sy: float = s.size[1] * small
	var throw := float(s.get("throw", 0.8))
	var at := func(i: int, k: int) -> Vector2:
		var a := hash([seed_, i, k])
		return Vector2((i + 0.5 + ((a & 255) / 255.0 - 0.5) * throw + 0.5 * (k & 1)) * sx, (k + 0.5 + ((a >> 8 & 255) / 255.0 - 0.5) * throw) * sy)
	for k in range(-1, ceili(_h / sy) + 1):
		for i in range(-1, ceili(_w / sx) + 1):
			var c: Vector2 = at.call(i, k)
			if _behind.is_empty() and _all_air(c, Vector2(sx, sy)):
				continue
			var inside := Vector2i(clampi(int(c.x), 0, _w - 1), clampi(int(c.y), 0, _h - 1))
			var light := _light(inside.x, inside.y)
			if not _seen(inside.x, inside.y, light):
				continue
			var p: PackedVector2Array = [c + Vector2(-sx, -sy) * 1.5, c + Vector2(sx, -sy) * 1.5, c + Vector2(sx, sy) * 1.5, c + Vector2(-sx, sy) * 1.5]
			var far := INF
			for n in AROUND.size():
				var o: Vector2 = at.call(i + AROUND[n].x, k + AROUND[n].y)
				if n >= 4 and n % 4 == 0:                  # how far its farthest corner is: who is twice as far takes nothing
					far = 0.0
					for v in p:
						far = maxf(far, c.distance_squared_to(v) * 4.0)
				if c.distance_squared_to(o) < far:
					p = _side_of(p, (c + o) * 0.5 + (c - o).normalized() * 0.55, (c - o).normalized())
			if s.has("round"):
				p = StgInk.soft(p, 4, true)
			_rock(p, maxf(light, 1.0) + ((hash([i, k, seed_]) >> 5 & 255) / 255.0 - 0.5) * float(s.get("mix", 1.2) if _behind.is_empty() else 0.4), s)


func _all_air(c: Vector2, by: Vector2) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
		if depth(int(c.x + o.x * by.x), int(c.y + o.y * by.y)) > 0.0:
			return false
	return true


static func _side_of(p: PackedVector2Array, at: Vector2, way: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size():
		var a := p[i - 1]
		var b := p[i]
		var da := (a - at).dot(way)
		var db := (b - at).dot(way)
		if (da >= 0.0) != (db >= 0.0):
			out.append(a.lerp(b, da / (da - db)))
		if db >= 0.0:
			out.append(b)
	return out


func _rock(p: PackedVector2Array, light: float, s: Dictionary) -> void:
	var runs := _ink.cut(p)
	if runs.is_empty():
		return
	var r := PackedInt32Array()
	for i in range(0, runs.size(), 3):
		if i == 0 or runs[i] != runs[i - 3]:
			r.append_array([runs[i + 1], runs[i + 2]])
	_stone(runs[0], r, light, float(s.get("split", 0.0)))
	var mid := r.size() / 4 * 2
	_face(Rect2i(r[mid], runs[0], r[mid + 1] - r[mid], r.size() / 2), light, s.get("face", ""))


## Earth: layers that follow the land, single stones, more of them deeper down.
func _loose() -> void:
	var s: Dictionary = about.stone
	var above := PackedInt32Array()
	above.resize(_w)
	for y in _h:
		for x in range(0, _w, 2):
			if _ink.left[y * _w + x] == StgInk.EMPTY:
				above[x] = 0
				continue
			var light := _light(x, y) + _noise.get_noise_2d(x / 26.0 + 200.0, (y + _noise.get_noise_2d(x / 40.0, y / 40.0) * 6.0) / 8.0) * 1.3      # clods, flat as they were laid
			var tone := clampi(roundi(light), int(depth(x, y) < 26.0), 5)
			_dot(x, y, tone + int(tone > above[x] and tone > 1), 2)              # each with a lit back
			above[x] = tone
	for k in ceili(_h / float(s.size[1])):
		for i in ceili(_w / float(s.size[0])):
			var c := Vector2((i + _dice.randf()) * s.size[0], (k + _dice.randf()) * s.size[1])
			var big := _dice.randf_range(2.0, 6.5)
			var there := _dice.randf()
			var light := _light(int(c.x), int(c.y))
			if there < float(s.get("part", 0.6)) and _seen(int(c.x), int(c.y), light) and depth(int(c.x), int(c.y)) > 7.0:
				_rock(StgInk.ball(c, big * 1.3, big * 0.85), maxf(light, 1.0) + 0.9, s)


## Long stones are worn in spots, each in another place.
func _stain(r: Rect2i, tone: int) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x, 2):
			if _noise.get_noise_2d(x / 30.0 + 700.0, y / 13.0) > 0.62:
				_dot(x, y, tone - 1, mini(2, r.end.x - x))


## What is on a stone, only where light falls.
func _face(r: Rect2i, light: float, kind: String) -> void:
	var t := clampi(roundi(light), 1, 5)
	var dice := hash([r.position, seed_])
	if light < 1.4 or r.size.x < 6 or r.size.y < 5:
		return
	match kind:
		"chips":
			if dice % 3 == 0:
				_dot(r.position.x + 2 + dice / 7 % (r.size.x - 4), r.position.y + 2 + dice / 11 % (r.size.y - 3), t - 1, 2 + dice % 3)
			if dice % 11 == 0:                             # a crack
				var x := r.position.x + 3 + dice / 5 % (r.size.x - 5)
				for i in r.size.y - 1:
					x += (dice >> i & 1) - (dice >> (i + 4) & 1)
					_dot(x, r.position.y + i, t - 2)
		"grain":
			for i in range(2, r.size.y - 1, 2):
				var a := r.position.x + 2 + (dice >> i) % maxi(r.size.x - 6, 1)
				_dot(a, r.position.y + i, t - 1, mini(5 + (dice >> (i + 3)) % 14, r.end.x - 2 - a))
			for x: int in [r.position.x + 2, r.end.x - 3]:
				_dot(x, r.position.y + r.size.y / 2, t - 2)
		"rivets":
			for x: int in [r.position.x + 3, r.end.x - 4]:
				for y: int in [r.position.y + 2, r.end.y - 4]:
					_dot(x, y, t + 1)
					_dot(x, y + 1, t - 1)
			if dice % 4 == 0 and r.size.x > 22 and r.size.y > 11:
				for y in range(r.position.y + 5, r.end.y - 4, 2):
					_dot(r.position.x + 8, y, t - 2, r.size.x - 16)
		"veins":
			for v in 1 + r.size.x / 24:
				var way := 1.0 if dice >> v & 1 else -1.0
				var p := Vector2(r.position.x + (dice >> 3 + v * 4) % r.size.x, r.position.y + 1)
				for i in r.size.y * 3:
					p += Vector2(way * (0.3 + (dice >> (i / 4 + v) % 16 & 1) * 0.7), 0.4)
					if Rect2(r).grow(-1).has_point(p):
						_dot(int(p.x), int(p.y), t + 1 if (i + dice) % 11 < 8 else t)
		"shine":
			var a := r.position.x + r.size.x / 4 + dice % maxi(r.size.x / 3, 1)
			for i in r.size.y * 2 / 3:
				_dot(a - i / 2 + r.size.y / 4, r.position.y + 2 + i, t + 1, 2 if dice & 1 else 1)


func _dot(x: int, y: int, tone: int, wide: int = 1) -> void:
	for i in range(maxi(x, 0), mini(x + wide, _w)):
		if y >= 0 and y < _h and _ink.left[y * _w + i] != StgInk.EMPTY:
			_ink.left[y * _w + i] = maxi(tone, 0)
			_ink.right[y * _w + i] = maxi(tone, 0)


## A tone some steps lighter or darker, never out of its ramp.
static func _shift(tone: int, by: int) -> int:
	return tone & ~15 | clampi((tone & 15) + by, 0, 9)


func _put(x: int, y: int, tone: int, other: int = -1) -> void:
	if x >= 0 and x < _w and y >= 0 and y < _h:
		_ink.left[y * _w + x] = tone
		_ink.right[y * _w + x] = tone if other < 0 else other


# --- the wall behind -------------------------------------------------------------------------------------------------------------

## Calm: one tone, a stone here and there, posts, and shadow where it meets the ground, so that who stands before it is seen.
## {"tone": 3, "show": 0.3, "every": 144, "post": [strokes for 112 px of a post, 0 its middle]}; "every": 0 is a wall without posts.
func _paint_wall() -> void:
	_behind = {"tone": 3, "show": 0.3, "every": 144, "post": []}.merged(about.wall, true)
	var land := _ink
	var tone: int = _behind.tone
	_ink = StgInk.new(_w, _h)
	_ink.left.fill(tone)
	_ink.right.fill(tone)
	_brush.ink = _ink
	if about.stone.kind == "row":
		_rows()
	else:
		_cells()
	var every: int = _behind.every
	for i in ceili(_w / float(every)) + 1 if every > 0 else 0:
		var x := i * every + _dice.randi_range(-1, 1) * map.tile
		_brush.paint([{"do": _behind.post, "times": ceili(_h / 112.0) + 1, "by": [0, 112], "at": [x, -_dice.randi_range(0, 60)]}])
	for i in _deep.size():                                 # the shadow of ceilings and walls on it
		var near := false
		for o: int in [-_qw, -2 * _qw, -1, 1, -_qw - 1, -_qw + 1]:
			near = near or (i + o >= 0 and i + o < _deep.size() and _deep[i + o] > 0.0)
		if near and _deep[i] <= 0.0:
			for k in Q * Q:
				var at := (i / _qw * Q + k / Q) * _w + i % _qw * Q + k % Q
				if at < _ink.left.size() and _ink.left[at] < 16:
					_ink.left[at] = maxi(_ink.left[at] - 1, 1)
					_ink.right[at] = maxi(_ink.right[at] - 1, 1)
	_behind = {}
	_brush.ink = land
