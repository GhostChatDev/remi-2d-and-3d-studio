extends RefCounted
## The shelf of checked outside art and add-ons (shelf/shelf.json and one file each in shelf/items/), for tools/studio.gd:
##   godot --headless -s tools/studio.gd -- shelf [words]                lists the items with these words in name, kind or text, and where their picture lies; one name shows how to use it
##   godot --headless -s tools/studio.gd -- add <item> [game folder]     copies an item and what it needs into art/shelf/ of the game, with its licence and its credit line
##                                                                       an add-on goes into addons/ and gets its lines in project.godot (tools/addon.gd)
## The licences ask for one thing: that their text goes out with the game. `add` writes all of them into THIRD-PARTY.txt and sees that every export takes it along.
## Both also work inside a game made by the studio. An item under a licence that is not in LICENCES, or whose maker is not thanked as it asks, is refused.

## A body in a 2D game: a whole script. %s is its file and its name.
const PIXELS: Array[String] = [
	"extends SceneTree",
	"func _initialize() -> void: _bake.call_deferred()",
	"func _bake() -> void:",
	"	var body := ShfBody.make(load(\"res://art/shelf/%s\"))                  # then hold() and shape() as above",
	"	var clips := {\"Idle\": {\"loop\": 6}, \"Running_A\": {\"loop\": 8}, \"1H_Melee_Attack_Chop\": {\"startup\": 3, \"active\": 1, \"recovery\": 3}}",
	"	SprBake.save(await SprBake.sheet(self, body, body.snap, {\"height_px\": 40, \"body_m\": 2.2, \"clips\": clips}), \"res://art/%s\")",
	"	quit()",
]

const KINDS: Array[String] = ["body", "people", "moves", "props", "shader", "texture", "sounds", "letters"]      # beside "addon" and "listed"
## The licences that may lie here, each with words that stand in its text. All of them allow a game that is sold.
const LICENCES: Dictionary = {
	"CC0-1.0": ["CC0 1.0 Universal", "Creative Commons Zero, CC0"],
	"MIT": ["Permission is hereby granted, free of charge"],
	"BSD-2-Clause": ["Redistribution and use in source and binary forms"],
	"BSD-3-Clause": ["Redistribution and use in source and binary forms"],
	"Apache-2.0": ["Apache License"],
	"OFL-1.1": ["SIL OPEN FONT LICENSE Version 1.1"],
	"CC-BY-4.0": ["Attribution 4.0 International"],
}
## What CC-BY-4.0 wants to be told in `credit`, and how each part is known.
const BY: Dictionary = {"the title in quotes": "\"[^\"]+\"", "its maker (by ...)": "(?<!changed )\\bby \\S", "a link": "https?://\\S+", "the licence (CC BY 4.0)": "CC[ -]BY[ -]4\\.0", "what we did to it (changed by us: ...)": "changed by us"}
const NOTICES: String = "THIRD-PARTY.txt"
const HEAD: String = "This game holds work of others. Here is who made what, each with the whole text of its licence.\nThis file must go out with the game: see include_filter in export_presets.cfg.\n"

var studio: String


func run(a_studio: String, words: Array, here: String) -> int:
	studio = a_studio
	if words[0] == "shelf":
		return _list(words.slice(1))
	if words.size() == 2:
		return _add(words[1], here)
	if words.size() == 3:
		return _add(words[1], (words[2] if (words[2] as String).is_absolute_path() else here.path_join(words[2])).simplify_path())
	return _no("say what to add: add <item> [game folder]. `shelf` lists the items")


## Every finished item: the list, then the files in shelf/items/ by name. What is not finished is left out, so that nobody else has to wait for it: broken().
static func items(a_studio: String) -> Array:
	return _read(a_studio, [])


## The entries that are left out, each with its file and what is wrong with it.
static func broken(a_studio: String) -> Array[String]:
	var told: Array[String] = []
	_read(a_studio, told)
	return told


static func _read(a_studio: String, told: Array[String]) -> Array:
	var out: Array = []
	for one: Dictionary in _json(a_studio.path_join("shelf/shelf.json"), told).get("items", []):
		_take(one, "shelf.json: %s" % one.get("name", "an entry"), out, told)
	for file in own_files(a_studio):
		var one := _json(file, told)
		if one.is_empty():
			continue
		var name := "items/" + file.get_file()
		if str(one.get("name", "")) not in ["", file.get_file().get_basename()]:
			told.append("%s: its `name` is %s, but must be that of the file" % [name, one.name])
		else:
			_take(one, name, out, told)
	return out


static func _take(one: Dictionary, name: String, out: Array, told: Array[String]) -> void:
	var why := lacks(one)
	if why == "" and out.any(func(there: Dictionary) -> bool: return there.name == one.name):
		why = "the name %s stands twice" % one.name
	if why == "":
		out.append(one)
	else:
		told.append("%s: %s" % [name, why])


## What an entry does not say, or nothing. Without all of this nobody can show it, and nobody knows whether it may go into a game.
static func lacks(item: Dictionary) -> String:
	var must := ["name", "kind", "says", "when", "licence", "from", "commit"]
	match item.get("kind"):
		"listed":
			must += ["tag", "note"]
		"addon":
			must += ["look", "not", "ours", "folder", "credit", "use", "mind", "count", "size_kb"]
		_:
			must += ["credit", "needs", "files", "size_kb", "use"]
	var out: Array = must.filter(func(field: String) -> bool: return not _says(item, field)).map(func(field: String) -> String: return "`%s`" % field)
	var also: Variant = item.get("also", [])
	if not also is Array or not (also as Array).all(func(one: Variant) -> bool: return one is Dictionary and _says(one, "credit")):
		out.append("`credit` for each maker in `also`")
	return "" if out.is_empty() else "no " + ", no ".join(out) + (" (tools/tables.gd writes it)" if out == ["`files`", "`size_kb`"] else "")


## Is the field there, and is it text, a list or a number as it must be? Who is not thanked (an empty credit) is told by why_not.
static func _says(item: Dictionary, field: String) -> bool:
	var it: Variant = item.get(field)
	if field in ["needs", "files", "use", "mind"] or field == "credit" and item.get("kind") == "addon":
		return it is Array
	return it is float or it is int if field in ["count", "size_kb"] else it is String and (field == "credit" or (it as String).strip_edges() != "")


## The items that are files of their own.
static func own_files(a_studio: String) -> Array[String]:
	var out: Array[String] = []
	var folder := a_studio.path_join("shelf/items")
	if DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):
			if file.get_extension() == "json":
				out.append(folder.path_join(file))
	return out


static func _json(path: String, told: Array[String]) -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		told.append("%s: no valid JSON, line %d: %s" % [path.get_slice("/shelf/", path.get_slice_count("/shelf/") - 1), json.get_error_line() + 1, json.get_error_message()])
	elif not json.data is Dictionary or (json.data as Dictionary).is_empty():
		told.append("%s: no entry in it" % path.get_slice("/shelf/", path.get_slice_count("/shelf/") - 1))
	return json.data if json.data is Dictionary else {}


## Whose work an item is: [{from, commit, licence, credit, file}], `file` as seen from the game. Most have one maker; more of them stand in "also".
static func sources(item: Dictionary) -> Array:
	if item.kind == "addon":
		return item.credit.map(func(line: Array) -> Dictionary: return {"from": item.from, "commit": item.commit, "licence": item.licence, "credit": line[0], "file": "addons/%s/%s" % [item.folder, line[1]]})
	return ([item] + item.get("also", [])).map(func(one: Dictionary) -> Dictionary:
		return {"from": one.get("from", item.from), "commit": one.get("commit", item.commit), "licence": one.get("licence", item.licence), "credit": one.get("credit", ""),
			"file": "art/shelf/%s/%s" % [item.name, one.get("licence_file", "LICENSE.txt")]})


## Why an item may not go into a game, or nothing. `there` is the folder that holds art/shelf/ or addons/ with its files.
## Every licence that is named must be on our list and lie there with its text; whoever is not sure, says no.
static func why_not(item: Dictionary, there: String) -> String:
	if lacks(item) != "":
		return "its entry is not finished: " + lacks(item)
	var open := {}                                                       # licences whose text was not seen yet
	for one: Dictionary in sources(item):
		var named := licences(one.licence)
		for licence in named:
			if not LICENCES.has(licence):
				return "its licence, %s, is not one that we take: %s" % [one.licence, ", ".join(LICENCES.keys())]
			open.get_or_add(licence, true)
		var text := FileAccess.get_file_as_string(there.path_join(one.file)) if FileAccess.file_exists(there.path_join(one.file)) else ""
		var seen := named.filter(func(licence: String) -> bool: return LICENCES[licence].any(func(some: String) -> bool: return some in text))
		if seen.is_empty():
			return "%s does not hold the text of the licence %s" % [one.file, one.licence]
		for licence: String in seen:
			open[licence] = false
		if (one.credit as String).strip_edges() == "":
			return "no credit line thanks %s" % one.from
		if "CC-BY-4.0" in seen:
			var less := BY.keys().filter(func(part: String) -> bool: return RegEx.create_from_string(BY[part]).search(one.credit) == null)
			if not less.is_empty():
				return "CC-BY-4.0 wants more in the credit line \"%s\": %s" % [one.credit, ", ".join(less)]
	var missing := open.keys().filter(func(licence: String) -> bool: return open[licence])
	return "" if missing.is_empty() else "the text of its licence %s lies nowhere in it" % " and ".join(missing)


## The licences in a line such as "MIT, two fonts OFL-1.1".
static func licences(line: String) -> Array:
	return Array(line.split(",")).map(func(part: String) -> String: return part.strip_edges().get_slice(" ", part.strip_edges().count(" ")))


func _items() -> Array:
	return items(studio)


func _find(name: String) -> Dictionary:
	for item: Dictionary in _items():
		if (item.name as String).to_lower() == name.to_lower():
			return item
	return {}


func _list(words: Array) -> int:
	if words.size() == 1 and not _find(words[0]).is_empty():
		_show(_find(words[0]))
		return 0
	var hits := {}                                                   # how many of the words -> items
	for item in _items():
		var text := " ".join([item.name, item.kind, item.says, item.when]).to_lower()
		var has: int = words.reduce(func(sum: int, word: String) -> int: return sum + int(word.to_lower() in text), 0)
		hits.get_or_add(has, []).append(item)
	var most: int = hits.keys().max()
	if most == 0 and not words.is_empty():
		return _no("%snothing on the shelf has the words: %s.%s `shelf` alone lists everything" % [_unfinished(words[0]), " ".join(words), _near(words[0])])
	if most < words.size():
		print("Nothing has all the words. These have %d of the %d:" % [most, words.size()])
	var named: Array[String] = []
	for item: Dictionary in hits[most]:
		if item.kind == "listed" and words.is_empty():
			named.append(item.name)
			continue
		print("%-18s %-8s %8s  %s" % [item.name, item.kind, "%d kB" % item.size_kb if item.kind != "listed" else "", item.says])
		if not words.is_empty() and item.has("look"):
			print("  See it: " + studio.path_join("shelf").path_join(item.look))
	if not named.is_empty():
		print("Only named, not carried here: " + ", ".join(named))
	for told in broken(studio):
		print("NOTE   left out, not finished: shelf/%s" % told)
	print("\nshelf <name> shows how to use one, add <name> [game folder] puts it into a game")
	return 0


func _show(item: Dictionary) -> void:
	print("%s (%s)\n  %s\n  For: %s\n  Licence: %s, https://github.com/%s at %s" % [item.name, item.kind, item.says, item.when, item.licence, item.from, item.get("tag", item.commit)])
	if item.kind == "listed":
		print("  Commit: %s\n  It is not carried here. %s" % [item.commit, item.note])
		return
	for one: Dictionary in item.get("also", []):
		print("  Also from: https://github.com/%s at %s, %s" % [one.get("from", item.from), one.get("commit", item.commit), one.get("licence", item.licence)])
	if item.kind == "addon":
		print("  Not for: %s\n  Beside our kits: %s\n  See it: %s\n  Credit: %s\n  Lives in: res://addons/%s (%d files, %d kB)" % [item.not, item.ours, studio.path_join("shelf").path_join(item.look), "; ".join(item.credit.map(func(line: Array) -> String: return line[0])), item.folder, item.count, item.size_kb])
		if not item.plugin_on and item.plugin != "":
			print("  Only for a person who works in the Godot editor, off: Project Settings, Plugins, %s" % item.plugin)
		for trap: String in item.mind:
			print("  Mind: " + trap)
		print("  Use:\n    " + "\n    ".join(item.use))
		return
	for way: Array in [["look", "See it"], ["hear", "Hear it"]]:
		if item.has(way[0]):
			print("  %s: %s" % [way[1], studio.path_join("shelf").path_join(item[way[0]])])
	print("  Credit: %s\n  Files: %s (%d kB)%s" % ["; ".join(sources(item).map(func(one: Dictionary) -> String: return one.credit)), ", ".join(item.files.slice(0, 40)) + (" and %d more" % (item.files.size() - 40) if item.files.size() > 40 else ""),
		item.size_kb, "" if item.needs.is_empty() else ". Comes with: " + ", ".join(item.needs)])
	if item.has("kits"):
		print("  Works with the kit %s: copy it from %s" % [", ".join(item.kits), studio.path_join("proof/arcade/kit")])
	if sources(item).any(func(one: Dictionary) -> bool: return "CC-BY-4.0" in licences(one.licence)):
		print("  Mind: its licence wants the credit line where a player can read it, in the game or on its page")
	print("  Use:")
	for line: String in item.use:
		print("    " + line)
	if item.kind == "body":
		print("  Mind: in 3D nothing is seen without a Camera3D and a light in the scene")
		print("  In a 2D game: bake it to pixels once. Copy %s to kit/sprite, save these lines as tools/bake_%s.gd, and run it on a machine with a screen\n  (Linux without one: xvfb-run -a in front): godot --rendering-driver opengl3 --audio-driver Dummy -s tools/bake_%s.gd" % [studio.path_join("proof/arcade/kit/sprite"), item.name, item.name])
		print("    " + "\n    ".join(PIXELS) % ["%s/%s" % [item.name, item.files.filter(func(file: String) -> bool: return file.ends_with(".glb"))[0]], item.name])
		print("  Then import and play it: SprSheet.open(\"res://art/%s\").show_on(sprite, \"Running_A\", \"loop\", t)      t runs from 0 to 1, a Sprite2D stands at the feet" % item.name)


func _add(name: String, game: String) -> int:
	var item := _find(name)
	if item.is_empty():
		return _no(_unfinished(name) if _unfinished(name) != "" else "there is no '%s' on the shelf.%s `shelf` lists everything" % [name, _near(name)])
	if item.kind == "listed":
		return _no("%s is only named here, not carried: https://github.com/%s, %s. %s" % [item.name, item.from, item.tag, item.note])
	if not FileAccess.file_exists(game.path_join("project.godot")):
		return _no("%s is no Godot project. Say which game: add %s ../my-game" % [game, item.name])
	var all := _with_needs(item)
	for one: Dictionary in all:
		if one.has("missing"):
			return _no("%s needs %s, and that is not on the shelf. %s" % [item.name, one.missing, _unfinished(one.missing)])
		var why := why_not(one, studio.path_join("shelf/addons").path_join(one.name) if one.kind == "addon" else studio.path_join("shelf"))
		if why != "":
			return _no("%s may not go into a game: %s" % [one.name, why])
	if item.kind == "addon":
		return _add_addon(item, game)
	if DirAccess.dir_exists_absolute(game.path_join("art/shelf").path_join(item.name)):
		return _no("%s is there already: art/shelf/%s. To get it fresh, delete that folder first" % [item.name, item.name])
	var came: Array[String] = []
	for one: Dictionary in all:
		var to := game.path_join("art/shelf").path_join(one.name)
		if DirAccess.dir_exists_absolute(to):
			continue
		_copy(studio.path_join("shelf/art/shelf").path_join(one.name), to)
		for source: Dictionary in sources(one):
			_credit(game, source.from, source.credit, source.file)
		came.append(one.name)
	print("added %s in %s/art/shelf, thanks written into CREDITS.md, licences into %s" % [" and ".join(came), game, NOTICES])
	return _import(game, item)


## The item and all that it needs, and what these need.
func _with_needs(item: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = [item]
	for one in out:
		for need: String in one.get("needs", []):
			if not out.any(func(there: Dictionary) -> bool: return there.name == need):
				out.append(_find(need) if not _find(need).is_empty() else {"name": need, "missing": need})
	return out


func _add_addon(item: Dictionary, game: String) -> int:
	var addon: RefCounted = load(studio.path_join("tools/addon.gd")).new(studio.path_join("shelf/addons").path_join(item.name), game, item)
	if addon.why_not() != "":
		return _no(addon.why_not())
	addon.put()
	for line: String in addon.told:
		print(line)
	for source: Dictionary in sources(item):
		_credit(game, source.from, source.credit, source.file)
	print("added %s in %s/addons/%s, thanks written into CREDITS.md, licences into %s" % [item.name, game, item.folder, NOTICES])
	return _import(game, item)


## Godot reads the new files once; then the lines that show how to go on.
func _import(game: String, item: Dictionary) -> int:
	_ship(game)
	var out: Array = []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", game, "--import"], out, true)
	var bad := RegEx.create_from_string("(?m)^.*(SCRIPT ERROR|SHADER ERROR|Parse Error|^ERROR).*(\\n +at: .*)?").search_all(out[0])
	for line in bad.slice(0, 8):
		print("RED   " + line.get_string())
	_show(item)
	return mini(bad.size(), 1)


## One line for the maker, once, in CREDITS.md for people, and the whole licence, once, in THIRD-PARTY.txt for every copy of the game.
func _credit(game: String, from: String, credit: String, licence: String) -> void:
	_notice(game.path_join(NOTICES), "==== %s. https://github.com/%s\n" % [credit, from], FileAccess.get_file_as_string(game.path_join(licence)).replace("\r\n", "\n").strip_edges())
	var path := game.path_join("CREDITS.md")
	var text := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "# Credits\n\n"
	if credit in text:
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text.trim_suffix("\n") + "\n- %s. From https://github.com/%s, licence in %s\n" % [credit, from, licence])


## Work under a licence that is there already gets its line above that text.
func _notice(path: String, line: String, licence: String) -> void:
	var text := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else HEAD
	if line in text:
		return
	var at := text.find("\n" + licence + "\n")
	text = text.insert(at, line) if at >= 0 else text + "\n\n%s\n%s\n" % [line, licence]
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)


## Every export takes the licences along.
func _ship(game: String) -> void:
	var path := game.path_join("export_presets.cfg")
	if not FileAccess.file_exists(path):
		print("NOTE   this game has no export preset yet. When you make one: %s must be in its include filter, the licences ask for it" % NOTICES)
		return
	var before := FileAccess.get_file_as_string(path)
	var text := with_notices(before)
	if text != before:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(text)
		print("wrote  export_presets.cfg include_filter: %s, the licences ask for it" % NOTICES)
	for preset in without_notices(text):
		print("NOTE   the export \"%s\" leaves %s out (exclude_filter), but the licences ask that it goes along. Mend that filter" % [preset, NOTICES])


## export_presets.cfg in which each preset includes THIRD-PARTY.txt.
static func with_notices(presets: String) -> String:
	var lines := presets.split("\n")
	for i in lines.size():
		if lines[i].begins_with("include_filter=") and not _takes(lines[i]):
			var has := lines[i].get_slice("\"", 1)
			lines[i] = lines[i].replace("\"%s\"" % has, "\"%s\"" % (NOTICES if has.strip_edges() == "" else has + "," + NOTICES))
	return "\n".join(lines)


## The names of the presets whose exclude_filter throws it out again.
static func without_notices(presets: String) -> Array[String]:
	var out: Array[String] = []
	var name := ""
	for line in presets.split("\n"):
		if line.begins_with("name="):
			name = line.get_slice("\"", 1)
		elif line.begins_with("exclude_filter=") and _takes(line):
			out.append(name)
	return out


static func _takes(line: String) -> bool:
	return Array(line.get_slice("\"", 1).split(",")).any(func(one: String) -> bool: return NOTICES.matchn(one.strip_edges()) or ("res://" + NOTICES).matchn(one.strip_edges()))


func _copy(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for file in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(file), to.path_join(file))
	for sub in DirAccess.get_directories_at(from):
		_copy(from.path_join(sub), to.path_join(sub))


## Names that look like the word, else items that speak of it.
func _near(name: String) -> String:
	var alike := _items().filter(func(item: Dictionary) -> bool: return name.to_lower() in " ".join([item.name, item.says]).to_lower() or (item.name as String).similarity(name.to_lower()) > 0.45)
	alike.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.name as String).similarity(name) > (b.name as String).similarity(name))
	return " Did you mean %s?" % ", ".join(alike.slice(0, 3).map(func(item: Dictionary) -> String: return item.name)) if not alike.is_empty() else ""


## The word about an entry with this name that is not finished, or nothing.
func _unfinished(name: String) -> String:
	for told in broken(studio):
		if told.get_slice(":", 0) == "items/%s.json" % name.to_lower() or told.begins_with("shelf.json: %s:" % name):
			return "its entry is not finished. shelf/%s. " % told
	return ""


func _no(why: String) -> int:
	print("REFUSED: " + why)
	return 1
