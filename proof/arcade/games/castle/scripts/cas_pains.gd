class_name CasPains
extends RefCounted
## What a foe suffers after the blow: it burns, bleeds, or stands frozen. One for each foe, stepped by the game.

const BURN_STEPS: int = 180
const BLEED_STEPS: int = 240
const BLEED_MOST: int = 5
const FROZEN_STEPS: int = 90
const CHILL_FULL: int = 3            # hits until it freezes
const TICK: int = 30                 # steps between two losses

var foe: ActFoe
var burn: int = 0
var burn_power: float = 0.0          # damage each second
var bleed: int = 0
var cuts: int = 0
var cut_power: float = 0.0
var chill: int = 0
var frozen: int = 0
var lost: float = 0.0                # parts of a point that wait
var steps: int = 0


func _init(of: ActFoe) -> void:
	foe = of


func state(dir: int) -> Dictionary:
	return {"burn": burn > 0, "bleed": bleed > 0, "frozen": frozen > 0, "behind": dir == foe.facing and foe.st not in ["dizzy", "stun"], "whole": foe.hp >= int(foe.data.hp)}


## `hurts`: the damage of the blow that brought it.
func put(what: String, hurts: float) -> void:
	match what:
		"burn":
			burn = BURN_STEPS
			burn_power = maxf(burn_power, hurts * 0.5)
		"bleed":
			bleed = BLEED_STEPS
			cuts = mini(cuts + 1, BLEED_MOST)
			cut_power = maxf(cut_power, hurts * 0.2)
		"chill":
			chill += 1
			if chill >= CHILL_FULL:
				freeze()


func freeze() -> void:
	chill = 0
	frozen = FROZEN_STEPS / (3 if foe is ActBoss else 1)
	ActJuice.burst(foe.middle(), 10, Color("#c0f0ff"))


## Damage each second that runs on by itself.
func rate() -> float:
	return (burn_power if burn > 0 else 0.0) + (cut_power * cuts if bleed > 0 else 0.0)


## One step. True when it dies of it.
func step() -> bool:
	steps += 1
	burn = maxi(burn - 1, 0)
	bleed = maxi(bleed - 1, 0)
	frozen = maxi(frozen - 1, 0)
	if burn == 0:
		burn_power = 0.0
	if bleed == 0:
		cuts = 0
		cut_power = 0.0
	foe.set_physics_process(frozen == 0)
	var view := foe.get_meta("view", null) as CasFoeView
	if view != null:
		view.tint = Color(0.55, 0.85, 1.25) if frozen > 0 else (Color(1.25, 0.8, 0.6) if burn > 0 and steps / 6 % 2 else Color.WHITE)
	lost += rate() / 60.0
	if burn > 0 and steps % 7 == 0:
		ActJuice.burst(foe.middle() + Vector2(sin(steps) * foe.size.x * 0.4, 0), 1, Color("#ffa040"))
	if bleed > 0 and steps % 14 == 0:
		ActJuice.burst(foe.middle(), 1, Color("#d83048"))
	if steps % TICK == 0 and lost >= 1.0 and foe.st not in ["change", "dead"]:
		var n := int(lost)
		lost -= n
		foe.hp -= n
		ActJuice.number(foe.position - Vector2(6, foe.size.y + 4), str(n), Color("#ffb060") if burn > 0 else Color("#ff6a80"))
		if foe.hp <= 0:
			foe.set_physics_process(true)
			foe._die(-foe.facing)
			return true
	return false
