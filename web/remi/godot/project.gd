class_name RemiProject
extends RefCounted
## The whole Godot project of a game, made inside the running page. tools/remi.gd of the studio, the very file that makes it on a computer, writes the
## choices into the plain project. The sheet of the hero, the colours of the place and the tune are those of the running game: nothing is painted here.
##   var p := RemiProject.new()
##   p.make("/remi/project.zip", choices, moves.pictures, tones)      then p.files: path -> bytes, only what is not as in the zip; p.problems, p.notes
## The zip (tools/build.js) has the plain project without its kits, and below studio/ what tools/remi.gd reads.
## tests/godot/test_project.gd compares it file by file with what `tools/studio.gd new ... from=remi.json` makes.

const TITLE: String = "Q7 Title"              # so the plain project is called, and "q7title" its id: tools/build.js
const TEXT: Array[String] = ["gd", "md", "json", "txt", "cfg", "godot", "tscn"]

static var lent: Array[String] = ["res://remi/tunes/", "/remi/tunes/"]      # where tunes lie: in the project, and where page/loader.js lays them in a browser

var files: Dictionary = {}
var problems: Array[String] = []
var notes: Array[String] = []


## pictures(clip) -> {"image", "phases", "json"}, or {}: see RemiMoves.pictures. tones: colour of each number on the sheet, as in the bridge.
func make(zip: String, choices: Dictionary, pictures: Callable, tones: PackedColorArray, sheet: String) -> void:
	var plain := ZIPReader.new()
	if plain.open(zip) != OK:
		problems.append("the plain project is not there")
		return
	var temp := DirAccess.create_temp("remi")          # gone with this
	var game := temp.get_current_dir().path_join("game_")
	var studio := temp.get_current_dir().path_join("studio")
	var before := {}
	for file in plain.get_files():
		if file.get_extension() in TEXT and not file.ends_with("/"):
			before[file] = plain.read_file(file)
			_store(studio.path_join(file.trim_prefix("studio/")) if file.begins_with("studio/") else game.path_join(file), before[file])
	_name(game, before, choices.name)
	_store(game.path_join("remi.json"), JSON.stringify(choices).to_utf8_buffer())
	var remi: RefCounted = load(studio.path_join("tools/remi.gd")).new()
	if remi.read(studio, game.path_join("remi.json")).is_empty():
		problems.append("these are no choices of Remi Game Studio")
		return
	remi.dress(game)
	problems.append_array(remi.problems)
	notes.append_array(remi.notes)
	_hero(game, sheet, pictures, tones)
	_place(game)
	if remi._tune() != "":
		var tune := tune_at(choices.sound.tune)
		if tune == "":
			problems.append("the tune did not come")
		else:
			files["game/tune.res"] = FileAccess.get_file_as_bytes(tune)
	for file in _all(game):
		var bytes := FileAccess.get_file_as_bytes(game.path_join(file))
		if bytes != before.get(file):
			files[file] = bytes


static func _store(file: String, bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(file.get_base_dir())
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f != null:
		f.store_buffer(bytes)


static func _all(folder: String, below: String = "") -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open(folder.path_join(below))
	dir.include_hidden = true
	for file in dir.get_files():
		out.append(below.path_join(file))
	for sub in dir.get_directories():
		out.append_array(_all(folder, below.path_join(sub)))
	return out


## The blanks of the starter are filled with TITLE in the plain project.
static func _name(game: String, before: Dictionary, title: String) -> void:
	var id := RegEx.create_from_string("[^a-z0-9]").sub(title.to_lower(), "", true)
	for file: String in before:
		var text: String = before[file].get_string_from_utf8() if not file.begins_with("studio/") else ""
		if TITLE in text or "q7title" in text:
			var written := title.c_escape() if file.get_extension() in ["godot", "cfg"] else title
			_store(game.path_join(file), text.replace(TITLE, written).replace("q7title", id if id != "" else "game").to_utf8_buffer())


## His sheet as DrwBake.bake paints it, picture for picture: cut, coloured, equal ones once, on shelves.
func _hero(game: String, sheet: String, pictures: Callable, tones: PackedColorArray) -> void:
	var body := DrwBody.open(game.path_join("game/hero_body.gd"))
	var json: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sheet + ".json"))
	json.erase("posed")
	json.merge({"clips": {}, "body": body.mark(), "image": "hero.png"}, true)
	for part: String in ["times", "ways", "points", "steps", "strides"]:      # the running sheet holds pictures for every kind of game: here only those of this body
		for clip: String in json[part].keys():
			if not body.moves().has(clip):
				json[part].erase(clip)
	var known := {}
	var unique: Array[Image] = []
	var places: Array[Array] = []
	var colours: Array[int] = []
	var table := PackedInt32Array()
	for c in tones:
		table.append(c.to_abgr32())
	for clip: String in body.moves():
		var from: Dictionary = pictures.call(clip)
		if from.is_empty():                # a move of his body that was never painted for this way of playing: as tools/remi.gd, without it
			continue
		for part: String in ["times", "ways", "points", "steps", "strides"]:
			if from.has("json") and not (part == "strides" and json[part].has(clip)):      # his feet go as far as his tested run goes
				json[part].erase(clip)
				json[part].merge(from.json[part])
		for phase: String in from.phases:
			for f: Array in from.phases[phase]:
				var used := {}
				var cut := _coloured(from.image, Rect2i(f[0], f[1], f[2], f[3]), table, used)
				var key := "%s %s" % [cut.get_size(), cut.get_data().hex_encode().md5_text()]
				if not known.has(key):
					known[key] = unique.size()
					unique.append(cut)
					for c: int in used:
						if not c in colours:
							colours.append(c)
				places.append([clip, phase, known[key], f[4], f[5]])
	var packed := SprBake.pack(unique, 4096)
	for p in places:
		var r: Rect2i = packed.rects[p[2]]
		(json.clips.get_or_add(p[0], {}) as Dictionary).get_or_add(p[1], []).append([r.position.x, r.position.y, r.size.x, r.size.y, p[3], p[4]])
	json.palette = colours.map(func(c: int) -> String: return Color8(c & 255, c >> 8 & 255, c >> 16 & 255).to_html(false))
	files["art/hero.png"] = (packed.image as Image).save_png_to_buffer()
	_store(game.path_join("art/hero.json"), (_written(json, "") + "\n").to_utf8_buffer())


## A piece of the sheet with the numbers of its tones turned into colours (green 254, blue 1: see tools/build.js).
static func _coloured(from: Image, at: Rect2i, table: PackedInt32Array, used: Dictionary) -> Image:
	var px := from.get_region(at).get_data().to_int32_array()
	var last := 0
	var now := 0
	for i in px.size():
		var c := px[i]
		if c == last:
			px[i] = now
			continue
		last = c                                  # an import gives the clear points beside a line its colour: they are nothing all the same
		now = 0 if (c >> 24 & 255) == 0 else table[((c & 255) - 10) / 6] if (c >> 8 & 0xffff) == 0x01fe else c
		px[i] = now
		if now != 0:
			used[now] = true
	return Image.create_from_data(at.size.x, at.size.y, false, Image.FORMAT_RGBA8, px.to_byte_array())


## What StgBake writes beside the pictures of the place: colours, light, and what hangs in this room. The pictures are those of the plain project, for they
## hold only numbers of tones. place.gd asks GameData for the room: here that is the running one, which has just been given these choices.
func _place(game: String) -> void:
	var place: Dictionary = load(game.path_join("game/place.gd")).place()
	place.layers = place.layers.map(func(l: Dictionary) -> Dictionary:
		var out := l.duplicate()
		out.erase("strokes")
		return out)
	var json := {}
	for part: String in ["picture", "size", "ramps", "light", "layers"]:
		json[part] = place[part]
	_store(game.path_join("art/place.json"), (JSON.stringify(json, "\t", false) + "\n").to_utf8_buffer())


## Whole numbers stay whole: JSON.parse_string makes 480.0 of 480.
static func _written(json: Dictionary, indent: String) -> String:
	return RegEx.create_from_string("(\\d)\\.0(?=[,\\]}\\s])").sub(JSON.stringify(json, indent, false), "$1", true)


## The file of a tune. They are 1.5 MB each, so the page fetches only those that somebody hears. "": it is not here yet.
static func tune_at(id: String) -> String:
	for from in lent:
		if ResourceLoader.exists(from + id + ".res"):
			return from + id + ".res"
	return ""
