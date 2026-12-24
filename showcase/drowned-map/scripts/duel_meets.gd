class_name DuelMeets
extends RefCounted
## Lays a weapon where it truly meets the other one. A drawn pose knows about where that is; this moves hand, weapon and a little of the body until the shaft goes through the very
## point, and slides the hands along it so that no more than a hand's breadth of it stands out behind the pencil: no pole goes through anybody.
##   var m := DuelMeets.new(figure, tall)      m.contact(foe, blow) -> world place or INF       m.fix(pose, at, butt, foe) -> what to add to the pose

const OUT: float = 0.10                    # body heights of him that the weapon stands out behind the contact
const FAR: Vector2 = Vector2(0.20, 0.20)   # the hand moves so far at most
const CLOSE: float = 0.20                  # so near his hand the contact may be
const LEAST: float = 0.10                  # of the weapon stays before his hand

var fig: PntFigure
var tall: float = 240.0
var _trial: PntSolve
var _reach: float = 0.76
var _behind: float = 0.38


func _init(of: PntFigure, how_tall: float) -> void:
	fig = of
	tall = how_tall
	_trial = PntSolve.new(of)
	var ends := of.weapon_ends()
	_reach = ends.y
	_behind = -ends.x


## Where this blow meets something: on the pencil of a guard, on the ground, on Remi, or nowhere.
func contact(foe: CmbFoe, b: Dictionary) -> Vector2:
	var he := foe.target()
	if not he is CmbHero or b.id == "sweep":
		return Vector2.INF
	var hero := he as CmbHero
	if hero.guard == null:
		return Vector2.INF
	if b.get("landed", "") in ["repel", "block"] and hero.guard.at != Vector2.ZERO:
		return hero.guard.at
	var way := (hero.position.x - foe.position.x) * foe.facing
	if way < 0.2 * hero.feel.size.y or way > (float(b.box[2]) + 0.3) * hero.feel.size.y:
		return Vector2.INF
	if hero.guard.is_up():                        # it will meet his pencil, if he stays
		return hero.guard._where({"from": foe, "side": b.side}) if hero.guard.side == b.side else _place(hero, foe, b.side)
	return hero.position + Vector2(-foe.facing * 0.06, -{"high": 0.80, "middle": 0.52, "low": 0.24}.get(b.side, 0.5)) * hero.feel.size.y


func _place(hero: CmbHero, foe: CmbFoe, side: String) -> Vector2:
	var p: Array = hero.guard.n.places.get(side, hero.guard.n.places.middle)
	var h := float(hero.feel.size.y)
	var far := clampf(absf(foe.position.x - hero.position.x) - foe.size.x * 0.25, 0.3 * h, float(p[0]) * h)
	return hero.position + Vector2(-foe.facing * far, -float(p[1]) * h)


## A place of the world as the picture of him has it: ahead and up, in his body heights.
func own(at: Vector2, foe: CmbFoe) -> Vector2:
	var d := at - (foe.drawn_at() if foe.is_inside_tree() else foe.position)
	return Vector2(d.x * foe.facing, -d.y) / tall


func _up(p: Vector3) -> Vector2:
	return PntSolve.seen(p) * Vector2(1, -1)


## What has to be added to this pose. The weapon keeps nearly the angle it is drawn with: it is the hand, and after it the body, that goes where it has to be. butt: the other end strikes.
func fix(pose: PackedFloat32Array, at: Vector2, butt: bool, foe: CmbFoe) -> PackedFloat32Array:
	var goal := own(at, foe)
	var p := pose.duplicate()
	var room := _behind + _reach - LEAST if butt else _reach
	for turn in 8:
		_trial.pose(p)
		var palm := _trial._palm("r")
		var hand := _up(palm)
		var tip := _up(palm + _trial.weapon_way * (-0.5 if butt else 0.5))
		var way := (tip - hand).normalized()
		if turn < 5:
			var to := goal - way * clampf((goal - hand).length(), CLOSE, room * 0.85) - hand
			var x := clampf(p[PntPose.HAND_R] + to.x, pose[PntPose.HAND_R] - FAR.x, pose[PntPose.HAND_R] + FAR.x)
			var left := p[PntPose.HAND_R] + to.x - x
			p[PntPose.HAND_R] = x
			p[PntPose.HAND_R + 1] = clampf(p[PntPose.HAND_R + 1] + to.y, pose[PntPose.HAND_R + 1] - FAR.y, pose[PntPose.HAND_R + 1] + FAR.y)
			p[PntPose.HIPS] = clampf(p[PntPose.HIPS] + left, pose[PntPose.HIPS] - 0.20, pose[PntPose.HIPS] + 0.12)
		else:                                     # what is left the angle has to do
			p[PntPose.AIM] += rad_to_deg(wrapf((goal - hand).angle() - way.angle(), -PI, PI)) * 0.95
		var seen := maxf((tip - hand).length() / 0.5, 0.3)      # what points towards us is seen shorter
		var long := (goal - hand).length() / seen + OUT
		p[PntPose.SLIDE] = clampf(long - _behind, -_behind * 0.5, _reach - LEAST) if butt else clampf(_reach - long, -_behind * 0.5, _reach - LEAST)
		over_ground(p)
	for i in PntPose.size:
		p[i] -= pose[i]
	return p


## Neither end goes into the ground: the hands slide along the shaft instead.
func over_ground(p: PackedFloat32Array) -> void:
	if p[PntPose.DROP] > 0.0 or p[PntPose.REST] > 0.5:
		return
	_trial.pose(p)
	var hand := _trial._palm("r")
	var way := _trial.weapon_way
	var high := hand.y - PntSolve.floor_at(hand.z) - 0.015
	var slide := p[PntPose.SLIDE]
	if way.y > 0.15:
		slide = minf(slide, high / way.y - _behind)
	elif way.y < -0.15:
		slide = maxf(slide, _reach - high / -way.y)
	p[PntPose.SLIDE] = clampf(slide, -_behind + 0.04, _reach - 0.04)


## A stroke is warded off: the shaft goes through the place, wherever on it that is.
func lay_on(pose: PackedFloat32Array, at: Vector2, foe: CmbFoe) -> PackedFloat32Array:
	var goal := own(at, foe)
	var p := pose.duplicate()
	for turn in 3:
		_trial.pose(p)
		var hand := _up(_trial._palm("r"))
		var tip := _up(_trial._palm("r") + _trial.weapon_way * 0.5)
		var way := (tip - hand).normalized()
		var off := (goal - hand) - way * (goal - hand).dot(way)
		p[PntPose.HAND_R] = clampf(p[PntPose.HAND_R] + off.x, pose[PntPose.HAND_R] - FAR.x, pose[PntPose.HAND_R] + FAR.x)
		p[PntPose.HAND_R + 1] = clampf(p[PntPose.HAND_R + 1] + off.y, pose[PntPose.HAND_R + 1] - FAR.y, pose[PntPose.HAND_R + 1] + FAR.y)
	for i in PntPose.size:
		p[i] -= pose[i]
	return p


## How far the shaft of this pose passes by the place, px. For tests and films.
func gap(solve: PntSolve, at: Vector2, foe: CmbFoe) -> float:
	var goal := own(at, foe)
	var w: int = fig.id.weapon
	var a := _up(solve.spot[w] - solve.weapon_way * _behind)
	var b := _up(solve.spot[w] + solve.weapon_way * _reach)
	return Geometry2D.get_closest_point_to_segment(goal, a, b).distance_to(goal) * tall
