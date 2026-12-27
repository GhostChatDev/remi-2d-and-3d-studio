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
	_whole("low", _text("Low and Slow", _with_sign(ways[0], "b"), 0, "tin").merged({"moves": _moves(), "noises": {"jump": {"kind": "zap", "high": 80}, "light": {"kind": "bell"}}}), ["kits= pic , rig"], "Low and Slow")
	_own_moves("low")
	var sounds := FileAccess.get_file_as_string(_at("low/game/sounds.gd"))
	check("\t\"jump\": {\"kind\":\"zap\",\"high\":80,\"long\":50,\"slide\":50,\"rough\":50},\n\t\"light\": {\"kind\":\"bell\"" in sounds, "low: his own sounds stand in game/sounds.gd, one on a line")
	_put("low/game/data.gd", RegEx.create_from_string("\"jump_height\": [0-9.]+").sub(FileAccess.get_file_as_string(_at("low/game/data.gd")), "\"jump_height\": 84.0"))
	check(_command(_at("low"), ["check", "tests/test_rules"]) == 0, "low: its rules hold with the smallest hop there is%s" % ("" if "CHECK: PASS" in said else "\n" + said))
	var data := FileAccess.get_file_as_string(_at("low/game/data.gd"))      # two sliders between the ends: a jump of two bodies and a half, and a shake that is over at once
	for number: Array in [["\"jump_height\"", "187.68"], ["\"rise_steps\"", "20"], ["\"fall_ratio\"", "1.5"], ["\"apex_part\"", "0.5"], ["const SHAKE: float", "0.1"]]:
		data = RegEx.create_from_string("(%s(?::| =) )[0-9.]+" % number[0]).sub(data, "${1}" + number[1])
	_put("low/game/data.gd", data)
	check("187.68" in data and "SHAKE: float = 0.1" in data and _command(_at("low"), ["check", "tests/test_rules"]) == 0, "low: and with a high jump and hardly any shake%s" % ("" if "CHECK: PASS" in said else "\n" + said))
	ways.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.feel.jump - a.feel.air < b.feel.jump - b.feel.air)
	_whole("long", _text("Long in the Air", _with_sign(ways[-1], "."), 100, "nettle"), [], "Long in the Air")
	var hall: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(home.path_join("web/remi/tests/godot/starts.json"))).filter(func(s: Dictionary) -> bool: return s.id == "hall")[0]
	_whole("hall", hall.game.merged({"remi": 1, "name": "Hall of Hammers", "way": hall.way}, true), [], "Hall of Hammers")      # its blows throw the bot into pits that no way touches
	check("it wins against everybody in the room too" in _words("hall", "tests/test_play.gd"), "hall: the bot climbs out of the pits and wins")


## The same room with another sign in place of a: most rooms that somebody draws do not teach how to run, and many teach nothing.
func _with_sign(from: Dictionary, sign_: String) -> Dictionary:
	return from.merged({"room": from.room.map(func(line: String) -> String: return line.replace("a", sign_))}, true)


## A text as Keep saves it, with weight and shake at one end.
func _text(called: String, from: Dictionary, end: int, look: String) -> Dictionary:
	var feel: Dictionary = (from.feel as Dictionary).merged({"blow": end, "shake": end}, true)
	return {"remi": 1, "name": called, "hero": {"look": look}, "world": {"mood": "ember", "time": "night"}, "feel": feel, "sound": {"tune": "none"}, "room": from.room, "way": from.way}


## The run leans back and the first blow comes from high up, as somebody pulled them in the tool Moves.
func _moves() -> Dictionary:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(home.path_join("web/remi/choices.json"))).moves
	for key: Dictionary in all.run.keys:
		key.pose.lean = -12.0
	all.sword_1.keys[3].pose.hand_n = [0.1, -0.95]
	return {"run": all.run.keys, "sword_1": all.sword_1.keys}


func _own_moves(folder: String) -> void:
	var made: GDScript = GDScript.new()
	var body_text := FileAccess.get_file_as_string(_at(folder + "/game/hero_body.gd"))      # here nobody knows the classes of that game: the one that it leans on is named
	made.source_code = body_text.replace("const BODY", "const GameMoves = preload(\"%s\")\nconst BODY" % _at(folder + "/game/moves.gd"))
	var all: Array = made.get_script_constant_map().BODY.own_moves.keys() if made.reload() == OK else []
	check(all.slice(-3) == ["cheer", "run", "sword_1"] and "turn_away" in all and "lift_light" in all, "%s: the body of the hero has guard and arrival, his dance and his own moves" % folder)
	var body := DrwBody.make(made.get_script_constant_map().BODY)
	check(body.problems().is_empty() and body.move("run").pose(5.0).lean < 0.0 and body.move("jump").pose(5.0).lean > 0.0, "%s: they play, and the others are those of the library" % folder)
	var sheet: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_at(folder + "/art/hero.json")))
	check(sheet.body == body.mark() and sheet.points.sword_1.active[0].hand[1] < -45.0, "%s: and they are in the pictures of the game" % folder)


func _refuse() -> void:
	_put("empty.json", "{}")
	_put("good.json", JSON.stringify({"remi": 1}))
	var good := "from=" + _at("good.json")
	check(_new("no", ["from=" + _at("nowhere.json")]) == 1 and "no text of Remi Studio" in said, "a file that is not there is refused")
	check(_new("no", ["from=" + _at("empty.json")]) == 1 and "no text of Remi Studio" in said, "a file with something else in it is refused")
	check(_new("no", [good, "kits=nobody"]) == 1 and "'nobody'" in said, "from= does not hide a kit that is not there")
	check(_new("no", [good, good]) == 2 and _new("no", ["kits=rig", good, "kits=pic"]) == 2, "each of the two words stands there once")
	check(not DirAccess.dir_exists_absolute(_at("no")), "and none of them left a folder behind")
	var remi: RefCounted = load(home.path_join("tools/remi.gd")).new()
	remi.read(home, _at("good.json"))
	check(remi.notes.is_empty(), "a text that leaves out the room gets the first one, and nobody is told that a room was mended %s" % [remi.notes])
	_put("broken.json", JSON.stringify({"remi": 1, "room": "a yard"}))
	check(remi.read(home, _at("broken.json")).get("room", []).size() == 24 and remi.notes.size() == 1, "a room that is none is mended, and that is said %s" % [remi.notes])


## One command, then the tests of the new game that play its room and press its buttons.
func _whole(folder: String, text: Dictionary, more: Array, called: String) -> void:
	_put(folder + ".json", JSON.stringify(text))
	var code := _new(folder, ["from=" + _at(folder + ".json")] + more)
	check(code == 0 and "\"%s\" can be played" % called in said, "%s: one command, it takes its name from the text%s" % [folder, "" if code == 0 else "\n" + said])
	var facts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_at(folder + "/studio.json")))
	check(facts.kits.has("rig") == not more.is_empty() and facts.kits.has("pic") == not more.is_empty() and facts.kits.has("action"), "%s: the kits of the start, and those of kits= only when asked for" % folder)
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_at(folder + "/remi.json")))
	check(kept.room == text.room and kept.feel.blow == text.feel.blow and kept.hero.look == text.hero.look, "%s: remi.json stays in the game as it was" % folder)
	var agents := FileAccess.get_file_as_string(_at(folder + "/AGENTS.md"))
	var way := RegEx.create_from_string("(?i)in the studio, `([^`]+)`").search(agents)          # how long the way to the studio is, is up to the machine
	check(way != null and agents.replace(way.get_string(1), "").length() <= 3000, "%s: AGENTS.md has at most 3,000 characters, without the way to the studio" % folder)
	check("keep it" in FileAccess.get_file_as_string(_at(folder + "/AGENTS.md")) and FileAccess.get_file_as_string(_at(folder + "/README.md")).begins_with("# " + called), "%s: a helper reads what to keep, a person how to open it" % folder)
	code = _command(_at(folder), ["check", "tests/test_rules", "tests/test_play"])
	check(code == 0 and "CHECK: PASS (2 tests" in said, "%s: a bot reaches the light, and its rules hold with these numbers%s" % [folder, "" if code == 0 else "\n" + said])


## What one test of a made game says.
func _words(folder: String, test: String) -> String:
	var out: Array = []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", _at(folder), "--fixed-fps", "60", "-s", test], out, true)
	return out[0]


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
