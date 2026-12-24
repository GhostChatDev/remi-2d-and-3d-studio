class_name RemiAir
extends RefCounted
## The rules of what he does after his pond leap: a tap of the stroke is the pencil wheel, holding it the whirligig. RemiHero owns one; the picture is PntFrogAir.
## Each of them comes once until he touches ground, wall or lamp hook. Numbers: WHEEL and ROTOR, body heights, steps, body heights a second.

const DECIDES: int = 9                     # steps after the press
const SLOWS: float = 0.012                 # body heights a step: the fall while he folds up
const STAYS: int = 4                       # so long the rotor turns at least
const WHEEL: Dictionary = {"long": 26, "every": 6, "damage": 5, "far": 0.98, "over": 1.45, "under": 0.32, "falls": 0.16, "goes": 1.10, "pop": 0.24, "stun": 26}
const ROTOR: Dictionary = {"long": 150, "every": 8, "starts": 10, "damage": 3, "far": 0.92, "from": 0.92, "to": 1.36, "sinks": 0.50, "steers": 0.70, "pop": 0.16, "stun": 22, "wind": 1.3, "blows": 2.2}

static var waters: Array[Rect2] = []       # px of the world
static var winds: Array[Rect2] = []        # wind from below: carries the whirligig up and fills it again

var leapt: bool = false                    # the pond leap was there
var used_wheel: bool = false
var used_rotor: bool = false
var t: int = 0                             # steps in wheel or rotor
var left: int = 0
var hits: int = 0                          # foes that this wheel or rotor hit
var _way: float = 1.0
var _done: Dictionary = {}


static func wet(at: Vector2) -> bool:
	return waters.any(func(r: Rect2) -> bool: return r.has_point(at))


## On ground, wall or hook: all of it is there again.
func rests() -> void:
	leapt = false
	used_wheel = false
	used_rotor = false


func may(hero: RemiHero) -> bool:
	return leapt and (not used_wheel and hero.feel.has("pencil_wheel") or not used_rotor and hero.feel.has("whirligig"))


func begins(hero: RemiHero) -> void:
	t = 0
	hits = 0
	_done = {}
	_way = float(hero.stick.x if hero.stick.x != 0 else hero.facing)
	hero.facing = int(_way)


func gathers(hero: RemiHero) -> void:
	hero.steers()
	hero.falls(0.6)
	hero.vel.y = minf(hero.vel.y, lerpf(hero.vel.y, float(hero.feel.size.y) * SLOWS, 0.24))      # folding up holds him back a little
	var down := hero.vel.y
	hero.move(hero.vel)
	if hero.on_floor:
		return hero.lands(down)
	var held := hero.held & ActInput.ATTACK != 0
	if held and hero.t < DECIDES:
		return
	if held and not used_rotor and hero.feel.has("whirligig"):
		used_rotor = true
		left = ROTOR.long
		t = 0
		hero.go("whirligig")
	elif not held and not used_wheel and hero.feel.has("pencil_wheel") or held and used_rotor and not used_wheel:
		used_wheel = true
		t = 0
		hero.go("pencil_wheel")
		hero.tell("swing", {"move": "pencil_wheel", "weight": ActWeight.HEAVY})
	else:                                      # only the other one is left: an ordinary stroke
		hero.go("air")
		hero.start_attack("air_stroke_1")


## He hangs a little at the top while it turns, and it carries him on in his direction.
func wheels(hero: RemiHero) -> void:
	t += 1
	var h := float(hero.feel.size.y)
	hero.vel.x = move_toward(hero.vel.x, _way * hero.feel.run_speed * float(WHEEL.goes), hero.feel.run_speed * 0.12)
	hero.vel.y = minf(hero.vel.y * 0.86 + hero.feel.gravity() * float(WHEEL.falls) * 2.0, hero.feel.fall_max * 0.5)
	hero.move(hero.vel)
	if t % int(WHEEL.every) == 1:
		_done = {}
	var r := Rect2i(int(hero.position.x - WHEEL.far * h), int(hero.position.y - WHEEL.over * h), int(WHEEL.far * 2.0 * h), int((WHEEL.over + WHEEL.under) * h))
	hits += _strikes(hero, r, _hit(hero, "pencil_wheel", WHEEL, ActWeight.MID, _way * hero.feel.run_speed * 0.85))
	if hero.on_floor:
		var on := hero.vel.x
		hero.lands(3.0)
		hero.vel.x = on                        # out of the wheel into a squat, and he slides on
	elif t >= int(WHEEL.long):
		hero.go("air")


## The pencil is his rotor: he sinks slowly, steers softly, and after 2.5 seconds it is over.
func hangs(hero: RemiHero) -> void:
	t += 1
	left -= 1
	var h := float(hero.feel.size.y)
	var up := winds.any(func(r: Rect2) -> bool: return r.has_point(hero.position - Vector2(0, h * 0.5)))
	if up:
		left = ROTOR.long
	var goal: float = -float(ROTOR.blows) * h / 60.0 if up else float(ROTOR.sinks) * h / 60.0
	hero.vel.y = lerpf(hero.vel.y, goal, 0.16)
	var goes := hero.stick.x * hero.feel.run_speed * float(ROTOR.steers)
	hero.vel.x = move_toward(hero.vel.x, goes, hero.feel.run_speed * 0.035)
	if hero.stick.x != 0:
		hero.facing = hero.stick.x
	hero.move(hero.vel)
	if t > int(ROTOR.starts):
		if (t - int(ROTOR.starts)) % int(ROTOR.every) == 1:
			_done = {}
		var r := Rect2i(int(hero.position.x - ROTOR.far * h), int(hero.position.y - ROTOR.to * h), int(ROTOR.far * 2.0 * h), int((ROTOR.to - ROTOR.from) * h))
		hits += _strikes(hero, r, _hit(hero, "whirligig", ROTOR, ActWeight.LIGHT, 0.0))
		_blows_aside(hero, h)
	if hero.on_floor:
		return hero.lands(1.0)
	if left <= 0:
		hero.go("air")


func _hit(hero: RemiHero, name: String, n: Dictionary, weight: int, knock: float) -> Dictionary:
	var h := float(hero.feel.size.y)
	return {"name": name, "damage": int(n.damage), "weight": weight, "freeze": 2 if weight > ActWeight.LIGHT else 0, "stun": int(n.stun), "knock": knock, "launch": 0.0, "pop": h * float(n.pop), "lifts": 0.0, "cost": 0.4,
		"from": hero, "dir": hero.facing, "kind": "blow"}


func _strikes(hero: RemiHero, r: Rect2i, hit: Dictionary) -> int:
	var got := ActBox.strike(ActBox.HERO, r, hit, _done)
	for one in got:
		hero.connected_hit.emit(hit.name, one.result)
	if ActShots.current != null:
		ActShots.current.cut(ActBox.HERO, r)
	return got.size()


## Who stands below him is pushed away by the wind of it.
func _blows_aside(hero: RemiHero, h: float) -> void:
	for f in CmbFoe.all:
		var d := f.position - hero.position
		if f.st != "dead" and absf(d.x) < float(ROTOR.wind) * h and d.y > 0.0 and d.y < 2.0 * h:
			f.pushed(Vector2i(roundi((1.0 if d.x >= 0.0 else -1.0) * 0.010 * h), 0))


## What the picture asks (PntFrogAir.step).
func told(hero: RemiHero) -> Dictionary:
	match hero.st:
		"gather": return {"step": hero.t, "gathers": DECIDES}
		"pencil_wheel": return {"step": t, "long": WHEEL.long}
	return {"step": t, "left": left, "goes": hero.vel.x * hero.facing / (hero.feel.run_speed * float(ROTOR.steers))}
