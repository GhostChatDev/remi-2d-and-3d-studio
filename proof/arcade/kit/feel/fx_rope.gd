class_name FxRope
extends Node2D
## A loose thing that hangs on the hero: the tail of a hood with a weight at its end, a scarf, a braid. It is dragged by his speed, thrown by turns
## and blows, moved by the wind (FxWind), swings past him when he stops, and settles last. Drawn like the body: dark line, shade, body, light.
##   in FxStyle:  "loose": [{"kind": "tail", "ramp": ["3a0d2c", "86182f", "cc3329", "f4662f", "ffb35e"]}]      what is not named comes from KINDS
##   alone:  var r := FxRope.make({"kind": "scarf"}); add_child(r); r.step(neck, facing, ground_y) in every step

## at: point of the hero (look_points) it hangs on, off: px from there; both facing right. way: where it wants to leave the body. long: px.
## wide: px across, from root to end. links: more are softer. weight: of the end, 1 is as heavy as the rest. stiff: of its root. air: how much
## the air holds it. whip: how hard a blow of the hero throws it. end: "drop" (a heavy drop in `end_ramp`), "cut" or "".
const KINDS: Dictionary = {
	"tail": {"at": "neck", "off": [-3, -2], "way": [-1.0, -0.15], "long": 48.0, "links": 8, "wide": [6.0, 5.2, 4.0, 3.2, 2.6], "weight": 3.5, "stiff": 0.35, "air": 0.15, "whip": 3.6, "end": "drop"},
	"scarf": {"at": "neck", "off": [-2, 0], "way": [-1.0, 0.2], "long": 44.0, "links": 9, "wide": [5.0, 6.0, 6.5, 6.0, 5.0], "weight": 1.0, "stiff": 0.2, "air": 0.2, "whip": 4.0, "end": "cut"},
	"braid": {"at": "neck", "off": [-3, -4], "way": [-0.6, 0.8], "long": 26.0, "links": 6, "wide": [5.0, 5.0, 4.4, 3.6, 2.4], "weight": 1.6, "stiff": 0.3, "air": 0.18, "whip": 3.0, "end": "drop"},
}
const PULL: float = 0.34               # px a step and step, down
const FASTEST: float = 14.0            # px a step a point may go
const FAR: float = 60.0                # the root jumped farther than this: it hangs there at once

var data: Dictionary = {}
var ramp: PackedColorArray = FxStyle.ramp(["3a0d2c", "86182f", "cc3329", "f4662f", "ffb35e"])
var end_ramp: PackedColorArray = FxStyle.ramp(["3a1a2a", "7e4526", "c07f2c", "f2c04f", "fff3b0"])
var tall: float = 1.0
var turns: int = 3                     # of keeping its length; more is firmer
var side: int = 1                      # where the hero looks
var p: PackedVector2Array = []         # in the world, from the root to the end
var _old: PackedVector2Array = []
var _ink := FxInk.new()


static func make(what: Dictionary, how_tall: float = 1.0) -> FxRope:
	var r := FxRope.new()
	if not KINDS.has(what.get("kind", "tail")):
		push_error("FxRope: there is no kind '%s'" % what.kind)
	r.data = (KINDS.get(what.get("kind", "tail"), KINDS.tail) as Dictionary).merged(what, true)
	r.tall = how_tall
	for id: String in ["ramp", "end_ramp"]:
		if what.has(id):
			r.set(id, FxStyle.ramp(what[id]))
	return r


func link() -> float:
	return float(data.long) * tall / int(data.links)


func way() -> Vector2:
	return Vector2(data.way[0] * side, data.way[1]).normalized()


## At once in its place, hanging: at the start, after a door.
func hang(root: Vector2) -> void:
	p.resize(int(data.links) + 1)
	p[0] = root
	for i in range(1, p.size()):
		p[i] = p[i - 1] + way().lerp(Vector2.DOWN, minf(i * 0.4, 1.0)).normalized() * link()
	_old = p.duplicate()


## Throws its end: px a step.
func kick(v: Vector2) -> void:
	for i in p.size():
		var k := float(i) / (p.size() - 1)
		_old[i] -= v * k * k


func step(root: Vector2, looks: int, ground: float = INF) -> void:
	side = looks
	if p.is_empty() or p[0].distance_to(root) > FAR * tall:
		hang(root)
	var last := p.size() - 1
	var long := link()
	var wind := Vector2(FxWind.at(p[last].x) * tall * 2.0, 0.0)
	var now := Engine.get_physics_frames() * 0.31
	for i in range(1, p.size()):
		var v := (p[i] - _old[i]).limit_length(FASTEST * tall)
		var heavy: float = data.weight if i == last else 1.0
		var air: float = float(data.air) / heavy
		v += (wind - v) * air + Vector2(0, PULL * tall)
		v.y += 0.22 * tall * sin(now - i * 1.1) * minf(v.length() / (4.0 * tall), 1.0) / heavy     # fast cloth flutters
		_old[i] = p[i]
		p[i] += v
	p[0] = root
	_old[0] = root
	p[1] = p[1].lerp(root + way() * long, float(data.stiff))
	p[2] = p[2].lerp(p[1] + way() * long, float(data.stiff) * 0.35)
	for turn in turns:                 # keeps its length; the heavy end gives way last
		for i in range(1, p.size()):
			var d := p[i] - p[i - 1]
			var fix := d * (1.0 - long / maxf(d.length(), 0.01))
			var gives := 1.0 if i == 1 else (0.5 if i < last else 1.0 / (1.0 + float(data.weight)))
			p[i] -= fix * gives
			if i > 1:
				p[i - 1] += fix * (1.0 - gives)
	for i in range(1, p.size()):       # never off the neck, never into the ground
		p[i] = p[i - 1] + (p[i] - p[i - 1]).limit_length(long)
		if p[i].y > ground - half(1.0):
			p[i].y = ground - half(1.0)
			_old[i] = _old[i].lerp(p[i], 0.4)
	queue_redraw()


## px from its middle line to its edge, at a place 0..1 of its length.
func half(k: float) -> float:
	var w: Array = data.wide
	var at := k * (w.size() - 1)
	return maxf(lerpf(w[int(at)], w[mini(int(at) + 1, w.size() - 1)], at - int(at)) * tall, 2.0) * 0.5


func _draw() -> void:
	if p.size() > 2:
		var line := FxInk.smooth(p, 2)
		line.resize(line.size() - (1 if data.end == "drop" else 0))
		ribbon(_ink, line, half, ramp, side)
		_end(line)
		_ink.flush(self)


## A round band along a line, as the body is drawn: the light falls on it from above and from where he looks.
static func ribbon(ink: FxInk, line: PackedVector2Array, wide: Callable, tones: PackedColorArray, looks: int) -> void:
	var lamp := Vector2(0.55 * looks, -0.83)
	var n := line.size()
	var out_a := PackedVector2Array()  # dark line, from edge to edge
	var out_b := PackedVector2Array()
	var a := PackedVector2Array()      # the band itself, from its bright edge to the other
	var b := PackedVector2Array()
	var body := PackedVector2Array()   # as far as its own colour goes, and its light
	var light := PackedVector2Array()
	for i in n:
		var along := (line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]).normalized()
		var up := along.orthogonal()
		var bright := up.dot(lamp)
		if bright < 0.0:
			up = -up
			bright = -bright
		var h: float = wide.call(float(i) / (n - 1))
		var end := line[i] + along * (1.0 if i == n - 1 else (-1.0 if i == 0 else 0.0))
		out_a.append(end + up * (h + 1.0))
		out_b.append(end - up * (h + 1.0))
		a.append(line[i] + up * h)
		b.append(line[i] - up * h)
		body.append(line[i] - up * h * 0.45 * bright)
		light.append(line[i] + up * h * (1.0 - 0.75 * bright))
	ink.band(out_a, out_b, tones[0])
	ink.band(a, b, tones[1])
	ink.band(a, body, tones[2])
	ink.band(a, light, tones[3])


func _end(line: PackedVector2Array) -> void:
	if data.end != "drop":
		return
	var along := (p[-1] - p[-2]).normalized()
	var across := along.orthogonal()
	if across.y > 0.0:
		across = -across
	var r := maxf(half(1.0) * 1.9, 2.0)
	var at := line[-1]
	for layer in 3:
		var g: float = [1.0, 0.0, 0.0][layer]
		var low: float = [1.0, 1.0, -0.1][layer]
		_ink.fan([at - along * (r * 0.5 + g), at + across * (r * 0.75 + g), at + along * r * 1.3 + across * (r + g), at + along * (r * 2.4 + g), at + along * r * 1.3 - across * (r + g) * low, at - across * (r * 0.75 + g) * low], end_ramp[[0, 1, 2][layer]])
	_ink.dot(at + along * r * 1.2 + across * r * 0.45, maxi(roundi(1.4 * tall), 1), end_ramp[4])
