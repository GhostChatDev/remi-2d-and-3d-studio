class_name FxGather
extends Node2D
## The light on the blade while the blow of a held button gathers (ActFeel.gather): strokes run to it from all sides, the edge fills from the fist
## to the tip, and when it is ready it burns white with a star at its point, until the blow is through. FxFeel hangs it up by itself.
##   gather.step(hand, tip, part, coiled)       part 0 to 1; coiled: he still gathers. Every step, also while a hit holds the time

const STROKES: int = 9
const BEAT: float = 32.0               # steps of one swell of the light: slower than two in a second, nothing flickers

var tall: float = 1.0                  # times 60 px
var colours: PackedColorArray          # the five of the blade, dark to light
var part: float = 0.0
var calm: bool = false                 # less motion: the light stays, nothing flies or swells
var _coiled: bool = false
var _hand: Vector2
var _tip: Vector2
var _clock: int = 0


func step(hand: Vector2, tip: Vector2, how_far: float, coiled: bool) -> void:
	if part <= 0.0 and how_far <= 0.0:
		return
	part = how_far
	_coiled = coiled
	_hand = hand.round()
	_tip = tip.round()
	_clock = _clock + 1 if part > 0.0 else 0
	queue_redraw()


func _draw() -> void:
	if part <= 0.0 or colours.size() < 5 or _hand.distance_to(_tip) < 4.0:
		return
	var full := part >= 1.0
	var swell := 1.0 if calm else 0.85 + 0.15 * sin(_clock * TAU / BEAT)
	if _coiled and not calm:
		_strokes(full)
	var wide := tall * swell * (1.0 if full else 0.55)
	_leaf(part * 1.12, 5.4 * wide, colours[1])
	_leaf(part * 1.05, 3.8 * wide, colours[2])
	_leaf(part, 2.2 * wide, colours[4])
	if full:
		for way: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
			var long := (way * 10.0 * tall * swell).round()
			draw_line(_tip - long, _tip + long, colours[3], 1.0)
			draw_line(_tip - long * 0.5, _tip + long * 0.5, colours[4], maxf(2.0, 2.4 * tall))


## A blade of light: thin at the fist, widest behind the middle, a point at the end.
func _leaf(far: float, wide: float, colour: Color) -> void:
	var to := _hand.lerp(_tip, far)
	if _hand.distance_to(to) > 3.0:
		var side := (_tip - _hand).normalized().orthogonal() * wide
		var belly := _hand.lerp(to, 0.6)
		draw_colored_polygon(PackedVector2Array([_hand - side * 0.3, belly - side, to, belly + side, _hand + side * 0.3]), colour)


## Each comes from its own side, slow at first; when the blow is ready they come faster.
func _strokes(full: bool) -> void:
	for i in STROKES:
		var way := fmod(_clock / (9.0 if full else 14.0) + i / float(STROKES), 1.0)
		var to := _hand.lerp(_tip, 0.3 + 0.7 * fmod(i * 0.37, 1.0))
		var out := Vector2.from_angle(i * 2.4)
		var from := to + out * lerpf(38.0, 3.0, way * way) * tall
		draw_line(from.round(), (from + out * lerpf(3.0, 8.0, way) * tall).round(), colours[2 if way < 0.4 else 3], maxf(1.0, (1.0 if way < 0.4 else 1.7) * tall))
