class_name DuelBot
extends RefCounted
## Fights with the buttons of a player and with eyes like his: he sees the rival as he was LATE steps ago. Goes near, guards when a blow comes, answers
## when it is over, throws whoever only guards.
##   bot = DuelBot.new(ring)      keep it in a variable of the script
##   ring.hero.control = bot.think

const LATE: int = 14                   # steps until he has understood what he sees
const GUARDS: float = 0.6              # so often he thinks of guarding when a blow comes
const NEAR: int = 1650                 # mm between the two at which a cut reaches

var ring: GameRing
var steps: int = 0
var _seen: Array[Dictionary] = []
var _plan: Array[int] = []             # buttons of the next steps
var _came: bool = false                # a blow is on its way
var _awake: bool = false               # and he thought of guarding
var _dice := RandomNumberGenerator.new()


func _init(of: GameRing, number: int = 1) -> void:
	ring = of
	_dice.seed = number


func think() -> int:
	steps += 1
	var sim := ring.sim
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	_seen.append({"attacks": foe.state == FightBody.State.ATTACK, "low": foe.state == FightBody.State.ATTACK and foe.move().level == FightMove.Level.LOW, "guards": foe.state == FightBody.State.BLOCK,
		"gap": sim.gap, "down": foe.state in [FightBody.State.DOWN, FightBody.State.GETUP], "wave": sim.shots.any(func(s: FightShot) -> bool: return s.who == 1), "air": foe.y > 0})
	var saw: Dictionary = _seen.pop_front() if _seen.size() > LATE else _seen[0]
	if not _plan.is_empty():
		return _plan.pop_front()
	var on := ActInput.RIGHT if me.looks_right else ActInput.LEFT
	var back := ActInput.LEFT + ActInput.RIGHT - on
	var comes: bool = (saw.attacks and saw.gap < NEAR + 700) or saw.wave
	if comes and not _came:
		_awake = _dice.randf() < GUARDS
	_came = comes
	if comes and _awake:
		return back | (ActInput.DOWN if saw.low else 0)
	if saw.down:
		return on if sim.gap > NEAR + 300 else 0
	if sim.gap > NEAR:
		return on
	if saw.guards and _dice.randf() < 0.4:                 # he only guards: a few steps nearer, and he flies
		_plan = []
		for i in clampi((sim.gap - 760) / me.data.walk_f, 0, 40):
			_plan.append(on)
		_plan.append_array([ActInput.SPECIAL, ActInput.SPECIAL] as Array[int])
		_wait(24)
		return on
	match _dice.randi() % 5:
		0, 1: return _press(ActInput.ATTACK, 5) | _then(ActInput.DASH, 20)
		2: return _press(ActInput.DASH, 24)
		3: return _press(ActInput.DOWN | ActInput.ATTACK, 14)
	return _press(back, 16)


## Two steps the button, then so many without one.
func _press(what: int, wait: int) -> int:
	_plan = [what]
	_wait(wait)
	return what


func _then(what: int, wait: int) -> int:
	_plan.append(what)
	_plan.append(what)
	_wait(wait)
	return 0


func _wait(n: int) -> void:
	for i in n:
		_plan.append(0)
