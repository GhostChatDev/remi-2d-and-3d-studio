class_name FightChoice
extends RefCounted
## Which move fits this moment, read out of the data of a character. Only functions; used by the computer fighter.

const K := FightMove.Kind
const L := FightMove.Level


## A move that beats someone in the air: unhittable or tall.
static func riser(me: FightBody) -> FightMove:
	var best: FightMove = null
	for m in me.data.moves:
		if m.buttons != 0 and m.from & FightMove.From.STAND and m.high_y >= 1650 and m.meter_cost == 0 and m.motion & 192 == 0 and m.level != L.HIGH:
			if best == null or m.startup < best.startup:
				best = m
	return best


## Is there a combo in the data that begins with this move and costs nothing?
static func opens(me: FightBody, m: FightMove) -> bool:
	return me.data.combos.any(func(combo: Dictionary) -> bool: return not combo.has("cost") and combo.start.has(m.id))


## The hardest answer that is fast enough and reaches.
static func punish(sim: FightSim, me: FightBody, steps: int, gap: int) -> FightMove:
	var best: FightMove = null
	var worth: int = 0
	for m in me.data.moves:
		if m.buttons == 0 or not m.from & (FightMove.From.STAND | FightMove.From.CROUCH) or m.startup > steps or m.level == L.THROW or m.motion & 192 != 0 or m.meter_cost > me.meter:
			continue
		if m.kind == K.SNUFF or m.kind == K.LANTERN or m.reach(sim.rules.hurt_radius) < gap + 60 or m.shot_speed > 0:
			continue
		var value: int = m.damage * (3 if m.launches() else 2)
		if value > worth:
			worth = value
			best = m
	return best


## Picks a move for this distance out of the data. Low levels take anything, high levels weigh risk and reward.
static func attack(sim: FightSim, me: FightBody, gap: int, foe_low: bool, smart: bool, dice: Callable) -> FightMove:
	var pick: FightMove = null
	var sum: int = 0
	for m in me.data.moves:
		if m.buttons == 0 or not m.from & (FightMove.From.STAND | FightMove.From.CROUCH) or m.meter_cost > me.meter or m.shot_speed > 0 and gap < 1500:
			continue
		if m.kind == K.LANTERN and me.glow_used != 0 or m.kind == K.SNUFF and me.glow == 0 or m.motion & 192 != 0 and me.dir > 3:
			continue
		var weight: int = 10
		if m.kind == K.SNUFF:
			weight = 60 if me.marks >= 2 else 0
		elif m.kind == K.LANTERN:
			weight = 25
		if smart:
			var reach: int = m.reach(sim.rules.hurt_radius)
			if reach < gap + 40 or m.startup > 24:
				continue
			weight += clampi(m.adv_block + 8, -8, 10) * 2
			if m.level == L.LOW and not foe_low:
				weight += 14
			if m.level == L.THROW:
				weight += 12
			if m.level == L.HIGH and foe_low:
				weight = 1
			if me.data.kind == "classic_2d" and opens(me, m):
				weight += 25
			if m.safe_to > 0 or m.adv_block < -14:
				weight = 2
			if m.kind == K.SUPER:
				weight = 3
		weight = maxi(weight, 0)
		sum += weight
		if weight > 0 and dice.call(sum) < weight:
			pick = m
	return pick
