class_name PntFrogRule
extends RefCounted
## The one rule for his pencil, his hands and his face, whatever he does and whatever he comes out of. PntFrogSolve asks it last, in every step outside of a blow:
##   1. in the picture, and on the way from the last picture to this one, the pencil crosses neither an eye nor his mouth;
##   2. against his hips a hand goes GOES a picture at most;
##   3. his far hand stays on its side of the near one as long as it holds the shaft.
## What a pose wants is only where the pencil is going: here it goes as far as the rule lets it, and the rest in the next step. When the straight way is closed it feels for one beside it.

const GOES: float = 0.0445                 # body heights a step: 12 px of the picture at 240 px, and a little for what stands nearer to us
const DUCKS: float = 0.013                 # and his head makes room for the pencil by so much a step, 3 px: softly
const BOWS: Vector2 = Vector2(0.034, 0.13)            # and if there is no other way, so much a step, and so far
const PALM: float = 0.055                  # half the width of an open hand
const TURNS: float = 24.0                  # degrees a step at most
const AIR: float = 0.003                   # so much more than touching it stays away from eye and mouth
const OVER_SHOULDER: float = 0.20          # on his back he takes hold of it so much higher than where it lies at his chest
const BEHIND: float = 0.08                 # what is not farther away than this behind an eye counts as before it
const PARTS: Array[float] = [1.0, 0.75, 0.5, 0.25, 0.0]
const BESIDE: Array[float] = [0.0, 1.0, -1.0, 2.0, -2.0, 3.0, 4.0, -3.0]        # eighths of a circle beside the straight way
const FANS: Array[float] = [0.0, 8.0, -8.0, 16.0, -16.0, 24.0, -24.0]         # degrees beside the wanted turn

var hand: Vector3 = Vector3.INF            # from his hips, in the step before
var way: Vector3 = Vector3.UP
var slide: float = 0.0
var palms: Dictionary = {}                 # "l", "r": where his palms were then, from his hips
var rests: Vector3 = Vector3.ZERO          # where his head would be if there were no pencil
var ducked: Vector3 = Vector3.ZERO         # and how far it is from there
var late: float = 0.0                      # so far the pencil is behind what the pose wants: body heights, and a radian counts a third
var reaches: Vector3 = Vector3.INF        # where his near hand reaches for the pencil
var _was_on: String = ""                  # "back", "ground": there it is and he does not hold it
var _back: Vector2 = Vector2.ZERO
var haste: float = 1.0                     # in a blow he flows into the next thing: so much quicker than the rule has it
var closed: int = 0                        # steps in which the straight way was closed


func drop() -> void:
	hand = Vector3.INF
	palms.clear()


func mirror() -> void:
	if hand != Vector3.INF:
		hand.x = -hand.x
	for side: String in palms:
		palms[side].x = -palms[side].x
	way.x = -way.x
	ducked.x = -ducked.x


## Whatever made his head go aside for the pencil: it goes there step by step.
func ducks(s: PntFrogSolve) -> void:
	var head: int = s.fig.id.head
	var by := s.spot[head] - rests
	var soft := ducked.move_toward(by, DUCKS) if hand != Vector3.INF else by
	if soft != by:
		for b: String in ["head"] + PntFrogSolve.HIS_FACE_BONES:
			s.spot[s.fig.id[b]] += soft - by
	ducked = soft


## His near hand had let go of it. On his back it stays there until his hand has come over his shoulder and has it; from the ground his toes flick it up to his hand.
func takes(s: PntFrogSolve, p: PackedFloat32Array, middle: Vector3, tumble: Basis) -> void:
	reaches = Vector3.INF
	var free := s.slung > 0.0 or s.loose != Vector3.INF
	if s.slung >= 0.99:
		_back = Vector2(s.slung_at, s.slung_stands)
		_was_on = "back"
	elif p[PntPose.DROP] >= 0.99 and s.loose != Vector3.INF:
		_was_on = "ground"
	elif _was_on == "" or free and _was_on == "ground" or not palms.has("r"):
		return
	else:
		if _was_on == "back":
			s.slung = 1.0
			s.slung_at = _back.x
			s.slung_stands = _back.y
			reaches = s.spot[0] + hand + way * OVER_SHOULDER
		else:
			reaches = middle + tumble * PntPose.vec(p, PntPose.HAND_R)
		if (s.spot[0] + palms.r as Vector3).distance_to(reaches if _was_on == "back" else s.spot[0] + hand) < GOES * haste:        # he has it
			if _was_on == "back":
				hand += way * OVER_SHOULDER
				slide += OVER_SHOULDER
			_was_on = ""
			reaches = Vector3.INF
			s.slung = 0.0
			s._slides = slide
		late = 1.0


## Where the pencil may be in this step -> [near hand, way]. to, there: where the pose wants it.
func lets(s: PntFrogSolve, to: Vector3, there: Vector3, ends: Vector2) -> Array:
	var got := _lets(s, to, there, ends)
	_bows(s, got[0], got[1], ends)
	late = (to as Vector3).distance_to(got[0]) + 0.33 * there.angle_to(got[1])
	return got


func _lets(s: PntFrogSolve, to: Vector3, there: Vector3, ends: Vector2) -> Array:
	var seat := s.spot[0]
	if hand == Vector3.INF:
		return [to, there]
	var was := seat + hand
	var looks := PntFrogHold.face(s)
	var step := (to - was).limit_length(GOES * haste)
	var by := rad_to_deg(way.angle_to(there))
	var goal := there if by <= TURNS * haste or way.dot(there) < -0.99 else way.slerp(there, TURNS * haste / by).normalized()
	if _free(was, was + step, goal, ends, s._slides, looks, seat) <= 0.0:
		closed = 0
		return [was + step, goal]
	closed += 1
	# not straight: every way beside it, the one that brings him nearest to where he wants to be
	var best := INF
	var out := [was, way]
	var axis := way.cross(there)
	axis = axis.normalized() if axis.length() > 0.02 else Vector3.BACK
	var ahead := step.normalized() if step.length() > 0.004 else Vector3.UP
	var side := Vector3(-ahead.y, ahead.x, 0.0)
	side = side.normalized() if side.length() > 0.1 else Vector3.RIGHT
	for turn_: float in FANS:
		var w := goal if turn_ == 0.0 else goal.rotated(axis if absf(turn_) < 20.0 else Vector3.BACK, deg_to_rad(turn_))
		if rad_to_deg(way.angle_to(w)) > TURNS * haste + 1.0:
			continue
		for b: float in BESIDE:
			var d := ahead * cos(b * PI * 0.25) + side * sin(b * PI * 0.25)
			for part: float in [1.0, 0.5] if b != 0.0 else PARTS:
				var at := was + (step * part if b == 0.0 else d * GOES * haste * part)
				var deep := _free(was, at, w, ends, s._slides, looks, seat)
				var costs := deep * 40.0 + at.distance_to(to) + 0.30 * w.angle_to(there) + 0.06 * w.angle_to(way)
				if costs < best - 0.0005:
					best = costs
					out = [at, w]
	return out


## What the pencil still hides then, his head takes out of its way: beside the shaft, to the side that is nearer, and later softly back.
func _bows(s: PntFrogSolve, at: Vector3, w: Vector3, ends: Vector2) -> void:
	var a := at + w * (ends.x - s._slides)
	var b := at + w * (ends.y - s._slides)
	var looks := PntFrogHold.face(s)
	if _hidden(looks, a, b) <= 0.0:
		return
	var pa := PntSolve.seen(a) * Vector2(1, -1)
	var pb := PntSolve.seen(b) * Vector2(1, -1)
	var u := (pb - pa).normalized()
	var n := u.orthogonal()
	var left := 0.0
	var right := 0.0
	for one: Array in looks:
		var c: Vector2 = (one[1] as Vector2) - pa
		if c.dot(u) < -float(one[2]) or c.dot(u) > pa.distance_to(pb) + float(one[2]):
			continue
		var far := PntFrogHold.R + float(one[2]) + AIR
		left = maxf(left, far - c.dot(n))
		right = maxf(right, far + c.dot(n))
	var by := n * (left if left <= right else -right)
	by = by.limit_length(BOWS.x)
	var to := (ducked + Vector3(by.x, by.y, 0.0)).limit_length(BOWS.y) - ducked
	for bone: String in ["head"] + PntFrogSolve.HIS_FACE_BONES:
		s.spot[s.fig.id[bone]] += to


## How much of his face the pencil hides there or on the way there, body heights; 0: nothing.
func _free(was: Vector3, at: Vector3, w: Vector3, ends: Vector2, on: float, looks: Array, seat: Vector3) -> float:
	var a1 := at + w * (ends.x - on)
	var b1 := at + w * (ends.y - on)
	var deep := _hidden(looks, a1, b1)
	if deep > 0.0:
		return deep
	return _between(looks, was + way * (ends.x - slide), was + way * (ends.y - slide), a1, b1)


## The same only for the way there, from where the pencil was in the last step.
func crosses(s: PntFrogSolve, at: Vector3, w: Vector3, ends: Vector2, looks: Array) -> float:
	var was := s.spot[0] + hand
	return _between(looks, was + way * (ends.x - slide), was + way * (ends.y - slide), at + w * (ends.x - s._slides), at + w * (ends.y - s._slides), 0.004)


static func _between(looks: Array, a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3, much: float = 0.012) -> float:
	var deep := 0.0
	for u: float in [0.25, 0.5, 0.75]:
		deep = maxf(deep, _hidden(looks, a0.lerp(a1, u), b0.lerp(b1, u)) - much)
	return deep


static func _hidden(looks: Array, a: Vector3, b: Vector3) -> float:
	var pa := PntSolve.seen(a) * Vector2(1, -1)
	var pb := PntSolve.seen(b) * Vector2(1, -1)
	var d := pb - pa
	var long := maxf(d.length_squared(), 0.0001)
	var deep := 0.0
	for one: Array in looks:
		var c: Vector2 = one[1]
		var u := clampf((c - pa).dot(d) / long, 0.0, 1.0)
		var off := PntFrogHold.R + float(one[2]) + AIR - (pa + d * u).distance_to(c)
		if off > deep and lerpf(a.z, b.z, u) + PntFrogHold.R + BEHIND >= one[3]:
			deep = off
	return deep


## This step is over: so it is now.
func keeps(s: PntFrogSolve, at: Vector3, w: Vector3, on: float) -> void:
	ducked = s.spot[s.fig.id.head] - rests
	hand = at - s.spot[0]
	way = w
	slide = on


## Where on the shaft a hand takes hold in this step, as a part of its length: as near to where it wants to be as the rule lets it. NAN: the shaft is too far away, the hand has to come first.
func holds(s: PntFrogSolve, side: String, want: float, long: float, least: float, most: float) -> float:
	var was: Vector3 = palms.get(side, Vector3.INF)
	if was == Vector3.INF:
		return want
	var d := s.spot[0] + was - s.spot[s.fig.id.weapon]
	var mid := d.dot(s.weapon_way)
	var off := d.length_squared() - mid * mid
	if off >= GOES * GOES * haste * haste:                       # the near hand never lets go
		return clampf(mid / long, least, most) if side == "r" else NAN
	var half := sqrt(GOES * GOES * haste * haste - off)
	var got := clampf(want, (mid - half) / long, (mid + half) / long)
	return NAN if side == "l" and (got < least or got > most) else clampf(got, least, most)


## A hand that is on its way: no further than the rule lets it go.
func goes(s: PntFrogSolve, side: String, to: Vector3) -> Vector3:
	var was: Vector3 = palms.get(side, Vector3.INF)
	if was == Vector3.INF:
		return to
	var at := s.spot[0] + was + (to - s.spot[0] - was).limit_length(GOES * haste)
	return s.spot[0] + was + (_beside_eyes(s, at) - s.spot[0] - was).limit_length(GOES * haste)


## An empty hand goes round his eyes, not over them.
func _beside_eyes(s: PntFrogSolve, at: Vector3) -> Vector3:
	for one: Array in PntFrogHold.face(s):
		if not (one[0] as String).begins_with("eye") or at.z < float(one[3]) - 0.04:
			continue
		var d := PntSolve.seen(at) * Vector2(1, -1) - (one[1] as Vector2)
		var need: float = one[2] + PALM
		if d.length() < need:
			d = d.normalized() if d.length() > 0.01 else Vector2(0.9, -0.44)
			var off := (one[1] as Vector2) + d * need - PntSolve.seen(at) * Vector2(1, -1)
			at += Vector3(off.x, off.y, 0.0)
	return at


## How far that palm has to come back, as it lies now, so that it did not go too far.
func back(s: PntFrogSolve, side: String) -> Vector3:
	var was: Vector3 = palms.get(side, Vector3.INF)
	if was == Vector3.INF:
		return Vector3.ZERO
	var by := s._palm(side) - s.spot[0] - was
	return by.limit_length(GOES * haste) - by


## And there it is now.
func lies(s: PntFrogSolve) -> void:
	for side: String in ["l", "r"]:
		palms[side] = s._palm(side) - s.spot[0]
