class_name SkillBook
extends RefCounted
## The 30 skills as data (data/skills.json): what may be learned, what the learned ones give together. Points are those of the levels (tale.now.free), what is learned stands in tale.now.skills.
##   SkillBook.may(tale, "wind_dash")      SkillBook.learn(tale, "wind_dash")      SkillBook.sums(tale) -> {"haste": 0.08, "health": 20, ...}
##   SkillBook.arms(list, sums)            into the numbers of a fresh combo list; SkillBook.strengthens(feel, sums) into how he runs and rolls
## haste, run, roll, crit, flow, damage, thrift, xp, starts, firm: parts of one. health, mana, ward (steps), rises, breath: whole numbers.

const FILE: String = "res://game/data/skills.json"
const BRANCHES: Array[String] = ["agi", "str", "int"]

static var _all: Dictionary = {}
static var _gear: Dictionary = {}


static func book() -> Dictionary:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _all


static func row(id: String) -> Dictionary:
	return book().skills.get(id, {})


static func has(tale: TalGame, id: String) -> bool:
	return id in tale.now.skills


static func of_branch(branch: String) -> Array:
	return book().skills.keys().filter(func(id: String) -> bool: return row(id).branch == branch)


static func many(tale: TalGame, branch: String) -> int:
	return of_branch(branch).filter(func(id: String) -> bool: return has(tale, id)).size()


static func is_open(tale: TalGame, id: String) -> bool:
	return not row(id).is_empty() and many(tale, row(id).branch) >= int(row(id).needs)


static func may(tale: TalGame, id: String) -> bool:
	return tale.now.free > 0 and not has(tale, id) and is_open(tale, id) and bool(row(id).get("ready", true))


static func learn(tale: TalGame, id: String) -> bool:
	if not may(tale, id):
		return false
	tale.now.free -= 1
	tale.learn(id)
	tale.more = {"health": sums(tale).get("health", 0)}
	tale.changed.emit()
	return true


## What gear and food do beside their numbers (data/gear.json).
static func gear(item: String) -> Dictionary:
	if _gear.is_empty():
		_gear = JSON.parse_string(FileAccess.get_file_as_string("res://game/data/gear.json"))
	return _gear.get(item, {})


static func sums(tale: TalGame) -> Dictionary:
	var out := {}
	for item: String in tale.now.wears.values():
		var g: Dictionary = gear(item).get("gives", {})
		for word: String in g:
			out[word] = out.get(word, 0) + g[word]
	for id: String in tale.now.skills:
		for word: String in row(id).get("gives", {}):
			out[word] = out.get(word, 0) + row(id).gives[word]
	for branch: String in book().gifts:           # Rose's three, by themselves
		var g: Dictionary = book().gifts[branch]
		if many(tale, branch) >= int(g.needs):
			out[g.gives] = g.much
	return out


## All points back for gold. The present of Rose stays.
static func forgets(tale: TalGame) -> bool:
	var gone: Array = tale.now.skills.filter(func(id: String) -> bool: return book().skills.has(id) and id != book().gift)
	if gone.is_empty() or tale.now.coins < int(book().forgets):
		return false
	tale.bag.pay_in(-int(book().forgets))
	for id: String in gone:
		tale.now.skills.erase(id)
	tale.now.free += gone.size()
	tale.more = {"health": sums(tale).get("health", 0)}
	tale.now.health = mini(tale.now.health, tale.most_health())
	tale.changed.emit()
	return true


## Quicker strokes and heavier wood, in a list that is read afresh.
static func arms(list: CmbList, sum: Dictionary) -> void:
	var quick := 1.0 / (1.0 + float(sum.get("haste", 0.0)))
	for id: String in list.moves:
		var m: Dictionary = list.moves[id]
		if m.get("damage") != null:
			m.damage = roundi(float(m.damage) * (1.0 + float(sum.get("damage", 0.0))))
		if m.get("knock") != null and sum.has("heavy"):
			m.knock = float(m.knock) * (1.0 + float(sum.heavy))
		if quick < 1.0:
			for word: String in ["startup", "recovery", "go_on", "go_on_miss", "jump", "roll"]:
				if m.has(word) and float(m[word]) > 3.0:
					m[word] = maxi(roundi(float(m[word]) * quick), 3)


static func strengthens(feel: ActFeel, sum: Dictionary) -> void:
	feel.run_speed *= 1.0 + float(sum.get("run", 0.0))
	feel.dash_speed *= 1.0 + float(sum.get("roll", 0.0))
	feel.jump_height *= 1.0 + float(sum.get("leap", 0.0))
	feel.air_jump_height *= 1.0 + float(sum.get("leap", 0.0))
