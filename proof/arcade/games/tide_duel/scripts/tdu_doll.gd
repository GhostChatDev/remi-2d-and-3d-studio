class_name TduDoll
extends RefCounted
## Whoever is beaten drops, once and for good. Struck: he is thrown back, low, folds over the blow, comes down flat on his back, gives one short jolt and lies. Struck by nobody:
## his knees give way, he kneels for a breath, then falls on his face. Arms and legs hang on him like a doll's and come late. No rolling, no somersaults: one weight, one thud, stillness.
## Only a picture: the rules know nothing of it, and it is over when the next round begins.
##   doll = TduDoll.new(fighter, away)          in the step of the last blow; away: -1 or 1, a third word true: nobody struck him
##   doll.step()                                in every step of the rules; `said` tells what happened in it: "slam", "bump", "knees", "rest"

const G: float = 2.1                       ## px a step and step: twice what a jump has, he is heavy
const UP: float = 11.0                     ## px a step, off the ground
const AWAY: float = 17.0
const BACK: float = -90.0                  ## degrees: flat on his back; on his face 90
const JOLT: float = 0.17                   ## of his speed after he has come down: one short jolt
const KNEES: int = 16                      ## steps until his knees are on the floor
const KNEELS: int = 34                     ## and until he falls on his face
const KNEE_HIGH: Dictionary = {"person": 0.285, "frog": 0.20}         ## body heights his middle is over the floor then
const ROOM: float = 0.95                   ## body heights between the two in which he can fall on his face
const FROM_EDGE: float = 120.0             ## px: he stops before the grass at the end of the stage hides him
const REACH: Dictionary = {"person": [0.33, 0.47], "frog": [0.34, 0.42]}        ## body heights, arm and leg
const MIDDLE: float = 0.08                 ## body heights from his hips up: round this he turns
const HIPS: float = 0.50                   ## body heights they are up when he stands
const HEADS: Dictionary = {"remi": [0.13, 0.17], "nerin": [0.07, 0.10], "toll_keeper": [0.08, 0.12], "warden": [0.10, 0.11], "fisher": [0.08, 0.12]}       ## its middle over its joint, and how thick it is with hair and hat

var f: TduFighter
var said: Array[Dictionary] = []           ## [{"what", "at"}] of this step
var at: Vector2                            # his middle, px of the world
var v: Vector2
var angle: float = 0.0                     # degrees, minus: over his back
var spin: float = 0.0
var lies: int = -1                         ## steps since he came to rest, -1: he still falls
var flat: float = 0.0                      # how much flatter he is drawn
var flat_v: float = 0.0
var landed: int = 0
var kneels: bool = false                   ## nobody struck him: he falls forwards
var clock: int = 0
var way: float                             # he looks this way: 1 right
var peak: float = 0.0                      ## px over the floor that he will reach: for the camera
var hips: float = HIPS                     ## body heights: his hips over what the figure takes for the floor
var low: bool = true                       ## then his cloth and what he holds know the ground
var tips: Array[Vector2] = []              # hands and feet, px of the world
var _tv: Array[Vector2] = []
var _floor: float = 0.0
var _foot_x: float = 0.0
var _stood: float = HIPS
var _bend: float = 0.0
var _bend_v: float = 0.0
var _weapon: float = 60.0                  # degrees in the picture
var _was: PntTake


func _init(of: TduFighter, away: float, by_himself: bool = false) -> void:
	f = of
	kneels = by_himself
	way = float(f.facing)
	if away * way > 0.0 and not kneels:        # struck, he always flies backwards
		way = -away
	_floor = f.floor_y - (f.sim.floor_[f.body.who] if not f.sim.flies(f.body) else 0) * TduBook.PX
	if f.skin_.body != null and f.skin_.body.solve != null and not f.skin_.body.solve.spot.is_empty():       # from where his hips are now
		_stood = clampf(f.skin_.body.solve.spot[0].y, 0.20, HIPS)
	hips = _stood
	at = Vector2(f.position.x, minf(f.position.y, f.floor_y)) + Vector2(0, -(_stood + MIDDLE) * f.skin_.tall)
	_foot_x = f.position.x
	if not kneels:
		v = Vector2(-way * AWAY, -UP)
		var fall := maxf(_floor - 0.13 * f.skin_.tall - at.y, 0.0)
		spin = BACK / ((UP + sqrt(UP * UP + 2.0 * G * fall)) / G)       # flat exactly when he is down
		_bend_v = 9.0                          # he folds over the blow
	peak = f.floor_y - at.y + v.y * v.y / (2.0 * G)
	for i in 4:
		tips.append(at + _out(_rest(i)))
		_tv.append(v * 0.2)
		if kneels and i >= 2:                    # he stands
			tips[i] = Vector2(_foot_x + (0.05 if i == 2 else -0.07) * way * f.skin_.tall, _floor - 0.04 * f.skin_.tall)
	_was = f.skin_.take
	var t := Lays.new()
	t.doll = self
	f.skin_.take = t


func ends() -> void:
	if f.skin_ != null:
		f.skin_.take = _was
		f.skin_.mood = ""


## A place in his own space (ahead, up; body heights, from his middle) as a way in the world, px.
func _out(p: Vector2) -> Vector2:
	var a := deg_to_rad(angle)
	return Vector2((p.x * cos(a) + p.y * sin(a)) * way, -(p.y * cos(a) - p.x * sin(a))) * f.skin_.tall


func _in(d: Vector2) -> Vector2:
	var a := deg_to_rad(angle)
	var q := Vector2(d.x * way, -d.y) / f.skin_.tall
	return Vector2(q.x * cos(a) - q.y * sin(a), q.y * cos(a) + q.x * sin(a))


func _shoulder(i: int) -> Vector2:
	return Vector2(0.0, 0.22) if i < 2 else Vector2(0.0, -0.10)


## Where hands and feet would like to be: spread, as a doll lies.
func _rest(i: int) -> Vector2:
	return [Vector2(0.20, 0.34), Vector2(-0.14, 0.40), Vector2(0.22, -0.46), Vector2(-0.10, -0.52)][i]


func _reach(i: int) -> float:
	return float(REACH["person" if f.fig_is_person() else "frog"][0 if i < 2 else 1]) * f.skin_.tall


## How far down his trunk and head reach from his middle, px.
func _below() -> float:
	var tall := f.skin_.tall
	var head: Array = HEADS[f.id]
	var most := 0.0
	for ball: Array in [[Vector2(0, -0.08), 0.095], [Vector2(0, 0.14), 0.105], [Vector2(0.01, 0.30 + head[0]), head[1]]]:
		most = maxf(most, _out(ball[0]).y + float(ball[1]) * tall)
	return most


func step() -> void:
	said.clear()
	clock += 1
	if lies >= 0:
		lies += 1
		at.y = _floor - _below()
	elif kneels and landed == 0:
		_sinks()
	else:
		_flies()
	flat_v = (flat_v - flat * 0.34) * 0.62
	flat += flat_v
	_bend_v = (_bend_v - _bend * 0.13) * 0.78
	_bend = clampf(_bend + _bend_v, -26.0, 34.0)
	_limbs()
	var goal := (0.0 if way * cos(deg_to_rad(angle)) >= 0.0 else 180.0) if landed > 0 or kneels and clock > KNEES else _weapon + spin * 0.5
	_weapon += clampf(wrapf(goal - _weapon, -180.0, 180.0) * 0.25, -16.0, 16.0)
	hips = clampf((_floor - at.y) / f.skin_.tall - MIDDLE, 0.0, HIPS)
	low = hips < HIPS
	f.position = at + Vector2(0, (hips + MIDDLE) * f.skin_.tall)      # where the figure has to stand so that his middle is where it is
	f.facing = 1 if way > 0.0 else -1


## His knees give way, he kneels, and then he falls forwards over them, slowly and then not slowly at all.
func _sinks() -> void:
	var tall := f.skin_.tall
	if clock <= KNEES:                           # he staggers back, so that he does not fall onto the winner's feet
		var to := f.at(f.other.x, 0).x - _foot_x
		var gap := absf(to)
		_foot_x -= signf(to) * clampf(ROOM * tall - gap, 0.0, 0.3 * tall) * 0.16
	var foot := Vector2(_foot_x, _floor)
	if clock <= KNEELS:
		var down := clampf(float(clock) / KNEES, 0.0, 1.0)
		down *= down                             # he does not sit down, he drops
		at = foot + Vector2(0.0, -lerpf(_stood + MIDDLE, _knee_high(), down) * tall)
		if clock == KNEES:
			said.append({"what": "knees", "at": foot})
			_bend_v = 6.0
		if clock > KNEES:
			angle = 5.0 * sin((clock - KNEES) * 0.17)      # he sways
		return
	spin = maxf(spin, 0.7) * 1.28
	angle = minf(angle + spin, -BACK)
	at = foot + _out(Vector2(0.0, _knee_high()))
	if at.y + _below() >= _floor and angle > 60.0:
		v = Vector2(way * 2.0, 17.0)
		at.y = _floor - _below()
		_hits(0.8)


func _knee_high() -> float:
	return KNEE_HIGH["person" if f.fig_is_person() else "frog"]


func _flies() -> void:
	v.y += G
	at += v
	angle = minf(angle + 8.0, -BACK) if kneels else maxf(angle + spin, BACK)
	var edge := f.sim.rules.half_x * TduBook.PX - FROM_EDGE
	if absf(at.x - f.stage_x) > edge and signf(v.x) == signf(at.x - f.stage_x):
		v.x *= 0.5
	for b: Array in f.sim.boards:                # beaten on a plank he falls off it when he comes to its end
		if is_equal_approx(f.floor_y - b[2] * TduBook.PX, _floor) and absf(at.x - f.stage_x - b[0] * TduBook.PX) > b[1] * TduBook.PX:
			_floor = f.floor_y
			landed = 0
	if at.y + _below() < _floor:
		return
	at.y = _floor - _below()
	if landed < 2 and v.y > 2.0:
		_hits(1.0 if landed == 0 else 0.25)
		return
	v = Vector2(v.x * 0.80, 0.0)
	if absf(v.x) < 0.6:
		v = Vector2.ZERO
		lies = 0
		said.append({"what": "rest", "at": at})


func _hits(hard: float) -> void:
	said.append({"what": "slam" if landed == 0 else "bump", "at": Vector2(at.x, _floor)})
	landed += 1
	flat = 0.24 * hard
	flat_v = 0.0
	v = Vector2(v.x * 0.55, -v.y * JOLT if landed == 1 else 0.0)
	spin = 0.0 if kneels else BACK               # from now on he is flat
	for i in 4:                                # what hangs on him flies up a hand's breadth, and falls
		_tv[i] += Vector2(0.0, -7.0) * hard


func _limbs() -> void:
	for i in 4:
		var from := at + _out(_shoulder(i))
		var goal := at + _out(_rest(i))
		var pull := 0.030 if lies < 0 else 0.0
		if kneels and landed == 0:
			pull = 0.0                             # his arms hang
			if i >= 2:                             # his shins lie behind him
				var down := clampf(float(clock) / KNEES, 0.0, 1.0)
				goal = Vector2(_foot_x - way * (0.05 + (0.24 if f.fig_is_person() else 0.04) * down + (0.06 if i == 3 else 0.0)) * f.skin_.tall, _floor)
				pull = 0.5
		_tv[i] = (_tv[i] + (goal - tips[i]) * pull) * (0.93 if pull < 0.2 else 0.5) + Vector2(0, G * 0.9)
		tips[i] += _tv[i]
		var d := tips[i] - from
		var most := _reach(i)
		if d.length() > most:                    # the rope is taut
			var n := d.normalized()
			tips[i] = from + n * most
			var out := (_tv[i] - v).dot(n)
			if out > 0.0:
				_tv[i] -= n * out * 1.1
		var under := _floor - (0.03 if i < 2 else 0.045) * f.skin_.tall
		if tips[i].y > under:
			tips[i].y = under
			_tv[i] = Vector2(_tv[i].x * 0.6, 0.0)


## The middle of his head, px of the world.
func head() -> Vector2:
	return at + _out(Vector2(0.01, 0.30 + float(HEADS[f.id][0])))


func mood() -> String:
	return "hurt" if f.fig_is_person() else "ouch"


## His pose out of all this. It takes the place of what makes a body bend under a blow (PntTake), so the kit needs no word about dolls.
class Lays extends PntTake:
	var doll: TduDoll

	func hit(_way: float, _high: float, _up: float, _weight: int) -> void:
		pass

	func lay(p: PackedFloat32Array, _running: bool) -> void:
		var d := doll
		var hips := PntPose.HIPS
		var deep := [p[PntPose.HAND_R + 2], p[PntPose.HAND_L + 2], 0.09, -0.08]
		p[hips] = 0.0
		p[hips + 1] = d.hips
		p[hips + 2] = 0.0
		for w: int in [PntPose.LEAN, PntPose.BOW, PntPose.SIDE, PntPose.TWIST, PntPose.CRUNCH, PntPose.TIP, PntPose.TILT, PntPose.at.round, PntPose.at.rest, PntPose.at.drop, PntPose.at.long, PntPose.BOTH, PntPose.DEEP]:
			p[w] = 0.0
		p[PntPose.YAW] = 48.0
		p[PntPose.LOOK] = 52.0
		p[PntPose.BEND] = d._bend
		p[PntPose.NOD] = clampf(-d._bend * 0.8, -24.0, 24.0)
		p[PntPose.at.tumble] = d.angle
		p[PntPose.AIM] = (d._weapon if d.way > 0.0 else 180.0 - d._weapon) + d.angle
		var mid := Vector2(0.0, d.hips + 0.26)
		for i in 4:
			var q := d._in(d.tips[i] - d.at) + Vector2(0, d.hips + MIDDLE)          # in his own space, before he is turned over
			var k: int = [PntPose.HAND_R, PntPose.HAND_L, PntPose.FOOT_R, PntPose.FOOT_L][i]
			if i < 2:
				q -= mid
			p[k] = q.x
			p[k + 1] = q.y
			p[k + 2] = deep[i]
			if i >= 2:
				p[k + 3] = 38.0 if not d.kneels else (75.0 if d.f.fig_is_person() else lerpf(12.0, 75.0, clampf(d.angle / 90.0, 0.0, 1.0))) * clampf(float(d.clock) / KNEES, 0.0, 1.0)      # his feet hang, or lie with the toes behind him; a frog has long feet and folds down onto them
				p[k + 4] = 40.0
