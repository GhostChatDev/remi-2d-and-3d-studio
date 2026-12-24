class_name PntFrogGrip
extends RefCounted
## How the hands of the body "frog" hold a shaft: the one rule, for every move.
## A hand has a PLACE along the wood, 0 the end of the eraser, 1 the point, and a KIND. Poses say the place of the near hand ("slide") and how far from it the far one holds
## ("grip"), both in parts of the wood, so a longer or shorter pencil needs no other pose. Its length and thickness are one line of figure.txt ("weapon: pencil, long .., thick ..").
##   PntFrogGrip.along(ends, 0.5)      body heights from the bone of the wood to that place;      place_of(ends, y)  the way back
##   grip.moves(p, ends, quick)        one step of time: both hands go to the places this pose wants, softly
##   grip.at.r, .l    where they hold now     grip.off.r, .l   0 on the wood .. 1 farthest from it     grip.thumb.r, .l   1 to the point, -1 to the eraser
## A short way a hand slides: its fingers are loose and the wood runs through them. A long way, or to the other kind, it lets go, goes there in a small bow and takes hold again,
## and only one hand does so at a time.

## kind -> how far the fingers are closed (word "fingers" of a pose), and whether the thumb lies towards the eraser (word "thumbs")
const KINDS: Dictionary = {"over": Vector2(1.0, 0.0), "under": Vector2(1.0, 1.0), "sliding": Vector2(0.86, 0.0), "resting": Vector2(0.55, 0.0), "open": Vector2(0.0, 0.0)}
const HOME: Vector2 = Vector2(0.66, 0.33)  # near and far hand, about a third from each end
const EDGE: float = 0.06                   # of the wood: nearer to an end no hand holds
const APART: float = 0.115                 # of the wood: nearer to each other their fingers would be in each other
const SLIDES: float = 0.030                # of the wood a hand slides in a step
const RUNS: float = 0.125                  # and in a blow, where the wood shoots through it
const LETS_GO: float = 0.24                # a longer way than this it does not slide: it lets go and takes hold again
const STEPS: Vector2 = Vector2(7.0, 34.0)  # steps of such a way: at least, and for each length of the wood
const BOW: float = 0.070                   # body heights it goes away from the wood on it
const HAND_GOES: float = 0.075             # body heights a hand goes in a step against his hips, outside of blows
const NEAR: Vector2 = Vector2(0.012, 0.085)      # body heights from palm to wood: here the fingers are closed round it, and there still open
const ARM: Vector2 = Vector2(0.58, 1.04)   # parts of his arm: so near to his shoulder his hand comes, and so far
const OPENS: float = 0.10                  # a hand on its way to the wood: so far closed

var at: Dictionary = {"r": HOME.x, "l": HOME.y}
var off: Dictionary = {"r": 0.0, "l": 0.0}
var thumb: Dictionary = {"r": 1.0, "l": 1.0}
var runs: Dictionary = {"r": 0.0, "l": 0.0}      # how quickly the wood runs through it, 0 to 1
var _way: Dictionary = {}                  # side -> [step, steps, from place, thumb it goes to]
var begun: bool = false                    # it has gone a step: until then each pose is a new picture


static func along(ends: Vector2, place: float) -> float:
	return lerpf(ends.x, ends.y, place)


static func place_of(ends: Vector2, y: float) -> float:
	return inverse_lerp(ends.x, ends.y, y)


## What a pose wants: near and far place, both on the wood and never in each other.
static func wants(p: PackedFloat32Array) -> Vector2:
	var r := clampf(p[PntPose.SLIDE], EDGE, 1.0 - EDGE)
	return Vector2(r, beside(r, r + p[PntPose.GRIP], p[PntPose.GRIP]))


## The far hand beside the near one, on its side of it.
static func beside(near_: float, far_: float, side: float) -> float:
	var s := 1.0 if side > 0.0 else -1.0
	if (far_ - near_) * s < APART:
		far_ = near_ + s * APART
	return clampf(far_, EDGE, 1.0 - EDGE)


static func thumb_of(p: PackedFloat32Array, s: String) -> float:
	return -1.0 if p[PntPose.THUMBS + int(s == "l")] > 0.5 else 1.0


## At once, without a way: a pose that is only looked at.
func lies(p: PackedFloat32Array) -> void:
	var to := wants(p)
	at = {"r": to.x, "l": to.y}
	off = {"r": 0.0, "l": 0.0}
	runs = {"r": 0.0, "l": 0.0}
	thumb = {"r": thumb_of(p, "r"), "l": thumb_of(p, "l")}
	_way.clear()


func moves(p: PackedFloat32Array, quick: bool) -> void:
	begun = true
	var to := wants(p)
	for s: String in ["r", "l"]:
		var goal := to.x if s == "r" else to.y
		var turns := thumb_of(p, s)
		var holds_ := s == "r" or p[PntPose.BOTH] > 0.6
		var other := "l" if s == "r" else "r"
		if quick:
			_way.erase(s)
		elif not holds_:                          # a hand that holds nothing takes hold wherever it is wanted
			_way.erase(s)
			at[s] = goal
			thumb[s] = turns
		elif not _way.has(s) and not _way.has(other) and (absf(goal - at[s]) > LETS_GO or turns != thumb[s]) and p[PntPose.BOTH] > 0.6:
			_way[s] = [0.0, maxf(STEPS.x, absf(goal - at[s]) * STEPS.y), at[s]]
		var was: float = at[s]
		if _way.has(s):
			var w: Array = _way[s]
			w[0] += 1.0
			var u := minf(w[0] / w[1], 1.0)
			at[s] = lerpf(w[2], goal, smoothstep(0.12, 0.88, u))
			off[s] = sin(PI * u)
			if u >= 0.5:
				thumb[s] = turns
			if u >= 1.0:
				_way.erase(s)
				off[s] = 0.0
			runs[s] = 0.0
		else:
			if quick:
				thumb[s] = turns
			off[s] = move_toward(off[s], 0.0, 0.34)
			var most := RUNS if quick else SLIDES
			var by: float = goal - at[s]
			at[s] += clampf(by * (1.0 if quick else 0.34), -most, most) if absf(by) > 0.002 else by      # it comes to rest softly
			runs[s] = clampf(absf(at[s] - was) / SLIDES, 0.0, 1.0)


## The place on the shaft nearest to `want` that is not further than `far` from his shoulder. d: from the bone of the wood to that shoulder.
static func near_enough(want: float, d: Vector3, way: Vector3, far: float, long: float, ends: Vector2) -> float:
	var mid := d.dot(way)
	var beside_ := d.length_squared() - mid * mid
	var half := sqrt(maxf(far * far - beside_, 0.0))
	return clampf(clampf(want, (mid - half) / long, (mid + half) / long), along(ends, EDGE), along(ends, 1.0 - EDGE))


## Where a hand really was put, if the floor or his arm wanted it elsewhere.
func is_at(s: String, place: float) -> void:
	at[s] = place


## How far the fingers are closed: round the wood only where the wood is. gap: from palm to wood, body heights.
func closed(p: PackedFloat32Array, s: String, gap: float) -> float:
	var said := p[PntPose.FINGERS + int(s == "l")]
	var hold := minf(said, lerpf(1.0, KINDS.sliding.x, runs[s]))
	return lerpf(hold, OPENS, smoothstep(NEAR.x, NEAR.y, gap))


## His near hand as far from its shoulder as the arm can be: neither longer than it is nor folded up like a knife. INF: anything goes.
static func reached(hand: Vector3, shoulder: Vector3, arm: float, least: float = ARM.x) -> Vector3:
	if shoulder == Vector3.INF:
		return hand
	var d := hand - shoulder
	return shoulder + d.normalized() * clampf(d.length(), arm * least, arm * ARM.y) if d.length() > 0.01 else hand


## The word for what a hand does now, for tests and stages.
func kind(p: PackedFloat32Array, s: String) -> String:
	if off[s] > 0.05 or s == "l" and p[PntPose.BOTH] < 0.6:
		return "open"
	if p[PntPose.FINGERS + int(s == "l")] < 0.7:
		return "resting"
	if runs[s] > 0.25:
		return "sliding"
	return "over" if thumb[s] > 0.0 else "under"
