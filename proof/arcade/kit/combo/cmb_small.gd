class_name CmbSmall
extends RefCounted
## The balance of a CmbFoe that does not duel. It has none until the hero repels one of its blows, so whoever never guards never sees it, and combos stay as they are.
## Then it reels; after one repel or two it kneels, and one final stroke ends it. Numbers: "small" in the duel file, "usual" for all and a line for each kind that differs.

const USUAL: Dictionary = {"most": 34, "back": 5, "waits": 90, "low": 1.0, "repel": 18, "hit": 0.5, "kneels": 110, "final": 1.0, "reels": 40}


static func numbers(kind: String) -> Dictionary:
	var all: Dictionary = CmbDuel.book.get("small", {})
	return USUAL.merged(all.get("usual", {}), true).merged(all.get(kind, {}), true)


static func step(foe: CmbFoe) -> void:
	if foe.balance.is_broken and foe.st not in ["dizzy", "dead"]:
		foe.balance.mend(0.4)
	foe.balance.step(float(foe.hp) / int(foe.data.hp))


static func sprung(foe: CmbFoe, hit: Dictionary, chain: int) -> void:
	var n := numbers(foe.kind_name)
	if foe.balance == null:
		foe.balance = CmbBalance.make(n)
	foe.repelled_by_hero.emit(foe, chain)
	foe.tell("sprung", {"chain": chain, "last": true})
	if foe.balance.add(float(n.repel) * (1.0 + 0.25 * (ActWeight.of(hit.get("weight", 2)) - 2))):
		return opens(foe)
	foe.stun_len = int(n.reels)
	foe.go("stun")
	foe.vel = Vector2(-foe.facing * foe.bodies(0.045), 0.0)


## A stroke of his. True: that was the last bit of its balance.
static func shaken(foe: CmbFoe, hit: Dictionary) -> bool:
	return foe.balance.add(float(hit.get("damage", 1)) * float(numbers(foe.kind_name).hit))


static func opens(foe: CmbFoe) -> void:
	foe.stagger(int(numbers(foe.kind_name).kneels))
	ActStep.freeze(6)
	foe.tell("open", {"at": foe.middle()})
	foe.opened.emit(foe)


static func ended_by(foe: CmbFoe, hero: CmbHero) -> void:
	var much := ceili(int(foe.data.hp) * float(numbers(foe.kind_name).final))
	var hit := {"name": "final_stroke", "damage": much, "dir": hero.facing, "weight": ActWeight.FINISHER, "knock": foe.bodies(0.07) * hero.facing, "lifts": foe.bodies(0.3), "stun": 40, "at": foe.middle(), "from": hero}
	foe.plates = 0.0
	foe.balance = null
	foe._lose(hit, much)
	foe.struck.emit(foe, hit, false)
	if foe.hp <= 0:
		foe._last_blow(hit)
	else:
		foe._thrown(hit)
