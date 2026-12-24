class_name CasThrow
extends RefCounted
## What flies out of the hero's hand, and what it does on its way: plates come back, oil burns on the floor, thorns run.

const PUDDLE_STEPS: int = 150
const THORNS: int = 6
const THORN_GAP: float = 17.0          # px
const NOTE_WIDE: int = 132             # px across when the frost bell has rung out

var hero: CasHero
var kept: Array[Dictionary] = []       # shots that need care in every step: {"s": shot, "id", "t"}
var rows: Array[Dictionary] = []       # thorns still to come
var caught: Callable = Callable()      # func(id): the plate is back in the hand


func _init(of: CasHero) -> void:
	hero = of


## The hand opens. `harm` is the damage before anything is added.
func go(id: String, harm: int) -> void:
	var shots := ActShots.current
	var hand := hero.position + Vector2(hero.facing * 10, -26 if hero.st != "crouch" else -14)
	var c := CasArms.colour(id)
	var rest := {"damage": harm, "weight": "mid", "freeze": 2, "colour": c, "clip": id, "owner": hero, "stun": 14}
	match id:
		"taper":
			shots.fire(ActBox.HERO, hand, Vector2(hero.facing * 5.2, 0), rest.merged({"size": 5, "life": 60}))
		"oil":
			if shots.fire(ActBox.HERO, hand, Vector2(hero.facing * 1.9 + hero.vel.x * 0.4, -2.2), rest.merged({"size": 7, "pull": 0.16, "life": 120})):
				_keep(id)
		"halo":
			if shots.fire(ActBox.HERO, hand, Vector2(hero.facing * 4.6, 0), rest.merged({"size": 15, "life": 150, "pierce": true, "through": true})):
				_keep(id)
		"moths":
			for i in 3:
				shots.fire(ActBox.HERO, hand, Vector2(hero.facing * (1.2 + 0.4 * i), -1.6 + 0.7 * i), rest.merged({"size": 6, "life": 170, "turn": 5.5, "through": true}))
		"bell":
			rest.clip = "note"                    # the clip is also the name of the hit, and the modes freeze by that name
			if shots.fire(ActBox.HERO, hero.middle(), Vector2.ZERO, rest.merged({"size": 10, "life": 26, "pierce": true, "through": true, "knock": 0.0})):
				_keep("note")
		"thorn":
			rows.append({"x": hero.position.x, "y": hero.position.y, "dir": hero.facing, "n": 0, "t": 0, "data": rest})


func _keep(id: String) -> void:
	kept.append({"s": ActShots.current.list[-1], "id": id, "t": 0})


func step() -> void:
	for k: Dictionary in kept.duplicate():
		k.t += 1
		var s: Dictionary = k.s
		match k.id:
			"halo": _back_home(k, s)
			"oil":
				if s.life <= 0:
					_burn(s)
			"note":
				s.size = mini(10 + k.t * 6, NOTE_WIDE)
				s.at = hero.middle()
			"fire":
				if k.t % 22 == 0:
					s.done = {}
	kept = kept.filter(func(k: Dictionary) -> bool: return k.s.life > 0)
	for r in rows:
		if r.t % 3 == 0:
			r.n += 1
			var x: float = r.x + r.dir * (6.0 + r.n * THORN_GAP)
			var foot := _floor(Vector2(x, r.y - 4), 12)
			if foot < 0.0 or ActWorld.solid(Rect2i(int(x) - 3, int(foot) - 10, 6, 8)):
				r.n = THORNS
			else:
				ActShots.current.fire(ActBox.HERO, Vector2(x, foot - 8), Vector2.ZERO, r.data.merged({"size": 16, "life": 18, "pierce": true, "through": true, "launch": 2.4}))
				ActJuice.dust(Vector2(x, foot), r.dir)
		r.t += 1
	rows = rows.filter(func(r: Dictionary) -> bool: return r.n < THORNS)


func _back_home(k: Dictionary, s: Dictionary) -> void:
	var goal := hero.middle()
	if k.t < 26:
		s.v *= 0.935
	else:
		if k.t == 26:
			s.done = {}
		s.v = s.v.lerp(s.at.direction_to(goal) * 5.0, 0.12)
		if s.at.distance_to(goal) < 14.0:
			s.life = 0
			if caught.is_valid():
				caught.call("halo")


func _burn(s: Dictionary) -> void:
	var foot := _floor(s.at - Vector2(0, 6), 40)
	SndBox.play("blast", s.at, 0.1)
	ActJuice.burst(s.at, 10, Color("#ff9a3a"))
	ActJuice.shake(0.2)
	if foot < 0.0:
		return
	if ActShots.current.fire(ActBox.HERO, Vector2(s.at.x, foot - 13), Vector2.ZERO, {"damage": s.damage, "colour": s.colour, "clip": "fire", "owner": hero, "size": 26, "life": PUDDLE_STEPS, "pierce": true, "through": true, "knock": 0.2, "stun": 6, "freeze": 0}):
		_keep("fire")


## The first floor under a point, at most `far` px below; -1: none.
static func _floor(at: Vector2, far: int) -> float:
	for d in far:
		var y := int(at.y) + d
		if ActWorld.solid(Rect2i(int(at.x) - 1, y, 2, 1)) or ActWorld.one_way(y, int(at.x) - 1, int(at.x) + 1):
			return y
	return -1.0
