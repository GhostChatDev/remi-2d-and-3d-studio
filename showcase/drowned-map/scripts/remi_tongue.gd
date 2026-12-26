class_name RemiTongue
extends Node2D
## His tongue: it shoots out, pulls light foes and things to him, or holds a lamp hook and he swings from it. Rules and painting; RemiHero owns one.
##   RemiTongue.hooks.append(Vector2(900, 300))       a lamp hook, px of the world
##   RemiTongue.things.append(node)                   a Node2D that he can pull to him; when it is there: hero.licked

const PULLS_FROM: float = 0.85                  # weight of a foe (data/foes.json, "weight": how far a blow throws it) from which on he can pull it
const FAR: float = 2.6                     # body heights it reaches
const EMPTY: float = 1.7                   # and when there is nothing
const OUT: int = 5                         # steps out, then it sticks, then back
const HOLDS: int = 3
const BACK: int = 10
const MOUTH: Vector2 = Vector2(0.17, 0.74)       # from his feet, when there is no picture
const LONG: Vector2 = Vector2(1.0, 1.9)        # body heights between hook and mouth while he swings
const FAR_OUT: float = 1.22                # radians he swings at most
const PUMPS: float = 0.0011                # what the stick adds to his swing
const QUICK: float = 0.045                # radians a step: a quick swing
const FLIES_OFF: float = 1.12              # times the speed of his swing, when he lets go
const PINK: Color = Color("#e8637a")
const DARK: Color = Color("#6d1f38")
const LIGHT: Color = Color("#ffc0bf")

static var hooks: Array[Vector2] = []
static var things: Array[Node2D] = []

var hero: RemiHero
var goal: Object = null                    # a foe or a thing
var to: Vector2 = Vector2.ZERO             # where its tip is, px of the world
var hook: Vector2 = Vector2.INF
var out: float = 0.0                       # 0 to 1
var _angle: float = 0.0                    # radians: 0 he hangs straight down
var _speed: float = 0.0
var _long: float = 0.0
var _rest: int = 0
var _want: Vector2 = Vector2.ZERO


func _init() -> void:
	z_index = 2


## The tongue comes out when the button was pressed just now.
func tries() -> void:
	_rest = maxi(_rest - 1, 0)
	var pressed := hero.held & ActInput.AIM != 0
	if not pressed:
		_armed = true
		return
	if not _armed or _rest > 0 or hero.stick.y > 0 or not hero.feel.has("tongue") or not hero.st in ["stand", "air"]:
		return
	_armed = false
	goal = null
	hook = nearest_hook()
	var h := float(hero.feel.size.y)
	if hook != Vector2.INF:
		_want = hook
	else:
		goal = nearest()
		_want = middle_of(goal) if goal != null else mouth() + Vector2(hero.facing * EMPTY * h, -0.02 * h)
	to = mouth()
	hero.go("tongue")
	hero.tell("tongue")


var _armed: bool = true


func hushes() -> void:
	_armed = false


func mouth() -> Vector2:
	for n in hero.get_children():
		if n is PntFrogSkin:
			var s: PntSolve = (n as PntFrogSkin).body.solve
			return hero.position + PntSolve.seen(s.carried("head", Vector3(0, 0.690, 0.150))) * Vector2(hero.facing, 1) * (n as PntFrogSkin).tall
	return hero.position + MOUTH * Vector2(hero.facing, -1) * hero.feel.size.y


static func middle_of(what: Object) -> Vector2:
	return (what as CmbFoe).middle() if what is CmbFoe else (what as Node2D).global_position


func nearest_hook() -> Vector2:
	var best := Vector2.INF
	var h := float(hero.feel.size.y)
	for q in hooks:
		var d := q - mouth()
		if d.length() < _far() * h and d.y < -0.35 * h and d.x * hero.facing > -0.35 * h and (best == Vector2.INF or d.length() < best.distance_to(mouth())):
			best = q
	return best


## The nearest foe or thing before him.
func nearest() -> Object:
	var best: Object = null
	var least := _far() * hero.feel.size.y
	things = things.filter(func(n: Variant) -> bool: return is_instance_valid(n))
	for what: Object in (CmbFoe.all.filter(func(f: CmbFoe) -> bool: return f.st != "dead") as Array) + (things as Array):
		var d := middle_of(what) - mouth()
		if d.x * hero.facing > 0.0 and absf(d.y) < 1.3 * hero.feel.size.y and d.length() < least:
			least = d.length()
			best = what
	return best


## Only what is light comes along: flitters and the small nibblers do, a grown one feels it and stays.
static func light(what: Object) -> bool:
	return not what is CmbFoe or (what as CmbFoe).plates <= 0.0 and float((what as CmbFoe).data.get("weight", 1.0)) >= PULLS_FROM


func part() -> float:
	return clampf(float(hero.t) / (OUT + HOLDS + BACK), 0.0, 1.0)


func shoots() -> void:
	var h := float(hero.feel.size.y)
	if hero.on_floor:
		hero.vel.x = move_toward(hero.vel.x, 0.0, hero.feel.run_speed / 4.0)
		hero.vel.y = 0.0
	else:
		hero.steers()
		hero.falls(0.35)
	hero.move(hero.vel)
	if goal != null and not is_instance_valid(goal):
		goal = null
	if hero.t <= OUT:
		if goal != null:
			_want = middle_of(goal)
		out = 1.0 - pow(1.0 - float(hero.t) / OUT, 2.0)
		if hero.t == OUT:
			_sticks(h)
		return
	if hero.t <= OUT + HOLDS:
		return
	var u := clampf(float(hero.t - OUT - HOLDS) / BACK, 0.0, 1.0)
	if goal != null and light(goal):
		var before := hero.position + Vector2(hero.facing * 0.72 * h, 0)
		if goal is CmbFoe:
			(goal as CmbFoe).drawn_in(before, 0.24 * h)
		else:
			(goal as Node2D).global_position = (goal as Node2D).global_position.lerp(mouth(), u * 0.6)
		_want = middle_of(goal)
		out = minf(out, 1.0)
	else:
		out = 1.0 - u * u
	if u >= 1.0:
		out = 0.0
		if goal != null:
			hero.licked.emit(goal)
			if not goal is CmbFoe:
				things.erase(goal)
		goal = null
		_rest = 8
		hero.go("stand" if hero.on_floor else "air")


func _sticks(h: float) -> void:
	if hook != Vector2.INF:
		var d := mouth() - hook
		_long = clampf(d.length(), LONG.x * h, LONG.y * h)
		_angle = atan2(d.x, d.y)
		var along := Vector2(cos(_angle), -sin(_angle))
		_speed = hero.vel.dot(along) / _long + 0.012 * hero.facing
		hero.on_floor = false
		hero.go("swing")
		return
	if goal is CmbFoe:
		var hit := {"name": "tongue", "damage": 1, "weight": ActWeight.LIGHT, "freeze": 2, "stun": 26, "knock": 0.0, "launch": 0.0, "pop": 0.02 * h, "lifts": 0.0, "cost": 0.2, "from": hero, "dir": hero.facing, "kind": "blow", "at": middle_of(goal), "push": Vector2(-hero.facing, 0)}
		(goal as CmbFoe).take(hit)


## A pendulum. The stick makes it larger; jump lets go, and the speed of the swing stays with him.
func swings() -> void:
	var pull := hero.feel.gravity() / _long
	_speed += -pull * 0.75 * sin(_angle) + hero.stick.x * PUMPS * cos(_angle)
	_speed *= 0.996
	_angle = clampf(_angle + _speed, -FAR_OUT, FAR_OUT)
	if absf(_angle) >= FAR_OUT:
		_speed = 0.0
	out = 1.0
	_want = hook
	if absf(_speed) > 0.0:                     # just there his speed is nothing, and he looks at us: there he turns
		hero.facing = 1 if _speed > 0.0 else -1
	var h := float(hero.feel.size.y)
	var there := hook + Vector2(sin(_angle), cos(_angle)) * _long
	var feet := there + Vector2(0, MOUTH.y * h)
	hero.vel = feet - hero.position
	var before := hero.position
	hero.move(hero.vel.limit_length(0.14 * h))
	if hero.wall != 0:
		_speed = -_speed * 0.5
	if hero.on_floor:
		return hero.lands(1.0)
	if hero.buf[ActInput.JUMP] > 0 and hero.t > 4:
		var along := Vector2(cos(_angle), -sin(_angle)) * _speed * _long * FLIES_OFF
		hero.jump(hero.feel.jump_height * 0.75, "floor")
		hero.vel = Vector2(along.x, minf(hero.vel.y, along.y * 0.6 + hero.vel.y))
		hero.facing = 1 if along.x >= 0.0 else -1
	elif hero.buf[ActInput.ATTACK] > 0 or hero.stick.y > 0:
		hero.vel = hero.position - before
		hero.go("air")


## Degrees he leans for the picture, ahead of him.
func lean() -> float:
	return rad_to_deg(_angle) * hero.facing


## The same while the tongue is on its way to the hook.
func towards() -> float:
	var d := mouth() - hook
	return rad_to_deg(atan2(d.x, d.y)) * hero.facing


## How quickly he swings, ahead of him: 1 is quick.
func goes() -> float:
	return clampf(_speed / QUICK, -1.5, 1.5) * hero.facing


## 1 where the swing turns back.
func still() -> float:
	return 1.0 - smoothstep(0.0, QUICK * 0.30, absf(_speed))


func let_go() -> void:
	hook = Vector2.INF
	out = 0.0
	_rest = 6


func _physics_process(_delta: float) -> void:
	if hero != null and not hero.st in ["tongue", "swing"] and ActStep.running():
		out = maxf(out - 0.25, 0.0)
	queue_redraw()


## A broad pink ribbon, thin in its middle where it is drawn out, with a round sticky end.
func _draw() -> void:
	if hero == null or out <= 0.01:
		return
	var h := float(hero.feel.size.y)
	var a := mouth() - hero.position
	var b := a.lerp(_want - hero.position, out)
	var d := b - a
	if d.length() < 0.05 * h:
		return
	var side := d.orthogonal().normalized()
	var sag := side * (0.05 * h * sin(hero.t * 0.9) * (1.0 - out) + 0.02 * h * signf(side.y + 0.001))
	var light_ := Color.WHITE
	for n in hero.get_children():
		if n is PntFrogSkin:
			light_ = ((n as PntFrogSkin).over as PntSmear).light
	light_ = Color(light_.r, light_.g, light_.b).lerp(Color.WHITE, 0.25)
	for one: Array in [[DARK, 1.0, 0.012 * h], [PINK, 1.0, 0.0], [LIGHT, 0.34, 0.0]]:
		var left_ := PackedVector2Array()
		var right := PackedVector2Array()
		for i in 13:
			var u := i / 12.0
			var at := a.lerp(b, u) + sag * sin(PI * u) + (side * -0.006 * h if one[1] < 1.0 else Vector2.ZERO)
			var wide: float = h * lerpf(0.030, 0.017, sin(PI * minf(u * 1.15, 1.0))) * float(one[1]) + float(one[2])
			left_.append(at + side * wide)
			right.append(at - side * wide)
		right.reverse()
		left_.append_array(right)
		draw_colored_polygon(left_, one[0] * light_)
		var r: float = h * 0.044 * float(one[1]) + float(one[2])
		draw_circle(b - (Vector2(0.010, 0.012) * h if one[1] < 1.0 else Vector2.ZERO), r, one[0] * light_, true, -1.0, true)


## With a hook line in his bag it reaches farther.
func _far() -> float:
	return FAR * (1.0 + (float(hero.gifts.get("reach", 0.0)) if hero is RemiHero else 0.0))
