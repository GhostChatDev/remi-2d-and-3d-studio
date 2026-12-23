extends RefCounted
## The whole place: the hall (hall.gd) and what lies where it is broken open, a run over the drowned part and the terrace before the far dial.
##   bake:  godot --headless -s kit/stage/tools/stage.gd -- place=res://games/held_moon/place.gd out=res://games/held_moon/art/place

const HALL: Script = preload("hall.gd")
const GAP: Vector2i = Vector2i(1700, 3080)       # px, from the broken edge to the terrace; capitals fall there
const END: int = 3720
const KEY_X: int = 3298                # the middle of a stone of the way
const DIAL_DEPTH: float = 0.108        # far away: it stays before her on the whole run, and in the middle at the end


static func place() -> Dictionary:
	var p: Dictionary = HALL.place()
	p.size = [END, 270]
	for l: Dictionary in p.layers:
		match l.name:
			"far": l.depth = DIAL_DEPTH
			"lake": l.water = [HALL.LAKE, 270 - HALL.LAKE]
			"way": l.strokes = _way(l.strokes)
	return p


static func _way(hall: Array) -> Array:
	var more := {"do": hall, "at": [1920, 0]}      # its floor goes on; the arches above it do not
	var out: Array = [more, {"cut": [1716, 0, END, HALL.WAY]}]
	out.append_array(hall)
	var y: int = HALL.WAY
	var left := [[GAP.x, y], [GAP.x + 3, y + 8], [GAP.x - 9, y + 13], [GAP.x - 5, y + 26], [GAP.x - 16, y + 32], [GAP.x - 12, 270]]
	var right := [[GAP.y, y], [GAP.y - 4, y + 9], [GAP.y + 8, y + 14], [GAP.y + 3, y + 27], [GAP.y + 14, y + 33], [GAP.y + 9, 270]]
	var hole := left.duplicate()
	var back := right.duplicate()
	back.reverse()
	hole.append_array(back)
	out.append_array([{"cut": hole}, {"line": left, "wide": [0.8], "tone": 5}, {"line": right, "wide": [0.8], "tone": 6}])
	out.append({"do": HALL._keyhole(), "at": [KEY_X - HALL.KEYHOLE.x, 0]})
	for i in 4:                            # what is left of the piers, under water to the knee
		var x := GAP.x + 170 + i * 344
		out.append_array([{"shape": [[x - 15, 270], [x - 13, 244], [x - 6, 238], [x + 3, 242], [x + 12, 236], [x + 15, 270]], "tone": 2},
			{"line": [[x - 13, 244], [x - 6, 238], [x + 3, 242], [x + 12, 236]], "wide": [0.8], "tone": 5}])
	return out


## A capital, as the hero stands on it: 72 px of lit slab, the leaves under it, a broken piece of its pillar.
static func capital() -> Array:
	return [
		{"pillar": [14, 24, 130], "tones": [1, 2, 4, 5, 3, 3, 2, 1, 2, 4, 5, 3, 3, 2, 1, 2, 4, 5, 3, 3, 2, 1, 2, 4, 5, 3, 3, 2, 1, 2, 4, 4, 3, 3, 2, 1, 2, 3, 3, 2, 2, 1, 1, 1]},
		{"shape": [[4, 9], [68, 9], [58, 26], [14, 26]], "tone": 3},
		{"do": [{"shape": [[0, 26], [-1, 16], [-7, 11], [0, 9], [7, 11], [1, 16]], "tone": 5}, {"line": [[0, 25], [0, 12]], "wide": [0.6], "tone": 2}], "at": [17, 0], "times": 4, "by": [13, 0]},
		{"mould": [36, 24, 23], "rows": [[1, 1, 6], [2, 0, 3]]},
		{"mould": [36, 0, 31], "rows": [[1, 5, 8], [1, 5, 6], [4, 5, 4], [1, 5, 2], [2, 1, 4]]},
		{"joints": [14, 40, 44, 80], "brick": [50, 26], "on": [2, 3, 4, 5], "tone": 1, "seed": 4}]


## The name of the game, letters as tall as she is wide, to stand in the lake: 356 x 30 px.
static func title() -> Array:
	var foot := func(x: float, wide: float = 11.0) -> Array: return [{"rect": [x, 0, wide, 1.6], "tone": "moon 4"}, {"rect": [x, 28.4, wide, 1.6], "tone": "moon 4"}]
	var stem := func(x: float, wide: float = 5.0) -> Dictionary: return {"rect": [x, 0, wide, 30], "tone": "moon 4"}
	var bow := func(points: Array) -> Dictionary: return {"line": points, "wide": [0.9, 2.0, 2.9, 2.0, 0.9], "tone": "moon 4"}
	var letters := {
		"T": [26, [stem.call(10.5), {"rect": [0, 0, 26, 2], "tone": "moon 4"}, {"rect": [0, 0, 2, 7], "tone": "moon 4"}, {"rect": [24, 0, 2, 7], "tone": "moon 4"}, {"rect": [7, 28.4, 12, 1.6], "tone": "moon 4"}]],
		"H": [28, [stem.call(3), stem.call(20), {"rect": [8, 14, 12, 2], "tone": "moon 4"}] + foot.call(0) + foot.call(17)],
		"E": [22, [stem.call(3), {"rect": [0, 0, 22, 2], "tone": "moon 4"}, {"rect": [8, 14, 9, 2], "tone": "moon 4"}, {"rect": [0, 28, 22, 2], "tone": "moon 4"},
			{"rect": [20, 0, 2, 7], "tone": "moon 4"}, {"rect": [16, 11, 2, 8], "tone": "moon 4"}, {"rect": [20, 23, 2, 7], "tone": "moon 4"}]],
		"L": [22, [stem.call(3), {"rect": [0, 0, 11, 1.6], "tone": "moon 4"}, {"rect": [0, 28, 22, 2], "tone": "moon 4"}, {"rect": [20, 22, 2, 8], "tone": "moon 4"}]],
		"D": [28, [stem.call(3), {"rect": [0, 0, 13, 2], "tone": "moon 4"}, {"rect": [0, 28, 13, 2], "tone": "moon 4"}, bow.call([[12, 1], [20, 4], [24.5, 15], [20, 26], [12, 29]])]],
		"M": [34, [stem.call(3, 2), stem.call(26), {"line": [[4, 0], [16, 27]], "wide": [2.6], "tone": "moon 4"}, {"line": [[16, 27], [27, 1]], "wide": [1.0], "tone": "moon 4"}, {"rect": [0, 0, 6, 1.6], "tone": "moon 4"}, {"rect": [0, 28.4, 8, 1.6], "tone": "moon 4"}, {"rect": [23, 28.4, 11, 1.6], "tone": "moon 4"}, {"rect": [28, 0, 6, 1.6], "tone": "moon 4"}]],
		"O": [30, [bow.call([[15, 1], [6, 4], [3, 15], [6, 26], [15, 29]]), bow.call([[15, 1], [24, 4], [27, 15], [24, 26], [15, 29]])]],
		"N": [28, [stem.call(4, 2), stem.call(23, 2), {"line": [[4, 1], [24, 29]], "wide": [2.7], "tone": "moon 4"}, {"rect": [0, 0, 6, 1.6], "tone": "moon 4"}, {"rect": [1, 28.4, 8, 1.6], "tone": "moon 4"}, {"rect": [19, 0, 9, 1.6], "tone": "moon 4"}]]}
	var out: Array = []
	var x := 1
	for c in "THE HELD MOON":
		if c == " ":
			x += 13
			continue
		out.append({"do": letters[c][1], "at": [x, 0]})
		x += letters[c][0] + 3
	for y in 30:                           # the light is above them
		if y > 19:
			out.append({"rect": [0, y, 360, 1], "tone": "moon 3" if y < 26 else "moon 2", "on": ["moon 4"]})
	return out


## The face of the far dial, 80 x 80 px, with its hand at `turn` degrees and `warm`: lit from behind.
static func dial(turn: float, warm: bool) -> Array:
	var face := ["moon 4", "moon 5", "moon 1"] if warm else [7, 8, 4]
	var out: Array = [{"ball": [40, 40, 39], "tone": face[1]}, {"ball": [42, 42, 37], "tone": face[0]}, {"ball": [40, 40, 21], "tone": face[1]}, {"ball": [40, 40, 19], "tone": face[0]}]
	for i in 12:
		var way := Vector2.UP.rotated(i * PI / 6.0)
		out.append({"line": [_xy(way * 37.0), _xy(way * 25.0)], "wide": [2.0 if i % 3 == 0 else 1.0], "tone": face[2]})
	var hand := Vector2.UP.rotated(deg_to_rad(turn))
	var side := hand.orthogonal() * 4.0
	out.append_array([{"line": [_xy(hand * -9.0), _xy(hand * 13.0)], "wide": [1.4], "tone": 2},
		{"shape": [_xy(hand * 13.0), _xy(hand * 17.0 + side), _xy(hand * 30.0), _xy(hand * 17.0 - side)], "tone": 2}, {"ball": [40, 40, 4.2], "tone": 2}, {"ball": [40, 40, 1.8], "tone": face[1]}])
	return out


static func _xy(p: Vector2) -> Array:
	return [p.x + 40, p.y + 40]
