class_name FxTrail
extends Node2D
## The light that a blade leaves: it lies where the blade really went, ends at the blade that is shown, is thin and open at its tail and goes out
## from there in steps. Drawn behind the body. Weight decides how thick it is and how long it stays.
##   trail.begin(weight)      in the first step that hits; then in every step that is not frozen:  trail.step(base, tip, still_hitting)
## FxFeel does that for a hero; call it yourself for the blade of a boss or for a claw.

const WIDE: Array[float] = [0.0, 0.34, 0.5, 0.68, 0.85]      # of the blade, by weight
const LIFE: Array[int] = [0, 5, 6, 8, 11]                    # steps until it is gone, after the blow
const FRESH: Array[int] = [0, 2, 2, 3, 4]                    # steps before its tail begins to go, while the blade goes on
const MOST: float = 3.6                # of a turn, 206 degrees: more would be a ring around the hero
const FLAT: float = 0.5                # a blow that turned less than this is a stab: a lens on its line
const FAR: float = 2.3                 # of a turn from one picture to the next: either way round is possible
const NEXT: float = 3.0                # px between two places of the way
## Each layer: its colour in the ramp, how far it reaches in, where it begins between tail (0) and blade (1).
const SKINS: Array[Vector3] = [Vector3(1, 1.0, 0.0), Vector3(2, 0.70, 0.07), Vector3(3, 0.42, 0.16), Vector3(4, 0.20, 0.30)]

var colours: PackedColorArray = FxStyle.ramp(["0f3a52", "23808a", "6fd3be", "c8fbe2", "ffffff"])
var over: String = ""                  # "over" or "under": which way round if two pictures lie so far apart that nobody can know it; "": the shorter way
var hands: PackedVector2Array = []     # the way so far, from the oldest place to the blade
var tips: PackedVector2Array = []
var ground: float = INF                # the light does not go through the floor
var lit: bool = false
var gone: int = 0                      # steps since the blow is over
var weight: int = 1
var _hand: Vector2                     # of the last step
var _tip: Vector2
var _known: bool = false
var _new: PackedInt32Array = []        # how many places each step has brought, the last ones
var _ink := FxInk.new()


func begin(how_heavy: int) -> void:
	weight = clampi(how_heavy, 1, 4)
	hands = [_hand] if _known else []
	tips = [_tip] if _known else []
	_new = []
	gone = 0
	lit = true


func step(hand: Vector2, tip: Vector2, live: bool) -> void:
	if lit and live and not tips.is_empty():
		_go_on(hand, tip)
	elif not tips.is_empty():
		lit = false
		gone += 1
		if gone > LIFE[weight]:
			clear()
	_hand = hand
	_tip = tip
	_known = true
	queue_redraw()


func clear() -> void:
	hands = []
	tips = []
	lit = false
	queue_redraw()


## So many places on the way of the tip, from the oldest to the blade.
func places(many: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in many if not tips.is_empty() else 0:
		out.append(tips[(tips.size() - 1) * i / (many - 1)])
	return out


## Where the hand was in the last step.
func hand_was() -> Vector2:
	return _hand


## No blade in this step: what comes next is not a way from here.
func forget() -> void:
	_known = false


## From the last place to this one around the hand, in short pieces.
func _go_on(hand: Vector2, tip: Vector2) -> void:
	var a := _tip - _hand
	var b := tip - hand
	var turn := a.angle_to(b)
	if over != "" and absf(turn) > FAR:
		var high := (a.rotated(turn * 0.5)).y < 0.0
		if high != (over == "over"):
			turn -= signf(turn) * TAU
	if _new.size() >= FRESH[weight]:            # its tail goes, half of the oldest step at a time
		var go := ceili(_new[0] * 0.5) if _new[0] > 5 else _new[0]
		hands = hands.slice(go)
		tips = tips.slice(go)
		_new[0] -= go
		if _new[0] == 0:
			_new.remove_at(0)
	var n := maxi(ceili(maxf(absf(turn) * b.length(), _tip.distance_to(tip)) / NEXT), 1)
	_new.append(n)
	for i in range(1, n + 1):
		var k := float(i) / n
		var at := _hand.lerp(hand, k)
		hands.append(at)
		var end := at + a.rotated(turn * k).normalized() * lerpf(a.length(), b.length(), k)
		tips.append(Vector2(end.x, minf(end.y, ground)))
	var all := 0.0
	for i in range(tips.size() - 1, 0, -1):
		all += absf((tips[i] - hands[i]).angle_to(tips[i - 1] - hands[i - 1]))
		if all > MOST:
			hands = hands.slice(i)
			tips = tips.slice(i)
			_new[0] = maxi(_new[0] - i, 0)
			break


## The part that is still seen, 1 all of it. It goes out in four pictures.
func left() -> float:
	return 1.0 if lit or tips.is_empty() else 1.0 - floorf(4.0 * (gone - 1) / LIFE[weight]) * 0.25


## The two edges of the light: [outer, inner], from tail to blade. For the picture, and for tests.
func shape(reach: float = 1.0, begins: float = 0.0) -> Array[PackedVector2Array]:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	if tips.size() < 3:
		return [outer, inner]
	var turned := 0.0
	var way := PackedFloat32Array([0.0])
	for i in range(1, tips.size()):
		turned += absf((tips[i] - hands[i]).angle_to(tips[i - 1] - hands[i - 1]))
		way.append(way[-1] + tips[i].distance_to(tips[i - 1]))
	var part := left()
	var from := lerpf(begins, 1.0, 1.0 - part * part)
	for i in tips.size():
		var k := (way[i] / maxf(way[-1], 0.01) - from) / (1.0 - from) if from < 1.0 else 0.0
		if k < 0.0:
			continue
		var steel := tips[i] - hands[i]
		var wide := WIDE[weight] * reach * pow(part, 1.5) * steel.length()
		if turned < FLAT:                      # a stab
			var across := (tips[-1] - tips[0]).orthogonal().normalized() * wide * 0.22 * sin(PI * pow(k, 1.6))
			outer.append(tips[i] + across)
			inner.append(tips[i] - across)
		else:
			outer.append(tips[i])
			inner.append(tips[i] - steel.normalized() * maxf(wide * _swell(k, 0.45 if lit else 1.0), 1.0 if reach == 1.0 else 0.0))     # no hole in its thin tail
	return [outer, inner]


## Thin where it began, widest shortly before the blade; `closed` 1: when the blade has gone on, it is pointed at that end too.
static func _swell(k: float, closed: float) -> float:
	return pow(k / 0.78, 1.5) if k < 0.78 else 1.0 - pow((k - 0.78) / 0.22, 2.0) * closed


func _draw() -> void:
	if tips.size() < 3:
		return
	for i in ceili(left() * SKINS.size()):               # the brightest goes first
		var edges := shape(SKINS[i].y, SKINS[i].z)
		_ink.band(edges[0], edges[1], colours[int(SKINS[i].x)])
	_ink.flush(self)
