class_name ArnCamera
extends Camera3D
## The eye of the fight. It looks across the line between the two, turns after a side step, comes nearer for launches and big
## blows, trembles with them, and has shots of its own for the entrance, the super, the last blow and the winner.

enum Shot { FIGHT, INTRO, SUPER, LAST, WIN, CLOSE, SHOW }

const FOV: float = 36.0
const NEAREST: float = 3.55           ## metres from the middle of the fight
const FARTHEST: float = 8.2
const ROOM: float = 1.75              ## metres kept free beside both bodies, together
const WIN_STEPS: float = 200.0        ## steps the shot of the winner moves
const WIN_NEAR: float = 2.0           ## metres to the winner, also while it moves to its place
const LAST_EDGE: float = 0.38         ## metres kept free around everybody in the shot of the last blow
const TURN: float = 0.085             ## part of the missing angle made good in each step
const BACK_OFF: float = 0.16          ## it makes room fast ...
const COME_IN: float = 0.045          ## ... and comes nearer slowly

var calm: bool = false
var shot: Shot = Shot.FIGHT
var angle: float = 0.0                ## of the line between the fighters, as the rules know it
var middle := Vector3(0, 0, 0)
var away: float = 4.2
var high: float = 1.0                 ## where it looks
var push: float = 0.0                 ## 0..1 nearer after a blow
var trauma: float = 0.0
var clock: float = 0.0
var apart: float = 0.0                ## metres the picture holds the two bodies farther apart than the rules
var raised: float = 0.0               ## how high a body is held in a throw, metres: the rules know nothing of that

var points: Array[Vector3] = []       ## heads, hands and feet of both, as last shown: the last blow must keep them all inside

var _last_mid: float = 0.0            ## in the shot of the last blow: how far beside the middle it looks ...
var _last_away: float = 0.0           ## ... and from how far
var _floor: float = 0.0               ## never nearer than this: both bodies must fit
var _hero := Vector3.ZERO             ## of a special shot
var _face := Vector3.RIGHT
var _side: float = 1.0
var _shot_t: float = 0.0
var _blend: float = 1.0               ## 0 = still at the old place
var _blend_steps: float = 1.0
var _from: Transform3D
var _from_fov: float = FOV


func _init() -> void:
	fov = FOV
	near = 0.08
	far = 240.0


func reset(sim: FightSim) -> void:
	angle = _line(sim)
	shot = Shot.FIGHT
	push = 0.0
	trauma = 0.0
	_blend = 1.0
	_floor = 0.0
	for i in 200:
		_track(sim, 1.0)


static func _line(sim: FightSim) -> float:
	return atan2(sim.right_z, sim.right_x)


## A blow: `level` 1..4.
func bump(level: int, launch: bool = false) -> void:
	var much: float = 0.45 if calm else 1.0
	trauma = minf(1.0, trauma + [0.0, 0.16, 0.28, 0.46, 0.75][clampi(level, 0, 4)] * much)
	push = minf(1.0, push + (0.55 if launch else [0.0, 0.05, 0.14, 0.34, 0.7][clampi(level, 0, 4)]) * much)


## Another way of looking. `at` and `face` are of the fighter it is about; `side` 1 or -1 is the side it stands on.
func cut(to: Shot, at := Vector3.ZERO, face := Vector3.RIGHT, side: float = 1.0, steps: float = 0.0) -> void:
	_from = global_transform
	_from_fov = fov
	_blend_steps = maxf(steps, 1.0)
	_blend = 1.0 if steps <= 0.0 else 0.0
	shot = to
	if to == Shot.LAST:
		_last_mid = 0.0
		_last_away = 0.0
	_hero = at
	_face = face
	_side = side
	_shot_t = 0.0


func follow(at: Vector3, face: Vector3) -> void:
	_hero = at
	_face = face


## `amount` steps have gone by, less than one in slow motion.
func update(sim: FightSim, amount: float) -> void:
	clock += amount
	_shot_t += amount
	_track(sim, amount)
	push = maxf(0.0, push - 0.022 * amount)
	trauma = maxf(0.0, trauma - 0.032 * amount)
	var eye: Vector3
	var look: Vector3
	var lens: float = FOV
	var t: float = _shot_t
	match shot:
		Shot.INTRO:                          # low and near, drifting past
			var k: float = t / 60.0
			var side := _face.cross(Vector3.UP)
			eye = _hero + _face * (2.25 - 0.25 * k) - side * _side * (1.05 - 0.75 * k) + Vector3(0, 0.62 + 0.42 * k, 0)
			look = _hero + Vector3(0, 1.12, 0) + side * _side * 0.12
			lens = 38.0
		Shot.SUPER:                          # in the face of the one who does it
			var k: float = minf(1.0, t / 34.0)
			k = k * k * (3.0 - 2.0 * k)
			var side := _face.cross(Vector3.UP)
			eye = _hero + _face * (1.75 - 0.35 * k) - side * _side * lerpf(1.35, 0.55, k) + Vector3(0, lerpf(0.45, 1.05, k), 0)
			look = _hero + Vector3(0, 1.22, 0)
			lens = lerpf(46.0, 36.0, k)
		Shot.LAST:                           # the last blow, seen from low down while time crawls
			var around: float = angle + _side * (0.30 + 0.0045 * t)
			var d: float = lerpf(3.4, 2.75, minf(1.0, t / 40.0))
			lens = 38.0
			var level: float = clampf(high, 0.8, 1.35)
			_hold_all(around, level, lens, d, amount)
			var at: Vector3 = middle + Vector3(cos(around), 0, sin(around)) * _last_mid
			look = at + Vector3(0, level, 0)
			eye = at + Vector3(-sin(around), 0, cos(around)) * _last_away + Vector3(0, 0.72, 0)
		Shot.WIN:
			var side := _face.cross(Vector3.UP)
			var part: float = minf(t, WIN_STEPS)           # then it stands: a result page may stay open for minutes
			var turn: float = 0.55 - 0.0035 * part
			eye = _hero + (_face * cos(turn) - side * _side * sin(turn)) * (2.75 - 0.0025 * part) + Vector3(0, 0.95, 0)
			look = _hero + Vector3(0, 1.08, 0) + side * _side * 0.34
			lens = 36.0
		Shot.SHOW:                           # for menus: goes slowly around
			var around: float = 0.45 * sin(clock * 0.004)
			eye = Vector3(sin(around) * 5.4, 1.5, cos(around) * 5.4)
			look = Vector3(0, 1.15, 0)
		_:
			var near_by: float = lerpf(away, maxf(3.0, away * 0.82), push * push * (3.0 - 2.0 * push))
			_floor = move_toward(_floor, 0.0, 0.03 * amount)
			var least: float = _least(sim)
			if least > _floor:
				_floor += (least - _floor) * (1.0 - pow(0.62, amount))
			if shot == Shot.CLOSE:
				near_by = lerpf(near_by, 2.9, minf(1.0, t / 8.0))
			near_by = maxf(near_by, _floor)
			look = middle + Vector3(0, high, 0)
			eye = middle + Vector3(-sin(angle), 0, cos(angle)) * near_by + Vector3(0, 1.26 + (high - 1.0) * 0.35, 0)
	var want := Transform3D(Basis.looking_at(look - eye, Vector3.UP), eye)
	if _blend < 1.0:
		_blend = minf(1.0, _blend + amount / _blend_steps)
		var k: float = 1.0 - pow(1.0 - _blend, 3.0)
		want = _from.interpolate_with(want, k)
		if shot == Shot.WIN:                           # on its way round the winner, not through him
			var gap := Vector3(want.origin.x - _hero.x, 0, want.origin.z - _hero.z)
			if gap.length() < WIN_NEAR:
				want.origin += (gap.normalized() if gap.length() > 0.01 else _face) * (WIN_NEAR - gap.length())
			want.basis = _from.basis.slerp(Basis.looking_at(look - want.origin, Vector3.UP), minf(1.0, k * 2.0))   # and never looks away from him
		lens = lerpf(_from_fov, lens, k)
	if trauma > 0.0:
		var s: float = trauma * trauma
		var c: float = clock * 1.9
		want.origin += want.basis * Vector3(sin(c * 1.7) + 0.5 * sin(c * 3.9), sin(c * 2.3 + 1.0) + 0.5 * sin(c * 4.7), 0) * 0.055 * s
		want.basis = want.basis * Basis(Vector3.BACK, 0.020 * s * sin(c * 1.3 + 2.0))
	global_transform = want
	fov = lens


## The middle, the distance and the angle run after the fight.
func _track(sim: FightSim, amount: float) -> void:
	var a := Vector3(sim.fighters[0].x, sim.fighters[0].y, sim.fighters[0].z) / 1000.0
	var b := Vector3(sim.fighters[1].x, sim.fighters[1].y, sim.fighters[1].z) / 1000.0
	var line := Vector3(cos(angle), 0, sin(angle))
	var between: Vector3 = (a + b) * 0.5
	between.y = 0.0
	middle += (between - middle) * (1.0 - pow(1.0 - 0.17, amount))
	angle = lerp_angle(angle, _line(sim), 1.0 - pow(1.0 - TURN, amount))
	var up: float = maxf(maxf(a.y, b.y), raised * 0.8)
	var wide: float = maxf(absf((a - middle).dot(line)), absf((b - middle).dot(line))) * 2.0 + ROOM
	var half: float = tan(deg_to_rad(FOV * 0.5))
	var want: float = clampf(maxf(wide / (2.0 * half * _aspect()), (1.95 + up * 0.72) / (2.0 * half) * 1.08), NEAREST, FARTHEST)
	var pace: float = BACK_OFF if want > away else COME_IN
	away += (want - away) * (1.0 - pow(1.0 - pace, amount))
	high += (1.02 + up * 0.40 - high) * (1.0 - pow(1.0 - 0.14, amount))


## For the shot of the last blow: beside the middle and far enough back that nobody falls out of the picture.
func _hold_all(around: float, level: float, lens: float, nearest: float, amount: float) -> void:
	var line := Vector3(cos(around), 0, sin(around))
	var toward := Vector3(-sin(around), 0, cos(around))
	var low: float = INF
	var top: float = -INF
	for p in points:
		low = minf(low, (p - middle).dot(line))
		top = maxf(top, (p - middle).dot(line))
	var want_mid: float = 0.0 if points.is_empty() else (low + top) * 0.5
	var half: float = tan(deg_to_rad(lens * 0.5))
	var want: float = nearest
	for p in points:
		var wide: float = (absf((p - middle).dot(line) - want_mid) + LAST_EDGE) / (half * _aspect())
		want = maxf(want, (p - middle).dot(toward) + maxf(wide, (absf(p.y - level) + LAST_EDGE) / half))
	if _last_away == 0.0:
		_last_mid = want_mid
		_last_away = want
	_last_mid += (want_mid - _last_mid) * (1.0 - pow(1.0 - 0.30, amount))
	_last_away += (want - _last_away) * (1.0 - pow(1.0 - (0.45 if want > _last_away else 0.05), amount))


## The nearest place from which both bodies, with their heads and arms, are inside the picture.
func _least(sim: FightSim) -> float:
	var line := Vector3(cos(angle), 0, sin(angle))
	var toward := Vector3(-sin(angle), 0, cos(angle))
	var half: float = tan(deg_to_rad(FOV * 0.5))
	var out: float = 0.0
	for b in sim.fighters:
		var at := Vector3(b.x, b.y, b.z) / 1000.0 - Vector3(middle.x, 0, middle.z)
		var top: float = 2.0 + maxf(at.y, raised * 0.65) - high
		var lies: bool = b.state in [FightBody.State.LAUNCHED, FightBody.State.DOWN, FightBody.State.HELD]      # then it is as long as it is tall
		out = maxf(out, at.dot(toward) + maxf((absf(at.dot(line)) + (1.4 if lies else 0.75) + apart) / (half * _aspect()), maxf(top, high - at.y - 0.05) / half * 1.05))
	return minf(out, FARTHEST + 1.0)


func _aspect() -> float:
	if not is_inside_tree():
		return 16.0 / 9.0
	var window: Vector2 = get_viewport().get_visible_rect().size
	return clampf(window.x / maxf(window.y, 1.0), 1.2, 1.9)


## Is this place inside the picture, with a margin (part of the picture)?
func sees(at: Vector3, margin: float = 0.0) -> bool:
	if is_position_behind(at):
		return false
	var window: Vector2 = get_viewport().get_visible_rect().size
	var p: Vector2 = unproject_position(at) / window
	return p.x > margin and p.x < 1.0 - margin and p.y > margin and p.y < 1.0 - margin
