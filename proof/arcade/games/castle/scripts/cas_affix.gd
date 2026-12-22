class_name CasAffix
extends RefCounted
## What a weapon or a skill of the turning house can do besides its blow, and how that works together.
## The rule that keeps it in bounds: all extra shares are added, never multiplied with each other, and the sum has a roof.

const ROOF: float = 4.0              # no single blow does more than this times its own damage
const DOT_ROOF: float = 1.5          # burning and bleeding together, as a share of the blow each second
const CRIT: float = 0.6              # what a blow from behind adds with nothing else
const ALL: Dictionary = {
	"searing": {"title": "Searing", "line": "Hits set fire for 3 seconds.", "puts": "burn"},
	"barbed": {"title": "Barbed", "line": "Hits make it bleed, up to 5 cuts at once.", "puts": "bleed"},
	"rimed": {"title": "Rimed", "line": "The third hit freezes for 1.5 seconds.", "puts": "chill"},
	"backhand": {"title": "Backhand", "line": "+60% from behind.", "when": "behind", "adds": 0.6},
	"oilfed": {"title": "Oil-fed", "line": "+50% to what burns.", "when": "burn", "adds": 0.5},
	"butcher": {"title": "Butcher's", "line": "+50% to what bleeds.", "when": "bleed", "adds": 0.5},
	"shatter": {"title": "Shattering", "line": "+80% to what is frozen.", "when": "frozen", "adds": 0.8},
	"greeting": {"title": "Greeting", "line": "+70% to a foe that is still whole.", "when": "whole", "adds": 0.7},
	"hungry": {"title": "Hungry", "line": "Hitting back returns twice the health.", "puts": "hunger"},
}


## `state` of the target: {"burn", "bleed", "frozen", "behind", "whole"} -> bool. How many times its damage the blow does.
static func times(affixes: Array, state: Dictionary, might: float = 1.0) -> float:
	var extra := 0.0
	if state.get("behind", false):
		extra += CRIT
	for id: String in affixes:
		if state.get(ALL[id].get("when", ""), false):
			extra += ALL[id].adds
	return minf(1.0 + extra, ROOF) * might


static func names(affixes: Array) -> String:
	return " ".join(affixes.map(func(id: String) -> String: return ALL[id].title))


## A weapon or thrown thing as it lies in the turning house: {"id", "affixes", "level"}. Deeper floors give more.
static func roll(dice: RandomNumberGenerator, pool: Array, floor_i: int, sure: int = 0) -> Dictionary:
	if sure > 0:                      # the guard does no damage: a second nature would be wasted on it
		pool = pool.filter(func(id: String) -> bool: return id != "guard")
	var out := {"id": pool[dice.randi_range(0, pool.size() - 1)], "affixes": [], "level": floor_i + 1}
	var many := mini(sure + (1 if dice.randf() < 0.35 + 0.2 * floor_i else 0) + (1 if dice.randf() < 0.15 * floor_i else 0), 3)
	if out.id == "guard":
		return out
	var free: Array = ALL.keys()
	for i in many:
		out.affixes.append(free.pop_at(dice.randi_range(0, free.size() - 1)))
	return out


static func title(item: Dictionary) -> String:
	if item.is_empty():
		return "Nothing"
	var base: String = (CasArms.ALL[item.id] if CasArms.ALL.has(item.id) else CasArms.THROWN[item.id]).title
	return ("%s %s" % [names(item.affixes), base]).strip_edges() + (" +%d" % (item.level - 1) if item.level > 1 else "")


static func strength(item: Dictionary) -> float:
	return 1.0 + 0.45 * (int(item.get("level", 1)) - 1)
