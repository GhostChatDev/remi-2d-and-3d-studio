class_name StgThings
extends RefCounted
## What StgWords can put into a place, as strokes: a wall of stone, rock, iron or wood, the sky behind it, and things. Far is light, near is dark.
## A thing of your own: a function `_name(x, big, thing)` that returns strokes standing on _foot, under _roof; its name in PAINTED, in ON and in ROOM.

const PAINTED: Array[String] = ["window", "column", "shelf", "statue", "niche", "arch", "beam", "pipe", "gear", "furnace", "spire", "crystal", "tree", "banner"]
const HANGS: Array[String] = ["chandelier", "chain", "vine", "bell"]
const LAMPS: Array[String] = ["torch", "candle", "lantern", "fire"]
const ON: Dictionary = {               # on which layer: the far wall or before it
	"wall": ["pipe", "window", "arch", "shelf", "banner", "niche", "beam"], "middle": ["furnace", "statue", "column", "gear", "crystal", "spire", "tree"]}
const BUILT: Array[String] = ["column", "shelf", "beam"]       # in line from one end to the other, as a builder sets them; others in the middle of their share
const STILL: Array[String] = ["window", "banner"]      # these too are never crooked
## [half its width, how high above the ground it begins, how much air it needs]: so that nothing stands before another thing if there is room beside it
const ROOM: Dictionary = {"window": [33, 44, 96], "arch": [52, 0, 100], "shelf": [32, 0, 64], "niche": [18, 34, 64], "pipe": [0, 60, 80], "beam": [0, 0, 60], "furnace": [50, 0, 104], "statue": [19, 0, 126],
	"column": [19, 60, 60], "banner": [17, 60, 90], "gear": [38, 60, 110], "crystal": [22, 0, 40], "spire": [9, 0, 60], "tree": [12, 0, 110],
	"chandelier": [20, 80, 120], "chain": [3, 80, 60], "vine": [3, 60, 60], "bell": [10, 80, 90], "torch": [5, 0, 60], "candle": [3, 0, 40], "lantern": [7, 80, 90], "fire": [12, 0, 60]}
const DEPTH: Dictionary = {"far": 0.2, "moon": 0.25, "fog": 0.4, "wall": 0.5, "middle": 0.62, "hang": 1.0, "near": 1.35}
const CHANDELIER: Array = [[[[-1, -16], [0, -16], [-15, 0], [-17, 0]], 2], [[[0, -16], [1, -16], [17, 0], [15, 0]], 2], [[[-18, 0], [18, 0], [15, 4], [-15, 4]], 2], [[[-18, 0], [18, 0], [18, 1], [-18, 1]], 5],
	[[[-16, -5], [-14, -5], [-14, 0], [-16, 0]], 7], [[[-6, -5], [-4, -5], [-4, 0], [-6, 0]], 7], [[[4, -5], [6, -5], [6, 0], [4, 0]], 7], [[[14, -5], [16, -5], [16, 0], [14, 0]], 7],
	[[[-15, -9], [-13.6, -6], [-16.4, -6]], "fire 5"], [[[-5, -9], [-3.6, -6], [-6.4, -6]], "fire 5"], [[[5, -9], [6.4, -6], [3.6, -6]], "fire 5"], [[[15, -9], [16.4, -6], [13.6, -6]], "fire 5"]]

var size: Vector2i
var floor_y: int
var wall: String
var things: Dictionary
var map: ActMap                        # may be null
var by_day: float = 1.0                # how far lamps reach: less in a light place
var dice := RandomNumberGenerator.new()
var storeys: Array[Dictionary] = []    # see StgFloors
var level: bool = false                # there are more than one: near and far go up and down together
var _foot: float                       # where things stand on the layer that is painted, and where the ceiling is
var _roof: float
var _wide: int                         # how wide and high the layer is
var _high: int
var _depth: float
var _candles: Array = []               # the light of the chandeliers
var _here: Dictionary                  # the storey that is painted
var _taken: Array[Vector4] = []        # what stands already: px of its layer, half its width, number of the storey (100 more: it hangs), depth


## Before anything is painted.
func build() -> void:
	if map != null:
		storeys = StgFloors.of(map)
	if storeys.is_empty():
		storeys = [StgFloors.plain(size.x, floor_y)]
	level = storeys.size() > 1 and size.y > 270
	if not level:                                          # one hall: the lowest floor is that of the whole wall
		storeys = [storeys[0]]
	floor_y = storeys[0].floor if map != null else floor_y


func _home() -> Dictionary:
	return storeys.filter(func(s: Dictionary) -> bool: return s.home)[0] if level else storeys[0]


func light() -> Dictionary:
	var home := size.x / 2 - 240
	var x := dice.randi_range(180, 330)
	var y := 74.0
	if things.has("window") and things.window.n > 0:        # it is seen in a window
		var by := 480.0 / float(things.window.n)
		while x < 480 - by and absf(fposmod(x + home * DEPTH.wall - by * 0.5, by)) > 1.0:
			x += 1
		y = 96.0
	if level:                                              # where the hero starts
		y = maxf(_home().floor - 120.0, StgFloors.head(_home(), (_home().from + _home().to) / 2) + 30.0)
		home = clampi((_home().from + _home().to) / 2 - 240, 0, size.x - 480)
	return {"pivot": [home + x, y - 400.0], "long": 400.0, "turn": 16.0, "depth": DEPTH.moon, "home": home, "rings": [80, 125, 260, 9999], "cell": [8, 6],
		"rays": [[-48, 4], [-24, 5], [6, 4], [31, 6], [52, 3]], "ray": [40, 330]}


func layers() -> Array:
	var out: Array = [_layer("far", _far(), {"takes": []})]
	for name: String in ["moon", "sun"]:
		if things.has(name):
			var r: float = 24.0 * float(things[name].big)
			var spots: Array = [{"ball": [0, 0, r + 1], "tone": 8}, {"ball": [0, 0, r], "tone": 9}]
			if name == "moon":
				spots.append_array([{"ball": [-r * 0.3, -r * 0.2, r * 0.26], "tone": 8}, {"ball": [r * 0.35, r * 0.3, r * 0.2], "tone": 8}, {"ball": [r * 0.2, -r * 0.5, r * 0.12], "tone": 8}, {"ball": [-r * 0.2, r * 0.55, r * 0.14], "tone": 8}])
			out.append({"name": name, "depth": DEPTH.moon, "light": [-40, -40, 80, 80], "strokes": dyed(spots, things[name].flame)})
			break
	out.append(_layer("wall", _wall() + _all("wall"), {"top": 6, "still": true}))
	if things.has("fog"):
		out.append({"name": "fog", "depth": DEPTH.fog, "takes": ["ray"], "drift": 0.08, "wide": 960, "strokes": dyed(_fog(), things.fog.flame)})
	out.append(_layer("middle", _all("middle"), {"top": 5, "low": -1, "still": true}))
	var hangs := _hangs()
	if not hangs.is_empty():
		out.append({"name": "hang", "depth": DEPTH.hang, "top": 6, "still": true, "hang": hangs})
	if things.has("flooded"):
		out.append({"name": "lake", "water": [floor_y - 16, 18], "squeeze": 3.2, "glitter": things.flooded.flame if things.flooded.flame != "fire" else "main"})
	if things.has("dust"):
		out.append({"name": "dust", "dust": size.x * size.y / 900, "to": floor_y})
	out.append({"name": "heroes", "actors": true})
	out.append(_layer("near", _near(), {"takes": []}))
	return out


func _layer(name: String, strokes: Array, more: Dictionary = {}) -> Dictionary:
	return {"name": name, "depth": DEPTH[name], "strokes": strokes}.merged(more)


## The same strokes in another colour, each step as light as before. For "a golden statue".
static func dyed(strokes: Array, flame: String) -> Array:
	if flame == "fire":
		return strokes
	var other := func(tone: Variant) -> Variant:
		if tone is String:
			return tone
		return "%s %d" % [flame, clampi(roundi(float(tone) * 0.72 - 0.3), 0, 5)] if tone > 1 else tone
	var both := func(tone: Variant) -> Variant: return tone.map(other) if tone is Array else other.call(tone)
	return strokes.map(func(stroke: Dictionary) -> Dictionary:
		var out := stroke.duplicate(true)
		for word: String in ["tone", "tones", "on"]:
			if out.has(word):
				out[word] = both.call(out[word])
		for word: String in ["ribs", "rows"]:
			if out.has(word):
				out[word] = out[word].map(func(row: Array) -> Array: return row.slice(0, 2) + row.slice(2).map(other))
		if out.has("do"):
			out["do"] = dyed(out["do"], flame)
		return out)


## The measures of a layer that moves slower than the heroes: the floor of the first picture is where theirs is.
func _measure(depth: float, storey: Dictionary = storeys[0]) -> void:
	_depth = depth
	_here = storey
	_wide = ceili(480 + (size.x - 480) * depth)
	_high = size.y if level else ceili(270 + (size.y - 270) * depth)
	_foot = float(storey.floor) if level else floor_y - (size.y - 270) * (1.0 - depth)
	_roof = 0.0


## px of a layer <-> px of the map, as one sees them when the camera stands before them.
func _in_map(x: float) -> float:
	if x <= 240.0 or _wide <= 480:
		return x
	return size.x - (_wide - x) if x >= _wide - 240.0 else (x - 240.0 * (1.0 - _depth)) / _depth


func _on_layer(x: float) -> float:
	return x - clampf(x - 240.0, 0.0, size.x - 480.0) * (1.0 - _depth)


## Every painted thing of a layer, on every storey: so many in a picture of 480 px, never quite evenly.
func _all(layer: String) -> Array:
	var out: Array = []
	for k in storeys.size():
		_measure(DEPTH[layer], storeys[k])
		for name: String in ON[layer]:
			if things.has(name) and things[name].n > 0:
				for x in _places(name, k):
					_roof = StgFloors.head(_here, _in_map(x), ROOM[name][0]) - 6.0 if level else 0.0
					var t: Dictionary = things[name]
					var strokes: Array = call("_" + name, x, t.big * (1.0 if name in BUILT + STILL else dice.randf_range(0.85, 1.15)), t)
					out.append_array(strokes if name in ["furnace", "crystal", "banner"] else dyed(strokes, t.flame))
	return out


## Where things of a kind stand on a storey, px of the layer: evenly, but beside what is there already, where the ground does not hide them and the ceiling is
## high enough. What finds no such place is left out, but for the first and for what was asked for.
func _places(name: String, storey: int) -> Array[float]:
	var out: Array[float] = []
	var half: float = ROOM[name][0] * lerpf(1.0, things[name].big, 0.8)
	var from := _on_layer(_here.from)
	var wide := _on_layer(_here.to) - from
	var n := maxi(roundi(wide * things[name].n / 480.0), 1)
	var by := wide / n
	var shift := 0.0 if name in BUILT and n > 1 else 0.5
	var row := storey + (100 if name in HANGS or name == "lantern" else 0)          # what hangs is over what stands
	for i in n + int(shift < 0.5):
		var wish := from + (i + shift + (0.0 if name in BUILT + STILL else dice.randf_range(-0.22, 0.22))) * by
		var best := INF
		var x := wish
		for step in 23:
			var at := wish + (step + 1) / 2 * (1 if step % 2 == 0 else -1) * by / 24.0
			var world := _in_map(at)
			if world < _here.from or world > _here.to or (level and (world < _here.from + half or world > _here.to - half)):
				continue
			var bad := absf(at - wish) * 0.1 + maxf(_foot_there(world) - ROOM[name][1], 0.0) * (0.0 if name in LAMPS else 1.2) + maxf(ROOM[name][2] - _air(world, half), 0.0) * 4.0
			if name in LAMPS or name in HANGS:
				bad += 40.0 * _planks(world, half, not name in HANGS and name != "lantern") + (60.0 if world < _here.from + half + 8 or world > _here.to - half - 8 else 0.0)      # nor in the wall
				for other in out:                                    # two flames side by side light one corner and leave the rest dark
					bad += maxf(by * 0.6 - absf(at - other), 0.0)
			var camera := clampf(world - 240.0, 0.0, maxf(size.x - 480.0, 0.0))         # as one sees them who stands before this one
			for o in _taken:
				if int(o.z) % 100 == storey and half > 0.0 and o.y > 0.0:
					bad += maxf(half + o.y + 3.0 - absf(at - camera * _depth - o.x + camera * o.w), 0.0) * (2.0 if int(o.z) == row else 0.6)
			if bad < best:
				best = bad
				x = at
		if best < half * 1.6 + 12.0 or ((out.is_empty() or things[name].get("said", false) or name in LAMPS or name in HANGS) and best < INF):
			out.append(roundf(x))
			_taken.append(Vector4(x, half, row, _depth))
	return out


## px the ground there is higher than the floor, and px of air over the floor.
func _foot_there(x: float) -> float:
	return float(int(_here.floor) - StgFloors.ground(_here, x))


## How many columns there have a plank, a ladder, a hanging stair or spikes: a chain would go through it, a flame would burn under it, a torch stand in them.
func _planks(x: float, half: float, stands: bool) -> int:
	var found := 0
	var kinds := [ActMap.ONE_WAY, ActMap.LADDER] + ([ActMap.SPIKES] if stands else [])
	for col in range(int(x - half) / map.tile, int(x + half) / map.tile + 1) if map != null else []:
		var from := StgFloors.head(_here, x) / map.tile
		found += int(range(from, StgFloors.ground(_here, x) / map.tile).any(func(row: int) -> bool: return map.kind(col, row) in kinds or map.kind(col, row) >= ActMap.STAIR))
	return found


func _air(x: float, half: float) -> float:
	return float(int(_here.floor) - StgFloors.head(_here, x, half)) if level else 300.0


# --- behind everything ---------------------------------------------------------------------------------------------------------

func _far() -> Array:
	_measure(DEPTH.far)
	var out: Array = [{"rect": [0, 0, _wide, _high], "tone": 6}]
	for band in 3:
		var line: Array = [[-10, _high], [-10, _foot * (0.3 + band * 0.2)]]
		for i in _wide / 70 + 2:
			line.append([i * 70 + dice.randf_range(-12, 12), _foot * (0.28 + band * 0.22) + dice.randf_range(-9, 9)])
		out.append({"shape": line + [[_wide + 10, _high]], "soft": true, "tone": [7, 7, 8][band]} if band > 0 else {"shape": line + [[_wide + 10, _high]], "soft": true, "tone": 7})
	for row in 2:                          # hills, or a town far away
		var line: Array = [[-10, _high], [-10, _foot]]
		var x := -10.0
		while x < _wide + 10:
			var step := dice.randf_range(12, 34)
			var up := _foot - (52 if row == 0 else 26) - absf(dice.randfn(0.0, 16.0))
			if wall in ["open", "rock"]:
				line.append([x, up])
			else:
				line.append_array([[x, up], [x + step * 0.7, up], [x + step * 0.7, up + 8]] if dice.randf() < 0.75 else [[x, up + 8], [x + 4, up - 22], [x + 8, up + 8]])
			x += step
		out.append({"shape": line + [[_wide + 10, _foot], [_wide + 10, _high]], "soft": wall in ["open", "rock"], "tone": 6 - row})
	return out


## Thin banks one over the other: one sees the feet of things between them.
func _fog() -> Array:
	var out: Array = []
	for i in 22:
		var x := i * 960.0 / 22 + dice.randf_range(-14, 14)
		var y: float = floor_y - [4.0, 24.0, 12.0, 33.0][i % 4] + dice.randf_range(-3, 3)
		var r: float = dice.randf_range(46, 96) * [1.2, 0.8, 1.0, 0.6][i % 4]
		var h: float = [5.0, 3.0, 4.0, 2.4][i % 4]
		var bank := func(k: float, up: float) -> Array:
			return [[x - r * k, y + up], [x - r * 0.55 * k, y - h * 0.8 * k + up], [x - r * 0.1, y - h * k + up], [x + r * 0.5 * k, y - h * 0.6 * k + up], [x + r * k, y + 1 + up], [x + r * 0.4 * k, y + h * 0.5 * k + up], [x - r * 0.5 * k, y + h * 0.4 * k + up]]
		out.append_array([{"shape": bank.call(1.0, 0.0), "soft": true, "tone": 6}, {"shape": bank.call(0.66, -h * 0.35), "soft": true, "tone": 7}])
	return out


# --- the far wall -----------------------------------------------------------------------------------------------------------------

func _wall() -> Array:
	_measure(DEPTH.wall)
	var inside := storeys.filter(func(s: Dictionary) -> bool: return level)       # more than one storey: each has its own mouldings and holes
	var out: Array = []
	match wall:
		"stone":
			out = [{"rect": [0, 0, _wide, _high], "tone": 3}, {"joints": [0, 0, _wide, _high], "brick": [22, 11], "tone": 2, "seed": 2}, {"joints": [6, 60, _wide, int(_foot) - 90], "brick": [26, 13], "tone": 4, "seed": 5}]
			for s: Dictionary in inside:
				var at := (_on_layer(s.from) + _on_layer(s.to)) * 0.5
				var half := (_on_layer(s.to) - _on_layer(s.from)) * 0.5 + 40
				var top := StgFloors.head(s, (s.from + s.to) / 2)
				out.append_array([{"rect": [at - half, top - 40, half * 2, 48], "tone": 2}, {"mould": [at, top + 8, half], "rows": [[1, 0, 5], [2, 0, 4], [1, 0, 1]]}, {"mould": [at, s.floor - 22, half], "rows": [[1, 0, 5], [3, 0, 3], [1, 0, 1], [40, 0, 2]]}])
			if inside.is_empty():
				out.append_array([{"shape": [[0, 0], [_wide, 0], [_wide, 34], [0, 34]], "tone": 2}, {"mould": [_wide / 2, 34, _wide], "rows": [[1, 0, 5], [2, 0, 4], [3, 0, 3], [1, 0, 1]]},
					{"do": [{"arch": [30, 24, 34, 34], "ribs": [[0, 2, 4, 3], [2, 5, 3]], "hole": 1}], "times": _wide / 60 + 1, "by": [60, 0]}, {"mould": [_wide / 2, _foot - 22, _wide], "rows": [[1, 0, 5], [3, 0, 3], [1, 0, 1], [40, 0, 2]]}])
		"rock":
			out = [{"rect": [0, 0, _wide, _high], "tone": 3}]
			for i in _wide * _high / 1500:
				var c := Vector2(dice.randf() * _wide, dice.randf() * _high)
				var r := dice.randf_range(9, 30)
				var p: Array = []
				for k in 7:
					p.append([c.x + cos(k * TAU / 7) * r * dice.randf_range(0.7, 1.2), c.y + sin(k * TAU / 7) * r * dice.randf_range(0.5, 0.9)])
				out.append_array([{"shape": p, "tone": 5 if i % 3 == 0 else 4}, {"do": [{"shape": p, "tone": [3, 4, 2, 3][i % 4]}], "at": [1.2, 1.6]}])
			for one: Dictionary in inside if level else [{"floor": _foot, "from": 0, "to": size.x}]:
				var air := 170.0 if not level else minf(170.0, one.floor - StgFloors.head(one, (one.from + one.to) / 2) - 12.0)
				for i in ceili((_on_layer(one.to) - _on_layer(one.from)) / 480.0 - 0.1) if air > 80.0 else 0:     # it is open somewhere
					out.append_array(_opening(_on_layer(one.from) + i * 480 + dice.randf_range(170, 320), one.floor - air * 0.65, air / 170.0))
		"iron":
			out = [{"rect": [0, 0, _wide, _high], "tone": 3}]
			for y in range(int(_foot) % 54 - 54, _high, 54):
				for x in range(-20 - y / 54 % 2 * 30, _wide, 76):
					out.append_array([{"rect": [x, y, 74, 52], "tone": 4 if dice.randf() < 0.6 else 3}, {"rect": [x, y, 74, 1], "tone": 5}, {"rect": [x, y + 51, 74, 1], "tone": 2}, {"rect": [x + 73, y, 1, 52], "tone": [2, 5]}])
					out.append({"do": [{"rect": [x + 4, y + 4, 2, 2], "tone": 5}, {"rect": [x + 4, y + 46, 2, 2], "tone": 5}], "times": 5, "by": [16, 0]})
					if dice.randf() < 0.25:
						out.append({"do": [{"rect": [x + 18, y + 16, 38, 2], "tone": 1}, {"rect": [x + 18, y + 18, 38, 1], "tone": 5}], "times": 4, "by": [0, 5]})
		"wood":
			out = [{"rect": [0, 0, _wide, _high], "tone": 4}]
			for x in range(0, _wide, 13):
				out.append_array([{"rect": [x, 0, 1, _high], "tone": 2}, {"rect": [x + 1, 0, 1, _high], "tone": [5, 4]}, {"rect": [x + 4 + x % 5, dice.randi_range(0, _high), 1, 40], "tone": 3}, {"rect": [x + 1, dice.randi_range(0, _high), 12, 1], "tone": 2}])
		"open":
			for i in ceili(_wide / 240.0):
				if dice.randf() < 0.7:
					out.append_array(_rest(i * 240 + dice.randf_range(30, 160)))
			out.append({"leaves": [_wide / 2, _foot + 4, _wide / 2 + 10, 16], "n": _wide / 5, "size": [5, 11], "thin": 0.7, "tones": [4, 4, 5], "seed": 3})
	return out


func _opening(x: float, y: float, k: float) -> Array:
	var out: Array = [{"shape": _hole(x, y, 62 * k, 56 * k), "tone": 3}, {"shape": _hole(x, y, 57 * k, 51 * k), "tone": 5}, {"cut": _hole(x + 2, y + 3, 53 * k, 47 * k)}]
	for i in 5:                            # teeth in it
		var at := x + (i * 19 - 40 + dice.randf_range(-4, 4)) * k
		var up := y - 48 * k + absf(at - x) * 0.55
		var down := up + dice.randf_range(12, 34) * k
		out.append_array([{"shape": [[at - 5, up - 6], [at + 6, up - 6], [at + 1, down]], "tone": 3}, {"line": [[at - 5, up - 6], [at + 1, down]], "wide": [0.7], "tone": [5, 3]}])
	return out


func _hole(x: float, y: float, rx: float, ry: float) -> Array:
	var out: Array = []
	for i in 15:
		var way := Vector2.LEFT.rotated(i * TAU / 15)
		var r := 1.0 - 0.055 * ((i * 7) % 4)
		out.append([x + way.x * rx * r, y + way.y * ry * r])
	return out


## What is left of a wall in the open.
func _rest(x: float) -> Array:
	var h := dice.randf_range(50, 110)
	return [{"shape": [[x, _foot + 10], [x, _foot - h], [x + 9, _foot - h - 7], [x + 16, _foot - h + 6], [x + 27, _foot - h + 2], [x + 34, _foot - h * 0.6], [x + 52, _foot - h * 0.5], [x + 58, _foot - 20], [x + 74, _foot - 14], [x + 78, _foot + 10]], "tone": 4},
		{"line": [[x, _foot - h], [x + 9, _foot - h - 7], [x + 16, _foot - h + 6], [x + 27, _foot - h + 2], [x + 34, _foot - h * 0.6], [x + 52, _foot - h * 0.5]], "wide": [0.8], "tone": 6}, {"joints": [x + 3, _foot - h * 0.55, 46, h * 0.5], "brick": [14, 8], "tone": 3, "on": [4]},
		{"arch": [x + 17, 7, _foot - h * 0.5, _foot - h * 0.25], "ribs": [[0, 2, 6, 3]], "hole": true}]


# --- things on it -------------------------------------------------------------------------------------------------------------------

func _window(x: float, big: float, t: Dictionary) -> Array:
	var half := roundf(24.0 * lerpf(1.0, big, 0.5))
	var base := _foot - 44.0
	var spring := maxf(base - 74.0 * big, _roof + (22.0 + half * 1.4 if level else 62.0 + half))
	var out: Array = [{"arch": [x, half, spring, base], "ribs": [[0, 2, 7, 3], [2, 5, 5, 4], [5, 7, 3], [7, 8, 5, 4]], "hole": true}]
	var bars := 2 if half > 26 else 1
	for i in range(1, bars + 1):
		var at := x - half + 2.0 * half * i / (bars + 1)
		out.append_array([{"rect": [at - 1, spring - half * 1.5, 2, base - spring + half * 1.5], "tone": 3}, {"rect": [at - 1, spring - half * 1.5, 1, base - spring + half * 1.5], "tone": [5, 3]}])
	for y in range(int(spring), int(base), 17):
		out.append({"rect": [x - half, y, half * 2, 1], "tone": 3})
	if t.broken:
		out.append({"cut": [[x - half * 0.7, spring + 30], [x - half * 0.1, spring - 8], [x + half * 0.5, spring + 6], [x + half * 0.7, spring + 44], [x, spring + 52]]})
	out.append({"do": [{"mould": [x, base, half + 7], "rows": [[2, 2, 6], [3, 1, 4], [2, 0, 3], [1, 1, 2]]}]})
	# outside of the arch is wall again
	return out


func _shelf(x: float, big: float, _t: Dictionary) -> Array:
	var half := 27
	var high := mini(roundi(118 * lerpf(1.0, big, 0.6)), int(_foot - _roof) - 24)
	var top := _foot - high
	var out: Array = [{"rect": [x - half - 3, top, half * 2 + 6, high], "tone": 2}, {"rect": [x - half - 3, top, 2, high], "tone": [5, 3]}, {"rect": [x + half + 1, top, 2, high], "tone": [3, 5]}, {"mould": [x, top - 5, half + 3], "rows": [[2, 3, 6], [2, 1, 4], [1, 0, 2]]}]
	for y in range(int(top) + 17, int(_foot), 17):
		var at := x - half
		while at < x + half - 1:
			var wide := dice.randi_range(2, 4)
			var tall := dice.randi_range(8, 13)
			var chance := dice.randf()
			if chance < 0.12:
				at += wide * 2
				continue
			var tone: Variant = "fire %d" % dice.randi_range(0, 2) if chance > 0.8 else dice.randi_range(3, 5)
			out.append_array([{"rect": [at, y - tall, mini(wide, int(x + half - at)), tall], "tone": tone}, {"rect": [at, y - tall + 2, mini(wide, int(x + half - at)), 1], "tone": 2}])
			at += wide
		out.append_array([{"rect": [x - half, y, half * 2, 1], "tone": 5}, {"rect": [x - half, y + 1, half * 2, 2], "tone": 3}])
	return out


func _niche(x: float, big: float, _t: Dictionary) -> Array:
	var y := _foot - 46.0
	var half := roundf(13 * big)
	return [{"arch": [x, half, y - 14, y + 12], "ribs": [[0, 1, 6, 3], [1, 3, 3]], "hole": 2}, {"mould": [x, y + 12, half + 3], "rows": [[1, 1, 6], [2, 0, 4], [1, 0, 2]]},
		{"shape": [[x - half, y - 60], [x + half, y - 60], [x + half, y - 14], [x - half, y - 4]], "tone": 1, "on": [2]}, {"ball": [x, y + 4, 5, 4.6], "tone": 6}, {"ball": [x + 1, y + 4.6, 4, 3.6], "tone": 5}, {"rect": [x - 3, y + 7, 6, 4], "tone": 5}, {"rect": [x - 3, y + 3, 2, 3], "tone": 1}, {"rect": [x + 1, y + 3, 2, 3], "tone": 1}, {"rect": [x - 1, y + 9, 1, 2], "tone": 2}, {"rect": [x + 1, y + 9, 1, 2], "tone": 2}]


func _arch(x: float, big: float, _t: Dictionary) -> Array:
	big = minf(big, (_foot - _roof - 16.0) / 136.0)
	var half := roundf(38 * big)
	return [{"arch": [x, half, _foot - 74 * big, _foot + 6], "ribs": [[0, 2, 7, 3], [2, 6, 5, 4], [6, 8, 3], [8, 12, 4]], "hole": true}, {"mould": [x - half - 5, _foot - 74 * big, 6], "rows": [[1, 2, 6], [2, 1, 4], [1, 0, 2]]}, {"mould": [x + half + 5, _foot - 74 * big, 6], "rows": [[1, 2, 6], [2, 1, 4], [1, 0, 2]]}]


func _pipe(x: float, big: float, _t: Dictionary) -> Array:
	var y := maxf(roundf(_foot - 60 - dice.randf() * 80), _roof + 24)
	var r := 5.0 * big
	return [{"line": [[x, _roof - 10], [x, y - 8], [x + 3, y - 2], [x + 10, y], [x + 210, y]], "wide": [r], "tones": [2, 3, 5, 6, 4, 3, 2]}, {"do": [{"rect": [x + 30, y - r - 2, 6, r * 2 + 4], "tone": 3}, {"rect": [x + 30, y - r - 2, 6, 1], "tone": 6}, {"rect": [x + 30, y - r - 2, 1, r * 2 + 4], "tone": [5, 2]}], "times": 3, "by": [70, 0]}]


func _beam(x: float, _big: float, _t: Dictionary) -> Array:
	var y := _roof
	return [{"rect": [x - 6, y, 12, _foot - y + 10], "tone": 3}, {"rect": [x - 6, y, 1, _foot - y + 10], "tone": [6, 2]}, {"rect": [x + 5, y, 1, _foot - y + 10], "tone": [2, 6]}, {"line": [[x, y + 74], [x + 40, y + 34]], "wide": [4], "tones": [2, 3, 5]},
		{"line": [[x, y + 74], [x - 40, y + 34]], "wide": [4], "tones": [5, 3, 2]}, {"rect": [x - 90, y + 26, 180, 10], "tone": 3}, {"rect": [x - 90, y + 26, 180, 1], "tone": 6}, {"rect": [x - 90, y + 35, 180, 1], "tone": 1}]


# --- things before it ----------------------------------------------------------------------------------------------------------------

func _column(x: float, big: float, t: Dictionary) -> Array:
	var w := roundi(11 * lerpf(1.0, big, 0.7))
	var tones: Array = []
	for i in w * 2:
		var u := float(i) / (w * 2)
		tones.append(1 if u < 0.04 else 5 if u < 0.13 else 3 if u < 0.34 else 2 if u < 0.9 else 1)
		if i % 5 == 4 and u > 0.12 and u < 0.9:
			tones[i] = maxi(tones[i] - 1, 1)
	var top := _roof + (20.0 if level else 44.0)
	var out: Array = [{"pillar": [x - w, top, _foot + 10], "tones": tones}, {"mould": [x, top, w], "rows": [[2, 6, 5], [3, 5, 3], [2, 3, 2], [3, 1, 3], [1, 2, 5], [2, 1, 2]]}, {"mould": [x, _roof - 10, w], "rows": [[top - _roof + 10, 6, 2]]}, {"mould": [x, top - 14, w], "rows": [[1, 7, 4]]},
		{"mould": [x, _foot - 20, w], "rows": [[1, 2, 5], [3, 2, 3], [2, 4, 4], [5, 4, 3], [2, 6, 5], [30, 6, 2]]}]
	if t.broken:
		var y := lerpf(_roof, _foot, 0.42) + dice.randf_range(-20, 30)
		var from := _roof - 12
		out.append({"cut": [[x - w - 8, from], [x - w - 8, y + 6], [x - w * 0.4, y - 8], [x + w * 0.1, y + 10], [x + w * 0.6, y - 4], [x + w + 8, y + 14], [x + w + 8, from]]})
	return out


## A cloth with a sign on it, on a pole that stands off the wall. Torn if it is broken.
func _banner(x: float, big: float, t: Dictionary) -> Array:
	var f: String = t.flame + " "
	var own := 2 if t.flame in ["gold", "white"] else 1
	var tone := func(more: int) -> String: return f + str(clampi(own + more, 0, 5))
	var half := roundf(13.0 * lerpf(1.0, big, 0.4))
	var y := maxf(_foot - 150.0, _roof + (26.0 if level else 56.0))
	var long := minf(84.0 * big, _foot - 34.0 - y)
	var low := y + long
	var hem: Array = [[x + half, low - 6], [x + half * 0.5, low - 2], [x, low + 8], [x - half * 0.5, low - 2], [x - half, low - 6]]
	if t.broken:
		hem = [[x + half, low - 26], [x + half * 0.7, low - 12], [x + half * 0.4, low - 22], [x + half * 0.1, low + 4], [x - half * 0.3, low - 10], [x - half * 0.6, low - 4], [x - half, low - 17]]
	var out: Array = [{"shape": [[x - half, y], [x + half, y]] + hem, "tone": tone.call(0)}]
	var fold := func(at: float, wide: float, from: float, more: int) -> Dictionary:
		return {"shape": [[x + half * at, y + from], [x + half * (at + wide), low + 12], [x + half * (at - wide), low + 12]], "tone": tone.call(more), "on": [tone.call(0)]}
	out.append_array([fold.call(-0.62, 0.16, 6, -1), fold.call(0.02, 0.12, long * 0.55, -1), fold.call(0.64, 0.17, 3, -1), fold.call(-0.3, 0.1, long * 0.5, 1), fold.call(0.36, 0.1, long * 0.45, 1),
		{"rect": [x - half, y, 1, long + 9], "tone": [tone.call(1), tone.call(-1)], "on": [tone.call(0), tone.call(-1)]}, {"rect": [x + half - 1, y, 1, long + 9], "tone": [tone.call(-1), tone.call(1)], "on": [tone.call(0), tone.call(-1)]}])
	var sign_ := Vector2(x, y + long * 0.36)                     # a ring of rays round an eye of the cloth
	for i in 8:
		out.append({"line": [_xy(x, sign_.y, Vector2.UP.rotated(i * TAU / 8) * 5.0), _xy(x, sign_.y, Vector2.UP.rotated(i * TAU / 8) * (9.0 if i % 2 == 0 else 7.4))], "wide": [0.9, 0.5], "tone": tone.call(2)})
	out.append_array([{"ball": [x, sign_.y, 4.4], "tone": tone.call(2)}, {"ball": [x + 1.2, sign_.y - 0.8, 3.0], "tone": tone.call(0)},
		{"rect": [x - half, y + 5, half * 2, 1], "tone": tone.call(2)}, {"rect": [x - half - 5, y - 2, half * 2 + 10, 3], "tone": 2}, {"rect": [x - half - 5, y - 2, half * 2 + 10, 1], "tone": 5}, {"ball": [x - half - 6, y - 0.5, 2.2], "tone": 5}, {"ball": [x + half + 6, y - 0.5, 2.2], "tone": 5}])
	return out


## Who stands guard: a cloak to the ground, a hood without a face, both hands on a spear.
func _statue(x: float, _big: float, _t: Dictionary) -> Array:
	return [{"do": [{"mould": [0, -26, 14], "rows": [[1, 3, 6], [1, 3, 4], [2, 2, 2], [1, 1, 1], [15, 0, 2], [1, 2, 5], [2, 2, 3], [4, 4, 2], [1, 4, 1]]}, {"rect": [-14, -21, 1, 15], "tone": [5, 1]}, {"rect": [13, -21, 1, 15], "tone": [1, 5]},
		{"shape": [[-5, -19], [0, -21], [5, -19], [5, -10], [-5, -10]], "tone": 1}, {"shape": [[-4, -18], [0, -20], [4, -18], [4, -11], [-4, -11]], "tone": 3},
		{"shape": [[-13, -26], [-11, -52], [-14, -70], [-10, -81], [-4, -86], [4, -86], [10, -81], [13, -69], [11, -50], [14, -26]], "soft": true, "tone": 2},
		{"shape": [[-13, -26], [-11, -52], [-14, -70], [-10, -81], [-5, -85], [-9, -70], [-7, -52], [-9, -26]], "soft": true, "tone": [5, 1]}, {"shape": [[14, -26], [11, -50], [13, -69], [10, -81], [6, -84], [10, -69], [8, -50], [10, -26]], "soft": true, "tone": [1, 5]},
		{"line": [[-6, -76], [-4, -52], [-6, -26]], "wide": [0.5, 1, 1.2], "tone": 3}, {"line": [[-3, -62], [-1, -44], [-2, -26]], "wide": [0.4, 0.9, 1.2], "tone": 1}, {"line": [[2, -60], [3, -44], [2, -26]], "wide": [0.4, 0.8, 1], "tone": 3}, {"line": [[6, -56], [6, -40], [7, -26]], "wide": [0.4, 0.8, 1], "tone": 1},
		{"shape": [[-7, -84], [-8, -95], [-4, -103], [1, -106], [6, -102], [8, -94], [7, -84], [0, -80]], "soft": true, "tone": 2}, {"shape": [[-7, -84], [-8, -95], [-4, -103], [1, -106], [-3, -99], [-5, -93], [-4, -84]], "tone": [5, 3]}, {"shape": [[7, -84], [8, -94], [6, -102], [1, -106], [5, -98], [5, -92], [5, -84]], "tone": [1, 5]},
		{"shape": [[-3, -86], [-4, -94], [0, -99], [4, -94], [4, -86], [1, -83]], "soft": true, "tone": 0}, {"line": [[-9, -78], [-1, -70], [5, -73]], "wide": [2.6, 2.4, 1.6], "tones": [4, 2, 1]}, {"line": [[10, -76], [7, -66], [5, -64]], "wide": [2.4, 2, 1.6], "tones": [3, 2, 1]},
		{"line": [[5, -112], [5, -26]], "wide": [1.1], "tones": [6, 1]}, {"ball": [5, -73, 2.4, 2], "tone": 5}, {"ball": [5, -64, 2.4, 2], "tone": 4}, {"shape": [[2, -112], [5, -126], [8, -112], [5, -109]], "tone": 3}, {"shape": [[2, -112], [5, -126], [5, -109]], "tone": [6, 4]}, {"rect": [3, -109, 5, 1], "tone": 5}], "at": [x, _foot + 1]}]


## One sees through between its spokes.
func _gear(x: float, big: float, _t: Dictionary) -> Array:
	var r := 30.0 * big
	var y := maxf(_foot - dice.randf_range(70, 150), _roof + r + 16)
	var out: Array = []
	for i in 14:
		var way := Vector2.UP.rotated(i * TAU / 14)
		var side := way.orthogonal() * r * 0.1
		out.append({"shape": [_xy(x, y, way * (r - 3) + side * 1.5), _xy(x, y, way * (r + 6) + side), _xy(x, y, way * (r + 6) - side), _xy(x, y, way * (r - 3) - side * 1.5)], "tone": 2})
		out.append({"line": [_xy(x, y, way * (r + 5.6) + side), _xy(x, y, way * (r + 5.6) - side)], "wide": [0.7], "tone": [5, 2] if way.x < -0.1 else [2, 5] if way.x > 0.1 else 5 if way.y < 0 else 1})
	var hole: Array = []
	for i in 28:
		hole.append(_xy(x, y, Vector2.UP.rotated(i * TAU / 28) * r * 0.74))
	out.append_array([{"ball": [x, y, r], "tone": 5}, {"ball": [x + 0.6, y + 1.3, r - 0.4], "tone": 2}, {"ball": [x, y, r * 0.8], "tone": 1}, {"cut": hole}, {"rect": [x - 2, _roof, 5, y - _roof - r - 6], "tone": 2}, {"rect": [x - 2, _roof, 1, y - _roof - r - 6], "tone": [5, 1]}])
	for i in 5:
		out.append({"line": [[x, y], _xy(x, y, Vector2.UP.rotated(i * TAU / 5 + 0.3) * r * 0.78)], "wide": [r * 0.13, r * 0.09], "tones": [5, 2, 2, 1]})
	out.append_array([{"ball": [x, y, r * 0.26], "tone": 5}, {"ball": [x + 0.6, y + 1.2, r * 0.25], "tone": 2}, {"ball": [x, y, r * 0.1], "tone": 0}, {"rect": [x - 2, _roof, 5, y - _roof - r * 0.2], "tone": 2, "on": [2]}])
	return out


func _furnace(x: float, big: float, t: Dictionary) -> Array:
	var w := 46.0 * big
	var y := _foot
	var f: String = t.flame + " "
	return [{"shape": [[x - w, y + 8], [x - w, y - 62], [x - w * 0.5, y - 92], [x - w * 0.42, _roof - 4], [x + w * 0.42, _roof - 4], [x + w * 0.5, y - 92], [x + w, y - 62], [x + w, y + 8]], "tone": 2}, {"line": [[x - w, y - 62], [x - w * 0.5, y - 92], [x - w * 0.42, _roof - 4]], "wide": [1], "tone": [5, 3]},
		{"line": [[x + w, y - 62], [x + w * 0.5, y - 92], [x + w * 0.42, _roof - 4]], "wide": [1], "tone": [3, 5]}, {"joints": [x - w + 3, y - 60, w * 2 - 6, 62], "brick": [13, 7], "tone": 1, "on": [2]}, {"rect": [x - w - 3, y - 64, w * 2 + 6, 4], "tone": 3}, {"rect": [x - w - 3, y - 64, w * 2 + 6, 1], "tone": 6},
		{"arch": [x, w * 0.5, y - 28, y - 4], "ribs": [[0, 2, f + "2"], [2, 6, 3], [6, 7, 5]], "hole": f + "1"}, {"shape": [[x - w * 0.45, y - 4], [x - w * 0.4, y - 18], [x - w * 0.25, y - 26], [x - w * 0.14, y - 18], [x, y - 34], [x + w * 0.16, y - 20], [x + w * 0.3, y - 28], [x + w * 0.45, y - 4]], "tone": f + "2"},
		{"shape": [[x - w * 0.34, y - 4], [x - w * 0.22, y - 16], [x - w * 0.1, y - 11], [x + 1, y - 24], [x + w * 0.14, y - 12], [x + w * 0.26, y - 17], [x + w * 0.36, y - 4]], "tone": f + "3"}, {"shape": [[x - w * 0.2, y - 4], [x - 2, y - 14], [x + w * 0.2, y - 4]], "tone": f + "4"},
		{"do": [{"rect": [x - w * 0.4, y - 30, 2, 26], "tone": 1}], "times": 5, "by": [w * 0.2, 0]}]


func _spire(x: float, big: float, _t: Dictionary) -> Array:
	var h := minf(dice.randf_range(40, 100) * big, (_foot - _roof) * 0.45)
	var w := h * 0.2 + 3
	if dice.randf() < 0.6:
		var y := _roof
		return [{"shape": [[x - w, y - 4], [x + w, y - 4], [x + w * 0.4, y + h * 0.4], [x + 1, y + h], [x - w * 0.4, y + h * 0.45]], "tone": 3}, {"shape": [[x - w, y - 4], [x - w * 0.2, y - 4], [x, y + h * 0.4], [x + 1, y + h], [x - w * 0.4, y + h * 0.45]], "tone": [5, 2]},
			{"shape": [[x + w * 0.5, y - 4], [x + w, y - 4], [x + w * 0.4, y + h * 0.4], [x + 1, y + h * 0.9]], "tone": [2, 5]}]
	return [{"shape": [[x - w, _foot + 8], [x - w * 0.4, _foot - h * 0.4], [x, _foot - h], [x + w * 0.5, _foot - h * 0.35], [x + w, _foot + 8]], "tone": 3}, {"shape": [[x - w, _foot + 8], [x - w * 0.4, _foot - h * 0.4], [x, _foot - h], [x - w * 0.1, _foot + 8]], "tone": [5, 2]}, {"shape": [[x, _foot - h], [x + w * 0.5, _foot - h * 0.35], [x + w, _foot + 8], [x + w * 0.4, _foot + 8]], "tone": [2, 5]}]


func _crystal(x: float, big: float, t: Dictionary) -> Array:
	var out: Array = []
	var f: String = (t.flame if t.flame != "fire" else "") + " "
	var tones: Array = [f + "1", f + "2", f + "3"] if f != " " else [5, 6, 8]
	for i in 5:
		var h := dice.randf_range(18, 54) * big
		var lean := (i - 2) * h * 0.22
		var at := x + (i - 2) * 7 * big
		var w := h * 0.1 + 1.5
		out.append_array([{"shape": [[at - w, _foot + 6], [at + lean - w, _foot - h * 0.74], [at + lean * 1.3, _foot - h], [at + lean + w, _foot - h * 0.7], [at + w, _foot + 6]], "tone": tones[1]}, {"shape": [[at + w * 0.1, _foot + 6], [at + lean, _foot - h * 0.66], [at + lean * 1.3, _foot - h], [at + lean + w, _foot - h * 0.7], [at + w, _foot + 6]], "tone": [tones[0], tones[2]]},
			{"line": [[at - w, _foot + 6], [at + lean - w, _foot - h * 0.74], [at + lean * 1.3, _foot - h]], "wide": [0.6], "tone": tones[2]}])
	return out


func _tree(x: float, big: float, _t: Dictionary) -> Array:
	var w := 8.0 * big
	var y := _roof
	var out: Array = [{"line": [[x - w * 0.2, y + 80], [x + w * 3, y + 48], [x + w * 6, y + 34]], "wide": [w * 0.4, w * 0.25, 0.6], "tones": [4, 3, 2]}, {"line": [[x, y + 96], [x - w * 3, y + 60], [x - w * 5.4, y + 50]], "wide": [w * 0.4, w * 0.25, 0.6], "tones": [4, 3, 2]},
		{"line": [[x + w * 0.6, y - 10], [x, y + 80], [x + w * 0.2, _foot - 20], [x - w * 0.4, _foot + 8]], "wide": [w * 0.6, w * 0.75, w, w * 2.2], "tones": [2, 5, 4, 3, 3, 2, 3, 2, 1]}]
	for i in 4:
		out.append({"leaves": [x + (i - 1.5) * w * 3.6, y + 14 + i % 2 * 14, w * 3.4, 22 * big], "n": 46, "size": [4, 8], "thin": 0.5, "tones": [2, 2, 3, 4, "fire 1"] if i == 1 else [2, 2, 3, 4], "seed": int(x) + i})
	return out


# --- what hangs, what is near, lamps -------------------------------------------------------------------------------------------------

func _hangs() -> Array:
	var out: Array = []
	for k in storeys.size():
		_measure(DEPTH.hang, storeys[k])
		for name: String in HANGS:
			if not things.has(name) or things[name].n < 1:
				continue
			for x in _places(name, k):
				var top := StgFloors.head(_here, x, 2.0) if map != null else 0
				var long := mini(roundi(dice.randf_range(0.7, 1.2) * {"chandelier": 84, "chain": 70, "vine": 80, "bell": 60}[name] * things[name].big), int(_here.floor) - top - 84)
				var one := {"kind": "lamp" if name == "chandelier" else name, "at": [int(x), top], "long": maxi(long, 18)}
				if name == "chandelier":
					one["end"] = CHANDELIER
					_candles.append({"ramp": "fire", "shows": "candles", "flicker": 0.06, "reach": roundi(74 * by_day), "at": [int(x), top + one.long]})
				if things[name].flame != "fire":
					one.merge(_hung(one, things[name].flame), true)
				out.append(one)
	return out


## Dark and close, only at the two ends of the room, where nobody fights: it makes the room deep.
func _near() -> Array:
	_measure(DEPTH.near)
	var out: Array = []
	for x: float in [-2.0, _wide + 2.0]:
		match wall:
			"stone", "wood": out.append_array([{"rect": [x - 11, 0, 22, _high], "tone": 0}, {"rect": [x + 10, 0, 1, _high], "tone": 1}, {"mould": [x, 40, 11], "rows": [[4, 5, 0], [1, 6, 1], [5, 3, 0]]}, {"mould": [x, _high - 30, 13], "rows": [[1, 4, 1], [5, 4, 0], [30, 8, 0]]}])
			"iron": out.append_array([{"line": [[x, -4], [x, _high]], "wide": [9], "tones": [0, 0, 1, 0]}, {"rect": [x - 12, 70, 24, 7], "tone": 0}, {"rect": [x - 12, 70, 24, 1], "tone": 1}, {"line": [[x, 24], [x + 60, 4], [x + 130, -6]], "wide": [2], "tone": 0}])
			"rock": out.append_array([{"shape": [[x - 60, -4], [x + 70, -4], [x + 40, 14], [x + 22, 20], [x + 8, 60], [x - 6, 22], [x - 40, 16]], "tone": 0}, {"shape": [[x + 100, _high + 4], [x + 120, _high - 16], [x + 150, _high - 24], [x + 176, _high - 12], [x + 200, _high + 4]], "tone": 0}])
			_: out.append_array([{"leaves": [x, 0, 90, 16], "n": 60, "size": [6, 12], "tones": [0, 0, 1], "seed": 1}, {"grass": [x - 60, x + 120, _high + 2], "n": 40, "tall": [10, 34], "tones": [0, 0, 1], "seed": 1}])
	return out


## After layers(). Places for lamps on every storey, so many in a picture: torches on a stand, candles on the ground, lanterns from the ceiling.
func lamps() -> Array:
	var out: Array = _candles.duplicate()
	for k in storeys.size():
		_measure(1.0, storeys[k])
		for name: String in LAMPS:
			if not things.has(name) or things[name].n < 1:
				continue
			var t: Dictionary = things[name]
			for x in _places(name, k):
				var ground := StgFloors.ground(_here, x)
				if map != null:                # on a slope: right under it
					ground = map.floor_at(int(x + map.position.x), ground - map.tile / 2 - 1 + int(map.position.y)) - int(map.position.y)
				var above := StgFloors.head(_here, x)
				var lamp := {"ramp": t.flame, "shows": name, "flicker": 0.12, "reach": roundi({"torch": 92, "candle": 46, "lantern": 76, "fire": 116}[name] * lerpf(1.0, t.big, 0.6) * by_day)}
				match name:
					"torch": lamp.merge({"at": [int(x), ground - 44], "stand": 44})
					"candle": lamp["at"] = [int(x), ground - 7]
					"fire": lamp["at"] = [int(x), ground - 4]
					"lantern": lamp.merge({"at": [int(x), maxi(ground - 74, above + 20)], "long": maxi(ground - 74, above + 20) - 14 - above})
				out.append(lamp)
	return out


## A hanging thing in another colour: StgHang takes tones across it and shapes at its end.
static func _hung(one: Dictionary, flame: String) -> Dictionary:
	var kind: Dictionary = StgHang.KINDS[one.kind].merged(one, true)
	var dye := func(tone: Variant) -> Variant: return dyed([{"rect": [], "tone": tone}], flame)[0].tone
	return {"end": kind.end.map(func(shape: Array) -> Array: return [shape[0]] + shape.slice(1).map(dye))} if one.kind != "vine" else {"tones": kind.tones.map(dye), "end": kind.end.map(func(shape: Array) -> Array: return [shape[0]] + shape.slice(1).map(dye))}


func _xy(x: float, y: float, p: Vector2) -> Array:
	return [x + p.x, y + p.y]
