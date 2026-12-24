class_name WarData
extends RefCounted
## All numbers of the fight in one place. Steps are 1/60 s, lengths metres, speeds metres per second, angles degrees.
##
## An attack: clip; startup, active, recovery (steps); damage; poise (how hard it pushes a balance over); reach (from the middle of the body
## to the skin of the other); arc (whole angle in front); step (how far the body goes with it); freeze (steps the world stands still on a hit);
## shake; cost (stamina); next (from this step of the recovery the next blow or a roll may start); knock (speed given to the one hit)

const HERO: Dictionary = {
	"hp": 100, "shard_hp": 15, "stamina": 100.0, "stamina_back": 1.25, "stamina_wait": 40,
	"run": 6.2, "sprint": 8.4, "walk": 2.4, "carry": 4.0, "speed_up": 0.9, "slow_down": 1.1, "turn": 15.0,
	"jump": 7.6, "gravity": 21.5, "gravity_down": 29.0, "fall_most": 19.0, "jump_cut": 0.45, "coyote": 7, "buffer": 10, "air_turn": 0.32,
	"glide_sink": 1.7, "glide_speed": 7.4, "wind_up": 6.5,
	"climb_low": 0.7, "climb_high": 2.2, "climb_steps": 24,
	"roll_steps": 28, "roll_speed": 9.6, "roll_safe": Vector2i(2, 15), "roll_cancel": 20, "roll_cost": 20.0,
	"parry_from": 3, "parry_to": 13, "parry_steps": 27, "parry_cost": 8.0,
	"drink_steps": 54, "drink_at": 30, "drink_hp": 50, "flasks": 3,
	"hurt_steps": 18, "safe_after": 26,
	"help_reach": 4.2, "help_arc": 80.0,
}

const HERO_ATTACKS: Dictionary = {
	"light_1": {"clip": "sword_1", "startup": 9, "active": 3, "recovery": 18, "damage": 12, "poise": 12, "reach": 1.75, "arc": 130.0, "step": 1.1, "freeze": 4, "shake": 0.10, "cost": 11.0, "next": 4, "knock": 2.6, "then": "light_2"},
	"light_2": {"clip": "sword_2", "startup": 8, "active": 3, "recovery": 18, "damage": 12, "poise": 12, "reach": 1.80, "arc": 160.0, "step": 1.1, "freeze": 4, "shake": 0.10, "cost": 11.0, "next": 5, "knock": 2.6, "then": "light_3"},
	"light_3": {"clip": "sword_up", "startup": 12, "active": 4, "recovery": 24, "damage": 20, "poise": 26, "reach": 1.95, "arc": 110.0, "step": 1.7, "freeze": 7, "shake": 0.22, "cost": 14.0, "next": 11, "knock": 6.0, "then": "light_1"},
	"heavy": {"clip": "sword_3", "startup": 22, "active": 4, "recovery": 28, "damage": 34, "poise": 44, "reach": 2.10, "arc": 85.0, "step": 1.5, "freeze": 9, "shake": 0.35, "cost": 24.0, "next": 14, "knock": 7.0, "heavy": true, "then": "light_1"},
	"run": {"clip": "sword_up", "startup": 10, "active": 5, "recovery": 24, "damage": 22, "poise": 28, "reach": 2.0, "arc": 120.0, "step": 3.0, "freeze": 7, "shake": 0.22, "cost": 16.0, "next": 10, "knock": 6.5, "then": "light_2"},
	"air": {"clip": "sword_air", "startup": 7, "active": 6, "recovery": 14, "damage": 18, "poise": 24, "reach": 1.9, "arc": 150.0, "step": 0.0, "freeze": 6, "shake": 0.2, "cost": 12.0, "next": 6, "knock": 4.0, "then": "light_1"},
}

const PARRY_OPEN: int = 92           ## steps a parried foe stands open
const OPEN_FACTOR: float = 2.2       ## damage into an opening
const TOKENS: int = 2                ## foes that may attack at the same time
const TOKEN_GAP: int = 34            ## steps between two attack starts

## warn = the startup of a foe's attack. `from`, `to` = the distance (middle to middle) at which it is chosen. `lock` = last steps of the warning without turning.
const FOES: Dictionary = {
	"drowned": {"name": "Drowned Hand", "hp": 58, "poise": 14, "radius": 0.36, "walk": 1.5, "run": 3.5, "ring": 3.4, "sight": 11.0, "turn": 5.0, "arms": "hook", "rest": Vector2i(28, 70), "attacks": [
		{"clip": "sword_3", "startup": 38, "active": 4, "recovery": 34, "damage": 20, "reach": 1.85, "arc": 70.0, "step": 1.3, "from": 0.0, "to": 2.9, "lock": 9, "freeze": 6, "shake": 0.3, "knock": 6.0, "odds": 3},
		{"clip": "sword_1", "startup": 30, "active": 3, "recovery": 12, "damage": 13, "reach": 1.75, "arc": 120.0, "step": 0.9, "from": 0.0, "to": 2.4, "lock": 6, "freeze": 4, "shake": 0.2, "knock": 4.0, "odds": 2,
			"more": {"clip": "sword_2", "startup": 18, "active": 3, "recovery": 34, "damage": 13, "reach": 1.8, "arc": 140.0, "step": 0.9, "lock": 6, "freeze": 4, "shake": 0.2, "knock": 5.0}}]},
	"reaver": {"name": "Tide Reaver", "hp": 54, "poise": 22, "radius": 0.34, "walk": 2.3, "run": 5.4, "ring": 4.6, "sight": 13.0, "turn": 8.0, "arms": "sword", "rest": Vector2i(26, 60), "back": 0.5, "attacks": [
		{"clip": "sword_up", "startup": 27, "active": 4, "recovery": 26, "damage": 15, "reach": 1.8, "arc": 90.0, "step": 3.4, "from": 2.6, "to": 5.4, "lock": 8, "freeze": 5, "shake": 0.2, "knock": 5.0, "odds": 3},
		{"clip": "sword_1", "startup": 22, "active": 3, "recovery": 8, "damage": 11, "reach": 1.75, "arc": 120.0, "step": 1.0, "from": 0.0, "to": 2.6, "lock": 6, "freeze": 4, "shake": 0.15, "knock": 3.0, "odds": 3,
			"more": {"clip": "sword_2", "startup": 14, "active": 3, "recovery": 8, "damage": 11, "reach": 1.8, "arc": 140.0, "step": 1.0, "lock": 5, "freeze": 4, "shake": 0.15, "knock": 3.0,
				"more": {"clip": "sword_3", "startup": 26, "active": 4, "recovery": 34, "damage": 18, "reach": 1.9, "arc": 70.0, "step": 1.4, "lock": 9, "freeze": 6, "shake": 0.25, "knock": 6.0}}}]},
	"bulwark": {"name": "Gate Bulwark", "hp": 72, "poise": 40, "radius": 0.44, "walk": 1.3, "run": 2.8, "ring": 3.0, "sight": 10.0, "turn": 4.0, "arms": "spear", "shield": 110.0, "rest": Vector2i(45, 90), "attacks": [
		{"clip": "shoulder", "startup": 32, "active": 5, "recovery": 30, "damage": 16, "reach": 1.5, "arc": 90.0, "step": 2.4, "from": 0.0, "to": 3.6, "lock": 8, "freeze": 7, "shake": 0.35, "knock": 9.0, "odds": 2},
		{"clip": "sword_2", "startup": 36, "active": 4, "recovery": 40, "damage": 22, "reach": 2.3, "arc": 150.0, "step": 0.8, "from": 0.0, "to": 3.4, "lock": 8, "freeze": 6, "shake": 0.3, "knock": 6.0, "odds": 3}]},
	"witch": {"name": "Lamp Caller", "hp": 40, "poise": 8, "radius": 0.34, "walk": 1.8, "run": 4.0, "ring": 9.0, "sight": 17.0, "turn": 7.0, "arms": "lamp", "rest": Vector2i(80, 130), "shy": 5.0, "attacks": [
		{"clip": "projectile", "startup": 44, "active": 4, "recovery": 40, "damage": 16, "reach": 0.0, "arc": 0.0, "step": 0.0, "from": 4.0, "to": 17.0, "lock": 4, "freeze": 4, "shake": 0.2, "knock": 5.0, "odds": 4, "bolt": 1},
		{"clip": "sword_up", "startup": 50, "active": 4, "recovery": 48, "damage": 13, "reach": 0.0, "arc": 0.0, "step": 0.0, "from": 4.0, "to": 13.0, "lock": 4, "freeze": 4, "shake": 0.2, "knock": 5.0, "odds": 2, "bolt": 3},
		{"clip": "palm", "startup": 26, "active": 4, "recovery": 34, "damage": 8, "reach": 1.9, "arc": 160.0, "step": 0.3, "from": 0.0, "to": 2.6, "lock": 6, "freeze": 6, "shake": 0.3, "knock": 11.0, "odds": 5}]},
	"tolman": {"name": "Quarry Tolman", "hp": 190, "poise": 95, "radius": 0.62, "walk": 1.4, "run": 3.0, "ring": 3.2, "sight": 12.0, "turn": 3.2, "arms": "hammer", "size": 1.42, "steady": true, "rest": Vector2i(40, 80), "attacks": [
		{"clip": "sword_3", "startup": 54, "active": 5, "recovery": 52, "damage": 34, "reach": 2.7, "arc": 70.0, "step": 1.5, "from": 0.0, "to": 4.4, "lock": 14, "freeze": 9, "shake": 0.6, "knock": 9.0, "odds": 3, "ring": 5.0, "down": true},
		{"clip": "sword_2", "startup": 42, "active": 5, "recovery": 44, "damage": 26, "reach": 2.8, "arc": 210.0, "step": 0.8, "from": 0.0, "to": 3.6, "lock": 9, "freeze": 8, "shake": 0.45, "knock": 9.0, "odds": 2, "down": true},
		{"clip": "shoulder", "startup": 40, "active": 14, "recovery": 46, "damage": 24, "reach": 1.7, "arc": 100.0, "step": 7.0, "from": 4.4, "to": 9.0, "lock": 10, "freeze": 8, "shake": 0.5, "knock": 10.0, "odds": 3, "down": true}]},
}

## The old warden. `phases`: from which share of health on, how fast (share of all warnings and rests), which attacks.
const BOSS: Dictionary = {"name": "Aldric, the Last Warden", "hp": 900, "poise": 150, "radius": 0.46, "walk": 2.2, "run": 5.2, "ring": 3.6, "sight": 40.0, "turn": 7.0, "arms": "greatsword", "size": 1.18, "steady": true, "rest": Vector2i(34, 64),
	"phases": [
		{"from": 1.0, "pace": 1.0, "use": ["cut", "thrust", "slam"]},
		{"from": 0.66, "pace": 0.92, "use": ["cut", "thrust", "slam", "wave", "leap"]},
		{"from": 0.33, "pace": 0.82, "use": ["long_cut", "thrust", "wave", "leap", "storm", "vanish"]}],
	"attacks": {
		"cut": {"clip": "sword_1", "startup": 32, "active": 4, "recovery": 8, "damage": 20, "reach": 2.3, "arc": 130.0, "step": 1.3, "from": 0.0, "to": 3.4, "lock": 7, "freeze": 6, "shake": 0.3, "knock": 5.0, "odds": 4,
			"more": {"clip": "sword_2", "startup": 20, "active": 4, "recovery": 44, "damage": 20, "reach": 2.4, "arc": 170.0, "step": 1.3, "lock": 6, "freeze": 6, "shake": 0.3, "knock": 6.0}},
		"long_cut": {"clip": "sword_1", "startup": 30, "active": 4, "recovery": 6, "damage": 18, "reach": 2.3, "arc": 130.0, "step": 1.4, "from": 0.0, "to": 3.8, "lock": 6, "freeze": 6, "shake": 0.3, "knock": 4.0, "odds": 4,
			"more": {"clip": "sword_2", "startup": 18, "active": 4, "recovery": 8, "damage": 18, "reach": 2.4, "arc": 170.0, "step": 1.4, "lock": 6, "freeze": 6, "shake": 0.3, "knock": 4.0,
				"more": {"clip": "sword_3", "startup": 34, "active": 5, "recovery": 52, "damage": 30, "reach": 2.6, "arc": 70.0, "step": 1.8, "lock": 11, "freeze": 9, "shake": 0.5, "knock": 8.0, "ring": 4.2, "down": true}}},
		"thrust": {"clip": "sword_up", "startup": 34, "active": 7, "recovery": 40, "damage": 24, "reach": 2.2, "arc": 60.0, "step": 6.0, "from": 3.4, "to": 9.0, "lock": 9, "freeze": 7, "shake": 0.35, "knock": 8.0, "odds": 4},
		"slam": {"clip": "sword_3", "startup": 48, "active": 5, "recovery": 50, "damage": 32, "reach": 2.6, "arc": 80.0, "step": 1.6, "from": 0.0, "to": 4.2, "lock": 12, "freeze": 9, "shake": 0.6, "knock": 9.0, "odds": 2, "ring": 4.6, "down": true},
		"wave": {"clip": "sword_3", "startup": 46, "active": 4, "recovery": 42, "damage": 22, "reach": 2.2, "arc": 80.0, "step": 0.5, "from": 4.0, "to": 30.0, "lock": 8, "freeze": 6, "shake": 0.4, "knock": 7.0, "odds": 4, "wave": 3},
		"leap": {"clip": "sword_air", "startup": 40, "active": 6, "recovery": 48, "damage": 34, "reach": 2.4, "arc": 360.0, "step": 0.0, "from": 5.0, "to": 30.0, "lock": 8, "freeze": 9, "shake": 0.7, "knock": 9.0, "odds": 3, "leap": 9.0, "ring": 5.0, "down": true},
		"storm": {"clip": "super_pose", "startup": 60, "active": 6, "recovery": 44, "damage": 0, "reach": 0.0, "arc": 0.0, "step": 0.0, "from": 0.0, "to": 40.0, "lock": 4, "freeze": 0, "shake": 0.3, "knock": 0.0, "odds": 2, "bolts": 6},
		"vanish": {"clip": "sword_1", "startup": 46, "active": 4, "recovery": 40, "damage": 26, "reach": 2.4, "arc": 150.0, "step": 1.2, "from": 3.0, "to": 40.0, "lock": 7, "freeze": 7, "shake": 0.4, "knock": 7.0, "odds": 3, "behind": true}}}


## Mistakes in the numbers, in plain words. Empty = all well.
static func problems() -> Array[String]:
	var out: Array[String] = []
	var all: Array = []
	for id: String in HERO_ATTACKS:
		all.append([id, HERO_ATTACKS[id]])
	for kind: String in FOES:
		for a: Dictionary in FOES[kind].attacks:
			_chain(kind, a, all)
			if a.startup < 22:
				out.append("%s: %s warns only %d steps" % [kind, a.clip, a.startup])
	for id: String in BOSS.attacks:
		_chain("boss " + id, BOSS.attacks[id], all)
	for p: Dictionary in BOSS.phases:
		for id: String in p.use:
			if not BOSS.attacks.has(id):
				out.append("boss: no attack '%s'" % id)
	for pair: Array in all:
		var a: Dictionary = pair[1]
		if not RigClips.has(a.clip) and not WarClips.ALL.has(a.clip):
			out.append("%s: no clip '%s'" % [pair[0], a.clip])
		for k: String in ["startup", "active", "recovery"]:
			if int(a.get(k, 0)) < 1:
				out.append("%s: %s has no %s" % [pair[0], a.clip, k])
		if a.has("then") and not HERO_ATTACKS.has(a.then):
			out.append("%s: goes on to '%s', which is missing" % [pair[0], a.then])
	return out


static func _chain(who: String, a: Dictionary, all: Array) -> void:
	all.append([who, a])
	if a.has("more"):
		_chain(who, a.more, all)


static func steps_of(a: Dictionary) -> int:
	return int(a.startup) + int(a.active) + int(a.recovery)
