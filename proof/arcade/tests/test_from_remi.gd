extends TestKit
## tools/studio.gd `new` with from=remi.json, alone and together with kits=: a text of Remi Studio becomes a whole game, and its own tests are green,
## also when somebody pulled every slider to its end. Rooms and ways are those of web/remi/tests/godot/ways.json.

var home: String = ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
var box: DirAccess = DirAccess.create_temp("from_remi_test")
var said: String = ""                    # what the last command printed


func run() -> void:
	var ways: Array = JSON.parse_string(FileAccess.get_file_as_string(home.path_join("web/remi/tests/godot/ways.json")))
	_refuse()
	ways.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.feel.jump + a.feel.air + a.feel.speed < b.feel.jump + b.feel.air + b.feel.speed)
	_whole("low", _text("Low and Slow", ways[0], 0, "tin"), ["kits= pic , rig"], "Low and Slow")
	_put("low/game/data.gd", RegEx.create_from_string("\"jump_height\": [0-9.]+").sub(FileAccess.get_file_as_string(_at("low/game/data.gd")), "\"jump_height\": 84.0"))
	check(_command(_at("low"), ["check", "tests/test_rules"]) == 0, "low: its rules hold with the smallest hop there is%s" % ("" if "CHECK: PASS" in said else "\n" + said))
	ways.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.feel.jump - a.feel.air < b.feel.jump - b.feel.air)
	_whole("long", _text("Long in the Air", ways[-1], 100, "nettle"), [], "Long in the Air")


## A text as Keep saves it, with weight and shake at one end.
func _text(called: String, from: Dictionary, end: int, look: String) -> Dictionary:
	var feel: Dictionary = (from.feel as Dictionary).merged({"blow": end, "shake": end}, true)
	return {"remi": 1, "name": called, "hero": {"look": look}, "world": {"mood": "ember", "time": "night"}, "feel": feel, "sound": {"tune": "none"}, "room": from.room, "way": from.way}


func _refuse() -> void:
	_put("empty.json", "{}")
	_put("good.json", JSON.stringify({"remi": 1}))
	var good := "from=" + _at("good.json")
	check(_new("no", ["from=" + _at("nowhere.json")]) == 1 and "no text of Remi Studio" in said, "a file that is not there is refused")
	check(_new("no", ["from=" + _at("empty.json")]) == 1 and "no text of Remi Studio" in said, "a file with something else in it is refused")
	check(_new("no", [good, "kits=nobody"]) == 1 and "'nobody'" in said, "from= does not hide a kit that is not there")
	check(_new("no", [good, good]) == 2 and _new("no", ["kits=rig", good, "kits=pic"]) == 2, "each of the two words stands there once")
	check(not DirAccess.dir_exists_absolute(_at("no")), "and none of them left a folder behind")


## One command, then the tests of the new game that play its room and press its buttons.
func _whole(folder: String, text: Dictionary, more: Array, called: String) -> void:
	_put(folder + ".json", JSON.stringify(text))
	var code := _new(folder, ["from=" + _at(folder + ".json")] + more)
	check(code == 0 and "\"%s\" can be played" % called in said, "%s: one command, it takes its name from the text%s" % [folder, "" if code == 0 else "\n" + said])
	var facts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_at(folder + "/studio.json")))
	check(facts.kits.has("rig") == not more.is_empty() and facts.kits.has("pic") == not more.is_empty() and facts.kits.has("action"), "%s: the kits of the start, and those of kits= only when asked for" % folder)
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_at(folder + "/remi.json")))
	check(kept.room == text.room and kept.feel.blow == text.feel.blow and kept.hero.look == text.hero.look, "%s: remi.json stays in the game as it was" % folder)
	check(FileAccess.get_file_as_string(_at(folder + "/AGENTS.md")).length() <= 3000, "%s: AGENTS.md has at most 3,000 characters" % folder)
	code = _command(_at(folder), ["check", "tests/test_rules", "tests/test_play"])
	check(code == 0 and "CHECK: PASS (2 tests" in said, "%s: a bot reaches the light, and its rules hold with these numbers%s" % [folder, "" if code == 0 else "\n" + said])


func _new(folder: String, more: Array) -> int:
	return _command(home, ["new", "side-action", _at(folder)] + more)


func _command(folder: String, words: Array) -> int:
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", folder, "-s", "tools/studio.gd", "--"] + words, out, true)
	said = out[0]
	return code


func _at(path: String) -> String:
	return box.get_current_dir().path_join(path)


func _put(path: String, text: String) -> void:
	FileAccess.open(_at(path), FileAccess.WRITE).store_string(text)
