class_name GameArmory
extends RefCounted
## How each weapon fights: its row of blows, its pace, how hard it hits and the light that it leaves. The pictures of the weapons: game/arms.json.
##   chain      X, X, X: names of BLOWS below or of the blows that everybody has (cut_1 cut_2 cut_3 lift drop final)
##   slow       times the steps of winding up and coming back; 1 is the sword
##   damage     times the damage; heavy: so many weights more (freeze, shake, sparks and sound follow from the weight)
##   light      of the blade, dark to light; none: as in GameData.FEEL
##   ground     a heavy head shakes the floor when it comes down: a ring of dust
## How far it reaches comes from its drawing.

const STYLES: Dictionary = {
	"saber": {},
	"pencil": {"chain": ["cut_1", "thrust", "cut_3"], "light": ["7a2f1c", "e06a2c", "ffb454", "ffe9a8", "ffffff"]},
	"great": {"chain": ["cut_1", "sweep", "cut_3"], "slow": 1.45, "damage": 1.9, "heavy": 1, "light": ["4a2c10", "a0622a", "e0a53c", "ffe9a8", "ffffff"], "ground": true},
	"twins": {"chain": ["flick_1", "flick_2", "thrust", "flick_1", "flick_2", "cut_3"], "slow": 0.8, "damage": 0.7, "light": ["123a3c", "1f8a68", "5fd890", "c8ffd0", "ffffff"]},
	"spear": {"chain": ["thrust", "sweep", "thrust_far"], "slow": 1.0, "damage": 1.1, "light": ["12324e", "2f7f9c", "7fdce0", "e0ffff", "ffffff"]},
	"hammer": {"chain": ["cut_2", "cut_3"], "slow": 1.7, "damage": 2.4, "heavy": 1, "light": ["2a2430", "5a5262", "9a90a0", "d8d0d4", "ffffff"], "ground": true},
	"scythe": {"chain": ["sweep", "hook", "cut_3"], "slow": 1.2, "damage": 1.4, "light": ["2a1250", "6a34b0", "b478f0", "ecd0ff", "ffffff"]},
}

## Blows that only some weapons have. The words are those of MOVES in data.gd; the pictures lie in moves.gd.
const BLOWS: Array[Dictionary] = [
	{"name": "thrust", "clip": "thrust", "startup": 4, "active": 4, "recovery": 11, "box": Rect2i(6, -62, 92, 34), "weight": "mid", "damage": 3, "knock": 3.4, "stun": 24, "lunge": 5.5, "lunge_in": 3, "cuts_shots": true,
		"cancel": {"next": 10, "dash": 10, "jump": 10}, "cancel_hit": {"next": 8, "up": 7, "dash": 6, "jump": 7}},
	{"name": "thrust_far", "clip": "thrust_far", "startup": 9, "active": 6, "recovery": 18, "box": Rect2i(6, -60, 104, 36), "weight": "heavy", "damage": 5, "knock": 9.0, "launch": 3.6, "stun": 44, "lunge": 13.0, "lunge_in": 4, "cuts_shots": true,
		"cancel": {"dash": 24}, "cancel_hit": {"up": 12, "crouch": 12, "dash": 12, "jump": 13}},
	{"name": "flick_1", "clip": "flick_1", "startup": 2, "active": 3, "recovery": 8, "box": Rect2i(2, -78, 84, 62), "weight": "light", "damage": 2, "knock": 1.6, "stun": 20, "lunge": 3.6, "lunge_in": 2, "cuts_shots": true,
		"cancel": {"next": 6, "dash": 7, "jump": 7}, "cancel_hit": {"next": 5, "up": 5, "dash": 4, "jump": 5}},
	{"name": "flick_2", "clip": "flick_2", "startup": 2, "active": 3, "recovery": 8, "box": Rect2i(2, -78, 84, 66), "weight": "light", "damage": 2, "knock": 1.6, "stun": 20, "lunge": 3.6, "lunge_in": 2, "cuts_shots": true,
		"cancel": {"next": 6, "dash": 7, "jump": 7}, "cancel_hit": {"next": 5, "up": 5, "dash": 4, "jump": 5}},
	{"name": "sweep", "clip": "sweep", "startup": 5, "active": 5, "recovery": 13, "box": Rect2i(-30, -50, 128, 50), "weight": "mid", "damage": 3, "knock": 3.0, "stun": 28, "lunge": 4.0, "lunge_in": 3, "cuts_shots": true,
		"cancel": {"next": 13, "dash": 12, "jump": 12}, "cancel_hit": {"next": 10, "up": 9, "dash": 8, "jump": 9}},
	{"name": "hook", "clip": "hook_in", "startup": 6, "active": 5, "recovery": 13, "box": Rect2i(10, -84, 100, 74), "weight": "mid", "damage": 3, "knock": 0.1, "stun": 34, "cuts_shots": true,
		"cancel": {"next": 14, "dash": 13, "jump": 13}, "cancel_hit": {"next": 11, "up": 10, "dash": 9, "jump": 10}},
]
const PULLS: float = 7.0               # px a step towards him: whoever the scythe hooks
const SWORD: float = 45.0              # px: the boxes of the preset are made for a blade of this length


static func style(weapon: String) -> Dictionary:
	return STYLES.get(weapon, {})


## Makes the numbers of the sword those of this weapon.
static func fit(f: ActFeel, weapon: String) -> void:
	if f.has_meta("weapon"):
		return
	f.set_meta("weapon", weapon)
	var s := style(weapon)
	f.add(BLOWS)
	for blow: Dictionary in BLOWS:                 # into guard as out of every other blow
		var a: ActAttack = f.attacks[blow.name]
		a.cancel = a.cancel.merged({"parry": a.startup + a.active + 2}, false)
		a.cancel_hit = a.cancel_hit.merged({"parry": a.startup + 2}, false)
	var slow: float = s.get("slow", 1.0)
	var more: float = GameArm.book().arms.get(weapon, {}).get("reach", SWORD) - SWORD
	for id: String in f.attacks:
		var a: ActAttack = f.attacks[id]
		var was := a.startup
		a.startup = maxi(roundi(a.startup * slow), 2)
		a.recovery = maxi(roundi(a.recovery * lerpf(1.0, slow, 0.7)), 4)
		a.damage = maxi(roundi(a.damage * float(s.get("damage", 1.0))), 1)
		a.weight = clampi(a.felt() + int(s.get("heavy", 0)), 1, ActWeight.FINISHER) if s.has("heavy") else a.weight
		a.cancel = a.cancel.duplicate()                 # they may lie in a const
		a.cancel_hit = a.cancel_hit.duplicate()
		for table: Dictionary in [a.cancel, a.cancel_hit]:      # what may follow waits as long as the blow has grown
			for what: String in table:
				table[what] = maxi(int(table[what]) + a.startup - was, 1)
		if a.box.end.x > 0:
			a.box = Rect2i(a.box.position - Vector2i(0, roundi(maxf(more, 0.0) * 0.2)), a.box.size + Vector2i(roundi(more * 0.8), roundi(maxf(more, 0.0) * 0.2)))
	if s.has("chain") and f.chain == (["cut_1", "cut_2", "cut_3"] as Array[String]):
		f.chain.assign(s.chain)
