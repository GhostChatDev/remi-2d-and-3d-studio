class_name StgEdges
extends StgStones
## The edges of a StgGround and what stands there: the lip under the feet, rims, plants, bones and chains, planks, ladders, spikes. See StgGround.

var _tops: Array[Vector2i] = []        # every px a foot can stand on
var _taken: Array[Rect2i] = []         # where a motif is
var harm: int = 2                      # number of the ramp of what kills


# --- edges ------------------------------------------------------------------------------------------------------------------

## Goes round the outline: what looks up gets the lip, what looks to the side a rim, what looks down things that hang.
func _outside() -> void:
	for line in map.outline():
		var n := line.size()
		for i in n:
			line[i] -= map.position
		var first := 0
		while first < n and line[(first + 1) % n].x > line[first].x and line[first].x > line[first - 1].x:
			first += 1                                     # not in the middle of a hill
		var way := PackedVector2Array()
		for k in n:
			var i := (first + k) % n
			var a := line[i]
			var b := line[(i + 1) % n]
			if b.x > a.x:
				if way.is_empty():
					way.append(line[i - 1])
					way.append(a)
				way.append(b)
				if line[(i + 2) % n].x <= b.x:
					way.append(line[(i + 2) % n])
					_top(way)
					way.clear()
			elif b.x < a.x:
				_bottom(b, a)
			else:
				_side(int(a.x), int(minf(a.y, b.y)), int(maxf(a.y, b.y)), b.y > a.y)


## The lip along a way: its first and last point are its neighbours, to know whether a wall stands there or the ground ends.
func _top(way: PackedVector2Array) -> void:
	var e: Dictionary = about.edge
	var x0 := int(way[1].x)
	var x1 := int(way[-2].x)
	var ys := PackedInt32Array()
	for i in range(1, way.size() - 2):
		for x in range(int(way[i].x), int(way[i + 1].x)):
			ys.append(map.floor_at(x + int(map.position.x), int(minf(way[i].y, way[i + 1].y)) + int(map.position.y)) - int(map.position.y))
	if ys.is_empty() or ys[0] <= 0:
		return
	var over_left := way[0].y > way[1].y and x0 > 0
	var over_right := way[-1].y > way[-2].y and x1 < _w
	for c in ys.size():
		_tops.append(Vector2i(x0 + c, ys[c]))
	_lip(x0, ys, e, int(over_left) * int(e.get("over", 1)), int(over_right) * int(e.get("over", 1)))
	_stand_on(about.top, x0, ys, true)


## One slab of a lip and what time has done to it: "worn": how much, 0 to 1. {"long", "shade", "sunk": px, "less": px it is thinner, "from", "to", "deep": a piece is off}
func _slab(e: Dictionary) -> Dictionary:
	var worn := float(e.get("worn", 0.0))
	var s := {"long": _dice.randi_range(e.slab[0], e.slab[1]), "shade": -int(_dice.randf() < 0.3), "sunk": int(_dice.randf() < worn * 0.8), "less": _dice.randi_range(0, 2) if _dice.randf() < worn else 0, "from": 0, "to": 0, "deep": 0}
	if _dice.randf() < worn:
		var wide := _dice.randi_range(3, 9)
		s.from = [1, s.long - wide, _dice.randi_range(1, s.long - wide)][_dice.randi() % 3]
		s.to = s.from + wide
		s.deep = _dice.randi_range(2, 4)
	return s


func _lip(x0: int, ys: PackedInt32Array, e: Dictionary, over_left: int, over_right: int) -> void:
	var rows: Array = e.rows.map(func(t: Variant) -> int: return _brush._tone(t).x)
	var n := ys.size()
	var slabs := e.has("slab")
	var slab := _slab(e) if slabs else {"long": n + 99, "shade": 0, "sunk": 0, "less": 0, "from": 0, "to": 0, "deep": 0}
	var since := 0
	var worn := float(e.get("worn", 0.0))
	var tongues := PackedInt32Array()
	var wave: float = e.get("wave", 6)
	for x in range(x0 - over_left - 1, x0 + n + over_right + 1):
		var long := (_noise.get_noise_2d(x / wave, 7.0) * 0.6 + _noise.get_noise_2d(x / wave / 3.1, 17.0) * 0.8) * 1.7
		tongues.append(maxi(int((long + (0.6 if x < x0 or x >= x0 + n else 0.0)) * float(e.get("drip", 0))), 0))
	for c in range(-over_left, n + over_right):
		var x := x0 + c
		var y := ys[clampi(c, 0, n - 1)]
		if x < 0 or x >= _w:
			continue
		var tongue := tongues[c + over_left + 1]
		var last: int = rows.size() + tongue - 1 - slab.less
		var patch := int(_noise.get_noise_2d(x / wave / 2.3, 31.0) < -0.25) if not slabs else 0
		var edge: bool = since == 0 or since == slab.long - 2
		if since >= slab.long - 1 and c < n - 6:             # a joint, and the next slab
			for v in rows.size():
				_put(x, y + v, 1 if v > 0 else 2)
			since = 0
			slab = _slab(e)
			continue
		since += 1
		var off: int = maxi(slab.sunk, slab.deep - mini(int(since == slab.from) + int(since == slab.to - 1) + (x * 7 >> 2 & 1), 2) if since >= slab.from and since < slab.to else 0)
		var bare := worn > 0.0 and _noise.get_noise_2d(x / 13.0, ys[0] * 3.1 + 60.0) > 0.75 - worn          # its gold is gone
		for v in last + 1:
			var tone: int = rows[v] if v < rows.size() - 1 else rows[-1] if v == last else rows[-2]
			if v < 2 and (edge or slab.shade < 0) and slabs and tone & 15 > 2 or (patch > 0 and v > 0 and v < last):
				tone = _shift(tone, -1)
			if v < off:
				_put(x, y + v, StgInk.EMPTY)
				continue
			if slab.deep > 0 and off == slab.deep and v < off + 2:         # broken stone
				tone = 5 if v == off else 3
			elif bare and v > 1 and tone > 15:
				tone = 3 if tone & 15 > 4 else 2
			elif worn > 0.0 and v == 0 and _noise.get_noise_2d(x / 5.0, ys[0] * 1.7 + 33.0) > 0.45:
				tone = _shift(tone, -2)
			var left_side := int(v > rows.size() - 2 and v < last and tongues[c + over_left] <= v - rows.size() + 1)      # tongues are round
			var right_side := int(v > rows.size() - 2 and v < last and tongues[c + over_left + 2] <= v - rows.size() + 1)
			_put(x, y + v, _shift(tone, left_side - right_side), _shift(tone, right_side - left_side))
		if e.has("fuzz") and c >= 0 and c < n and map.kind(x / map.tile, (y - 1) / map.tile) != ActMap.SPIKES:
			for v in int((_noise.get_noise_2d(x / 2.3, 51.0) + 0.45) * float(e.fuzz)):
				_put(x, y - 1 - v, _shift(rows[0], -v))
		if c >= 0 and c < n and last > 0:                    # its shadow on the stones
			for v in range(last + 1, last + 3):
				if y + v < _h and _ink.left[(y + v) * _w + x] != StgInk.EMPTY and _ink.left[(y + v) * _w + x] < 16:
					_dot(x, y + v, _ink.left[(y + v) * _w + x] - 2 + (v - last) / 2)


## A rim on the side of the light, broken; rough ground loses a px or two here and there.
func _side(x: int, y0: int, y1: int, right: bool) -> void:
	var at := x - 1 if right else x
	var inward := -1 if right else 1
	if x <= 0 or x >= _w:
		return
	var rough := int(about.get("rough", 0))
	for y in range(y0, y1):
		var bite := 0
		if rough > 0 and y > y0 + about.edge.rows.size():
			bite = clampi(int(_noise.get_noise_2d(x * 3.1, y / 5.0) * (rough + 1.4)), 0, rough)
			for i in bite:
				_put(at + inward * i, y, StgInk.EMPTY)
		var px := at + inward * bite
		var t := _ink.left[y * _w + px]
		if t < 16 and _noise.get_noise_2d(x * 1.7 + 40.0, y / 9.0) > -0.35:
			var hi := clampi(maxi(t, 2) + 2, 0, 6)
			_put(px, y, maxi(t - 1, 1) if right else hi, hi if right else maxi(t - 1, 1))


func _bottom(a: Vector2, b: Vector2) -> void:
	var y := int(a.y) - 1
	if y >= _h - 1:
		return
	var rough := int(about.get("rough", 0))
	for x in range(int(a.x), int(b.x)):
		var bite := clampi(int(_noise.get_noise_2d(x / 6.0, y * 2.3) * (rough + 1.4)), 0, rough)
		for i in bite:
			_put(x, y - i, StgInk.EMPTY)
		if _ink.left[(y - bite) * _w + x] < 16:
			_put(x, y - bite, 1 if _noise.get_noise_2d(x / 11.0, y * 1.3) > 0.1 else 2)
	var ys := PackedInt32Array()
	ys.resize(int(b.x - a.x))
	ys.fill(y + 1)
	_stand_on(about.under, int(a.x), ys, false)


# --- motifs: strokes in the deep, on the ground, under ceilings ----------------------------------------------------------------

func _motif(m: Dictionary, x: int, y: int) -> void:
	_brush.paint([{"do": m.strokes, "at": [x, y], "flip": _dice.randf() < 0.5}])


## Is there room for it, in the air and beside the others?
func _fits(r: Rect2i) -> bool:
	for y in range(r.position.y, r.end.y + 7, 8):
		for x in range(r.position.x, r.end.x + 7, 8):
			var at := Vector2i(mini(x, r.end.x - 1), mini(y, r.end.y - 1)) / map.tile
			if map.kind(at.x, at.y) not in [ActMap.AIR, ActMap.ONE_WAY]:
				return false
	return not _taken.any(func(o: Rect2i) -> bool: return o.intersects(r))


func _stand_on(motifs: Array, x0: int, ys: PackedInt32Array, up: bool) -> void:
	for m: Dictionary in motifs:
		var every: float = m.every
		var half: int = m.size[0] / 2
		var x := _dice.randf_range(0.2, 1.2) * every
		while x < ys.size() - half:
			var i := int(x)
			if i >= half and (m.get("slope", false) or ys[i - half] == ys[mini(i + half, ys.size() - 1)]):
				var r := Rect2i(x0 + i - half, ys[i] - m.size[1] if up else ys[i], half * 2, m.size[1])
				if (m.get("slope", false) and not _on_spikes(r)) or _fits(r):
					_motif(m, x0 + i, ys[i])
					if not m.get("slope", false):
						_taken.append(r)
			x += _dice.randf_range(0.5, 1.5) * every


## Nothing grows where one dies.
func _on_spikes(r: Rect2i) -> bool:
	return ActMap.SPIKES in range(r.position.x / map.tile, (r.end.x - 1) / map.tile + 1).map(func(x: int) -> int: return map.kind(x, (r.end.y - 1) / map.tile))


func _inside() -> void:
	for m: Dictionary in about.inside:
		var every: float = m.every
		var size := Vector2(m.size[0], m.size[1])
		for k in ceili(_h / every * 1.6):
			for i in ceili(_w / every):
				var c := Vector2((i + _dice.randf()) * every, (k + _dice.randf()) * every / 1.6).round()
				var r := Rect2(c - size * 0.5, size)
				if _dice.randf() < float(m.get("chance", 0.8)) and _all_ground(r) and not _taken.any(func(o: Rect2i) -> bool: return o.intersects(Rect2i(r).grow(8))):
					_taken.append(Rect2i(r))
					_motif(m, int(c.x), int(c.y))


func _all_ground(r: Rect2) -> bool:
	if not Rect2(0, 0, _w, _h).encloses(r):
		return false
	for y in range(int(r.position.y), int(r.end.y) + 4, 4):
		for x in range(int(r.position.x), int(r.end.x) + 4, 4):
			if depth(x, y) < float(about.edge.rows.size()) + 5.0:
				return false
	return true


# --- what stands in the map ----------------------------------------------------------------------------------------------------

func _things() -> void:
	var t := map.tile
	for y in map.rows:
		var x := 0
		while x < map.cols:
			var from := x
			var k := map.kind(x, y)
			if k == ActMap.ONE_WAY or k >= ActMap.STAIR:
				while x < map.cols and (map.kind(x, y) == k if k == ActMap.ONE_WAY else x == from):
					x += 1
				_plank(from * t, x * t, y * t, k)
				continue
			match k:
				ActMap.LADDER: _ladder(x * t, y * t, map.kind(x, y - 1) != ActMap.LADDER)
				ActMap.SPIKES, ActMap.SPIKES_DOWN: _spikes(x * t, y * t, k == ActMap.SPIKES)
				ActMap.WEAK: _weak(x * t, y * t)
			x += 1


func _plank(x0: int, x1: int, y: int, k: int) -> void:
	var tones: Array = about.plank.map(func(v: Variant) -> int: return _brush._tone(v).x)
	var ys := PackedInt32Array()
	for x in range(x0, x1):
		ys.append(y if k == ActMap.ONE_WAY else map.floor_at(x + int(map.position.x), y + int(map.position.y)) - int(map.position.y))
	var joint := _dice.randi_range(14, 34)
	for c in ys.size():
		joint -= 1
		if k != ActMap.ONE_WAY:
			_tread(x0 + c, c, ys, tones)
			continue
		for v in tones.size():
			_put(x0 + c, ys[c] + v, tones[v] if joint != 0 or v == 0 else _shift(tones[v], -2))
		if joint == 0:
			joint = _dice.randi_range(14, 34)
	if k == ActMap.ONE_WAY:
		for side: int in [0, 1]:                       # what carries it
			var x := x0 + 3 if side == 0 else x1 - 4
			var dir := 1 - side * 2
			for i in 8:
				_put(x + dir * i, y + tones.size() + 7 - i, tones[-2])
				_put(x + dir * i, y + tones.size() + 8 - i, tones[-1])
				_put(x - dir, y + tones.size() + i, tones[-3], tones[-2])
				_put(x, y + tones.size() + i, tones[-2], tones[-1])


## One px across a stair: treads one can stand on, as deep as a foot needs, with a lit edge and a shadow under it, on a beam that goes along.
func _tread(x: int, c: int, ys: PackedInt32Array, tones: Array) -> void:
	var gentle := absi(ys[-1] - ys[0]) < ys.size() * 3 / 4
	var deep := 8 if gentle else 4
	var up := 1 if ys[-1] < ys[0] else -1
	var y := ys[c / deep * deep + deep / 2]
	var nose := c % deep == (0 if up > 0 else deep - 1)          # where the next lower step begins
	for v in 4:
		_put(x, y + v, tones[0] if v == 0 else _shift(tones[1], int(nose)) if v == 1 else tones[2] if v == 2 and not nose else 2)
	for v in range(4, 11):
		if y + v < ys[c] + 10:
			_put(x, y + v, [tones[3], tones[2], tones[3], tones[-1]][clampi(ys[c] + 9 - y - v, 0, 3)] if ys[c] + 9 - y - v < 4 else 2 if ys[c] + 9 - y - v > 4 else 1)


func _ladder(x: int, y: int, top: bool) -> void:
	var tones: Array = about.plank.map(func(v: Variant) -> int: return _brush._tone(v).x)
	for i in map.tile:
		for side: int in [3, map.tile - 5]:
			_put(x + side, y + i, tones[0], tones[2])
			_put(x + side + 1, y + i, tones[2], tones[0])
	for rung in range(2 + _dice.randi() % 2, map.tile, 5):
		var tilt := _dice.randi() % 7 == 0
		for i in range(5, map.tile - 5):
			_put(x + i, y + rung + int(tilt and i > map.tile / 2), tones[1])
			_put(x + i, y + rung + 1 + int(tilt and i > map.tile / 2), tones[3])
	if top:
		for i in map.tile:
			_put(x + i, y, tones[0])
			_put(x + i, y + 1, tones[2])


## What kills: stakes of iron with white points and old blood on them, a dark line round each, in colours no wall and no plant has.
func _spikes(x: int, y: int, up: bool) -> void:
	var t := map.tile
	var foot := y + t - 1 if up else y
	var way := -1 if up else 1
	var n := t / 8
	for i in n:
		var middle := x + (i * 2 + 1) * t / (2 * n)
		var tall := t - 1 - (_dice.randi_range(0, 1) if (x / t * n + i) % 2 == 0 else _dice.randi_range(3, 5)) * t / 16
		var red := _dice.randf_range(0.5, 0.8)
		for v in tall:                                     # from its point to its foot
			var wide := 1 + int(v * (t / n - 2.0) / tall)
			var a := middle - wide / 2
			var at := foot + way * (tall - v)
			for d in range(-1, wide + 1):
				var lit := 8 if v < tall * 0.45 else 7
				var dim := 5
				if v > tall * red + (d + i * 3) % 3:
					lit = 4
					dim = 2
				if d < 0 or d == wide:
					_put(a + d, at, harm * 16)
				else:
					_put(a + d, at, harm * 16 + (lit if d * 2 < wide else dim), harm * 16 + (lit if d * 2 >= wide - 1 else dim))
	for i in t:                                            # the plate they stand on
		_put(x + i, foot, harm * 16)
		_put(x + i, foot + way, harm * 16 + (3 if i % 8 in [3, 4] else 1))


## A wall that can break shows it: stones out of their places, and a crack from top to bottom.
func _weak(x: int, y: int) -> void:
	var t := map.tile
	for i in t * t:
		var at := (y + i / t) * _w + x + i % t
		if _ink.left[at] in [2, 3, 4]:
			_dot(x + i % t, y + i / t, _ink.left[at] + 1)
	for turn: int in [1, -1]:
		var p := Vector2(x + t / 2 - turn * t / 5, y)
		for i in t:
			p += Vector2((turn if (i / 3) % 2 == 0 else -turn * 0.6) * _dice.randf_range(0.6, 1.3), 1)
			var wide := 1 + int(turn > 0 and i % 5 < 3)
			_dot(clampi(int(p.x), x, x + t - 2), y + i, 0, wide)
			_dot(clampi(int(p.x) + wide, x, x + t - 1), y + i, 4 if i % 4 else 3)
