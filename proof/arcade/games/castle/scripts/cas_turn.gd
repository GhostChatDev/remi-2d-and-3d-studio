class_name CasTurn
extends RefCounted
## The second mode as rules without a picture: one run through three floors that a seed has laid out, with two arms, two
## skills, scrolls, coins for the traders and cinders for the ledger, which stays when the run is over.

const HP: int = 60
const FLASK_PART: float = 0.5           # of all health
const STEPS: Array[Dictionary] = [
	{"title": "Guest", "line": "Three flasks, patient foes.", "health": 0.85, "harm": 0.75, "flasks": 3, "more": 0.0, "cinders": 1.0},
	{"title": "Lodger", "line": "As the house was built.", "health": 1.0, "harm": 1.0, "flasks": 3, "more": 0.0, "cinders": 1.25},
	{"title": "Tenant", "line": "More of them, two flasks.", "health": 1.2, "harm": 1.2, "flasks": 2, "more": 0.2, "cinders": 1.5},
	{"title": "Heir", "line": "They hit like the lords.", "health": 1.4, "harm": 1.5, "flasks": 2, "more": 0.35, "cinders": 2.0},
	{"title": "Owner", "line": "One flask. The house plays to win.", "health": 1.65, "harm": 1.8, "flasks": 1, "more": 0.5, "cinders": 3.0}]
## What cinders buy for good. `needs`: how often it can be bought.
const LEDGER: Array[Dictionary] = [
	{"id": "lance", "title": "Pattern: Long Snuffer", "line": "It can turn up in a run.", "price": 12}, {"id": "maul", "title": "Pattern: Cellar Maul", "line": "It can turn up in a run.", "price": 16},
	{"id": "moths", "title": "Pattern: Jar of Moths", "line": "It can turn up in a run.", "price": 14}, {"id": "bell", "title": "Pattern: Frost Bell", "line": "It can turn up in a run.", "price": 20},
	{"id": "chime", "title": "Pattern: Thirteenth Chime", "line": "It can turn up in a run.", "price": 45}, {"id": "purse", "title": "Deep Pockets", "line": "Every run starts with 60 coins.", "price": 25},
	{"id": "heart", "title": "Stout Heart", "line": "Every run starts with 15 more health.", "price": 35}, {"id": "gift", "title": "Better Welcome", "line": "The first presents always have a second nature.", "price": 40}]
const SCROLLS: Dictionary = {"might": "Might: arms +15%", "wit": "Wit: skills +20%, faster", "life": "Life: +15 health"}

var seed_: int = 1
var step: int = 1                        # of STEPS
var floor_i: int = 0
var plan: CasPlan
var room: String = ""
var hp: int = HP
var life: int = 0
var might: int = 0
var wit: int = 0
var arms: Array[Dictionary] = [{"id": "blade", "affixes": [], "level": 1}, {}]
var skills: Array[Dictionary] = [{"id": "taper", "affixes": [], "level": 1}, {}]
var rest: Array[int] = [0, 0]            # steps until a skill is ready
var coins: int = 0
var cinders: int = 0                     # carried; lost with the run unless spent between the floors
var flasks: int = 3
var key: bool = false
var gone: Dictionary = {}                # what was taken, bought, opened: "room:cell"
var seen: Dictionary = {}
var kills: int = 0
var steps: int = 0
var meta: Dictionary = fresh_meta()


static func fresh_meta() -> Dictionary:
	return {"open": [], "best": -1, "best_steps": 0, "runs": 0, "wins": 0, "farthest": 0}


static func begin(seed_wanted: int, step_: int, meta_: Dictionary) -> CasTurn:
	var t := CasTurn.new()
	t.seed_ = seed_wanted
	t.step = clampi(step_, 0, STEPS.size() - 1)
	t.meta = meta_
	t.flasks = STEPS[t.step].flasks
	t.life = 1 if t.has("heart") else 0
	t.coins = 60 if t.has("purse") else 0
	t.hp = t.hp_max()
	t.go_floor(0)
	return t


## A seed as people write it: digits stay, words become a number.
static func seed_of(text: String) -> int:
	text = text.strip_edges().to_upper()
	return int(text) if text.is_valid_int() else absi(hash(text)) % 1000000


func has(id: String) -> bool:
	return id in meta.open


func pool() -> Dictionary:
	var a: Array = ["blade", "knife", "rope"]
	var t: Array = ["taper", "oil", "halo", "guard", "thorn"]
	for id: String in ["lance", "maul", "chime"]:
		if has(id):
			a.append(id)
	for id: String in ["moths", "bell"]:
		if has(id):
			t.append(id)
	return {"arms": a, "thrown": t}


func go_floor(i: int) -> void:
	floor_i = i
	plan = CasPlan.make(seed_, i, pool(), STEPS[step].more)
	if has("gift") and i == 0:
		for thing: Dictionary in plan.loot[plan.order[0]]:
			if thing.affixes.is_empty():
				thing.affixes.append(CasAffix.ALL.keys()[absi(hash(seed_)) % CasAffix.ALL.size()])
	key = false
	gone = {}
	seen = {}
	flasks = STEPS[step].flasks
	enter(plan.order[0])


func enter(id: String) -> void:
	room = id
	seen[id] = true


func hp_max() -> int:
	return HP + 15 * life


func foe_health() -> float:
	return float(STEPS[step].health) * [1.0, 1.7, 2.6][floor_i]


func foe_harm() -> float:
	return float(STEPS[step].harm) * [1.0, 1.35, 1.7][floor_i]


## The blow of a weapon (hand 0, 1) or a skill (hand 2, 3) with everything that works together.
func harm_out(damage: int, hand: int, state: Dictionary) -> int:
	var item := item_of(hand)
	return maxi(roundi(damage * CasAffix.strength(item) * CasAffix.times(item.get("affixes", []), state, share(hand))), 1)


func share(hand: int) -> float:
	return 1.0 + (0.15 * might if hand < 2 else 0.20 * wit)


func item_of(hand: int) -> Dictionary:
	return arms[hand] if hand < 2 else skills[hand - 2]


func harm_in(damage: int) -> int:
	return maxi(damage, 1)


func skill_rest(i: int) -> int:
	return roundi(CasArms.THROWN[skills[i].id].rest / (1.0 + 0.12 * wit))


func price(item: Dictionary) -> int:
	return 25 + 20 * (int(item.level) - 1) + 15 * item.affixes.size()


## Puts a thing into a hand and gives back what lay in it.
func wield(item: Dictionary, second: bool) -> Dictionary:
	var list := arms if CasArms.ALL.has(item.id) else skills
	var i := 1 if second or list[0].is_empty() else 0
	if list[1].is_empty() and not list[0].is_empty():
		i = 1
	var old := list[i]
	list[i] = item
	return old


func read_scroll(which: String) -> void:
	match which:
		"might": might += 1
		"wit": wit += 1
		"life":
			life += 1
			hp += 15


func beat(foe_exp: int, lord: bool) -> void:
	kills += 1
	coins += foe_exp + (60 if lord else 0)
	cinders += roundi((12 if lord else 0) * float(STEPS[step].cinders))


func can_buy(i: int) -> bool:
	return not has(LEDGER[i].id) and cinders >= LEDGER[i].price


func buy(i: int) -> bool:
	if not can_buy(i):
		return false
	cinders -= LEDGER[i].price
	meta.open.append(LEDGER[i].id)
	return true


func drink() -> int:
	if flasks <= 0 or hp >= hp_max():
		return 0
	flasks -= 1
	var before := hp
	hp = mini(hp + roundi(hp_max() * FLASK_PART), hp_max())
	return hp - before


func finish(won: bool) -> void:
	meta.runs += 1
	meta.farthest = maxi(meta.farthest, 3 if won else floor_i)
	if won:
		meta.wins += 1
		if step > int(meta.best) or (step == int(meta.best) and (steps < int(meta.best_steps) or int(meta.best_steps) == 0)):
			meta.best = step
			meta.best_steps = steps


static func meta_from(from: Dictionary) -> Dictionary:
	var out := fresh_meta()
	for k: String in out:
		if from.has(k):
			out[k] = from[k] if from[k] is Array else int(from[k])
	return out
