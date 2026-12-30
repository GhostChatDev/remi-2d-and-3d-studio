class_name TduDoll
extends RefCounted
## Whoever is beaten is a rag doll: he flies, his arms and legs come after him, he lands on his back, bounces onto his face, rolls over, his legs stay up for a moment and fall one by one,
## stars go round his head, and then something falls on him. Only a picture: the rules know nothing of it, and it is over when the next round begins.
##   doll = TduDoll.new(fighter, away)          in the step of the last blow; away: -1 or 1, topples: nobody struck him, he falls like a plank
##   doll.step()                                in every step of the rules; `said` tells what happened in it: "slam", "bump", "wall", "rest", "thud", "bonk"

const G: float = 1.15                      ## px a step and step
const UP: float = 21.0                     ## px a step, off the ground
const AWAY: float = 8.5
const KEEPS: float = 0.56                  ## of his speed after a landing
const LANDS: Array[float] = [-450.0, -630.0, -810.0]       ## degrees: back, face, back
const FROM_EDGE: float = 120.0             ## px: he bounces back before the grass at the end of the stage hides him
const REACH: Dictionary = {"person": [0.33, 0.47], "frog": [0.34, 0.42]}        ## body heights, arm and leg
const MIDDLE: float = 0.08                 ## body heights from his hips up: round this he turns
const LEGS_UP: int = 26                    ## steps after he lies: then the first leg falls
const THING: int = 40                      ## and now something falls on him
const TWITCH: int = 74
const HEADS: Dictionary = {"remi": [0.13, 0.17], "nerin": [0.07, 0.10], "toll_keeper": [0.08, 0.12], "warden": [0.10, 0.11], "fisher": [0.08, 0.12]}       ## its middle over its joint, and how thick it is with hair and hat

var f: TduFighter
var said: Array[Dictionary] = []           ## [{"what", "at", "hard"}] of this step
var at: Vector2                            # his middle, px of the world
var v: Vector2
var angle: float = 0.0                     # degrees, minus: over his back
var spin: float = 0.0
var lies: int = -1                         ## steps since he came to rest, -1: he still flies
var flat: float = 0.0                      # how much flatter he is drawn
var flat_v: float = 0.0
var landed: int = 0
var topples: bool = false
var clock: int = 0
var way: float                             # he looks this way: 1 right
var peak: float = 0.0                      ## px over the floor that he will reach: for the camera
var thing: Dictionary = {}                 ## what falls on him: at, v, turn, hits
var tips: Array[Vector2] = []              # hands and feet, px of the world
var _tv: Array[Vector2] = []
var _floor: float = 0.0
var _bend: float = 0.0
var _bend_v: float = 0.0
var _weapon: float = 60.0                  # degrees in the picture
var _was: PntTake
var _calm: bool = false


func _init(of: TduFighter, away: float, falls_by_himself: bool = false) -> void:
	f = of
	topples = falls_by_himself
	way = float(f.facing)
	if away * way > 0.0:                       # he always flies backwards
		way = -away
	_calm = ActJuice.calm
	_floor = f.floor_y - (f.sim.floor_[f.body.who] if not f.sim.flies(f.body) else 0) * TduBook.PX
	at = Vector2(f.position.x, minf(f.position.y, f.floor_y)) + Vector2(0, -0.56 * f.skin_.tall)
	v = Vector2(-way * AWAY, -UP) if not topples else Vector2.ZERO
	if topples:
		spin = -0.35
	else:
		_turns_to(LANDS[0])
	peak = f.floor_y - at.y + UP * UP / (2.0 * G) if not topples else 0.0
	for i in 4:
		tips.append(at + _out(_rest(i)))
		_tv.append(v * 0.2)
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
		_lies()
	elif topples and landed == 0:
		_topples()
	else:
		_flies()
	flat_v = (flat_v - flat * 0.34) * 0.68
	flat += flat_v
	_bend_v = (_bend_v - _bend * 0.13 + spin * (0.16 if lies < 0 else 0.0)) * 0.80
	_bend = clampf(_bend + _bend_v, -34.0, 34.0)
	_limbs()
	var goal := (0.0 if way * cos(deg_to_rad(angle)) >= 0.0 else 180.0) if lies >= 0 or landed > 0 and v.y > 0.0 else _weapon + spin * 0.7
	_weapon += clampf(wrapf(goal - _weapon, -180.0, 180.0) * 0.25, -16.0, 16.0)
	if not thing.is_empty():
		_falls_on_him()
	_place()


## Like a tree: slowly, then not slowly at all. His feet stay.
func _topples() -> void:
	spin *= 1.115
	angle += spin
	var foot := Vector2(f.position.x if clock == 1 else _foot_x, _floor)
	if clock == 1:
		_foot_x = f.position.x
	at = foot + _out(Vector2(0, 0.56))
	if angle <= -86.0 or at.y + _below() >= _floor and angle < -40.0:
		angle = -90.0
		v = Vector2(-way * 2.0, -7.5)
		_hits(1.0)
		landed = LANDS.size() - 1
		spin = 0.0

var _foot_x: float = 0.0
var _goal: float = -90.0


## He turns so fast that he lies at this angle when he is down again.
func _turns_to(goal: float) -> void:
	var fall := maxf(_floor - 0.13 * f.skin_.tall - at.y, 0.0)
	var steps := maxf((-v.y + sqrt(v.y * v.y + 2.0 * G * fall)) / G, 9.0)
	_goal = goal
	spin = (goal - angle) / steps


func _flies() -> void:
	v.y += G
	at += v
	angle = maxf(angle + spin, _goal) if landed < LANDS.size() else angle + spin
	var edge := f.sim.rules.half_x * TduBook.PX - FROM_EDGE
	if absf(at.x - f.stage_x) > edge and signf(v.x) == signf(at.x - f.stage_x):
		at.x = lerpf(at.x, f.stage_x + edge * signf(v.x), 0.5)
		v.x *= -0.7
		said.append({"what": "wall", "at": at, "hard": 0.6})
	if v.y > 0.0:
		for b: Array in f.sim.boards:            # beaten on a plank he falls off it when he comes to its end
			if is_equal_approx(f.floor_y - b[2] * TduBook.PX, _floor) and absf(at.x - f.stage_x - b[0] * TduBook.PX) > b[1] * TduBook.PX:
				_floor = f.floor_y
				landed = 0
				angle = fposmod(angle, 360.0) - 360.0
				_turns_to(LANDS[0])
	if at.y + _below() < _floor:
		return
	at.y = _floor - _below()
	if v.y > 3.0 and landed < LANDS.size():
		_hits(clampf(v.y / UP, 0.25, 1.0))
	elif v.y > 0.0:
		v.y = 0.0
		v.x *= 0.88
		if landed < LANDS.size() and angle <= _goal + 4.0:      # too slow for another bounce: he rolls over
			landed = LANDS.size()
	if landed >= LANDS.size():
		var to := -90.0 if topples else LANDS[-1]
		spin = clampf((to - angle) * 0.22, -13.0, 13.0)
		if absf(to - angle) < 3.0 and absf(v.x) < 2.0 and v.y >= 0.0:
			angle = to
			spin = 0.0
			lies = 0
			said.append({"what": "rest", "at": at, "hard": 0.0})


func _hits(hard: float) -> void:
	said.append({"what": "slam" if landed == 0 else "bump", "at": Vector2(at.x, _floor), "hard": hard})
	landed += 1
	flat = 0.10 + 0.24 * hard
	flat_v = 0.0
	v = Vector2(v.x * 0.72, -absf(v.y) * KEEPS) if not topples else v
	_bend_v = 9.0 * hard
	for i in 4:                                # all that hangs on him flies up once more
		_tv[i] += Vector2((0.5 - i % 2) * 7.0, -13.0) * hard
	if landed < LANDS.size() and not topples:
		_turns_to(LANDS[landed])


func _limbs() -> void:
	var stiff := 0.030 if lies < 0 else 0.0
	if topples and landed == 0:
		stiff = 0.5                              # a plank
	for i in 4:
		var from := at + _out(_shoulder(i))
		var goal := at + _out(_rest(i))
		var pull := stiff
		var falls := G * 0.9
		if lies >= 0:
			if i >= 2:
				var up := lies < LEGS_UP + (i - 2) * 9
				var kicks: bool = i == 2 and lies >= TWITCH and lies < TWITCH + 9 or not thing.is_empty() and thing.hits >= 0 and thing.hits < 12
				if up or kicks:
					goal = from + Vector2(way * (0.07 if i == 2 else -0.05) * f.skin_.tall + (4.0 * sin(lies * 1.3 + i) if up else 0.0), -0.45 * f.skin_.tall)
					pull = 0.22
					falls = 0.0
			elif not thing.is_empty() and thing.hits >= 0 and thing.hits < 8:
				goal = from + Vector2((0.10 if i == 0 else -0.10) * f.skin_.tall, -0.32 * f.skin_.tall)
				pull = 0.25
				falls = 0.0
		_tv[i] = (_tv[i] + (goal - tips[i]) * pull) * (0.93 if pull < 0.2 else 0.62) + Vector2(0, falls)
		tips[i] += _tv[i]
		var d := tips[i] - from
		var most := _reach(i)
		if d.length() > most:                    # the rope is taut
			var n := d.normalized()
			tips[i] = from + n * most
			var out := (_tv[i] - v).dot(n)
			if out > 0.0:
				_tv[i] -= n * out * 1.25
		var low := _floor - (0.03 if i < 2 else 0.045) * f.skin_.tall
		if tips[i].y > low:
			if i >= 2 and lies >= LEGS_UP and _tv[i].y > 7.0:
				said.append({"what": "thud", "at": Vector2(tips[i].x, _floor), "hard": 0.25})
			tips[i].y = low
			_tv[i] = Vector2(_tv[i].x * 0.6, -_tv[i].y * 0.25)


func _lies() -> void:
	lies += 1
	v = Vector2.ZERO
	at.y = _floor - _below()
	if lies == THING:
		thing = {"at": Vector2(at.x + 6.0 * way, _floor - 900.0), "v": Vector2(0, 9.0), "turn": 0.4, "spin": 0.13, "hits": -1, "age": 0}


func _falls_on_him() -> void:
	thing.age += 1
	thing.hits += 1 if thing.hits >= 0 else 0
	thing.v.y += G
	thing.at += thing.v
	thing.turn += thing.spin
	if thing.hits < 0 and thing.at.y >= at.y - 0.13 * f.skin_.tall:
		thing.at.y = at.y - 0.13 * f.skin_.tall
		thing.v = Vector2(-way * 4.2, -13.0)
		thing.spin = -way * 0.24
		thing.hits = 0
		flat = 0.16
		_bend_v = 10.0
		said.append({"what": "bonk", "at": thing.at, "hard": 0.6})
	elif thing.hits > 0 and thing.at.y >= _floor - 20.0 and thing.v.y > 0.0:
		thing.at.y = _floor - 20.0
		if thing.v.y > 3.0:
			said.append({"what": "clink", "at": thing.at, "hard": clampf(thing.v.y / 20.0, 0.1, 0.6)})
		thing.v = Vector2(thing.v.x * 0.6, -thing.v.y * 0.45) if thing.v.y > 3.0 else Vector2(thing.v.x * 0.8, 0.0)
		thing.spin = thing.v.x * 0.03


## Where the figure has to stand so that his middle is where it is.
func _place() -> void:
	hips = clampf((_floor - at.y) / f.skin_.tall - MIDDLE, 0.0, HIPS)
	low = hips < HIPS                          # then his cloth and what he holds know the ground
	f.position = at + Vector2(0, (hips + MIDDLE) * f.skin_.tall)
	f.facing = 1 if way > 0.0 else -1

const HIPS: float = 0.50
var hips: float = HIPS                    ## body heights: his hips over what the figure takes for the floor
var low: bool = true


## The middle of his head, px of the world.
func head() -> Vector2:
	return at + _out(Vector2(0.01, 0.30 + float(HEADS[f.id][0])))


func mood() -> String:
	var frog := not f.fig_is_person()
	if lies < 0:
		return ("whoops" if frog else "surprised") if landed == 0 else ("ouch" if frog else "hurt")
	if not thing.is_empty() and thing.hits >= 0 and thing.hits < 16:
		return "whoops" if frog else "surprised"
	return "ouch" if frog else "hurt"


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
				p[k + 3] = 38.0                      # his feet hang
				p[k + 4] = 40.0
