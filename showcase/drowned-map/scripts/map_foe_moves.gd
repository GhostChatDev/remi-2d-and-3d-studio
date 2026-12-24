class_name MapFoeMoves
extends PntBeast
## What the bodies of this game's beasts share: springs (PntBeast), a blow that is felt, legs that bend backwards, a turn that goes on while they fly and ends on their back.
## MapFoeNibbler and MapFoeFlitter say what each does; MapFoeSkin puts them into the painted figure.

const HEAVY: int = 3                       # ActWeight: from here on a blow is a heavy one

var foe: MapFoe = null
var turned: float = 0.0                    # degrees it has turned over while it flies
var turns_by: float = 0.0
var own: float = 0.0                       # its own number, so that a crowd breathes in different steps
var _was: String = ""


func _init(of: PntFigure, s: PntSolve, who: MapFoe = null) -> void:
	super(of, s)
	foe = who
	own = who.nature if who != null else 0.0
	life = int(own * 997.0)


func knows(_clip: String) -> bool:
	return true


func step(state: Dictionary, how: Dictionary, running: bool) -> void:
	if running:
		life += 1
		_shy = maxi(_shy - 1, 0)
	if how.facing != _facing:                   # it truly turns round, over its front
		_facing = how.facing
		if _k.has("yaw"):
			_k.yaw[0] = 180.0 - float(_k.yaw[0])
			_k.yaw[1] = -float(_k.yaw[1])
	var st := foe.st if foe != null else "move"
	if st != _was:
		_begins(st)
		_was = st
	_move(st, state, running)


func _begins(st: String) -> void:
	if st == "fly":
		turns_by = clampf(foe.vel.x * _facing / foe.hero_px * 150.0, -1.0, 1.0) * -15.0
		turns_by = turns_by if absf(turns_by) > 6.0 else (-7.0 if own < 0.5 else 6.0)
	elif st in ["move", "stun", "warn", "sleep"]:
		turned = 0.0


func _move(_st: String, _state: Dictionary, _running: bool) -> void:
	pass


## Part of a time that is over, 0 to 1.
func part(of: float) -> float:
	return clampf(foe.t / maxf(of, 1.0), 0.0, 1.0)


## A blow that it takes in the air turns it on, faster for a heavy one.
func kick(way: float, up: float, weight: int) -> void:
	super(way, up, weight)
	if foe != null and foe.st == "fly":
		turns_by = (-1.0 if way <= 0.0 else 1.0) * (9.0 + 3.0 * weight)


## Two bones to a place on the floor or in the air; the joint that is seen bends backwards.
func _leg(side: String, goal: Vector3, heading: Basis, foot: Basis) -> void:
	var th: int = fig.id["thigh_" + side]
	var sh: int = fig.id["shin_" + side]
	var ft: int = fig.id["foot_" + side]
	var hip := solve.spot[th]
	var a := fig.at[th].distance_to(fig.at[sh])
	var b := fig.at[sh].distance_to(fig.at[ft])
	var got := PntSolve._two(hip, goal, a, b, heading * Vector3(0.12 if side == "l" else -0.12, 0.10, -1.0))
	var bend: Vector3 = (fig.at[sh] - fig.at[th]).normalized() - (fig.at[ft] - fig.at[sh]).normalized()
	solve.turn[th] = PntSolve._frame(got[0] - hip, got[2]) * PntSolve._frame(fig.at[sh] - fig.at[th], bend).inverse()
	solve.spot[sh] = got[0]
	solve.turn[sh] = PntSolve._frame(got[1] - got[0], got[2]) * PntSolve._frame(fig.at[ft] - fig.at[sh], bend).inverse()
	solve.spot[ft] = got[1]
	solve.turn[ft] = foot
