extends RefCounted
## What somebody chose in Remi Studio (remi.json, web/remi) as a whole Godot game, for tools/studio.gd:
##   godot --headless -s tools/studio.gd -- new side-action ../my-game "Moss Bell" from=remi.json
## The starter is copied as always; dress() then writes name, hero, colours, room, feel and sound into the files of the game, each at one exact place, and
## bake() paints hero, place and tune anew. A place that is not there any more is told, never skipped: then starter and this file have to meet again.

const WEB: String = "web/remi"
const GLAD: String = "var glad: bool = false                 # he has reached the light and dances: the move \"cheer\" in hero_body.gd\n"
const KEEP: String = """## Chosen by the person: keep it
Name, hero, colours, moves, room, feel, sounds and tune come from Remi Studio (`remi.json`) and stand in `game/` already. Change none of it unasked.
The foe is still everybody's. Its look: `BODY` in `game/foe_body.gd`.
1. See: `godot --headless -s kit/draw/tools/draw.gd -- body=game/foe_body.gd look=shots/look.png clips=idle,run`, LOOK, change, again.
2. Bake: the same with `out=art/foe` instead of `look=` and `clips=`, then `godot --headless --import`. The hero: `hero_body.gd`, `art/hero`. Before that `check` is red.

"""
const README: String = """# %s

A small game seen from the side, made in Remi Studio. This folder is all of it: code, pictures, sounds and tests.

1. Get Godot 4.7, the standard one. It is free: https://godotengine.org/download
2. Open it, press Import and choose `project.godot` in this folder. The first time it reads all the pictures, that takes a minute.
3. F5 plays it.

| To change | Look in |
|---|---|
| Speeds, jumps, blows, the room | `game/data.gd` |
| The hero: colours, moves | `game/hero_body.gd`; its first lines say how to paint him anew |
| The place behind | `game/place.gd` |
| Foes, coins, the light | `game/foe.gd`, `game/coins.gd`, `game/room.gd` |
| Title and menus | `game/hud.gd`, `game/main.gd` |

`kit/` holds the tools that the game runs on. Leave them as they are and write your own rules in `game/`.
All tests: `godot --headless -s tools/studio.gd -- check`. A page for the web: `godot --headless --export-release Web build/index.html`.
An AI app reads `AGENTS.md` first. `remi.json` is your game for Remi Studio: Keep, Open a file.

Godot Engine is not ours. Its licence: https://godotengine.org/license
"""
const FEEL_TAIL: String = "\t\t\tf.set(key, HERO[key])\n\treturn f"

var problems: Array[String] = []
var choices: Dictionary
var notes: Array[String] = []
var _studio: String
var _folder: String
var _draws: bool = true                # this kind of game has one room that somebody drew
var _all: RefCounted


## Reads and cleans the file. An empty Dictionary: it is no text of Remi Studio.
func read(studio: String, path: String) -> Dictionary:
	_studio = studio
	_all = load(studio.path_join(WEB).path_join("godot/choices.gd")).new(studio.path_join(WEB).path_join("choices.json"))
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not raw is Dictionary or not raw.has("remi"):
		return {}
	choices = _all.clean(raw)
	if raw.has("room") and not choices.has("road") and not choices.has("bout") and (not raw.room is Array or raw.room != choices.room):
		notes.append("the room was mended: walls all round, one start, one light")
	return choices


## True when nothing changes how the room is played: then the tests of the starter fit as they are.
func as_tested() -> bool:
	return not _all.is_drawn(choices.room, _kind()) and not _own_feel()


func _kind() -> String:
	return choices.get("kind", "side-action")


## Speed, jump or gun are not those that the starter was tested with.
func _own_feel() -> bool:
	return _all.numbers(choices.feel) != _all.numbers(_all.all.first.feel) or _times().keys().any(func(k: String) -> bool: return _times()[k] != (2.0 if k == "rival" else 1.0))      # the rival is a level, not how many times something


## The dials that only this kind of game has, as its TIMES: those of a gun, those of a castle.
func _times() -> Dictionary:
	var part := "halls" if choices.has("halls") else "bout" if choices.has("bout") else "gun"
	return _all.times(choices[part], _all.all.games[_kind()][part]) if choices.has(part) else {}


func dress(folder: String) -> void:
	_folder = folder
	_draws = "const ROOM: Array[String] = [" in _text("game/data.gd") and not choices.has("bout")      # a stage is no room that somebody drew
	_data()
	_hero()
	_place()
	_juice()
	_noises()
	_edit("game/main.gd", [['{"SOUND": 8, "MUSIC": 6,', '{"SOUND": %d, "MUSIC": %d,' % [choices.sound.loud, choices.sound.music]]])
	if _tune() != "":
		_write("game/tune.txt", FileAccess.get_file_as_string(_studio.path_join(_tune())))
	_tests()
	_write("remi.json", JSON.stringify(choices, "\t", false) + "\n")
	_edit("AGENTS.md", [[_part(_text("AGENTS.md"), "## First: give hero and foe a look of their own\n", "## Commands"), KEEP]])
	if not FileAccess.file_exists(_folder.path_join("README.md")):
		_write("README.md", README % choices.name)


## The text of the tune, below the studio, or "": there is none, or it is that of the starter.
func _tune() -> String:
	var own := "bridge" if _kind() == "duel" else "run"
	match choices.sound.tune:
		"none", own: return ""
		"run": return "starters/side-action/game/tune.txt"
	return WEB.path_join("godot/tunes/%s.txt" % choices.sound.tune)


## What has to be painted anew, as the words after `godot --headless` and what the studio calls it.
func bakes() -> Array[Dictionary]:
	var out: Array[Dictionary] = [
		{"name": "paint the hero", "args": ["-s", "kit/draw/tools/draw.gd", "--", "body=game/hero_body.gd", "out=art/hero"]},
		{"name": "paint the place", "args": ["-s", "kit/stage/tools/stage.gd", "--", "place=res://game/place.gd", "out=res://art/place"]}]
	if _tune() != "":
		out.append({"name": "play the tune", "args": ["-s", "kit/sound/tools/make_sounds.gd", "--", "res://game/tune.txt"]})
	return out


# --- the files of the game --------------------------------------------------------------------------------------------------------

func _data() -> void:
	var n: Dictionary = _all.numbers(choices.feel)
	var hero: Dictionary = _all.all.heroes[choices.hero.look]
	var text := _text("game/data.gd")
	var changes := [
		['"run_speed": 5.75,', '"run_speed": %s,' % n.run_speed],
		['"jump_height": 138.0, "rise_steps": 20, "fall_ratio": 1.5, "apex_part": 0.5, "jump_cut": 0.35,',
			'"jump_height": %s, "rise_steps": %d, "fall_ratio": %s, "apex_part": %s, "jump_cut": 0.35, "kick_height": %s, "kick_speed": %s,'
			% [n.jump_height, n.rise_steps, n.fall_ratio, n.apex_part, n.kick_height, n.kick_speed]],
		['"dash_speed": 10.0,', '"dash_speed": %s,' % n.dash_speed],
		[FEEL_TAIL, FEEL_TAIL.replace("\treturn f", "\tfor a: ActAttack in f.attacks.values():      # BLOW: how long the world stops and how far a foe flies\n"
			+ "\t\ta.freeze = maxi(roundi((a.freeze if a.freeze >= 0 else ActWeight.freeze(a.felt())) * BLOW), 2)\n\t\ta.knock *= sqrt(BLOW)\n\treturn f")],
		["const PRESET: String", "## How many times the tested weight of a blow and the tested shake of the picture. 1.0 is as tested.\n"
			+ "const BLOW: float = %s\nconst SHAKE: float = %s\nconst PRESET: String" % [n.BLOW, n.SHAKE]],
		[_part(text, "const FEEL: Dictionary = {\n\t", "\"signature\""), "const FEEL: Dictionary = {\n\t\"blade\": %s, \"ghost\": %s, " % [_list(hero.blade), _list(hero.ghost)]]]
	if _draws:
		changes.append([_part(text, "const ROOM: Array[String] = [\n", "]\n"), "const ROOM: Array[String] = [\n" + "".join(_room().map(func(l: String) -> String: return "\t\"%s\",\n" % l))])
	if choices.has("road"):
		_edit("game/road.gd", [[_part(_text("game/road.gd"), "const MANY: Dictionary = {", "}\n"), "const MANY: Dictionary = {" + ", ".join(choices.road.keys().map(func(k: String) -> String: return "\"%s\": %s" % [k, _all.many(choices.road)[k]]))]])
	if choices.has("bout"):
		var t := _times()
		_edit("game/bout.gd", [["const RIVAL: int = 2", "const RIVAL: int = %d" % roundi(t.rival)], [_part(_text("game/bout.gd"), "const TIMES: Dictionary = {", "}\n"), "const TIMES: Dictionary = {" + ", ".join(["health", "harm", "clock", "stage"].map(func(k: String) -> String: return "\"%s\": %s" % [k, t[k]]))]])
	if choices.has("gun") or choices.has("halls"):
		var times := _times()
		var file := "game/halls.gd" if choices.has("halls") else "game/kitchen.gd"
		_edit(file, [[_part(_text(file), "const TIMES: Dictionary = {", "}\n"), "const TIMES: Dictionary = {" + ", ".join(times.keys().map(func(k: String) -> String: return "\"%s\": %s" % [k, times[k]]))]])
	if _draws and not as_tested():
		var needs := RegEx.create_from_string("const WAY_NEEDS: Array\\[String\\] = \\[.*\\]").search(text)
		changes.append([needs.get_string() if needs != null else "const WAY_NEEDS", 'const WAY_NEEDS: Array[String] = %s' % _list(_needs())])
	if not _all.ink(choices.hero).is_empty():
		changes.append(["static var INK: Array = []  ", "static var INK: Array = %s  " % _list(_all.ink(choices.hero))])
	if _all.arm(choices.hero) != "saber":
		changes.append(['static var WEAPON: String = "saber"', 'static var WEAPON: String = "%s"' % _all.arm(choices.hero)])
	if choices.has("gun") and _all.gun_of(choices.hero) != "pistol":
		_edit("game/kitchen.gd", [['static var ARM: String = "pistol"', 'static var ARM: String = "%s"' % _all.gun_of(choices.hero)]])
	if choices.has("things"):
		changes.append(["const THINGS: Array = []  ", "const THINGS: Array = [\n%s]  " % "".join(choices.things.map(func(t: Dictionary) -> String: return "\t%s,\n" % JSON.stringify(t, "", false)))])
	if choices.sound.tune == "none":
		changes.append(['const MUSIC: String = "res://game/tune.res"', 'const MUSIC: String = ""'])
	_edit("game/data.gd", changes)
	if _draws and not as_tested():         # the rules are tested in a room that is made for it, so this one may be changed
		_edit("game/data.gd", [["const ROOM: Array[String]", "static var ROOM: Array[String]"]])
		_lost_hints()


## The room of the start keeps the marks of its bot; a drawn one has a way of its own.
func _room() -> Array:
	var out: Array = choices.room.duplicate()
	if not as_tested():
		return out
	var lines: PackedStringArray = _part(_text("game/data.gd"), "const ROOM: Array[String] = [\n", "]\n").split("\n").slice(1)
	for y in out.size():
		var sign_ := lines[y].strip_edges().trim_prefix("\"")
		for x in (out[y] as String).length():
			if sign_[x] in "123456789ABCDEF" and out[y][x] == ".":
				out[y] = out[y].left(x) + sign_[x] + out[y].substr(x + 1)
	return out


## Hints whose letter somebody drew over are gone from HINTS too.
func _lost_hints() -> void:
	var whole := "".join(choices.room)
	var text := _text("game/data.gd")
	for m in RegEx.create_from_string("\"([abcdeh])\": \\{\"press\": .*?\\},? ?").search_all(text):
		if not m.get_string(1) in whole:
			text = text.replace(m.get_string(), "")
	_write("game/data.gd", text)


## Dash and wall, if the way asks for them.
func _needs() -> Array:
	var bits := 0
	for leg: Array in choices.way:
		for press: Array in (leg[2] if leg.size() > 2 else []):
			bits |= int(press[0])
	return ["dash"] if bits & 128 else []


func _hero() -> void:
	var look: String = choices.hero.look
	var text := _text("game/hero_body.gd") if look == "wanderer" else FileAccess.get_file_as_string(_studio.path_join(WEB).path_join("godot/heroes/%s.gd" % look))
	_write("game/hero_body.gd", files(own_moves(recoloured(text, choices.hero, _all), dance(_all).merged(choices.moves, true), _all)))
	_edit("game/hero.gd", [["\n\nfunc _init() -> void:\n", "\n" + GLAD + "\n\nfunc _init() -> void:\n"]])
	_edit("game/main.gd", [["\tmode = how\n", "\tmode = how\n\troom.hero.glad = how == Mode.WON\n"]])


## The move that is not in the library: what he does when he has reached the light. Every hero of Remi Studio has it.
static func dance(all: RefCounted) -> Dictionary:
	return {"cheer": all.all.moves.cheer.keys}


## The moves that lie in files of the game, the same for every hero of Remi Studio: guard, fall and arrival (moves.gd), how he shoots (aims.gd), those of a duel
## (steps.gd). Those that somebody made by hand stand in the text already. The poses that they need are named one by one beside them.
func files(text: String) -> String:
	var poses := ""
	for one: Array in [["game/moves.gd", "GameMoves", "guard, fall and arrival"], ["game/aims.gd", "GameAims", "how he shoots"], ["game/steps.gd", "GameSteps", "guard, low cut, throw, falling and getting up"]]:
		if not FileAccess.file_exists(_folder.path_join(one[0])):
			continue
		text = RegEx.create_from_string("\t\"own_moves\": %s\\.ALL,.*\n" % one[1]).sub(text, "")
		var part := _text(one[0]).get_slice("const FOE", 0)
		var lines := "\t\t# %s: %s\n" % [one[2], one[0].get_file()]
		for m in RegEx.create_from_string("(?m)^\t\"(\\w+)\": \\{\"phases\"").search_all(part):
			if not choices.moves.has(m.get_string(1)):
				lines += "\t\t\"%s\": %s.ALL.%s,\n" % [m.get_string(1), one[1], m.get_string(1)]
		text = text.replace("\t\"own_moves\": {\n", "\t\"own_moves\": {\n" + lines)
		if "const POSES" in part:
			for m in RegEx.create_from_string("(?m)^\t\"(\\w+)\": \\{(?!\"phases\")").search_all(part):
				poses += "\"%s\": %s.POSES.%s, " % [m.get_string(1), one[1], m.get_string(1)]
	return text.replace("\t\"own_moves\": {\n", "\t\"own_poses\": {%s},\n\t\"own_moves\": {\n" % poses.trim_suffix(", ")) if poses != "" else text


## The text of a body with the ramps in the chosen colours. The comments behind them stay.
static func recoloured(text: String, hero: Dictionary, all: RefCounted) -> String:
	var own := ramps_of(text)
	var now: Dictionary = all.hero_ramps(hero, own)
	for name: String in own:
		text = text.replace("\"%s\": %s" % [name, _list(own[name])], "\"%s\": %s" % [name, _list(now[name])])
	return text


## The text of a body with the moves that somebody made by hand, one pose on a line. The words: kit/draw/drw_moves.gd.
static func own_moves(text: String, moves: Dictionary, all: RefCounted) -> String:
	if moves.is_empty():
		return text
	var out := "\t# Moves from Remi Studio: his dance, and those that somebody made by hand in place of those of the library. See one: kit/draw/tools/see.sh run game/hero_body.gd\n\t\"own_moves\": {\n"
	for clip: String in moves:
		var move: Dictionary = all.kit_move(clip, moves[clip])
		var keys: Array = move.keys
		move.erase("keys")
		out += "\t\t\"%s\": %s, \"keys\": [\n" % [clip, JSON.stringify(move, "", false).trim_suffix("}")]
		out += ",\n".join(keys.map(func(k: Array) -> String: return "\t\t\t" + JSON.stringify(k, "", false))) + "]},\n"
	return text.replace("const BODY: Dictionary = {\n", "const BODY: Dictionary = {\n" + out + "\t},\n")


static func ramps_of(text: String) -> Dictionary:
	var out := {}
	for m in RegEx.create_from_string("\"(\\w+)\": (\\[\"#[0-9a-f]{6}\"(?:, \"#[0-9a-f]{6}\"){4}\\])").search_all(text):
		out[m.get_string(1)] = JSON.parse_string(m.get_string(2))
	return out


func _place() -> void:
	var ramps: Dictionary = _all.world_ramps(choices.world)
	var text := _text("game/place.gd")
	var changes := []
	for name: String in ramps:
		var old := RegEx.create_from_string("\"%s\": \\[\"#[^\\]]*\\]" % name).search(text)
		changes.append([old.get_string() if old != null else "ramp " + name, "\"%s\": %s" % [name, _list(ramps[name])]])
	var pivot := RegEx.create_from_string("\\+ GameData\\.PICTURE\\.y - \\d+\\]").search(text)
	changes.append([pivot.get_string() if pivot != null else "+ GameData.PICTURE.y - 1750]", "+ GameData.PICTURE.y - %d]" % int(_all.all.times[choices.world.time].high)])
	_edit("game/place.gd", changes)


func _juice() -> void:
	_copy("juice.gd", "game/juice.gd")
	_edit("game/room.gd", [["\tvar juice := ActJuice.new()\n", "\tvar juice := GameJuice.new()\n"]])


## Sounds made by hand, as numbers: game/sounds.gd works them out.
func _noises() -> void:
	_copy("sounds.gd", "game/sounds.gd")
	var lines := PackedStringArray()
	for id: String in choices.noises:
		lines.append("\t\"%s\": %s," % [id, JSON.stringify(choices.noises[id], "", false)])
	if not lines.is_empty():
		_edit("game/sounds.gd", [["const MINE: Dictionary = {}", "const MINE: Dictionary = {\n%s}" % "\n".join(lines).trim_suffix(",")]])
	_edit("game/hero.gd", [["\tSndLayers.listen(self, GameArmory.voice({})) ", "\tSndLayers.listen(self, GameArmory.voice(GameSounds.hero)) "]])
	_edit("game/foe.gd", [["SndLayers.listen(f, {\"as\": \"foe\"})", "SndLayers.listen(f, GameSounds.foe)"]])


func _tests() -> void:
	var base := FileAccess.file_exists(_folder.path_join("tests/test_base.gd"))      # a duel has none
	if base and choices.sound.loud != 8:            # the test of the menu begins at the number it was written for
		_edit("tests/test_base.gd", [["func _pause() -> void:\n\tawait _again()\n", "func _pause() -> void:\n\tawait _again()\n\tgame.settings.SOUND = 8\n\tgame._apply()\n"]])
	if base:
		_edit("tests/test_base.gd", [["check(ActJuice.current.trauma > 0.0 and", "check((ActJuice.current.trauma > 0.0 or ActWeight.SHAKE[1] * GameData.SHAKE <= ActJuice.FADE) and"]])      # who chose no shake gets none, and a very small one is over in the same step
	if _own_feel() and "const OWN_FEEL: bool = false" in _text("tests/test_rules.gd"):      # there is no practice room for a run: its pieces are tried with these numbers
		_edit("tests/test_rules.gd", [["const OWN_FEEL: bool = false", "const OWN_FEEL: bool = true"]])
	if not _draws or as_tested():
		return
	if choices.way.is_empty():
		notes.append("nobody has found a way through this room yet, so its test is red: open it in Remi Studio, or make the way easier")
	_copy("way_bot.gd", "tests/way_bot.gd")
	if _kind() == "side-action":
		_copy("drawn/test_play.gd", "tests/test_play.gd")
	else:                                  # the way is walked by the bot of the first game, the fights are fought by that of this kind
		_write("tests/game_bot.gd", FileAccess.get_file_as_string(_studio.path_join("starters/side-action/tests/bot.gd")))
		_copy("drawn/test_play_%s.gd" % _kind(), "tests/test_play.gd")
	_write("tests/way.json", JSON.stringify(choices.way) + "\n")
	var before := FileAccess.get_file_as_string(_studio.path_join("starters/%s/game/data.gd" % _kind()))
	var practice := ["var held: int = 0\n", "var held: int = 0\n## The rules are tested in the room of the starter: flat, with a foe and a wall. The room of the game is played in test_play.gd.\n"
		+ "const PRACTICE: Array[String] = [\n%s]\n" % _part(before, "const ROOM: Array[String] = [\n", "]\n").trim_prefix("const ROOM: Array[String] = [\n")]
	_edit("tests/test_base.gd", [practice, ["\t_place()\n", "\t_place()\n\tGameData.ROOM = PRACTICE\n\tawait _again()\n"]])
	if _kind() != "side-action":           # its rules look for a flat piece themselves
		_edit("tests/test_rules.gd", [practice, ["\t_data()\n", "\tGameData.ROOM = PRACTICE\n\t_data()\n"]])
		return
	_edit("tests/test_rules.gd", [practice, ["\tawait _legs()\n", "\tGameData.ROOM = PRACTICE\n\tawait _again()\n\tawait _legs()\n"],
		["check(map.spawns.has(\"G\") and map.spawns.has(\"f\") and map.spawns.has(\"1\"), \"the room has a goal G, a foe f and marks for the bot\")",
			"check(map.spawns.has(\"G\") and map.spawns.has(\"P\"), \"the room has a start P and a goal G\")"],
		["\tcheck(seen.grow(-8.0).has_point(room.goal), \"the goal is on the first picture\")\n", "\tcheck(Rect2(room.map.area()).has_point(room.goal), \"the goal is in the room\")\n"]])
	if not _on_first_picture():
		notes.append("the light is not on the first picture. The great ones show early where one wants to go")


func _on_first_picture() -> bool:
	var at := {}
	for y in choices.room.size():
		for letter: String in ["P", "G"]:
			if letter in choices.room[y]:
				at[letter] = Vector2i(choices.room[y].find(letter), y)
	return absi(at.G.x - at.P.x) < 12 and at.P.y - at.G.y in range(-3, 8)


# --- helpers ----------------------------------------------------------------------------------------------------------------------

func _text(file: String) -> String:
	return FileAccess.get_file_as_string(_folder.path_join(file)).replace("\r\n", "\n")


func _edit(file: String, changes: Array, more: String = "") -> void:
	var text := _text(file)
	for c: Array in changes:
		if text.count(c[0]) != 1:
			problems.append("%s: this has to stand there once, but stands there %d times: %s" % [file, text.count(c[0]), (c[0] as String).get_slice("\n", 0).left(90)])
		text = text.replace(c[0], c[1])
	_write(file, text + more)


func _write(file: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(_folder.path_join(file).get_base_dir())
	var f := FileAccess.open(_folder.path_join(file), FileAccess.WRITE)
	if f == null:
		problems.append("can not write " + file)
	else:
		f.store_string(text)


func _copy(from: String, to: String) -> void:
	_write(to, FileAccess.get_file_as_string(_studio.path_join(WEB).path_join("godot").path_join(from)))


## The piece of a text from `begin` up to the next `end`, without the end.
static func _part(text: String, begin: String, end: String) -> String:
	var from := text.find(begin)
	var to := text.find(end, from + begin.length())
	return text.substr(from, to - from) if from >= 0 and to >= 0 else begin + "?"


static func _list(of: Array) -> String:
	return "[" + ", ".join(of.map(func(v: Variant) -> String: return "\"%s\"" % v)) + "]"
