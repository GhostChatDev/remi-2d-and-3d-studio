class_name DuelWarn
extends Node2D
## The three warnings of a duel, each with a shape, a colour and (RemiDuelSounds) a sound of its own, as if drawn with a brush over the one who warns and where the blow will go:
##   thrust: a red arrow, long and level       step into it         sweep: a blue sickle that lies on the ground       leap       grab: an open plum claw round Remi       get away
## A ring round the sign closes while the time runs out. The shape alone says it, for whoever does not see the colours.
##   DuelWarn.on(foe)

const COLOURS: Dictionary = {"thrust": Color("#f0512e"), "sweep": Color("#5cb8f5"), "grab": Color("#d56be0")}
const INK: Color = Color("#241d2b")
const LIGHT: Color = Color("#fff4dc")
const GOES: int = 10                       # steps in which it goes after the contact

var foe: CmbFoe
var what: String = ""
var t: int = 0
var long: int = 1
var _out: int = 0


static func on(who: CmbFoe) -> DuelWarn:
	var w := DuelWarn.new()
	w.foe = who
	w.top_level = true
	w.z_index = 15
	who.danger_shown.connect(func(_f: CmbFoe, danger: String, steps: int) -> void:
		w.what = danger
		w.long = maxi(steps, 1)
		w.t = 0
		w._out = 0)
	who.add_child(w)
	return w


func _physics_process(_delta: float) -> void:
	if what == "":
		return
	if ActStep.running():
		t += 1
		if t > long or not foe.st in ["warn", "attack"]:
			_out += 1
		if _out > GOES:
			what = ""
	queue_redraw()


func _draw() -> void:
	if what == "":
		return
	var h := foe.hero_px
	var c: Color = COLOURS[what]
	var u := clampf(t / float(long), 0.0, 1.0)
	var on := smoothstep(0.0, 7.0, t) * (1.0 - _out / float(GOES + 1))
	var feet := foe.drawn_at()
	var way := float(foe.facing)
	var at := feet + Vector2(way * 0.10, -1.0) * Vector2(h, foe.size.y + 0.30 * h)
	var big := h * 0.17 * (1.0 + 0.45 * (1.0 - smoothstep(0.0, 9.0, t)) + 0.05 * sin(t * 0.5))
	draw_circle(at, big * 1.18, Color(INK, 0.80 * on), true, -1.0, true)
	draw_arc(at, big * (1.32 + 0.75 * (1.0 - u)), 0.0, TAU, 48, Color(INK, 0.55 * on), h * 0.022, true)
	draw_arc(at, big * (1.32 + 0.75 * (1.0 - u)), 0.0, TAU, 48, Color(c, on), h * 0.012, true)
	call("_" + what, at, big, way, c, on)
	call("_goes_" + what, feet, h, way, c, on * (0.35 + 0.65 * u), u)


## A stroke of a brush: thick in the middle, with a dark edge.
func _brush(points: PackedVector2Array, wide: float, c: Color, on: float, tip: float = 0.0) -> void:
	for layer: Array in [[Color(INK, on), 1.0 + 0.9], [Color(c, on), 1.0], [Color(LIGHT, on * 0.75), 0.30]]:
		var last := []
		var n := points.size() - 1
		for i in n + 1:
			var along := (points[mini(i + 1, n)] - points[maxi(i - 1, 0)]).orthogonal().normalized()
			var k := i / float(n)
			var w: float = wide * float(layer[1]) * maxf(pow(sin(PI * clampf(k * 0.92 + 0.06, 0.0, 1.0)), 0.55), tip * k) * 0.5
			var both := [points[i] + along * w, points[i] - along * w]
			if not last.is_empty() and w > 0.05:
				draw_primitive([last[0], both[0], both[1]], [layer[0], layer[0], layer[0]], [])
				draw_primitive([last[0], both[1], last[1]], [layer[0], layer[0], layer[0]], [])
			last = both


func _bow(middle: Vector2, r: Vector2, from: float, to: float, n: int = 18) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		out.append(middle + Vector2.from_angle(lerpf(from, to, i / float(n))) * r)
	return out


func _head(at: Vector2, size_: float, way: Vector2, c: Color, on: float) -> void:
	var side := way.orthogonal()
	for layer: Array in [[Color(INK, on), 1.28], [Color(c, on), 1.0]]:
		var k: float = layer[1]
		draw_colored_polygon([at + way * size_ * k, at - way * size_ * 0.55 * k + side * size_ * 0.72 * k, at - way * size_ * 0.18 * k, at - way * size_ * 0.55 * k - side * size_ * 0.72 * k], layer[0])


# --- the signs -------------------------------------------------------------------------------------------------------------------------------------

func _thrust(at: Vector2, big: float, way: float, c: Color, on: float) -> void:
	_brush(PackedVector2Array([at - Vector2(way * big * 0.85, 0), at, at + Vector2(way * big * 0.3, 0)]), big * 0.34, c, on, 1.0)
	_head(at + Vector2(way * big * 0.34, 0), big * 0.60, Vector2(way, 0), c, on)


func _sweep(at: Vector2, big: float, way: float, c: Color, on: float) -> void:
	_brush(_bow(at - Vector2(0, big * 0.30), Vector2(big * 0.90 * way, big * 0.82), PI * 0.98, 0.10), big * 0.40, c, on)
	draw_line(at + Vector2(-big * 0.8, big * 0.78), at + Vector2(big * 0.8, big * 0.78), Color(LIGHT, on), big * 0.10, true)


func _grab(at: Vector2, big: float, way: float, c: Color, on: float) -> void:
	for k: float in [-1.0, 1.0]:
		_brush(_bow(at + Vector2(way * big * 0.10, 0), Vector2(big * 0.78 * way, big * 0.82 * k), PI * 1.02, 0.28), big * 0.34, c, on)
	draw_circle(at + Vector2(way * big * 0.12, 0), big * 0.17, Color(LIGHT, on), true, -1.0, true)


# --- where the blow will go ------------------------------------------------------------------------------------------------------------------------

func _goes_thrust(feet: Vector2, h: float, way: float, c: Color, on: float, u: float) -> void:
	var y := feet.y - h * 0.52
	var from := feet.x + way * h * 0.75
	var to := from + way * h * lerpf(0.25, 1.05, smoothstep(0.0, 0.55, u))
	var line := PackedVector2Array()
	for i in 9:
		line.append(Vector2(lerpf(from, to, i / 8.0), y + sin(i * 1.7 + t * 0.2) * h * 0.004))
	_brush(line, h * 0.028, c, on * 0.9, 1.0)
	_head(Vector2(to, y), h * 0.055, Vector2(way, 0), c, on)


func _goes_sweep(feet: Vector2, h: float, way: float, c: Color, on: float, u: float) -> void:
	var to := lerpf(PI * 0.95, 0.05, smoothstep(0.0, 0.6, u))
	_brush(_bow(feet + Vector2(way * h * 0.35, -h * 0.05), Vector2(way * h * 1.05, h * 0.13), PI * 0.98, to), h * 0.045, c, on * 0.9)


func _goes_grab(_feet: Vector2, h: float, way: float, c: Color, on: float, u: float) -> void:
	var he := foe.target()
	if he == null:
		return
	var at := he.position - Vector2(0, h * 0.55)
	var r := h * lerpf(0.62, 0.40, u)
	for k: float in [-1.0, 1.0]:
		_brush(_bow(at, Vector2(-way * r, r * 1.15 * k), PI * 0.80, PI * 0.22), h * 0.040, c, on * 0.85)
