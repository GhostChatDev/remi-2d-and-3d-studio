class_name ShfTables
extends SceneTree
## Writes the tables that a person or an AI reads, from the things themselves, so that they can not lie. A test compares them with what lies there.
##   godot --headless --path shelf -s tools/tables.gd
## An entry stands in shelf.json or in a file of its own, items/<name>.json. Both have the same fields: README.md, "An item as its own file".

const SHELF: String = "res://shelf.json"
const README: String = "res://README.md"
const ITEMS: String = "res://art/shelf/"
const ADDONS: String = "res://addons/"                        # the code of others, hidden from the editor here
const MOVES: String = "res://art/shelf/moves/MOVES.md"
const BESIDE: Array[String] = ["import", "uid"]                # Godot's own, not counted
const MARKS: Array[String] = ["<!-- made by tools/tables.gd -->\n", "<!-- up to here -->\n"]
const GROUPS: Dictionary = {               # a word in the name; "=" the whole name
	"Stand and wait": ["=Idle", "=Idle_B", "=Idle_Combat", "=Unarmed_Idle", "=Unarmed_Pose", "=2H_Melee_Idle", "=T-Pose"],
	"Blows": ["Melee_Attack"],
	"Go": ["Walking", "Running", "Dodge", "Jump"],
	"Shoot and cast": ["Ranged", "Spellcast", "Throw"],
	"Shield": ["Block"],
	"Be hit, fall, rise": ["Hit_", "Death", "Lie", "Skeleton"],
	"Live": [],                                # all the others
}


func _initialize() -> void:
	_store(MOVES, moves())
	var shelf: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SHELF))
	for item: Dictionary in shelf["items"]:
		_count(item)
	_store(SHELF, JSON.stringify(shelf, "\t", false) + "\n")
	for file: String in rules().own_files(home()):
		var item: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
		if item is Dictionary and item.get("name", "") is String and item.get("name", "") == file.get_file().get_basename() and item.has("kind"):
			_count(item)
			_store(file, JSON.stringify(item, "\t", false) + "\n")
	_store(README, readme())
	for told: String in rules().broken(home()):
		print("RED   left out, not finished: shelf/%s" % told)
	quit(1 if not rules().broken(home()).is_empty() else 0)


func _count(item: Dictionary) -> void:
	if item.kind == "addon":
		item.count = addon_files(item).size()
		item.size_kb = addon_weight(item)
	elif item.kind != "listed":
		item.files = files(item.name)
		item.size_kb = weight(item.name)


## The folder of the studio, and tools/shelf.gd in it: what reads the entries and knows the licences stands there once.
static func home() -> String:
	return ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()


static func rules() -> GDScript:
	return load(home().path_join("tools/shelf.gd"))


## Every entry, those of the list and those in files of their own.
static func read() -> Array:
	return rules().items(home())


## The files of an item as paths from its folder, those in folders below it too.
static func files(item: String) -> Array:
	return below(ITEMS + item).filter(func(file: String) -> bool: return not file.get_extension() in BESIDE)


## Kilobytes of these files, rounded up.
static func weight(item: String) -> int:
	var sum := 0
	for file: String in files(item):
		sum += FileAccess.open(ITEMS + item + "/" + file, FileAccess.READ).get_length()
	return ceili(sum / 1024.0)


## Every file of an add-on's folder without what Godot writes, as paths from shelf/addons/<item>.
static func addon_files(item: Dictionary) -> Array[String]:
	return below(ADDONS + item.name, "addons/" + item.folder).filter(func(file: String) -> bool: return file.get_extension() != "import")


## Kilobytes of all that goes into a game, rounded up.
static func addon_weight(item: Dictionary) -> int:
	var sum := 0
	for file in below(ADDONS + item.name):
		sum += FileAccess.open(ADDONS + item.name + "/" + file, FileAccess.READ).get_length()
	return ceili(sum / 1024.0)


static func below(folder: String, way: String = "") -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(folder.path_join(way)):
		out.append(way.path_join(file))
	for sub in DirAccess.get_directories_at(folder.path_join(way)):
		out.append_array(below(folder, way.path_join(sub)))
	out.sort()
	return out


## README.md with the table made new; what people wrote around it stays.
static func readme() -> String:
	var text := FileAccess.get_file_as_string(README)
	var table := "| Item | Kind | What | For | Picture | Licence | kB |\n|---|---|---|---|---|---|---|\n"
	var named := "\n**Only named, not here.** For special wishes; each has its commit in `shelf.json`. Read the licence first and ask the person before you download anything.\n\n| Name | From, version | What | When | Licence |\n|---|---|---|---|---|\n"
	var addons := "\n**Add-ons: code of others that a game may take along.** Every one was tried in Godot 4.7.2 twice, by two different hands. `add` copies it to `addons/`, writes its lines into `project.godot` and brings a start file of ours and a test; `shelf <name>` shows the traps and the code.\n\n![The start files of all five at work](demo/addons.png)\n\n| Add-on | What | Take it for | Not for | Beside our own kits | Licence | Files, kB |\n|---|---|---|---|---|---|---|\n"
	var sum := 0
	for item: Dictionary in read():
		if item.kind == "addon":
			addons += "| `%s` | %s | %s | %s | %s | %s | %d, %d |\n" % [item.name, item.says, item.when, item.not, item.ours, item.licence, item.count, item.size_kb]
		elif item.kind == "listed":
			named += "| `%s` | %s %s | %s | %s | %s |\n" % [item.name, item.from, item.tag, item.says, item.when, item.licence]
		else:
			table += "| `%s` | %s | %s | %s | [%s](%s) | %s | %d |\n" % [item.name, item.kind, item.says, item.when, (item.get("look", item.get("hear", "")) as String).get_file().get_basename(), item.get("look", item.get("hear", "")), item.licence, item.size_kb]
			sum += int(item.size_kb)
	table += "\nAll of it: %.1f MB.\n" % (sum / 1024.0) + addons + named
	return text.get_slice(MARKS[0], 0) + MARKS[0] + table + MARKS[1] + text.get_slice(MARKS[1], 1)


static func moves() -> String:
	var out := "# The %d moves (made by tools/tables.gd, do not write here)\n\n" % ShfMoves.names().size()
	out += "60 steps are a second. **Contact** is the step in which a blow is there and the steps in which it is fast, with the joint that hits: `ShfMoves.blow(move)`. **Goes**: metres in one round, x to its left, z ahead, of a body as it came, 2.2 m high: `ShfMoves.stride(move)`. A move that does not go round ends in its last pose.\n"
	var left := ShfMoves.names()
	for group: String in GROUPS:
		out += "\n## %s\n\n| Move | Steps | Round | Contact | Goes |\n|---|---|---|---|---|\n" % group
		for move in left.duplicate():
			if GROUPS[group].is_empty() or GROUPS[group].any(func(word: String) -> bool: return word in move or word == "=" + move):
				left.erase(move)
				out += _row(move)
	return out


static func _row(move: String) -> String:
	var hits: Array[String] = []
	for blow in ShfMoves.blows(move):
		hits.append("%d (%d to %d) %s" % [blow.hit, blow.from, blow.to, blow.joint])
	var way := ShfMoves.stride(move)
	return "| `%s` | %d | %s | %s | %s |\n" % [move, ShfMoves.steps(move), "yes" if ShfMoves.loops(move) else "", ", ".join(hits), "" if way.length() < 0.2 else "%.2f, %.2f" % [snappedf(way.x, 0.01) + 0.0, way.y]]


static func _store(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	print("wrote " + path)
