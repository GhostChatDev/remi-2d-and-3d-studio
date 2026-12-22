class_name ActStep
extends RefCounted
## The shared clock of the action kit. A hard hit stops everyone for a few steps; nobody owns the stop.
## Every actor starts its _physics_process with:  if not ActStep.running(): return
## A freeze asked for in step F stops steps F+1 .. F+n, so the order of the nodes never matters.

const FREEZE_MAX: int = 30     # steps; one hit can never stop the game for longer

static var _from: int = -1     # physics step in which the freeze was asked for
static var _until: int = -1    # last frozen physics step
static var _slow_until: int = -1
static var _slow_rate: int = 1


## Stops every actor for `steps` steps, from the next step on. Two hits in one step do not add up: the longer one counts.
static func freeze(steps: int) -> void:
	var now := Engine.get_physics_frames()
	if steps <= 0:
		return
	if now > _until:
		_from = now
	_until = maxi(_until, now + mini(steps, FREEZE_MAX))


## Slow motion: for `steps` steps only every `rate`-th step runs. For the last hit on a boss.
static func slow(steps: int, rate: int = 3) -> void:
	_slow_until = Engine.get_physics_frames() + steps
	_slow_rate = maxi(rate, 1)


static func running() -> bool:
	var now := Engine.get_physics_frames()
	if now > _from and now <= _until:
		return false
	return now > _slow_until or now % _slow_rate == 0


## Frozen steps still to come.
static func left() -> int:
	return maxi(_until - Engine.get_physics_frames(), 0)


static func reset() -> void:
	_from = -1
	_until = -1
	_slow_until = -1
