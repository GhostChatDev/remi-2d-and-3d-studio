class_name ReedBook
extends RefCounted
## Reads the two files of Reed Yard, so that a slip of the pen never stops the evening: what is wrong is told on the title, and something usual takes its place.
##   var told: Array[String] = []
##   var waves := ReedBook.waves("res://.../waves.json", foes_file, told)      {"rest", "heals", "waves": [{names, turns, line, over}]}, at least one wave
##   var words := ReedBook.words("res://.../words.json", told)                 all parts are there; a missing word is its own id

const REST: int = 100
const HEALS: int = 15
const WORDS: Dictionary = {"title": "", "under": "", "begin": "", "won": "", "lost": "", "wave": "", "hits": "", "end": "", "ranks": [], "help": {}, "menu": {}, "rewards": {}, "sparks": {}, "mote": {}}


static func waves(file: String, foes: String, told: Array[String]) -> Dictionary:
	var d := _file(file, told)
	var out := {"rest": _number(d, "rest", REST, 2, "waves", told), "heals": _number(d, "heals", HEALS, 0, "waves", told), "waves": []}
	var all: Variant = d.get("waves", [])
	for i in (all as Array).size() if all is Array else 0:
		var w := _wave(all[i], "wave %d" % (i + 1), foes, told)
		if not w.is_empty():
			out.waves.append(w)
	if out.waves.is_empty():
		told.append("waves: there is no wave in it, so four plain foes come")
		var first: String = CmbFoe.kinds(foes).keys()[0]
		out.waves.append({"names": [first, first, first, first], "turns": 1, "line": "", "over": {}})
	return out


## A wave in which nobody is left is left out: nobody could beat it.
static func _wave(from: Variant, whose: String, foes: String, told: Array[String]) -> Dictionary:
	if not from is Dictionary:
		told.append("%s: here stand words in { }" % whose)
		return {}
	var names: Array[String] = []
	for name: Variant in from.names if from.get("names") is Array else []:
		if CmbFoe.kinds(foes).has(name):
			names.append(name)
		else:
			var near := CmbWords.like(str(name), CmbFoe.kinds(foes))
			told.append("%s: there is no foe \"%s\"%s" % [whose, name, ", do you mean \"%s\"?" % near if near != "" else ""])
	if names.is_empty():
		told.append("%s: nobody comes, names needs foes in [ ]. The wave is left out" % whose)
		return {}
	return {"names": names, "turns": _number(from, "turns", 1, 1, whose, told), "line": str(from.get("line", "")), "over": CmbReader.over(from.get("over", {}), whose, told)}


static func words(file: String, told: Array[String]) -> Dictionary:
	var d := _file(file, told)
	for id: String in WORDS:
		if typeof(d.get(id)) != typeof(WORDS[id]):
			told.append("words: %s needs %s" % [id, "a text in quotes" if WORDS[id] is String else "a list in [ ]" if WORDS[id] is Array else "words in { }"])
			d[id] = id if WORDS[id] is String else WORDS[id].duplicate()
	return d


static func _file(file: String, told: Array[String]) -> Dictionary:
	var got := CmbReader.file(file)
	if got.broken != "":
		told.append(got.broken)
	return got.data


static func _number(d: Dictionary, word: String, usual: int, least: int, whose: String, told: Array[String]) -> int:
	var v: Variant = d.get(word, usual)
	if v is float and v >= least or v is int:
		return int(v)
	told.append("%s: %s needs a number of at least %d" % [whose, word, least])
	return usual
