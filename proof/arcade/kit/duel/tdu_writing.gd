class_name TduWriting
extends Control
## Remi writes the great words of a duel himself: his pencil comes in and draws them stroke by stroke in his ink, and the last stroke is a blow.
##   writing.write("FIGHT!", {"at": Vector2(960, 430), "high": 300.0, "steps": 50, "stays": 16})        signal landed: the step of the last stroke
## The picture is 1920 x 1080, the letters stand in GLYPHS as the ways of his pencil. A new word that is not here needs only its letters.

signal landed

## letter -> [its width, its strokes]. 0 to 1 downwards. A stroke of three points and more is a bow through them.
const GLYPHS: Dictionary = {
	"F": [0.74, [[[0.10, 0.0], [0.0, 1.0]], [[-0.06, 0.04], [0.78, -0.06]], [[0.02, 0.48], [0.58, 0.42]]]],
	"I": [0.22, [[[0.16, -0.02], [0.06, 1.02]]]],
	"G": [0.92, [[[0.86, 0.14], [0.52, -0.05], [0.12, 0.22], [0.02, 0.66], [0.34, 1.04], [0.76, 0.90], [0.84, 0.54]], [[0.46, 0.55], [1.0, 0.50]]]],
	"H": [0.80, [[[0.10, 0.0], [0.0, 1.02]], [[0.80, -0.05], [0.72, 1.0]], [[-0.02, 0.54], [0.84, 0.44]]]],
	"T": [0.86, [[[-0.06, 0.05], [0.96, -0.07]], [[0.48, 0.0], [0.40, 1.04]]]],
	"!": [0.26, [[[0.26, -0.16], [0.10, 0.68]], [[0.03, 0.92], [0.10, 1.02]]]],
	"R": [0.76, [[[0.08, 0.02], [0.0, 1.02]], [[-0.04, 0.08], [0.46, -0.06], [0.72, 0.20], [0.46, 0.46], [0.04, 0.54]], [[0.30, 0.52], [0.82, 1.04]]]],
	"O": [0.82, [[[0.50, -0.02], [0.12, 0.16], [0.02, 0.62], [0.34, 1.03], [0.74, 0.80], [0.80, 0.30], [0.42, -0.04]]]],
	"U": [0.78, [[[0.06, 0.0], [0.02, 0.58], [0.30, 1.03], [0.66, 0.78], [0.80, -0.03]]]],
	"N": [0.82, [[[0.08, 0.04], [0.0, 1.02]], [[0.06, 0.02], [0.74, 1.0]], [[0.74, 1.0], [0.84, -0.05]]]],
	"D": [0.80, [[[0.08, 0.02], [0.0, 1.0]], [[-0.05, 0.06], [0.52, 0.04], [0.80, 0.44], [0.54, 0.90], [-0.04, 1.02]]]],
	"S": [0.74, [[[0.76, 0.12], [0.40, -0.05], [0.08, 0.20], [0.38, 0.48], [0.70, 0.74], [0.36, 1.05], [-0.02, 0.88]]]],
	"K": [0.80, [[[0.08, 0.0], [0.0, 1.02]], [[0.78, -0.04], [0.04, 0.58]], [[0.26, 0.42], [0.86, 1.04]]]],
	".": [0.20, [[[0.03, 0.92], [0.10, 1.02]]]],
	" ": [0.40, []],
	"1": [0.46, [[[0.02, 0.28], [0.40, -0.02]], [[0.40, -0.02], [0.32, 1.02]]]],
	"2": [0.76, [[[0.06, 0.24], [0.36, -0.05], [0.70, 0.18], [0.46, 0.60], [0.0, 1.0]], [[0.0, 1.0], [0.82, 0.93]]]],
	"3": [0.72, [[[0.08, 0.10], [0.46, -0.05], [0.66, 0.22], [0.28, 0.46]], [[0.28, 0.46], [0.74, 0.62], [0.60, 0.98], [0.02, 0.92]]]]}
const GAP: float = 0.20                ## between two letters, in heights
const SLANT: float = -0.13             ## all letters lean ahead
const LIFT: float = 0.8                ## steps in which the pencil goes from one stroke to the next, for each stroke
const DRY: int = 13                    ## steps in which the word goes: the ink tears into hairs from its beginning
const RIM := Color("1d1a2b")
const INK := Color("f4852a")
const WET := Color("ffe9c4")

var words: Array[Dictionary] = []      # {strokes: [{line, from, to, wide}], age, ends, stays, pencil}
var drops: Array[Dictionary] = []      # {at, v, size, age}
var _brush := Node2D.new()
var _pencil := Node2D.new()
var _dice := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("tdu_stroke.gdshader")
	_brush.material = m
	add_child(_brush)
	add_child(_pencil)
	_brush.draw.connect(_paint)
	_pencil.draw.connect(_paint_pencil)


## how: at (its middle), high, steps (all of the writing), stays (steps after the last stroke), pencil (false: no pencil is seen).
func write(word: String, how: Dictionary = {}) -> void:
	var high: float = how.get("high", 300.0)
	var at: Vector2 = how.get("at", Vector2(960, 430))
	var wide := -GAP
	for c in word:
		wide += float(GLYPHS[c][0]) + GAP
	var x := at.x - wide * high * 0.5
	var strokes: Array[Dictionary] = []
	var all := 0.0
	for c in word:
		for way: Array in GLYPHS[c][1]:
			var line := _bow(way)
			for i in line.size():
				line[i] = Vector2(x + (line[i].x + (line[i].y - 0.5) * SLANT) * high, at.y + (line[i].y - 0.5) * high)
			var long := 0.0
			for i in line.size() - 1:
				long += line[i].distance_to(line[i + 1])
			strokes.append({"line": line, "from": all, "to": all + pow(long / high, 0.6), "wide": high * 0.19})      # long ones are drawn faster
			all += pow(long / high, 0.6) + LIFT * 0.3
		x += (float(GLYPHS[c][0]) + GAP) * high
	all -= LIFT * 0.3
	var steps: int = how.get("steps", 50)
	for s in strokes:
		s.from *= steps / all
		s.to *= steps / all
	words.append({"strokes": strokes, "age": 0, "ends": steps, "stays": int(how.get("stays", 16)), "pencil": how.get("pencil", true), "at": at, "high": high})


func clear() -> void:
	words.clear()
	drops.clear()
	_again()


static func _bow(way: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for one: Array in way:
		p.append(Vector2(one[0], one[1]))
	if p.size() == 2:                                    # straight by hand: a breath of a bow
		var side := (p[1] - p[0]).orthogonal() * 0.025
		p = PackedVector2Array([p[0], (p[0] + p[1]) * 0.5 + side, p[1]])
	var out := PackedVector2Array()
	for i in p.size() - 1:
		for k in 8:
			out.append(p[i].cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, p.size() - 1)], k / 8.0))
	out.append(p[-1])
	return out


func step() -> void:
	if words.is_empty() and drops.is_empty():
		return
	for w in words:
		w.age += 1
		for s: Dictionary in w.strokes:
			if ceili(s.from) + 1 == w.age and w.age < w.ends:
				SndLayers.play("skid", {}, null, {"skid": "scrape -9 x%.2f | cloth -7" % _dice.randf_range(1.7, 2.1)})
		if w.age == w.ends and w.pencil:
			landed.emit()
			for s: Dictionary in w.strokes:                    # wet ink flies off all of it
				for k in 2 if ActJuice.calm else 5:
					var from: Vector2 = s.line[_dice.randi() % s.line.size()]
					drops.append({"at": from, "v": (from - w.at) * _dice.randf_range(0.02, 0.05) + Vector2(_dice.randf_range(-7, 7), _dice.randf_range(-13, 1)), "size": _dice.randf_range(4.0, 13.0), "age": 0})
	for d in drops:
		d.age += 1
		d.v.y += 0.9
		d.at += d.v
	drops = drops.filter(func(d: Dictionary) -> bool: return d.age < 26)
	words = words.filter(func(w: Dictionary) -> bool: return w.age < w.ends + w.stays + DRY)
	_again()


func _again() -> void:
	_brush.queue_redraw()
	_pencil.queue_redraw()


## How much of a stroke is there: quick at first, and he brakes at its end.
static func drawn(s: Dictionary, age: float) -> float:
	var u := clampf((age - s.from) / maxf(s.to - s.from, 0.01), 0.0, 1.0)
	return 1.0 - pow(1.0 - u, 1.7)


func _paint() -> void:
	for w in words:
		var since: int = w.age - w.ends
		var left := 1.0 - clampf((since - w.stays) / float(DRY), 0.0, 1.0)
		var pops := 1.0 + (0.16 * exp(-since * 0.30) * cos(since * 0.55) if since >= 0 else 0.0)      # the last stroke is a blow: all of the word jumps
		_brush.draw_set_transform((w.at as Vector2) * (1.0 - pops), 0.0, Vector2.ONE * pops)
		for layer: Array in [[1.75, RIM], [1.0, WET if since >= 0 and since < 3 else INK], [0.34, WET]]:
			for s: Dictionary in w.strokes:
				var part := drawn(s, w.age)
				if part > 0.0:
					TduFx._strip(_brush, s.line, s.wide * layer[0], Color(layer[1], left), Vector3(0.7, 1.0, 0.45), part)
	_brush.draw_set_transform(Vector2.ZERO)


## Where its point is and how high above the paper: [place, lifted 0 to 1], or [] when he is done.
static func point_of(w: Dictionary) -> Array:
	var age: float = w.age
	var last: Dictionary = {}
	for s: Dictionary in w.strokes:
		if age <= s.to:
			if age >= s.from or last.is_empty():
				return [s.line[roundi((s.line.size() - 1) * drawn(s, age))], 0.0]
			var u := smoothstep(last.to, s.from, age)
			return [(last.line[-1] as Vector2).lerp(s.line[0], u), sin(PI * u)]
		last = s
	return []


func _paint_pencil() -> void:
	for d in drops:
		var r: float = d.size * (1.0 - d.age / 26.0)
		var way: Vector2 = d.v * 1.5
		for one: Array in [[5.0, RIM], [0.0, INK]]:
			_pencil.draw_line(d.at - way, d.at, one[1], r + one[0])
			_pencil.draw_circle(d.at, r * 0.7 + one[0] * 0.5, one[1])
	for w in words:
		if not w.pencil:
			continue
		var on := point_of(w)
		var turn := -0.62 + 0.10 * sin(w.age * 0.9)
		var place := Vector2.ZERO
		if on.is_empty():                                    # thrown away over his shoulder
			var t: float = w.age - w.ends
			place = (w.strokes[-1].line[-1] as Vector2) + Vector2(26.0 * t, -34.0 * t + 1.9 * t * t)
			turn += t * 0.34
		else:
			place = on[0] + Vector2(0, -26.0 * on[1])
			var comes := 1.0 - smoothstep(0.0, 7.0, w.age)
			place += Vector2(520, -520) * comes
		var k: float = w.high / 300.0
		_pencil.draw_set_transform(place, turn + PI * 0.5, Vector2.ONE * k)
		_draw_pencil()
	_pencil.draw_set_transform(Vector2.ZERO)


## Lying along x to the left... its point is the middle, the shaft goes up from it.
func _draw_pencil() -> void:
	const LONG := 430.0
	const HALF := 23.0
	var rim := PackedVector2Array([Vector2(7, 0), Vector2(-62, -HALF - 7), Vector2(-LONG - 7, -HALF - 7), Vector2(-LONG - 7, HALF + 7), Vector2(-62, HALF + 7)])
	_pencil.draw_colored_polygon(rim, RIM)
	_pencil.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(-60, -HALF), Vector2(-60, HALF)]), Color("eec690"))
	_pencil.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(-24, -9), Vector2(-24, 9)]), Color("3a3a44"))
	_pencil.draw_rect(Rect2(-LONG + 62, -HALF, LONG - 122, HALF * 2), Color("f58a2e"))
	_pencil.draw_rect(Rect2(-LONG + 62, -HALF, LONG - 122, 13), Color("ffb868"))
	_pencil.draw_rect(Rect2(-LONG + 62, HALF - 12, LONG - 122, 12), Color("cf6420"))
	_pencil.draw_rect(Rect2(-LONG + 40, -HALF, 24, HALF * 2), Color("b9bcc6"))
	_pencil.draw_rect(Rect2(-LONG, -HALF, 40, HALF * 2), Color("ee9a96"))
