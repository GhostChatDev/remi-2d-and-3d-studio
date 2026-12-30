class_name TduHand
extends RefCounted
## Your thumbs -> the buttons of the rules. Six buttons do it all:
##   JUMP (again in the air: higher)   CUT   HEAVY   GUARD (tapped just before a blow: deflect)   DODGE   SKILL
## DODGE lets a blow pass; is none coming, it is a dash: ahead with the stick, else back.
## SKILL alone: the shot. With the stick ahead: the rush. With down: the rising one. Is the bar full: the great one. CUT and HEAVY together: the throw.

var _row: Array[int] = []              # what a dodge still presses
var _was: int = 0
var _kept: int = 0                     # pressed while a blow held the time: it must not be lost
var _heard: int = 0


## Every step, also those in which the rules stand still.
func hears(held: int) -> void:
	_kept |= held & ~_heard
	_heard = held


func press(held: int, sim: TduFight, who: int) -> int:
	hears(held)
	var again := _kept & _was                      # let go and pressed anew while nobody looked: first one step up, then down
	held = (held | _kept) & ~again
	_kept = again
	var fresh := held & ~_was
	_was = held
	var me := sim.fighters[who]
	var foe := sim.fighters[1 - who]
	var on := FightInput.RIGHT if foe.x >= me.x else FightInput.LEFT
	var back := FightInput.LEFT + FightInput.RIGHT - on
	var out := 0
	for one: Array in [[ActInput.LEFT, FightInput.LEFT], [ActInput.RIGHT, FightInput.RIGHT], [ActInput.DOWN, FightInput.DOWN], [ActInput.UP, FightInput.UP], [ActInput.JUMP, FightInput.UP], [ActInput.ATTACK, FightInput.LP],
			[ActInput.SHOOT, FightInput.RP], [ActInput.SPECIAL, TduFight.GUARD]]:
		if held & one[0]:
			out |= one[1]
	if held & ActInput.ATTACK and held & ActInput.SHOOT:
		out = out & ~(FightInput.LP | FightInput.RP) | FightInput.RK
	if held & ActInput.AIM:
		var bare := not held & (ActInput.LEFT | ActInput.RIGHT | ActInput.DOWN)
		out |= FightInput.AUX2 if bare and me.meter >= sim.rules.meter_max else FightInput.LK
	if fresh & ActInput.DASH:
		if comes(sim, who):
			_row = [back, back, 0]
		else:
			var way := on if out & on else back
			_row = [0, way, 0, way, way]
	if not _row.is_empty():
		return _row.pop_front()
	return out


## Is a blow under way that would reach him?
static func comes(sim: TduFight, who: int) -> bool:
	var foe := sim.fighters[1 - who]
	return foe.state == FightBody.State.ATTACK and foe.t < foe.move().startup + foe.move().active and sim.gap <= foe.move().reach(sim.rules.hurt_radius) + int(TduBook.POSTURE.sway_near)
