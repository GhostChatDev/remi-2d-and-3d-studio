class_name PntCloth
extends RefCounted
## Everything on a figure that hangs: coat, sash, scarf, braid, locks, ribbons. Each chain of bones falls, lags behind, feels the wind and stays off the legs.
##   cloth.step(solve, feet, facing, tall, wind)         once in every step in which the time runs
##   cloth.lay(solve)                                    turns the bones; also in a frozen picture
## The points live in the world, so a run, a turn or a stop pulls them along by itself.

## kind -> weight (fall, body heights a step and step), keep (of its swing, each step), air (holds it back when he runs), stiff (goes back to its shape), wind (how much it takes), thick (off the legs)
const KINDS: Dictionary = {
	"coat": {"weight": 0.0012, "keep": 0.90, "air": 0.028, "stiff": 0.12, "wind": 1.0, "off": 0.106},
	"cape": {"weight": 0.0012, "keep": 0.88, "air": 0.022, "stiff": 0.20, "wind": 0.8, "off": 0.0},
	"sash": {"weight": 0.0010, "keep": 0.92, "air": 0.030, "stiff": 0.03, "wind": 1.3, "off": 0.085},
	"scarf": {"weight": 0.0008, "keep": 0.93, "air": 0.034, "stiff": 0.04, "wind": 1.7, "off": 0.0},
	"ribbon": {"weight": 0.0008, "keep": 0.92, "air": 0.034, "stiff": 0.02, "wind": 1.5, "off": 0.0},
	"hair": {"weight": 0.0014, "keep": 0.91, "air": 0.030, "stiff": 0.09, "wind": 0.7, "off": 0.0},
	"tail": {"weight": 0.0004, "keep": 0.90, "air": 0.020, "stiff": 0.20, "wind": 0.4, "off": 0.0},
	"wing": {"weight": 0.0002, "keep": 0.85, "air": 0.0, "stiff": 0.35, "wind": 0.3, "off": 0.0},
}
const MOST: float = 0.13                   # a point never moves further in a step


class Chain:
	var bones: PackedInt32Array = []
	var root: int = 0
	var how: Dictionary = {}
	var p: PackedVector3Array = []         # in the world, in body heights, x never mirrored
	var old: PackedVector3Array = []
	var len: PackedFloat32Array = []
	var shake: float = 0.0
	var short: bool = false


const HANGS: float = 0.46                  # how much of its length a coat hangs down at least while he stands upright (1: straight down)

var fig: PntFigure
var chains: Array[Chain] = []
var steps: int = 0
var power: float = 1.0                     # calm mode takes it down
var _feet: Vector2 = Vector2.INF
var _facing: float = 1.0


func _init(of: PntFigure) -> void:
	fig = of
	for d: Dictionary in of.loose:
		var c := Chain.new()
		for b: String in d.bones:
			c.bones.append(of.id[b])
		c.root = of.parent[c.bones[0]]
		c.how = KINDS.get(d.kind, KINDS.ribbon)
		c.short = d.get("short", false)
		c.shake = chains.size() * 1.7
		for b in c.bones:
			c.len.append(of.at[b].distance_to(of.tip[b]))
		c.p.resize(c.bones.size() + 1)
		c.old.resize(c.bones.size() + 1)
		chains.append(c)


func forget() -> void:
	_feet = Vector2.INF


func _to_world(v: Vector3) -> Vector3:
	return Vector3(_feet.x + v.x * _facing, v.y - _feet.y, v.z)


func _to_pose(v: Vector3) -> Vector3:
	return Vector3((v.x - _feet.x) * _facing, v.y + _feet.y, v.z)


## feet: where he stands, in body heights of the world (px / tall).
func step(s: PntSolve, feet: Vector2, facing: float, wind: Vector2) -> void:
	steps += 1
	var fresh := _feet == Vector2.INF or feet.distance_to(_feet) > 1.5
	var went := Vector2.ZERO if fresh else feet - _feet
	_feet = feet
	_facing = facing
	var legs := []
	if s.fig.kind == "person":
		for side: String in ["l", "r"]:
			legs.append([_to_world(s.place("thigh_" + side)), _to_world(s.place("shin_" + side)), _to_world(s.place("foot_" + side))])
	var hip := _to_world(s.spot[0])
	for c in chains:
		_chain(c, s, fresh, went, wind, legs, hip)


func _chain(c: Chain, s: PntSolve, fresh: bool, went: Vector2, wind: Vector2, legs: Array, hip: Vector3) -> void:
	var how := c.how
	var rb: Basis = s.turn[c.root]
	var start := _to_world(s.spot[c.root] + rb * ((fig.at[c.bones[0]] - fig.at[c.root]) * s.size[c.root]))
	if fresh:
		var q := start
		for i in c.p.size():
			c.p[i] = q
			c.old[i] = q
			if i < c.bones.size():
				var r := rb * (fig.tip[c.bones[i]] - fig.at[c.bones[i]])
				q += Vector3(r.x * _facing, r.y, r.z)
	c.p[0] = start
	var along := Vector3(went.x, -went.y, 0)
	var stiff: float = how.stiff * (2.2 if c.short else 1.0)
	var upright := s.turn[0].y.y > 0.55
	var off: float = how.off if upright else how.off * 0.72
	if not upright and how.off > 0.0:             # he lies or rolls: his coat falls flat, it does not stand in its cut
		stiff *= 0.12
	for i in range(1, c.p.size()):
		var v: Vector3 = along * (1.0 - float(how.air)) + (c.p[i] - c.old[i] - along) * float(how.keep)
		var gust := sin(steps * 0.041 + c.p[i].x * 2.1 + c.shake) * 0.6 + sin(steps * 0.093 + c.shake * 2.3 + i) * 0.4
		var air := Vector3(wind.x * (0.75 + 0.5 * gust), -wind.y + 0.12 * absf(wind.x) * gust, 0.35 * wind.x * sin(steps * 0.067 + c.shake)) * float(how.wind) * power * (float(i) / c.p.size())
		c.old[i] = c.p[i]
		c.p[i] += (v + air - Vector3(0, how.weight, 0)).limit_length(MOST)
		# its own shape pulls it back
		var b := c.bones[i - 1]
		var r := rb * (fig.tip[b] - fig.at[b])
		var home := c.p[i - 1] + Vector3(r.x * _facing, r.y, r.z)
		c.p[i] = c.p[i].lerp(home, stiff / (0.6 + 0.4 * i))
	for turn_ in 2:
		for i in range(1, c.p.size()):
			var d := c.p[i] - c.p[i - 1]
			d = d.normalized()
			if how.off > 0.0 and upright and d.y > -HANGS:       # a coat swings out, it does not fly up to the belt
				d = (Vector3(d.x, 0, d.z).normalized() * sqrt(1.0 - HANGS * HANGS) - Vector3(0, HANGS, 0))
			c.p[i] = c.p[i - 1] + d * c.len[i - 1]
			if how.off > 0.0:
				var mid := (c.p[i] + c.p[i - 1]) * 0.5       # the knee must not come through between two points either
				var push := _off_legs(mid, legs, hip, off) - mid
				c.p[i] = _off_legs(c.p[i] + push * 1.3, legs, hip, off)
				if i > 1:
					c.p[i - 1] += push * 0.7
			c.p[i].y = maxf(c.p[i].y, -_feet.y + 0.012 + PntSolve.floor_at(c.p[i].z)) if _floor else c.p[i].y


var _floor: bool = true                    # there is ground under him


func on_floor(yes: bool) -> void:
	_floor = yes


## Out of thigh and shin, away from the middle of the body.
func _off_legs(q: Vector3, legs: Array, hip: Vector3, off: float) -> Vector3:
	for leg: Array in legs:
		for k in 2:
			var a: Vector3 = leg[k]
			var b: Vector3 = leg[k + 1]
			var near := Geometry3D.get_closest_point_to_segment(q, a, b)
			var d := q - near
			var r := off * (1.0 if k == 0 else 0.8)
			var l := d.length()
			if l < r:
				var out := d / l if l > 0.004 else (q - hip).normalized()
				q = near + out * r
	return q


## Turns the bones along the chains. In a frozen picture the body can change its pose while no step goes by (a hit): then each chain goes along with where it hangs.
func lay(s: PntSolve) -> void:
	if _feet == Vector2.INF:
		return
	for c in chains:
		var rb: Basis = s.turn[c.root]
		var along := s.spot[c.root] + rb * ((fig.at[c.bones[0]] - fig.at[c.root]) * s.size[c.root]) - _to_pose(c.p[0])
		for i in c.bones.size():
			var b := c.bones[i]
			var a := _to_pose(c.p[i]) + along
			var e := _to_pose(c.p[i + 1]) + along
			var rest := (rb * (fig.tip[b] - fig.at[b])).normalized()
			var now := (e - a).normalized()
			if rest.dot(now) < -0.995:
				rest = rest.rotated(Vector3.BACK, 0.12)
			rb = Basis(Quaternion(rest, now)) * rb
			s.turn[b] = rb
			s.spot[b] = a
			s.size[b] = 1.0
