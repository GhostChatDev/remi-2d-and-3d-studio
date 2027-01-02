extends TestKit
## "As a Godot project" (godot/project.gd): what the running game writes by itself is, file by file, what tools/studio.gd makes of the same remi.json on a
## computer with the whole studio. Run by tests/godot.js, which tells where the studio is; the plain project lies beside the game: tools/build.js.

const Choices := preload("res://remi/choices.gd")
const TEXTS: Array[String] = ["gd", "md", "txt", "cfg", "godot", "svg", "tscn"]

var game: RemiBridge
var limits := Choices.new()
var zip: String = ProjectSettings.globalize_path("res://").path_join("../project/game.zip").simplify_path()
var studio: String = OS.get_environment("REMI_STUDIO")


func run() -> void:
	check(FileAccess.file_exists(zip) and FileAccess.file_exists(studio.path_join("tools/studio.gd")), "the plain project and the studio are there")
	game = load("res://game/main.tscn").instantiate()
	get_root().add_child(game)
	await frames(3)
	var aim: Array = limits.table().aim_f.keys.duplicate(true)
	aim[1].pose.lean = -30.0
	var games := {"first": limits.clean({"name": "Moss Bell"}), "own": _own(),
		"run": limits.clean({"name": "Far Lamps", "kind": "endless-run", "hero": {"look": "tin"}, "world": {"mood": "ember", "time": "evening"}, "road": {"foes": 85, "boxes": 0, "spikes": 45, "holes": 50, "coins": 100}, "feel": {"jump": 70}}),
		"bare": limits.clean({"name": "Bare Road", "kind": "endless-run", "road": {"foes": 0, "boxes": 0, "spikes": 50, "holes": 50, "coins": 0}, "feel": {"speed": 0, "jump": 100}}),
		"roofs": limits.clean({"name": "Rain Pipe", "kind": "run-shoot", "moves": {"aim_f": aim}}),
		"chimney": _beginning("chimney", {"name": "Up It Goes", "kind": "run-shoot", "hero": {"look": "remi", "main": "sky"}, "gun": {"power": 80, "rate": 30, "kick": 100, "sparks": 10, "boss": 20}}),
		"castle": limits.clean({"name": "Old Keep", "kind": "castle"}),
		"towers": _beginning("towers", {"name": "Two Towers", "kind": "castle", "hero": {"look": "tin"}, "halls": {"wings": 60, "foes": 20, "harm": 10, "flyers": 80}}),
		"duel": limits.clean({"name": "Two Blades", "kind": "duel", "sound": {"tune": "bridge"}}),
		"plank": limits.clean({"name": "On The Plank", "kind": "duel", "hero": {"look": "remi", "main": "sky"}, "world": {"mood": "ember", "time": "evening"}, "feel": {"jump": 70, "speed": 80}, "bout": {"rival": 100, "health": 30, "harm": 90, "clock": 20, "stage": 10}, "moves": {"run": limits.all.moves.run.keys}})}
	var temp := DirAccess.create_temp("remi_same")
	var at := temp.get_current_dir()
	var works := {}
	OS.set_environment("STUDIO_LIMIT", "400")          # several at once: each takes longer than alone
	var waiting := games.keys()
	for id: String in games:                          # side by side, for each takes half a minute; not more than the machine can carry
		_save(at.path_join(id + ".json"), JSON.stringify(games[id]))
	for id: String in games:
		while not works.has(id) or OS.is_process_running(works[id]):
			while not waiting.is_empty() and works.values().filter(func(pid: int) -> bool: return OS.is_process_running(pid)).size() < maxi(OS.get_processor_count() - 1, 1):
				var next: String = waiting.pop_front()
				works[next] = OS.create_process(OS.get_executable_path(), ["--headless", "--path", studio, "-s", "tools/studio.gd", "--", "new", games[next].get("kind", "side-action"), at.path_join(next), "from=" + at.path_join(next + ".json")])
			OS.delay_msec(200)
		var made: Dictionary = await _made(games[id])
		_same(id, at.path_join(id), made)
	_green("bare", at.path_join("bare"))
	_green("chimney", at.path_join("chimney"))
	_green("roofs", at.path_join("roofs"))
	_green("castle", at.path_join("castle"))
	_green("towers", at.path_join("towers"))
	_green("duel", at.path_join("duel"))
	_green("plank", at.path_join("plank"))
	await _refused()
	for id: String in games:
		_clear(at.path_join(id))


## Every choice at once: a beginning with the way through it, another hero, colours, a move, a sound, all sliders, and a name that is awkward to write.
func _own() -> Dictionary:
	var run_: Array = limits.all.moves.run.keys.duplicate(true)
	run_[0].pose.lean = 25.0
	return _beginning("hall", {"remi": 1, "name": "Zoe's \"Old\" Hall", "hero": {"look": "nettle", "main": "mint", "second": "gold"}, "moves": {"run": run_},
		"noises": {"hit": {"kind": "bell", "high": 80, "long": 40, "slide": 50, "rough": 10}}, "sound": {"tune": "clock", "loud": 5, "music": 3},
		"things": [{"name": "Lamp", "x": 7, "y": 21, "colours": ["10142a", "ffd15c"], "rows": [".00.", "0110", "0110"]}, {"name": "Box", "x": 12, "y": 21, "colours": ["8a4a24"], "rows": ["0000", "0..0"]}]})


## A beginning with the way that the page found through it, and these choices over it.
func _beginning(id: String, more: Dictionary) -> Dictionary:
	var starts: Array = JSON.parse_string(FileAccess.get_file_as_string("res://remi_tests/starts.json"))
	var start: Dictionary = starts.filter(func(s: Dictionary) -> bool: return s.id == id)[0]
	return limits.clean(start.game.merged({"way": start.way}, true).merged(more, true))


## Whoever downloads a run without foes and coins, slow and with high jumps, must not find a red test in it.
func _green(id: String, folder: String) -> void:
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", folder, "-s", "tools/studio.gd", "--", "check", "tests/test_rules", "tests/test_play"], out, true)
	check(code == 0 and "CHECK: PASS" in out[0], "%s: its own tests are green%s" % [id, "" if code == 0 else "\n" + (out[0] as String).right(3000)])


## What the page gets, with the bytes unpacked.
func _made(choices: Dictionary) -> Dictionary:
	game.said.clear()
	zip = zip.get_base_dir().path_join("game-%s.zip" % choices.kind if choices.has("kind") else "game.zip")
	var from := Time.get_ticks_msec()
	game.hear(JSON.stringify({"do": "project", "zip": zip, "choices": choices}))
	for i in 1200:
		await frames(1)
		var heard := game.said.filter(func(w: Dictionary) -> bool: return w.e == "project")
		if not heard.is_empty():
			print("    written in %d ms" % (Time.get_ticks_msec() - from))
			for file: String in heard[0].files:
				heard[0].files[file] = Marshalls.base64_to_raw(heard[0].files[file])
			return heard[0]
	return {"files": {}, "problems": ["no answer"], "notes": []}


func _same(id: String, native: String, made: Dictionary) -> void:
	check(made.problems.is_empty() and made.files.size() > 10, "%s: the game writes %d files, no problems %s" % [id, made.files.size(), made.problems])
	var plain := ZIPReader.new()
	plain.open(zip)
	var here := {}
	for file in plain.get_files():
		if not file.begins_with("studio/") and not file.ends_with("/"):
			here[file] = made.files.get(file)
			if here[file] == null:
				here[file] = plain.read_file(file)
	here.merge(made.files)
	for file: String in here.keys():                  # a kit that only this kind has lies in its own zip; the others come from the first game: page/share.js
		if file.begins_with("kit/"):
			check(here[file] == FileAccess.get_file_as_bytes(native.path_join(file)), "%s: %s is the kit as it is" % [id, file])
			here.erase(file)
	var there := _all(native)
	var by_chance := func(f: String) -> bool: return f.get_extension() in ["uid", "import"]
	var only_there := there.filter(func(f: String) -> bool: return not here.has(f) and not by_chance.call(f))
	var only_here := here.keys().filter(func(f: String) -> bool: return not f in there)
	check(there.size() > 40 and only_there.is_empty() and only_here.is_empty(), "%s: the same %d files. Only on the computer: %s, only here: %s" % [id, there.size(), only_there, only_here])
	var other := PackedStringArray()
	const HERO: Array = ["art/hero.json", "art/hero.png"]      # the page packs the same pictures anew, in other places: compared picture by picture
	if HERO.all(func(f: String) -> bool: return here.has(f) and f in there):
		var where := _apart_heroes(native, here)
		if where != "":
			other.append("art/hero: " + where)
	for file: String in there:
		if here.has(file) and not file in HERO and not by_chance.call(file) and not _equal(file, FileAccess.get_file_as_bytes(native.path_join(file)), here[file]):
			other.append(file)
	check(other.is_empty(), "%s: and all of them say, show and sound the same %s" % [id, other])


func _equal(file: String, a: PackedByteArray, b: PackedByteArray) -> bool:
	if a == b:
		return true
	match file.get_extension():
		"res":                                       # a saved bank has names in it that are made by chance: what it plays counts
			return _bank(a) == _bank(b)
		"json":
			var where := _apart(JSON.parse_string(a.get_string_from_utf8()), JSON.parse_string(b.get_string_from_utf8()))
			if where != "":
				print("    %s: %s" % [file, where])
			return where == ""
		"png":
			var one := Image.new()
			var two := Image.new()
			var fine := one.load_png_from_buffer(a) == OK and two.load_png_from_buffer(b) == OK and one.get_size() == two.get_size() and one.get_data() == two.get_data()
			if not fine:
				print("    %s: %s there, %s here" % [file, one.get_size(), two.get_size()])
			return fine
	if file.get_extension() in TEXTS:
		var away := RegEx.create_from_string("In the studio, `[^`]*`")           # where the studio lies, everybody has it elsewhere
		var x := away.sub(a.get_string_from_utf8(), "").split("\n")
		var y := away.sub(b.get_string_from_utf8(), "").split("\n")
		for i in mini(x.size(), y.size()):
			if x[i] != y[i]:
				print("    %s:%d\n      there: %s\n      here:  %s" % [file, i + 1, x[i].left(180), y[i].left(180)])
				return false
		return x.size() == y.size()
	return false


## "" if both heroes have the same moves with the same pictures, feet, points and numbers; else what differs first.
static func _apart_heroes(native: String, here: Dictionary) -> String:
	var a: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(native.path_join("art/hero.json")))
	var b: Dictionary = JSON.parse_string((here["art/hero.json"] as PackedByteArray).get_string_from_utf8())
	var one := Image.new()
	var two := Image.new()
	if one.load_png_from_buffer(FileAccess.get_file_as_bytes(native.path_join("art/hero.png"))) != OK or two.load_png_from_buffer(here["art/hero.png"]) != OK:
		return "a picture that cannot be read"
	if a.clips.size() != b.clips.size():
		return "%d moves there, %d here" % [a.clips.size(), b.clips.size()]
	for clip: String in a.clips:
		for phase: String in a.clips[clip]:
			var x: Array = a.clips[clip][phase]
			var y: Array = b.clips.get(clip, {}).get(phase, [])
			if x.size() != y.size():
				return "%s %s: %d pictures there, %d here" % [clip, phase, x.size(), y.size()]
			for i in x.size():
				if x[i].slice(2) != y[i].slice(2) or one.get_region(Rect2i(x[i][0], x[i][1], x[i][2], x[i][3])).get_data() != two.get_region(Rect2i(y[i][0], y[i][1], y[i][2], y[i][3])).get_data():
					return "%s %s, picture %d" % [clip, phase, i]
				var at: Dictionary = b.points[clip][phase][i]            # the page notes on own moves where its pencil lies: on the hand, where a weapon turns anyway
				if at.has("shaft") and not a.points[clip][phase][i].has("shaft") and at.shaft == at.hand:
					at.erase("shaft")
	if not a.has("palette"):        # the page also lists the colours it painted with
		b.erase("palette")
	a.erase("clips")
	b.erase("clips")
	return _apart(a, b)


static func _bank(bytes: PackedByteArray) -> Array:
	var file := OS.get_temp_dir().path_join("remi_%d.res" % hash(bytes))
	FileAccess.open(file, FileAccess.WRITE).store_buffer(bytes)
	var bank: SndBank = ResourceLoader.load(file, "", ResourceLoader.CACHE_MODE_IGNORE)
	DirAccess.remove_absolute(file)
	if bank == null or bank.sounds.is_empty():
		return [file]
	var out := [bank.about, bank.levels, bank.sounds.keys()]
	for brothers: Array in bank.sounds.values():
		out.append(brothers.map(func(w: AudioStreamWAV) -> Array: return [hash(w.data), w.data.size(), w.mix_rate, w.loop_begin, w.loop_end]))
	return out


## Where two texts of data differ first. A whole number is as good as one with .0.
static func _apart(a: Variant, b: Variant, at: String = "") -> String:
	if a is Dictionary and b is Dictionary:
		for key: String in a:
			var where := _apart(a[key], b.get(key), "%s.%s" % [at, key])
			if where != "":
				return where
		return "" if b.size() == a.size() else "%s has more here: %s" % [at, b.keys().filter(func(k: String) -> bool: return not a.has(k))]
	if a is Array and b is Array and a.size() == b.size():
		for i in a.size():
			var where := _apart(a[i], b[i], "%s[%d]" % [at, i])
			if where != "":
				return where
		return ""
	return "" if typeof(a) == typeof(b) and a == b else "%s is %s there, %s here" % [at, str(a).left(90), str(b).left(90)]


func _refused() -> void:
	game.said.clear()
	game.hear('{"do": "project", "zip": "/no/such.zip", "choices": {}}')
	await frames(3)
	var heard := game.said.filter(func(w: Dictionary) -> bool: return w.e == "project")
	check(heard.size() == 1 and heard[0].files.is_empty() and heard[0].problems.size() == 1, "without the plain project the page is told so, and nothing breaks")


static func _all(folder: String, below: String = "") -> Array:
	var out := []
	var dir := DirAccess.open(folder.path_join(below))
	if dir == null:
		return out
	dir.include_hidden = true
	for file in dir.get_files():
		out.append(below.path_join(file))
	for sub in dir.get_directories():
		if below.path_join(sub) not in [".godot", "kit", "tools"]:
			out.append_array(_all(folder, below.path_join(sub)))
	return out


static func _save(file: String, text: String) -> void:
	FileAccess.open(file, FileAccess.WRITE).store_string(text)


## Only what this test made: the folder lies in one of its own, which goes by itself when it is empty.
static func _clear(folder: String) -> void:
	var dir := DirAccess.open(folder)
	if dir == null:
		return
	dir.include_hidden = true
	for file in dir.get_files():
		dir.remove(file)
	for sub in dir.get_directories():
		_clear(folder.path_join(sub))
	DirAccess.remove_absolute(folder)
