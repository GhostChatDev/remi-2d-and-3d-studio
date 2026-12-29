class_name CmbDuelBot
extends RefCounted
## Players made of rules for a duel, to prove its numbers without a screen: the one who only strokes, the one who only blocks, the one who presses wildly, and the
## one who watches, repels and strokes, with the delay and the mistakes of a person.
##   var bot := CmbDuelBot.new(scene, foe, "duel", 3);  scene.hero.control = bot.bits         "strokes", "blocks", "wild", "duel"
## It sees only what a player sees: a blow that is wound up, `sees` steps late, and presses at its contact with a hand that is `shakes` steps unsure.

const WAYS: Array[String] = ["strokes", "blocks", "duel", "wild"]
const G: int = CmbGuard.BIT
const A: int = ActInput.ATTACK

var s: CmbScene
var foe: CmbFoe
var way: String = "duel"
var sees: int = 13                     # steps from the first picture of a wind-up until he knows what it is
var aims: float = 4.5                  # steps before the contact he wants to press
var shakes: float = 2.0                # so unsure is his hand
var slips: float = 0.15                # so often he errs: too early, too late, not at all, the wrong answer
var dice := RandomNumberGenerator.new()
var _now: int = 0
var _left: int = 0                     # steps the button stays down
var _plan: Dictionary = {}             # for the blow that comes
var _of: Dictionary = {}               # the blow this plan is for
var _strike: int = 0                   # steps until the next stroke
var _in_row: int = 0


func _init(of: CmbScene, against: CmbFoe, how: String, of_seed: int = 1) -> void:
	s = of
	foe = against
	way = how
	dice.seed = of_seed * 7919 + how.hash() % 1000


func bits() -> int:
	if s.hero.st == "dead" or not is_instance_valid(foe) or foe.st == "dead":
		return 0
	if not ActStep.running():
		return _now if way != "wild" else _wild()
	match way:
		"strokes": _now = _to(0.95) | _taps(7)
		"blocks": _now = G | (_side() if s.hero.facing != _sign() and s.hero.t % 12 < 2 else 0)
		"wild": return _wild()
		_: return _duels()
	return _now


func _sign() -> int:
	return 1 if foe.position.x > s.hero.position.x else -1


func _side(towards: bool = true) -> int:
	return ActInput.RIGHT if (_sign() > 0) == towards else ActInput.LEFT


func _far() -> float:
	return absf(foe.position.x - s.hero.position.x) / s.tall


func _to(near: float) -> int:
	return _side() if _far() > near else 0


func _taps(every: int) -> int:
	_strike += 1
	return A if _strike % every < 2 and _far() < 1.5 else 0


## Six to eight presses a second of whatever is under his fingers.
func _wild() -> int:
	_left -= 1
	if _left > 0:
		return _now
	_left = dice.randi_range(3, 5)
	if _now & (A | G | ActInput.JUMP | ActInput.DASH):
		_now &= ActInput.LEFT | ActInput.RIGHT
		return _now
	var one := dice.randf()
	_now = A if one < 0.5 else G if one < 0.82 else ActInput.JUMP if one < 0.9 else ActInput.DASH
	var walk := dice.randf()
	_now |= _side() if walk < 0.4 or _far() > 1.4 else _side(false) if walk < 0.5 else 0
	return _now


# --- the one who watches ---------------------------------------------------------------------------------------------------------------------------

func _duels() -> int:
	var h := s.hero
	_left -= 1
	if _left > 0:
		return _now
	_now = 0
	_strike = maxi(_strike - 1, 0)
	var comes := foe.duel.coming()
	if comes.is_empty():
		_of = {}
	elif int(comes.seen) >= _delay(comes) or not _of.is_empty() and _of == comes.blow:
		if _of != comes.blow:
			_of = comes.blow
			_plan = _thinks(comes)
		return _acts(comes)
	if foe.is_open():
		return _press(A, 2) if _far() < 1.4 and _strike == 0 else _side()
	if h.st in ["hurt", "guard_break", "beetle", "thrown", "final_stroke"]:
		return 0
	return _presses_on()


## In a row he goes with the rhythm: there he knows sooner what comes.
func _delay(comes: Dictionary) -> int:
	return sees if int(comes.blow.i) == 0 else 5


func _thinks(comes: Dictionary) -> Dictionary:
	var plan := {"at": aims + dice.randfn(0.0, shakes), "does": comes.danger if comes.danger != "" else "repel"}
	if dice.randf() < slips:
		match dice.randi() % 3:
			0: plan.does = "nothing"
			1: plan.at = -3.0
			_:
				plan.at = 16.0 + dice.randf() * 6.0
				if comes.danger != "":
					plan.does = "repel"
	return plan


func _acts(comes: Dictionary) -> int:
	var in_: int = comes["in"]
	match _plan.does:
		"repel":
			return _press(G | (_side() if s.hero.facing != _sign() else 0), 4) if _due(in_, _plan.at) else 0
		"thrust":
			return _press(ActInput.DASH | _side(), 3) if _due(in_, _plan.at) else 0
		"sweep":
			if s.hero.on_floor:
				return _press(ActInput.JUMP, 8) if _due(in_, _plan.at + 5.0) else 0
			return _press(ActInput.JUMP, 2) if in_ < -1 or in_ < 1 and s.hero.vel.y > 0.0 else 0
		"grab":
			return _side(false) | (ActInput.DASH if _due(in_, _plan.at + 8.0) else 0)
	return 0


func _due(in_: int, at: float) -> bool:
	if in_ > at or _plan.has("pressed"):
		return false
	_plan["pressed"] = true
	return true


func _press(what: int, steps: int) -> int:
	_now = what
	_left = steps
	if what & A:
		_strike = steps + 2
	return _now


## Nothing threatens: he goes in and strokes, a few in a row, and waits a little to see what the other does.
func _presses_on() -> int:
	if _far() > 1.05:
		return _side()
	if _strike > 0:
		return 0
	if s.hero.facing != _sign():
		return _press(_side(), 2)
	_in_row += 1
	var out := _press(A, 2)
	_strike = 10 + dice.randi_range(0, 4)
	if _in_row >= 3:
		_in_row = 0
		_strike = 26 + dice.randi_range(0, 14)
	return out
