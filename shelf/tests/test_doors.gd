extends TestKit
## The doors of the shelf, on a small made-up studio: an item is one file in shelf/items/, folders inside an item come along, every maker is thanked,
## and what has a licence that we don't take, or no proper thanks, gets into no game.

const CC0: String = "Creative Commons Legal Code\n\nCC0 1.0 Universal\n"
const OFL: String = "Copyright 2020 The %s Project Authors\n\nSIL OPEN FONT LICENSE Version 1.1 - 26 February 2007\n"
const CCBY: String = "Attribution 4.0 International\n"
const GOOD: String = "\"Cries of the Marsh\" by Ada Reed (https://example.org/marsh), CC BY 4.0, changed by us: cut into single sounds"
const ONE: Dictionary = {"name": "drum", "kind": "sounds", "says": "One drum.", "when": "Marches.", "hear": "art/shelf/drum/low/hit.txt", "licence": "CC0-1.0", "credit": "Drum by Ada Reed, CC0",
	"from": "ada/drum", "commit": "0123456789012345678901234567890123456789", "needs": [], "files": [], "size_kb": 1, "use": []}

var rules: GDScript = ShfTables.rules()
var box: DirAccess = DirAccess.create_temp("shelf_doors")
var studio: String = box.get_current_dir().path_join("studio")
var game: String = box.get_current_dir().path_join("game")


func run() -> void:
	_put(studio + "/shelf/shelf.json", "{\"items\": []}")
	_put(studio + "/shelf/art/shelf/drum/LICENSE.txt", CC0)
	_put(studio + "/shelf/art/shelf/drum/low/hit.txt", "boom")
	_put(game + "/project.godot", "config_version=5\n")
	_licences()
	_item(ONE)
	_item(ONE.merged({"name": "names", "kind": "letters", "says": "Two fonts.", "licence": "OFL-1.1", "licence_file": "big/OFL.txt", "credit": "Big by Bo", "needs": ["drum"],
		"also": [{"licence_file": "small/OFL.txt", "credit": "Small by Cy"}, {"licence": "CC0-1.0", "licence_file": "CC0.txt", "credit": "Marks by Di", "from": "di/marks"}]}, true))
	_put(studio + "/shelf/art/shelf/names/big/OFL.txt", OFL % "Big")
	_put(studio + "/shelf/art/shelf/names/small/OFL.txt", OFL % "Small")
	_put(studio + "/shelf/art/shelf/names/CC0.txt", CC0)
	check(rules.items(studio).map(func(item: Dictionary) -> String: return item.name) == ["drum", "names"], "a file in shelf/items/ is an item, without a word in the list")
	_adds()
	_unfinished()


func _licences() -> void:
	check(_why({}) == "", "CC0 with its text and a thank you may go into a game")
	check("not one that we take" in _why({"licence": "CC-BY-NC-4.0"}) and "not one that we take" in _why({"licence": "free for personal use"}) and "no `licence`" in _why({"licence": ""}), "another licence may not, nor none")
	check("does not hold the text" in _why({"licence": "MIT"}), "a licence whose text is not there may not")
	check("no credit line" in _why({"credit": " "}), "nor work whose maker nobody thanks")
	_put(studio + "/shelf/art/shelf/drum/BY.txt", CCBY)
	var by := {"licence": "CC-BY-4.0", "licence_file": "BY.txt"}
	check(_why(by.merged({"credit": GOOD})) == "", "CC BY 4.0 may, with title, maker, link, licence and what was changed")
	for part: Array in [["\"Cries of the Marsh\"", "Cries", "the title"], ["by Ada Reed", "", "its maker"], ["https://example.org/marsh", "", "a link"], ["CC BY 4.0", "free", "the licence"], ["changed by us", "cut", "what we did"]]:
		check(part[2] in _why(by.merged({"credit": GOOD.replace(part[0], part[1])})), "CC BY 4.0 is refused without %s" % part[2])
	check("not one that we take" in _why({"also": [{"licence": "GPL-3.0", "credit": "x"}]}), "the second maker of an item is looked at like the first")
	var without := ONE.duplicate()
	without.erase("licence")
	check("no `licence`" in rules.why_not(without, studio + "/shelf") and "no `licence`" in _why({"licence": 4}), "an entry that says nothing about a licence may not either")
	_put(studio + "/shelf/art/shelf/drum/BOTH.txt", CCBY + "\n" + CC0)
	var mixed := {"licence": "CC-BY-4.0, one noise CC0-1.0", "licence_file": "BOTH.txt"}
	check(_why(mixed.merged({"credit": GOOD})) == "" and "a link" in _why(mixed.merged({"credit": "thanks to Ada"})), "CC BY 4.0 wants its thanks in a mixed licence too")
	check("CC0-1.0" in _why(mixed.merged({"credit": GOOD, "licence_file": "BY.txt"}, true)), "and every licence of a mixed one needs its text")


func _adds() -> void:
	check(_studio(["add", "names", game]) == 0, "`add` takes it")
	for file: String in ["names/big/OFL.txt", "names/small/OFL.txt", "drum/low/hit.txt"]:
		check(FileAccess.file_exists(game + "/art/shelf/" + file), "with the folders inside it and what it needs: " + file)
	var thanks := FileAccess.get_file_as_string(game + "/CREDITS.md")
	var notices := FileAccess.get_file_as_string(game + "/THIRD-PARTY.txt")
	check(["Big by Bo", "Small by Cy", "Marks by Di", "Drum by Ada"].all(func(maker: String) -> bool: return thanks.count(maker) == 1 and notices.count(maker) == 1), "every maker is thanked once")
	check(notices.count("The Big Project") == 1 and notices.count("The Small Project") == 1 and notices.count("CC0 1.0 Universal") == 1, "each licence text goes along once")
	_item(ONE.merged({"name": "noise", "licence": "CC-BY-NC-4.0"}, true))
	_item(ONE.merged({"name": "song", "needs": ["noise"]}, true))
	_put(studio + "/shelf/art/shelf/song/LICENSE.txt", CC0)
	check(_studio(["add", "song", game]) == 1 and not DirAccess.dir_exists_absolute(game + "/art/shelf/song") and not "noise" in FileAccess.get_file_as_string(game + "/CREDITS.md"), "an item that needs a forbidden one is refused, and nothing was written")


## Several people put files into shelf/items/ at the same time, and some are half done: the others must not suffer.
func _unfinished() -> void:
	var loose := ONE.merged({"name": "marsh"}, true)
	loose.erase("licence")
	_item(loose)
	_item(ONE.merged({"name": "bells", "when": ""}, true))
	_put(studio + "/shelf/items/torn.json", "{\"name\": \"torn\",\n\"kind\": \"sounds\"\n\"says\": 1}")
	_item(ONE.merged({"name": "lone", "needs": ["nobody"]}, true))
	_put(studio + "/shelf/art/shelf/lone/LICENSE.txt", CC0)
	_put(studio + "/shelf/items/other.json", JSON.stringify(ONE))
	check(rules.items(studio).map(func(item: Dictionary) -> String: return item.name) == ["drum", "lone", "names", "noise", "song"], "unfinished entries are left out, the rest is there")
	var told: String = "\n".join(rules.broken(studio))
	for part: String in ["items/marsh.json: no `licence`", "items/bells.json: no `when`", "items/torn.json: no valid JSON, line 3", "items/other.json: its `name` is drum"]:
		check(part in told, "and it is told which file, and what is wrong: %s" % part)
	check(_studio(["shelf", "drum"]) == 0 and _studio(["shelf"]) == 0, "the list still works")
	for name: String in ["marsh", "torn", "lone"]:
		check(_studio(["add", name, game]) == 1 and not DirAccess.dir_exists_absolute(game + "/art/shelf/" + name), "`add` refuses it: " + name)


func _why(change: Dictionary) -> String:
	return rules.why_not(ONE.merged(change, true), studio + "/shelf")


func _studio(words: Array) -> int:
	return rules.new().run(studio, words, game)


func _item(item: Dictionary) -> void:
	_put(studio + "/shelf/items/%s.json" % item.name, JSON.stringify(item))


func _put(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
