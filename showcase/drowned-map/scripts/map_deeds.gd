class_name MapDeeds
extends RefCounted
## What he has done that is worth a line: data/deeds.json. Each is asked for like anything in the tale ("ask"), or counted ("count": [word, how many]); some pay gold.
##   MapDeeds.counts(tale, "foes")        one more        MapDeeds.look(tale) -> those that are new, paid already

const FILE: String = "res://game/data/deeds.json"

static var _all: Dictionary = {}


static func book() -> Dictionary:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE)).deeds
	return _all


static func counts(tale: TalGame, word: String, n: int = 1) -> void:
	var all: Dictionary = tale.now.get_or_add("tally", {})
	all[word] = int(all.get(word, 0)) + n


## How many of it there are now.
static func many(tale: TalGame, word: String) -> int:
	match word:
		"chain": return int(tale.now.get("chain", 0))
		"skills": return tale.now.skills.size()
		"level": return int(tale.now.level)
		"pencils": return tale.now.found.keys().filter(func(id: String) -> bool: return tale.book.items.get(id, {}).get("slot", "") == "pencil").size()
		"gear": return tale.now.found.keys().filter(func(id: String) -> bool: return tale.book.items.get(id, {}).get("kind", "") == "gear").size()
		"jobs": return tale.now.quests.keys().filter(func(q: String) -> bool: return tale.now.quests[q].done and tale.book.quests[q].kind == "side").size()
		"s": return tale.now.get("ranks", {}).values().filter(func(r: float) -> bool: return int(r) == 3).size()
		"a": return tale.now.get("ranks", {}).values().filter(func(r: float) -> bool: return int(r) >= 2).size()
	return int(tale.now.get("tally", {}).get(word, 0))


static func has(tale: TalGame, id: String) -> bool:
	return id in tale.now.get("deeds", [])


static func is_done(tale: TalGame, id: String) -> bool:
	var row: Dictionary = book()[id]
	return TalAsk.yes(row.ask, tale) if row.has("ask") else many(tale, row.count[0]) >= int(row.count[1])


static func look(tale: TalGame) -> Array[String]:
	var out: Array[String] = []
	var mine: Array = tale.now.get_or_add("deeds", [])
	for id: String in book():
		if not id in mine and is_done(tale, id):
			mine.append(id)
			out.append(id)
			tale.bag.pay_in(int(book()[id].get("gold", 0)))
	return out
