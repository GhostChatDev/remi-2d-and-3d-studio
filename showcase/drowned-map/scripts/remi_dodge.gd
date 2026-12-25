class_name RemiDodge
extends RefCounted
## The roll pressed at the last moment before a blow lands is a perfect dodge. Which one depends on what comes:
##   "under"  a leaping bite: he rolls through beneath it            "over"   a sweep, or somebody large: a somersault over it, he comes down behind
##   "aside"  a thrust or a dive: he spins on his heel past it, towards us, and stands behind it
## For a moment the world goes slow, he gets mana, and his next stroke in the second after it is stronger. Too early it is only a roll.
## Without any blow: the stick away from the nearest foe, or down, and the roll: he flips backwards and keeps his eyes on them ("back").
##   dodge.tries() in each step before the roll of the kit      dodge.runs() in state "dodge"      dodge.told(state)

const WAYS: Dictionary = {"nibbler": "under", "nibbler_small": "under", "nibbler_long": "aside", "old_nibbler": "over", "flitter": "aside", "flitter_pale": "under",
	"thrust": "aside", "sweep": "over", "grab": "over", "low": "over", "high": "under", "bite": "under", "curve": "aside", "eel": "aside"}
const WINDOW: int = 13                     # steps before the blow can hit in which the press is perfect
const FAR: Vector2 = Vector2(2.4, 2.2)     # body heights: only of who stands so near
const LONG: Dictionary = {"over": 26, "aside": 20, "back": 21}
const GOES: Dictionary = {"over": 0.092, "aside": 0.075, "back": -0.098}              # body heights a step, past who strikes
const HIGH: Dictionary = {"over": 1.05, "back": 0.42}      # body heights, the somersaults
const SEES: float = 3.4                    # body heights: a foe so near is "ahead", whatever way he looks
const SLOW: Vector2 = Vector2(30, 0.30)    # steps the world is slow, and how slow
const SHARP: int = 75                      # steps in which the next stroke counts more
const TIMES: float = 1.5                   # so much more
const MANA: float = 12.0

var hero: RemiHero
var kind: String = ""
var from: CmbFoe = null
var many: int = 0                          # perfect ones so far, for tests and achievements
var _from_y: float = 0.0
var _side: float = 1.0


## Steps until this one can hit him, or INF when it does not strike.
static func lands_in(f: CmbFoe) -> float:
	if f.duel != null:
		var blow: Dictionary = f.duel.coming()
		return float(blow.get("in", blow.get("steps", INF))) if not blow.is_empty() else INF
	var p: Dictionary = f.pattern
	if p.is_empty():
		return INF
	var active := float(p.get("active", 14))
	var opens := active * MapFoe.LEAP_FROM if p.get("type", "") == "bite" else active * 0.35
	if f.st == "warn":
		return float(p.get("warn", 24)) - f.t + opens
	if f.st == "attack" and f.t <= active * 0.86 and not bool(f.get("got_him")):
		return maxf(opens - f.t, 0.0)
	return INF


## Who is about to hit him now, the next one first.
func threat() -> CmbFoe:
	var tall := float(hero.feel.size.y)
	var best: CmbFoe = null
	var least := WINDOW + 0.5
	for f: CmbFoe in CmbFoe.all:
		var d := f.position - hero.position
		if f.st in ["warn", "attack"] and absf(d.x) < FAR.x * tall and absf(d.y) < FAR.y * tall and signf(-d.x) * f.facing >= 0.0:
			var t := lands_in(f)
			if t < least:
				least = t
				best = f
	return best


static func way_of(f: CmbFoe) -> String:
	if f.duel != null:
		var blow: Dictionary = f.duel.coming()
		return WAYS.get(f.duel.danger, WAYS.get(blow.get("side", ""), "aside"))
	return WAYS.get(f.kind_name, WAYS.get(f.pattern.get("type", ""), "under"))


func tries() -> bool:
	if hero.skill.mate != null and hero.held & ActInput.SPECIAL:             # that calls Nerin
		return false
	if hero.buf[ActInput.DASH] <= 0 or hero.st in RemiSkill.NOT_FROM or hero.st in ["dodge", "roll"] or hero.skill.now != "":
		return false
	var f := threat()
	var back := _is_back()
	if f == null:
		return back != 0 and _flips(back)
	hero.press(ActInput.DASH)
	from = f
	kind = way_of(f) if back == 0 or not hero.on_floor else "back"
	many += 1
	_side = signf(f.position.x - hero.position.x) if f.position.x != hero.position.x else float(hero.facing)
	_from_y = hero.position.y
	hero.forgets()
	hero.facing = int(_side)
	hero.hurt.safe = maxi(hero.hurt.safe, 40)
	if "slipped" in f:
		f.set("slipped", true)
	if kind == "under" and hero.on_floor:
		hero.dash_dir = hero.facing
		hero.dash_len = hero.feel.dash_steps
		hero.carry = false
		hero.go("roll")
		hero.size = Vector2i(hero.feel.size.x, hero.feel.crouch_height)
	else:
		kind = "aside" if kind == "under" else kind
		hero.go("dodge")
	ActStep.slow(int(SLOW.x), SLOW.y)
	SndBox.play("duel_gust", hero, 0.05)
	SndBox.play("duel_slash_2", hero, 0.05)
	hero.skill.gain(MANA)
	hero.skill.puff(hero.position, int(_side))
	hero.sharp = SHARP
	hero.dodged.emit(kind, f)
	return true


## 0: he does not go backwards; else the side he looks to while he does.
func _is_back() -> int:
	if not hero.on_floor or hero.dash_rest > 0 or not hero.st in ["stand", "crouch", "attack", "guard", "repel", "guard_hit"]:
		return 0
	if hero.stick.y > 0:
		return hero.facing
	if hero.stick.x == 0:
		return 0
	var near := SEES * hero.feel.size.y
	var side := 0
	for f: CmbFoe in CmbFoe.all:
		var d := f.position.x - hero.position.x
		if f.st != "dead" and absf(d) < near and absf(f.position.y - hero.position.y) < FAR.y * hero.feel.size.y:
			near = absf(d)
			side = signi(roundi(d))
	return side if side == -hero.stick.x else 0


func _flips(side: int) -> bool:
	hero.press(ActInput.DASH)
	hero.forgets()
	kind = "back"
	from = null
	_side = side
	_from_y = hero.position.y
	hero.facing = side
	hero.hurt.safe = maxi(hero.hurt.safe, 13)
	hero.dash_rest = hero.feel.dash_rest + int(LONG.back)
	hero.go("dodge")
	ActJuice.dust(hero.position, side)
	hero.tell("dash", {"kind": "backdash"})
	return true


func runs() -> void:
	var tall := float(hero.feel.size.y)
	var long: int = LONG[kind]
	var u := float(hero.t + 1) / long
	hero.vel = Vector2.ZERO
	var step := Vector2(_side * float(GOES[kind]) * tall * (1.3 - 0.6 * u), 0.0)
	if kind in HIGH:
		var there := _from_y - sin(PI * minf(u, 1.0)) * float(HIGH[kind]) * tall
		step.y = there - hero.position.y if u < 0.85 or not hero.on_floor else 0.0
	hero.move(step)
	if hero.t < long - 1:
		return
	hero.facing = int(-_side) if kind != "back" and is_instance_valid(from) and signf(from.position.x - hero.position.x) == -_side else hero.facing
	hero.go("stand" if hero.on_floor else "air")


## For his picture: [tumble, round, curls, towards us]. All of it is nothing at both ends.
func turns() -> Vector4:
	if hero.st != "dodge":
		return Vector4.ZERO
	var u := clampf(float(hero.t + 1) / float(LONG[kind]), 0.0, 1.0)
	var goes := smoothstep(0.0, 1.0, u)
	if kind == "over":
		return Vector4(360.0 * goes, 0.0, 34.0 * sin(PI * u), 0.0)
	if kind == "back":
		return Vector4(-360.0 * goes, 0.0, 26.0 * sin(PI * u), 0.0)
	return Vector4(0.0, -360.0 * goes, 12.0 * sin(PI * u), 0.22 * sin(PI * u))
