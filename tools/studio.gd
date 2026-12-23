extends SceneTree
## The one command of the studio. It needs only Godot, so the same line works on Windows, macOS and Linux:
##   godot --headless -s tools/studio.gd -- list                                    the kinds of game it can start
##   godot --headless -s tools/studio.gd -- new side-action ../my-game "My Game"    makes a small whole game and tests it
##   godot --headless -s tools/studio.gd -- new empty ../my-duel "My Duel" kits=fight,rig,sound      a kind of its own: nothing but a green start with these kits
##   godot --headless -s tools/studio.gd -- check [folder] [words]                  imports, reads all code, runs all tests, compares the kits
##   godot --headless -s tools/studio.gd -- shelf [words]                           free models, moves, shaders, pictures and add-ons; add <item> [folder] puts one into a game
## `check` also works inside a game: every game gets its own copy of this file. With words only the tests with one of them in their path run;
## a word with / at its end is a folder: `check tests/` runs the tests of the game itself, not those of its kits.
## Tests that take a minute (kit.json or starter.json, "slow") run only when a word names them. Those of many seconds ("long") begin first.
## Code of others in addons/ is imported, but not read or tested here: it is not ours to judge.
## Exit code: 0 all good, 1 something is red or refused, 2 the command was not understood.

const KITS: String = "proof/arcade/kit"
const TEXT: Array[String] = ["gd", "md", "json", "txt", "cfg", "godot", "gdshader", "tscn"]     # their line ends may differ
const OTHERS: String = "addons/"
const APPS: Array[String] = [".mcp.json", ".cursor/mcp.json", ".vscode/mcp.json", ".codex/config.toml", ".gemini/settings.json", "opencode.json"]     # switch the Godot tools on
const SKILLS: String = ".agents/skills"                  # one page for each job, <name>/SKILL.md, for the agent that goes on with the game
const LOOK_IN: Array[String] = [SKILLS, ".claude/skills"]     # where AI apps look for them, see .agents/skills/README.md
const BESIDE: Array[String] = ["import", "uid"]          # Godot writes them again when it likes
const LIMIT: int = 120 * 1000                            # ms one program may run
const RED: String = "(?m)^.*(SCRIPT ERROR|Parse Error|^ERROR|^FAIL:).*(\\n +at: .*)?"

var home: String = ProjectSettings.globalize_path((get_script() as Script).resource_path).get_base_dir().get_base_dir()
var logs: DirAccess = DirAccess.create_temp("studio")    # gone when the command ends
var red: int = 0


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var code := 2
	match words[0] if not words.is_empty() else "":
		"list" when words.size() == 1: code = _list()
		"new" when words.size() in [3, 4, 5]: code = _new(words)
		"check": code = _check(words.slice(1))
		"shelf", "add": code = _shelf(words)
		"read": code = _read()
	if code == 2:
		print("list | new <kind> <empty folder> \"Game name\" [kits=a,b] | check [folder] [words] | shelf [words] | add <item> [folder]\nfor example:  godot --headless -s tools/studio.gd -- new side-action ../my-game \"My Game\"")
	quit(code)


func _list() -> int:
	for kind in _kinds():
		print("%-14s %s" % [kind, _json(home.path_join("starters/%s/starter.json" % kind)).get("says", "")])
	return 0


func _kinds() -> Array:
	return Array(DirAccess.get_directories_at(home.path_join("starters"))) if DirAccess.dir_exists_absolute(home.path_join("starters")) else []


func _new(words: Array) -> int:
	var began := Time.get_ticks_msec()
	var more := words.filter(func(w: String) -> bool: return w.begins_with("kits="))
	words = words.filter(func(w: String) -> bool: return not w in more)
	if more.size() > 1 or words.size() not in [3, 4]:
		return 2
	var kind: String = words[1]
	var folder := _full(words[2])
	var title: String = words[3] if words.size() == 4 else ""
	if not kind in _kinds():
		return _no("there is no kind '%s'. There is: %s" % [kind, ", ".join(_kinds())] if not _kinds().is_empty() else "`new` works only in the studio, not in a game")
	var there := DirAccess.open(folder)
	if there != null:
		there.include_hidden = true
		if not (Array(there.get_directories()) + Array(there.get_files())).all(func(f: String) -> bool: return f == ".git"):
			return _no("%s is not empty. Name a new folder" % folder)
	var from := home.path_join("starters").path_join(kind)
	var starter := _json(from.path_join("starter.json"))
	var wanted: Array = Array("".join(more).trim_prefix("kits=").split(",", false)).map(func(kit: String) -> String: return kit.strip_edges())
	var kits := _with_needs(starter.get("kits", []) + wanted)
	for kit in kits:
		if not DirAccess.dir_exists_absolute(home.path_join(KITS).path_join(kit)):
			return _no("there is no kit '%s'. There is: %s" % [kit, ", ".join(DirAccess.get_directories_at(home.path_join(KITS)))])
	title = title.strip_edges().replace("\n", " ") if title.strip_edges() != "" else folder.get_file().capitalize()
	var id := RegEx.create_from_string("[^a-z0-9]").sub(title.to_lower(), "", true)
	var skills := Array(DirAccess.get_directories_at(home.path_join(SKILLS)) if DirAccess.dir_exists_absolute(home.path_join(SKILLS)) else PackedStringArray())
	skills = skills.filter(func(skill: String) -> bool: return not skill in starter.get("without", []))
	var blanks := {"{{title}}": title, "{{name}}": title.c_escape(), "{{id}}": id if id != "" else "game", "{{studio}}": _way(folder, home), "{{skills}}": ", ".join(skills)}
	for file in _files(from):
		if file != "starter.json":
			_copy(from.path_join(file), folder.path_join(file), blanks)
	_copy(home.path_join("tools/studio.gd"), folder.path_join("tools/studio.gd"))
	for file in _files(home.path_join("tools/godot")):          # the Godot tools for any AI app; their own tests stay here
		if not file.begins_with("tests/"):
			_copy(home.path_join("tools/godot").path_join(file), folder.path_join("tools/godot").path_join(file))
	for file in APPS:
		if FileAccess.file_exists(home.path_join(file)) and not FileAccess.file_exists(folder.path_join(file)):
			_copy(home.path_join(file), folder.path_join(file))
	for skill: String in skills:
		for file in _files(home.path_join(SKILLS).path_join(skill)):
			for place in LOOK_IN:
				_copy(home.path_join(SKILLS).path_join(skill).path_join(file), folder.path_join(place).path_join(skill).path_join(file))
	var facts := {"kind": kind, "godot": "%d.%d" % [Engine.get_version_info().major, Engine.get_version_info().minor], "kits": {}, "slow": starter.get("slow", []), "long": starter.get("long", [])}
	for kit in kits:
		for file in _files(home.path_join(KITS).path_join(kit)):
			_copy(home.path_join(KITS).path_join(kit).path_join(file), folder.path_join("kit").path_join(kit).path_join(file))
		var about := _json(home.path_join(KITS).path_join(kit).path_join("kit.json"))
		facts.kits[kit] = {"version": about.get("version", "0"), "sha256": _hash(folder.path_join("kit").path_join(kit))}
		facts.slow += about.get("slow", [])
		facts.long += about.get("long", [])
	_store(folder.path_join("studio.json"), JSON.stringify(facts, "\t") + "\n")
	print("made  %s: %s with the kits %s" % [folder, kind, ", ".join(kits)])
	if _check([folder] + starter.get("first", [])) != 0:
		return 1
	print("\n\"%s\" is ready after %.0f s. Next:\n  cd \"%s\"\n  godot                      plays it\n  read AGENTS.md there: it says what to change where" % [title, (Time.get_ticks_msec() - began) / 1000.0, folder])
	return 0


## The kits asked for and all that they need themselves (kit.json, "needs").
func _with_needs(wanted: Array) -> Array[String]:
	var out: Array[String] = []
	var open := wanted.duplicate()
	while not open.is_empty():
		var kit: String = open.pop_front()
		if not kit in out:
			out.append(kit)
			open.append_array(_json(home.path_join(KITS).path_join(kit).path_join("kit.json")).get("needs", []))
	return out


func _check(words: Array) -> int:
	var began := Time.get_ticks_msec()
	var folder := home
	if not words.is_empty() and FileAccess.file_exists(_full(words[0]).path_join("project.godot")):
		folder = _full(words.pop_front())
	if not FileAccess.file_exists(folder.path_join("project.godot")):
		return _no("%s is no Godot project. Say which: check ../my-game" % folder)
	var saves := OS.get_user_data_dir()
	if ".." in saves.split("/") or DirAccess.make_dir_recursive_absolute(saves) != OK:
		return _no("Godot can not use its folder for saves, %s. That is no fault of the game: give XDG_DATA_HOME a whole path without .. in it that can be written" % saves)
	var imported := FileAccess.file_exists(folder.path_join(".godot/global_script_class_cache.cfg"))
	if folder == home and not imported:
		print("NOTE  this game was never imported here. Errors above this line are only that and don't count")
	var kits: Dictionary = _json(folder.path_join("studio.json")).get("kits", {})
	var changed := kits.keys().filter(func(kit: String) -> bool: return _hash(folder.path_join("kit").path_join(kit)) != kits[kit].sha256)
	for kit: String in changed:
		_say(false, "kit/%s was changed. Take that back (git diff kit/%s) and write your own rule in game/ instead" % [kit, kit])
	if changed.is_empty():
		_say(true, "kits unchanged: %s" % ", ".join(kits.keys().map(func(kit: String) -> String: return "%s %s" % [kit, kits[kit].version])))
	var before := red
	var seen := folder.path_join(".godot/studio_import.txt")
	var there := _imports(folder)
	if imported and FileAccess.file_exists(seen) and FileAccess.get_file_as_string(seen) == there:
		_say(true, "import: nothing new")
	else:
		_run([_job(folder, "import", ["--import"])])
		if red == before:
			_store(seen, there)
	_run([_job(folder, "read all code", ["-s", home.path_join("tools/studio.gd"), "--", "read"])])
	if red > before:
		print("CHECK: FAIL. The code can not be read, so no test ran")
		return 1
	var tests: Array[Dictionary] = []
	var facts := _json(folder.path_join("studio.json"))
	var slow: Array = facts.get("slow", [])
	for file: String in long_first(_files(folder, "", true), facts.get("long", [])):
		if file.begins_with(OTHERS) or not file.get_file().match("test_*.gd") or file.get_file() == "test_kit.gd" or not (words.is_empty() or words.any(func(w: String) -> bool: return file.begins_with(w) if w.ends_with("/") else w in file)):
			continue
		if words.is_empty() and file.get_file().get_basename() in slow:
			print("      not run, it is slow: %s (check %s)" % [file, file.get_file().get_basename()])
		else:
			tests.append(_job(folder, file, ["--fixed-fps", "60", "-s", file]))
	if tests.is_empty():
		_say(false, "no test matches %s" % " ".join(words))
	_run(tests)
	print("CHECK: %s (%d tests, %.0f s)" % ["PASS" if red == 0 else "FAIL, %d red" % red, tests.size(), (Time.get_ticks_msec() - began) / 1000.0])
	return mini(red, 1)


static func long_first(files: Array, long: Array) -> Array:
	var first := files.filter(func(file: String) -> bool: return file.get_file().get_basename() in long)
	return first + files.filter(func(file: String) -> bool: return not file in first)


## All that Godot's import looks at: which files there are, what is in them, and of a script only the class it is. As long as this stays the same
## the import, which starts the whole editor for some seconds, has nothing to do.
func _imports(folder: String) -> String:
	var out := PackedStringArray([Engine.get_version_info().string])
	var names := RegEx.create_from_string("(?m)^(@\\w+.*|class_name .*|extends .*)$")
	for file in _files(folder, "", true):
		if file.get_extension() == "gd":
			var text := FileAccess.get_file_as_string(folder.path_join(file)).replace("\r\n", "\n")
			out.append(file + " " + " ".join(names.search_all(text).map(func(m: RegExMatch) -> String: return m.get_string())))
		elif not file.get_extension() in BESIDE:
			out.append(file + " " + FileAccess.get_md5(folder.path_join(file)))
	return "\n".join(out)


## Inside a game: loads every script and scene once, so that one nobody uses can not be broken in silence.
func _read() -> int:
	for file in _files(_full("."), "", true):
		if not file.begins_with(OTHERS) and file.get_extension() in ["gd", "tscn"]:
			if load("res://" + file) == null:
				print("ERROR: %s can not be read" % file)
	print("RESULT: PASS")
	return 0


## tools/shelf.gd lies only in the studio. A game finds it by the word STUDIO of the system or by the way in its AGENTS.md.
func _shelf(words: Array) -> int:
	var way := RegEx.create_from_string("(?i)in the studio, `([^`]+)`").search(FileAccess.get_file_as_string(home.path_join("AGENTS.md")))
	for studio: String in [home, OS.get_environment("STUDIO"), _full(way.get_string(1)) if way != null else ""]:
		if FileAccess.file_exists(studio.path_join("tools/shelf.gd")):
			return load(studio.path_join("tools/shelf.gd")).new().run(studio, words, _full("."))
	return _no("the shelf lies in the studio, which I can't find from here. Say where it is: STUDIO=/path/to/studio godot --headless -s tools/studio.gd -- %s" % " ".join(words))


func _job(folder: String, name: String, args: Array) -> Dictionary:
	var log := logs.get_current_dir().path_join(name.validate_filename() + ".log")
	return {"name": name, "log": log, "args": ["--headless", "--path", folder, "--log-file", log] + args}


## Runs Godot once for each job, a few at the same time, and says ok or RED for each.
func _run(jobs: Array[Dictionary]) -> void:
	var busy: Array[Dictionary] = []
	var next := 0
	while next < jobs.size() or not busy.is_empty():
		while next < jobs.size() and busy.size() < clampi(OS.get_processor_count(), 1, 8):
			jobs[next].merge(OS.execute_with_pipe(OS.get_executable_path(), jobs[next].args, false).merged({"from": Time.get_ticks_msec()}))
			busy.append(jobs[next])
			next += 1
		for job in busy.duplicate():
			for pipe: FileAccess in [job.stdio, job.stderr]:
				pipe.get_buffer(65536)               # its words are in the log; a full pipe would stop it
			if OS.is_process_running(job.pid):
				if Time.get_ticks_msec() - job.from < LIMIT:
					continue
				OS.kill(job.pid)
				job["late"] = true
			busy.erase(job)
			_judge(job)
		OS.delay_msec(20)


## The exit code alone proves nothing: Godot leaves with 0 after a script error.
func _judge(job: Dictionary) -> void:
	var log := FileAccess.get_file_as_string(job.log)
	var bad := RegEx.create_from_string(RED).search_all(log).map(func(m: RegExMatch) -> String: return "       " + m.get_string().strip_edges())
	if job.has("late"):
		bad.append("       stopped after %d s" % (LIMIT / 1000))
	elif OS.get_process_exit_code(job.pid) != 0 and bad.is_empty():
		bad.append("       ended with exit code %d" % OS.get_process_exit_code(job.pid))
	if "-s" in job.args and not "\nRESULT: PASS" in log and bad.is_empty():
		bad.append("       never said RESULT: PASS")
	var checks := RegEx.create_from_string("(?m)^PASS:").search_all(log).size()
	_say(bad.is_empty(), job.name + (" (%d checks)" % checks if checks > 0 else ""))
	for line: String in bad.slice(0, 12):
		print(line)


func _say(ok: bool, what: String) -> void:
	print(("ok    " if ok else "RED   ") + what)
	red += int(not ok)


func _no(why: String) -> int:
	print("REFUSED: " + why)
	return 1


## One number for a whole folder: names and contents, without what Godot writes itself.
func _hash(folder: String) -> String:
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_SHA256)
	for file in _files(folder):
		if file.get_extension() in BESIDE:
			continue
		var bytes := FileAccess.get_file_as_bytes(folder.path_join(file))
		if file.get_extension() in TEXT:
			bytes = bytes.get_string_from_utf8().replace("\r\n", "\n").to_utf8_buffer()
		sum.update((file + "\n%d\n" % bytes.size()).to_utf8_buffer() + bytes)
	return sum.finish().hex_encode()


## Every file below a folder, sorted, as paths from there; not what Godot and git keep for themselves.
## `as_godot`: also without the folders with a .gdignore or a dot in front, for the game never loads what is in there (tools/godot, .agents).
func _files(folder: String, below: String = "", as_godot: bool = false) -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open(folder.path_join(below))
	if dir == null:
		return out
	dir.include_hidden = true
	if as_godot and dir.file_exists(".gdignore"):
		return out
	for file in dir.get_files():
		if file != ".DS_Store":
			out.append(below.path_join(file))
	for sub in dir.get_directories():
		if not (sub in [".godot", ".git"] or (as_godot and sub.begins_with("."))):
			out.append_array(_files(folder, below.path_join(sub), as_godot))
	out.sort()
	return out


func _copy(from: String, to: String, blanks: Dictionary = {}) -> void:
	DirAccess.make_dir_recursive_absolute(to.get_base_dir())
	if blanks.is_empty() or not (from.get_extension() in TEXT):
		DirAccess.copy_absolute(from, to)
		if from.get_extension() == "sh" and OS.get_name() != "Windows":
			FileAccess.set_unix_permissions(to, FileAccess.get_unix_permissions(from))      # a program stays one
		return
	var text := FileAccess.get_file_as_string(from)
	for blank: String in blanks:
		text = text.replace(blank, blanks[blank])
	_store(to, text)


func _store(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("can not write " + path)
	else:
		file.store_string(text)


func _json(path: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return data if data is Dictionary else {}


## A path as typed, seen from where the command runs.
func _full(path: String) -> String:
	return (path if path.is_absolute_path() else DirAccess.open(".").get_current_dir().path_join(path)).simplify_path()


## The way from one folder to another, "../studio". Between two disks there is none: the whole path.
func _way(from: String, to: String) -> String:
	var a := from.split("/", false)
	var b := to.split("/", false)
	var same := 0
	while same < mini(a.size(), b.size()) and a[same] == b[same]:
		same += 1
	return to if same == 0 and ":" in b[0] else "../".repeat(a.size() - same) + "/".join(Array(b).slice(same))
