class_name PntFrogMoves
extends PntMoves
## How the body "frog" moves: PntMoves with springs for legs. He squats before he jumps, his toes slap, his big head comes late, and his spin is a compass: the point of his
## pencil in the ground, and he flies round it. His poses are in the  poses.txt  of his own folder; a pose of the kit that he does not have yet is cut down to his size.

const HIS_LOW: float = 0.70                    # his hips against those of a person
const HIS_NEARER: float = 0.86                 # and his arms
const HIS_ROUND_POLE: float = 0.585             # body heights from the pencil to his hips while he flies round it
const HIS_PUSH: float = 0.42                   # body heights he rises before his toes leave the ground
const HIS_SQUAT: float = 0.19                  # his hips over the ground, deepest
const HIS_DIPS: float = 0.40                   # the part of HIS_PUSH in which he sinks
const HIS_FLIES: float = 24.0                  # degrees a step
const HIS_BREATHES: float = 0.105              # his throat, radians a step
const HIS_HEAD: Vector3 = Vector3(0.26, 0.60, 0.050)         # his heavy head on its neck: how strongly it is pulled back, how much of its speed stays, how far it may be off
const HIS_SHAFT: Vector3 = Vector3(0.20, 0.72, 0.045)        # the same for the pencil on his shoulder
const HIS_NODS: float = 230.0                  # degrees his face goes down for each body height his head is behind
const HIS_WARY: int = 170                      # steps after a blow in which he stays in his guard
const HIS_SHOULDERS: int = 10                # steps in which he takes the pencil from the ground onto his shoulder
const HIS_CARRIES_ON: int = 110
const HIS_SETTLES: int = 16                    # steps from one way to hold the pencil to another
const HIS_SQUASH: Vector2 = Vector2(0.34, 0.66)

static var _cut: Dictionary = {}           # folders whose poses are cut down

var solve: PntFrogSolve = null             # PntFrogSkin gives it
var ring: float = -1.0                     # degrees he has flown round his pencil, -1: he does not
var _stood: float = 0.30                   # his hips over the ground when he leapt
var risen: float = 0.0                      # body heights over where he left the ground, PntFrogSkin counts it
var run := PntFrogRun.new()
var wary: int = 0                          # steps he still stands in his guard: PntFrogSkin sees foes, a blow says it too
var carried: int = 0                       # steps he keeps it on his shoulder before he sets it down again
var went: float = NAN                      # body heights he went ahead since the last step, and how high he is: PntFrogSkin counts them
var high: float = NAN
var _hold: String = ""                     # how he holds the pencil while he stands
var _off_head: Vector4 = Vector4.ZERO      # how far his head is off (ahead, up) and how quickly it goes
var _off_shaft: Vector2 = Vector2.ZERO
var _body_was: Array[Vector2] = []
var _t_was: float = 0.0
var _no_melt: bool = false
var _long: float = 1.0
var _tip: Vector2 = Vector2.ZERO
var _flat: Vector2 = Vector2(1.0, 0.0)
var _last: PackedFloat32Array = []
var _own: Dictionary = {}


func _init(of: PntFigure) -> void:
	super(of)
	beats = Carried.new()
	var file := of.folder.path_join("poses.txt")
	if FileAccess.file_exists(file):
		for line in FileAccess.get_file_as_string(file).split("\n"):
			if line.begins_with("pose "):
				_own[line.get_slice(" ", 1).strip_edges()] = true
	if not _cut.has(of.folder) or _cut[of.folder] != book:
		_cut[of.folder] = book
		for name: String in book:
			if not _own.has(name):
				var p: PackedFloat32Array = book[name].p
				p[PntPose.HIPS + 1] *= HIS_LOW
				for i: int in [PntPose.HAND_R, PntPose.HAND_L]:
					PntPose.put(p, i, PntPose.vec(p, i) * HIS_NEARER)
				for i: int in [PntPose.FOOT_R + 1, PntPose.FOOT_L + 1]:
					p[i] *= HIS_LOW


## True: this pose is his own, not one of a person cut down to his size.
func owns(name: String) -> bool:
	return _own.has(name)


## His blows leave the line of his pencil, no torn picture of himself.
func leaves_ghost() -> bool:
	return false


func stride() -> float:
	return float(PntFrogRun.gait.long)


## His pencil goes where his poses say; PntFrogHold keeps it out of him. So nothing turns it on its own way outside a blow.
class Carried extends PntBeats:
	func carry(_p: PackedFloat32Array, _most: float, _turned: bool, _running: bool) -> void:
		pass


## While he runs or brakes his feet are his own.
func stands() -> bool:
	return super() and run.brake < 0


## The melting of one move into the next, but not where a move begins out of the last one by itself.
func _melt(goal: PackedFloat32Array, soft: int) -> void:
	if _no_melt:
		_off_left = 0
		return
	super(goal, soft)


func _before(c: String, name: String, way_: float, turned: bool, running: bool) -> void:
	var was := clip
	var ran := _ran
	super(c, name, way_, turned, running)
	if beats.plays() and beats.t == 0 and was == "run":          # his brake is a move of its own
		beats.drop()
	_no_melt = false
	if name != "":
		wary = HIS_WARY
	if c == "run" and (was != "run" or turned):
		_no_melt = true
		if was in AIR:
			_no_melt = false
			run.lands()
		elif turned:
			run.turns(now)
		else:
			run.begin(now)
	elif was == "run" and c in ["idle", "crouch"] and name == "":
		if ran > 9:
			_no_melt = true
			run.brakes(now)
	elif c != "idle" or name != "":
		run.brake = -1
	if run.brake >= 0:
		_no_melt = true


func step(state: Dictionary, how: Dictionary = {}, running: bool = true) -> PackedFloat32Array:
	ring = -1.0
	_long = 1.0
	if solve != null:
		solve.plant = Vector3.INF
		if now[PntPose.PRESS] > 0.5:                  # it lay on his shoulder: where it really pointed is where the next move begins
			var a := PntPose.aim_of(solve.weapon_way)
			now[PntPose.AIM] = a.x + roundf((now[PntPose.AIM] - a.x) / 360.0) * 360.0
			now[PntPose.DEEP] = a.y
	_runs = running
	if running:
		wary = maxi(wary - 1, 0)
		carried = maxi(carried - 1, 0) if clip == "idle" else HIS_CARRIES_ON
	var was := _facing
	if state.get("clip", "") != "jump" and not _last.is_empty():
		_stood = clampf(_last[PntPose.HIPS + 1], HIS_SQUAT, 0.42)
	var p := super(state, how, running)
	went = NAN
	if clip == "jump" and _in == 0:                 # into the squat at once, or he would be up before he was down
		_off_left = mini(_off_left, 2)
		_off_long = 2
	if was != 0.0 and was != _facing and not _last.is_empty():
		_last = PntPose.mirrored(_last)
	_late(p, running)
	return p


## His head is heavy and the pencil heavier: they come after the body, go over their goal and swing back. And all of him is a spring: long on the way up, flat when he lands.
func _late(p: PackedFloat32Array, running: bool) -> void:
	if _last.is_empty():
		_last = p.duplicate()
	if running:
		var chest := deg_to_rad(p[PntPose.LEAN] + 0.5 * p[PntPose.BEND])
		var here := Vector2(p[PntPose.HIPS] + 0.28 * sin(chest), p[PntPose.HIPS + 1] + 0.28 * cos(chest) + (0.0 if is_nan(high) else high))
		if _body_was.size() == 2 and here.distance_to(_body_was[1]) < 0.25:
			var pushed := here - 2.0 * _body_was[1] + _body_was[0]          # what the body does with a jerk, head and pencil don't do at once
			pushed = pushed.limit_length(0.05)
			var v := (Vector2(_off_head.z, _off_head.w) - Vector2(_off_head.x, _off_head.y) * HIS_HEAD.x) * HIS_HEAD.y - pushed * 0.8
			var o := (Vector2(_off_head.x, _off_head.y) + v).limit_length(HIS_HEAD.z)
			_off_head = Vector4(o.x, o.y, v.x, v.y)
			_off_shaft.y = (_off_shaft.y - _off_shaft.x * HIS_SHAFT.x) * HIS_SHAFT.y - pushed.y
			_off_shaft.x = clampf(_off_shaft.x + _off_shaft.y, -0.004, HIS_SHAFT.z)
		else:
			_body_was.assign([here, here])
			_off_shaft = Vector2.ZERO
			_off_head = Vector4.ZERO
		_body_was = [_body_was[1], here]
		_tip.y = (_tip.y - _tip.x * 0.24) * 0.72 + clampf(p[PntPose.TWIST] + p[PntPose.YAW] - _last[PntPose.TWIST] - _last[PntPose.YAW], -14.0, 14.0) * 0.06
		_tip.x = clampf(_tip.x + _tip.y, -7.0, 7.0)
		var goal := clampf(1.0 - _off_head.y * 2.2, 0.90, 1.10)
		match clip:
			"jump": goal = 1.10 - 0.05 * minf(_in / 14.0, 1.0)
			"fall": goal = 1.0 + 0.09 * minf(_in / 14.0, 1.0)
			"land": goal = 0.93
		if beats.plays() and beats.t < 7:
			goal = 1.0 - 0.17 * beats.power
			_long = 1.0 - 0.10 * beats.power
		elif clip == "jump":
			_long = 1.10
		_flat.y = (_flat.y + (goal - _flat.x) * HIS_SQUASH.x) * HIS_SQUASH.y
		_flat.x = clampf(_flat.x + _flat.y, 0.78, 1.20)
		_last = p.duplicate()
	var much := 0.4 if calm else 1.0
	p[PntPose.NOD] += clampf(-_off_head.y * HIS_NODS, -9.0, 9.0) * much
	p[PntPose.TILT] += _tip.x * much
	if solve != null:
		if running:
			solve.lives = true
		solve.squash = lerpf(1.0, _flat.x, much)
		solve.stretch = lerpf(solve.stretch, lerpf(1.0, _long, much), 0.5) if clip != "run" else lerpf(1.0, _long, much)
		solve.head_off = Vector3(_off_head.x, _off_head.y, 0) * much if ring < 0.0 else Vector3.ZERO      # so near to the pencil his head may not swing
		solve.hop = _off_shaft.x * much
		var breath := 0.5 - 0.5 * cos(life * HIS_BREATHES)
		var quick := 0.10 * (0.5 - 0.5 * cos(life * 0.62)) * smoothstep(0.2, 0.7, sin(life * 0.021))        # now and then it flutters, as a frog's does
		solve.throat = (0.95 * breath * breath * breath + quick) if clip == "idle" and run.brake < 0 else (0.35 * breath + quick if clip == "talk" else 0.12)
	if clip in ["jump", "apex", "fall"]:
		p[PntPose.OPEN] = maxf(p[PntPose.OPEN], 0.35)


## Three ways to stand: in peace he leans on his pencil like on a staff; near a foe it lies on his shoulder, both hands on it, knees bent; after a run it is still where he carried it.
func hold() -> String:
	return "guard" if wary > 0 else ("carry" if carried > 0 else "stand")


func _idle() -> PackedFloat32Array:
	var on := hold()
	if on != _hold:
		if _hold != "" and clip == "idle" and _in > 0 and run.brake < 0:
			_melt(_standing(on), HIS_SETTLES if on == "guard" else HIS_SETTLES + 6)
		_hold = on
	return _standing(on)


func _standing(on: String) -> PackedFloat32Array:
	var still := 0.4 if calm else 1.0
	var pace := 74.0 if on == "guard" else float(BREATH)
	var k := 0.5 - 0.5 * cos(TAU * life / pace)
	var p := PntPose.mix(get_pose(on), get_pose(on + "_b") if has(on + "_b") else get_pose(on), k * (1.0 if on == "guard" else still))
	p[PntPose.CRUNCH] -= 4.0 * k * still          # the chest fills
	p[PntPose.HIPS + 1] += 0.004 * k * still
	p[PntPose.HAND_R + 1] += 0.008 * k
	p[PntPose.NOD] -= 1.6 * sin(TAU * life / pace - 0.7)
	# now and then his weight goes to the other leg, and once in a while he looks aside
	var lean := (smoothstep(-0.25, 0.25, sin(TAU * life / 420.0)) * 2.0 - 1.0) * still * (0.4 if on == "guard" else 1.0)
	p[PntPose.HIPS] += 0.013 * lean
	p[PntPose.SIDE] += 2.6 * lean
	p[PntPose.TIP] -= 2.2 * lean
	p[PntPose.TILT] += 3.0 * lean
	var aside := fposmod(life + 130.0, 640.0)
	var far := smoothstep(0.0, 14.0, aside) * (1.0 - smoothstep(64.0, 86.0, aside)) if aside < 90.0 and on != "guard" else 0.0
	p[PntPose.LOOK] += (5.0 * sin(life * 0.011) + 26.0 * far) * still
	if weary > 0.0:
		return PntPose.mix(p, super._idle(), weary)
	return p


func _go(c: String, t: float, how: Dictionary) -> PackedFloat32Array:
	if twirl >= 0 and c in ["jump", "apex", "fall"]:
		return super(c, t, how)
	match c:
		"idle":
			if run.brake >= 0:
				var p := run.stop(_standing("carry"), get_pose("brake"), get_pose("pulled"), _runs)
				_hold = "carry"
				carried = HIS_CARRIES_ON
				face = "surprised" if run.brake < 17 else "glad" if run.brake < 30 else "calm"
				return p
			return _idle()
		"run":
			face = "keen"
			var p := run.step(get_pose("run"), _gone(t), _runs)
			_long = PntFrogRun.line(PntFrogRun._row("stretch"), run.at)
			if run.turn >= 0:
				_over_his_head(p, run.turn / float(PntFrogRun.TURN))
			elif run.fresh() and run._from[PntPose.PRESS] < 0.5:
				_shoulders_it(p, (run.age + 1) / float(HIS_SHOULDERS))
			return p
		"jump":
			face = "effort" if _in < 4 else "keen"
			return _shouldered(_leap(t))
		"apex":
			face = "keen"
			return _shouldered(PntPose.mix(get_pose("apex"), get_pose("fall"), maxf(t - 0.5, 0.0) * 0.6))
		"fall":
			face = "surprised" if _in > 26 else "keen"
			var p := PntPose.mix(get_pose("apex"), get_pose("fall"), _ease(minf(_in / 11.0, 1.0)))
			var flap := minf(_in / 20.0, 1.0) * (0.3 if calm else 1.0)
			p[PntPose.HAND_L + 1] += 0.030 * sin(life * 0.55) * flap
			p[PntPose.FOOT_R] += 0.018 * sin(life * 0.5) * flap
			p[PntPose.FOOT_L] -= 0.018 * sin(life * 0.5) * flap
			return _shouldered(p)
		"land":
			if beats.plays():
				return _idle()
			return PntPose.mix(_shouldered(get_pose("land")), _idle(), _ease(clampf((t - 0.15) / 0.85, 0.0, 1.0)))
		"crouch": return _shouldered(get_pose("land"))
	return super(c, t, how)


## Off the ground: he is down in the squat, his feet stay where they stand while his body already rises, his legs unfold until they are one long line, then his toes let go
## and he draws them up.
func _leap(t: float) -> PackedFloat32Array:
	var up := PntPose.mix(get_pose("spring"), PntPose.mix(get_pose("jump"), get_pose("apex"), t * t * 0.8), _ease(clampf((_in - 7.0) / 9.0, 0.0, 1.0)))
	var push := clampf(risen / HIS_PUSH, 0.0, 1.0)
	if push >= 1.0:
		return up
	var squat := get_pose("land")
	var p := PntPose.mix(squat, get_pose("spring"), push * push * (3.0 - 2.0 * push) if _in > 1 else 0.0)
	for i: int in [PntPose.FOOT_R, PntPose.FOOT_L]:              # in the world they stand still, so in his own picture they go down
		PntPose.put(p, i, PntPose.vec(squat, i).lerp(PntPose.vec(p, i), push * 0.6) * Vector3(1, 0, 1) + Vector3(0, -risen, 0))
		p[i + 3] = lerpf(0.0, 78.0, push)
	# seen from the ground his hips go down first, and only then shoot up: that is the squat, though the leap itself never waits
	var over := lerpf(_stood, HIS_SQUAT, _ease(push / HIS_DIPS)) if push < HIS_DIPS else lerpf(HIS_SQUAT, 0.50 + HIS_PUSH, pow((push - HIS_DIPS) / (1.0 - HIS_DIPS), 1.4))
	p[PntPose.HIPS + 1] = over - risen
	return p


## In the air and in a squat it lies on his shoulder.
func _shouldered(p: PackedFloat32Array) -> PackedFloat32Array:
	behind = true
	return p


## Body heights since the last step: the skin has measured it; without a skin the round of the run tells it.
func _gone(t: float) -> float:
	var by := fposmod(t - _t_was, 1.0) * stride()
	if by > 0.5 * stride():
		by = 0.0
	_t_was = t
	return went if not is_nan(went) else by


## He takes the pencil from where he held it onto his shoulder.
func _shoulders_it(p: PackedFloat32Array, u: float) -> void:
	if u >= 1.0:
		return
	var from := run._from
	var k := _ease(u)
	var hand := PntPose.vec(from, PntPose.HAND_R).lerp(PntPose.vec(p, PntPose.HAND_R), k)
	PntPose.put(p, PntPose.HAND_R, hand + Vector3(0.0, 0.10, 0.08) * sin(PI * k))
	var goal := p[PntPose.AIM] + roundf((from[PntPose.AIM] - p[PntPose.AIM]) / 360.0) * 360.0
	p[PntPose.AIM] = lerpf(from[PntPose.AIM], goal, k)
	p[PntPose.DEEP] = lerpf(from[PntPose.DEEP], 0.0, k) + 14.0 * sin(PI * k)
	p[PntPose.SLIDE] = lerpf(from[PntPose.SLIDE], p[PntPose.SLIDE], k) - 0.12 * sin(PI * k)
	p[PntPose.PRESS] = smoothstep(0.6, 1.0, u)
	p[PntPose.BOTH] = from[PntPose.BOTH] * (1.0 - smoothstep(0.35, 0.7, u))


## He looks the other way: the pencil lay on the shoulder that is now the far one. He throws it up and it goes over his head in a bow and comes down on the other.
func _over_his_head(p: PackedFloat32Array, u: float) -> void:
	var from := run._from
	var up := sin(PI * minf(u / 0.92, 1.0))
	var k := smoothstep(0.0, 0.92, u)
	var hand := PntPose.vec(from, PntPose.HAND_R).lerp(PntPose.vec(p, PntPose.HAND_R), k)
	PntPose.put(p, PntPose.HAND_R, hand + Vector3(0.10, 0.22, 0.05) * up)
	p[PntPose.AIM] = lerpf(from[PntPose.AIM], 146.0, k)
	p[PntPose.DEEP] = lerpf(from[PntPose.DEEP], -14.0, k) + 10.0 * up
	p[PntPose.PRESS] = smoothstep(0.86, 1.0, u)
	p[PntPose.SLIDE] = lerpf(from[PntPose.SLIDE], p[PntPose.SLIDE], k) - 0.07 * up          # he holds it at its very end, so it passes over his face and not before it
	p[PntPose.BOTH] = smoothstep(0.05, 0.25, u) * (1.0 - smoothstep(0.75, 0.95, u))
	p[PntPose.GRIP] = -0.14


## The compass. He throws the pencil up, its point goes into the ground, and he swings round it with both hands on the shaft, legs flung out.
func _blow(name: String, phase: String, t: float, steps: int, spin: int) -> PackedFloat32Array:
	if PntFrogBlow.has(name):
		return _strikes(name, phase, t, steps)
	if name != "spin" or phase == "over":
		return super(name, phase, t, steps, spin)
	face = "effort"
	var gathers := maxi(_spin_wind, 5)
	var wind_ := get_pose("spin.wind")
	var stab := get_pose("spin.stab")
	if spin < gathers:
		var u := (spin + 1) / float(gathers)
		var from := _from.duplicate()
		PntPose.unwind(from, wind_)
		if u < 0.55:
			return PntPose.mix(from, wind_, _ease(u / 0.55))
		PntPose.unwind(wind_, stab)
		return PntPose.mix(wind_, stab, pow((u - 0.55) / 0.45, 1.5))
	var r := spin - gathers
	var up := _ease(minf((r + 1) / 9.0, 1.0))
	ring = HIS_FLIES * r * minf(0.45 + r / 18.0, 1.0)
	face = "glad" if r > 26 else "keen"
	var p := flight(ring, up, r)
	if solve != null:
		solve.plant = Vector3(0, 0, 0)
	smear = 1.5
	return p


var _start: float = 6.0                    # steps of its wind-up
var _runs: bool = true


## One of his four strokes: a line of poses in time (PntFrogBlow).
func _strikes(name: String, phase: String, t: float, steps: int) -> PackedFloat32Array:
	var at_ := 0.0
	match phase:
		"startup":
			_start = steps
			at_ = t * steps - 0.5 - steps
		"active":
			_active = steps
			at_ = t * maxf(steps - 1.0, 1.0)
		_: at_ = _active - 1.0 + t * steps
	face = book[name + (".wind" if at_ < -2.0 else (".hit" if at_ < 6.0 else ".end"))].face
	var p := PntFrogBlow.pose(self, name, at_, _from, _start)
	var strike: float = PntFrogBlow.STRIKES[name]
	if at_ > -strike and at_ <= PntFrogBlow.DRAWN:
		smear = 1.0 + (at_ / strike if at_ <= 0.0 else at_ / PntFrogBlow.DRAWN)
	if phase == "recovery":
		behind = true
		p = PntPose.mix(p, _idle(), _ease(clampf((t - 0.62) / 0.38, 0.0, 1.0)))
	return p


var _active: float = 3.0


func way(name: String, u: float) -> PackedFloat32Array:
	if not PntFrogBlow.has(name):
		return super(name, u)
	return PntFrogBlow.pose(self, name, (u - 1.0) * (float(PntFrogBlow.STRIKES[name]) if u <= 1.0 else PntFrogBlow.DRAWN), _from, _start)


func sweeps(name: String, after: bool) -> bool:
	return false if PntFrogBlow.has(name) else super(name, after)


## He on his way round the pencil: `deg` round it, up 0 to 1: how much he flies.
func flight(deg: float, up: float, r: int = 0) -> PackedFloat32Array:
	var p := PntPose.mix(get_pose("spin.stab"), get_pose("spin.hit"), up)
	var a := deg_to_rad(180.0 + deg)                 # he stood behind it, so that is where he takes off; and he turns his back to it while he is flung out
	var home := PntPose.vec(p, PntPose.HIPS)
	var far := lerpf(0.32, HIS_ROUND_POLE, up)
	var at := Vector3(far * cos(a), home.y + 0.022 * sin(r * 0.42) * up, -far * sin(a))
	PntPose.put(p, PntPose.HIPS, at)
	for i: int in [PntPose.FOOT_R, PntPose.FOOT_L]:
		PntPose.put(p, i, PntPose.vec(p, i) + at - home + Vector3(0, 0.03 * sin(r * 0.8 + i) * up, 0))
	p[PntPose.ROUND] = -deg - 180.0 * up
	p[PntPose.AIM] = -90.0 + p[PntPose.TUMBLE]
	p[PntPose.DEEP] = 0.0
	return p
