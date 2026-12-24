class_name MurBook
extends RefCounted
## Everything of Murmur Vale that is data: rules, maps, story and all texts of one language.
## A new language is one more file in data/text with the same keys.

const FOLDER: String = "res://games/monsters/data/"

var rules: MonData
var maps: Dictionary = {}       # id -> MonMap
var scripts: Dictionary = {}
var trainers: Dictionary = {}
var rival: Dictionary = {}      # your first creature -> the one Wren takes
var texts: Dictionary = {}


func _init(language: String = "en") -> void:
	rules = MonData.from_files([FOLDER + "rules.json", FOLDER + "creatures.json"])
	var world: Dictionary = _read("maps.json")
	for id: String in world.maps:
		maps[id] = MonMap.new(id, world.maps[id], world.legend)
	var story: Dictionary = _read("story.json")
	scripts = story.scripts
	trainers = story.trainers
	rival = story.rival
	texts = _read("text/%s.json" % language)


static func _read(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(FOLDER + file))


## A text of the user interface with {0}, {1} filled in.
func ui(id: String, fill: Array = []) -> String:
	return str(texts.ui.get(id, "?" + id)).format(fill)


func story(id: String) -> String:
	return texts.story.get(id, "?" + id)


## Name (0) or line (1) of a creature, move, item, song, trainer ...
func name_of(group: String, id: String, part: int = 0) -> String:
	var t: Variant = texts[group].get(id, "?" + id)
	return t if t is String else t[part]


## The creatures of a trainer. "@2" is the second form of the family that Wren took at the start.
func team_of(trainer: String, first: String) -> Array[MonBeast]:
	var out: Array[MonBeast] = []
	for row: Array in trainers[trainer].team:
		var kind: String = row[0]
		if kind[0] == "@":
			kind = rules.line_of(rival.get(first, "kindlam"))[int(kind.substr(1)) - 1]
		out.append(MonBeast.make(rules, kind, int(row[1])))
	return out
