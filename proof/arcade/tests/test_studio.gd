extends TestKit
## tools/studio.gd, the one command, on a tiny made-up studio in a temporary folder: what it copies, what it refuses, what it calls red.

const KIT_JSON: String = '{"version": "%s", "godot": "4.7", "needs": %s, "says": "made up", "slow": ["test_hours"], "long": ["test_last"]}'
const GOOD: String = "extends SceneTree\n\n\nfunc _initialize() -> void:\n\tprint(\"PASS: \", Low.new().n)\n\tprint(\"RESULT: PASS (1 checks)\")\n\tquit(0)\n"
const BAD: String = "extends Node\n\nvar x: int = \"no number\"\n"

var box: DirAccess                       # goes away with everything in it
var base: String
var said: String = ""                    # what the last command printed


func run() -> void:
	box = DirAccess.create_temp("studio_test")
	base = box.get_current_dir()
	_small_studio()
	check(studio(["list"]) == 0 and "mini" in said and "one line about it" in said, "list names the kinds and says one line about each")
	check(studio([]) == 2 and "new" in said, "without a word it shows how to use it")

	_make()
	_refuse()
	_check()
	_ready_()
	_runner()


func _make() -> void:
	check(studio(["new", "mini", "../g ame", "Moss & Iron's"]) == 0, "new makes a game and its tests pass")
	check("CHECK: PASS" in said, "and says so")
	check(FileAccess.file_exists(game("kit/top/top.gd")) and FileAccess.file_exists(game("kit/low/low.gd")), "a kit brings the kit it needs")
	check(not FileAccess.file_exists(game("kit/alone/alone.gd")), "a kit nobody needs stays away")
	check(FileAccess.file_exists(game(".gitignore")) and not FileAccess.file_exists(game("starter.json")), "hidden files come too, the starter's own note does not")
	check(FileAccess.file_exists(game("tools/studio.gd")), "the game has its own copy of the command")
	check(FileAccess.file_exists(game("tools/godot/cli.mjs")) and FileAccess.file_exists(game("tools/godot/editor-link/link.gd")) and FileAccess.file_exists(game("tools/godot/.gdignore")), "and of the Godot tools, closed for Godot itself")
	check(not DirAccess.dir_exists_absolute(game("tools/godot/tests")), "but not their tests")
	check(FileAccess.file_exists(game(".mcp.json")) and FileAccess.file_exists(game(".codex/config.toml")), "with the settings by which an AI app finds them")
	var project := ConfigFile.new()
	check(project.load(game("project.godot")) == OK and project.get_value("application", "config/name") == "Moss & Iron's", "the name arrives whole")
	var agents := FileAccess.get_file_as_string(game("AGENTS.md"))
	check(agents.begins_with("# Moss & Iron's") and "../studio" in agents and not "{{" in agents, "every blank of the text is filled in, the way to the studio too")
	var facts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(game("studio.json")))
	check(facts.kind == "mini" and facts.kits.keys() == ["low", "top"] and facts.kits.low.version == "2.1.0" and str(facts.kits.low.sha256).length() == 64, "studio.json knows the kind, the kits, their versions and hashes")


func _refuse() -> void:
	check(studio(["new", "mini", "../g ame", "Again"]) == 1 and "not empty" in said, "a folder with something in it is refused")
	check(not "Again" in FileAccess.get_file_as_string(game("project.godot")), "and nothing in it is touched")
	check(studio(["new", "nothing", "../other", "X"]) == 1 and "mini" in said and not DirAccess.dir_exists_absolute(base.path_join("other")), "an unknown kind is refused, the known ones are named")
	check(studio(["new", "mini"]) == 2, "new without a folder shows how to use it")
	DirAccess.make_dir_recursive_absolute(base.path_join("fresh/.git"))
	check(studio(["new", "mini", "../fresh"]) == 0, "an empty git repository counts as empty, and a game without a name gets the one of its folder")
	check('config/name="Fresh"' in FileAccess.get_file_as_string(base.path_join("fresh/project.godot")), "that name is Fresh")


## On the game made above. Each check starts the editor for the import, about 5 s, so one look answers several questions.
func _check() -> void:
	put("g ame/kit/low/low.gd", "class_name Low\nextends RefCounted\r\n\nvar n: int = 7\n")
	put("g ame/addons/other/bad.gd", BAD)
	put("g ame/addons/other/test_scene.gd", GOOD.replace("PASS", "FAIL"))
	DirAccess.remove_absolute(game(".godot/global_script_class_cache.cfg"))
	check(own(["check"]) == 0 and "CHECK: PASS" in said and "test_mini" in said, "check works inside the game, without the studio; other line ends are no change of a kit")
	var facts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(game("studio.json")))
	check(load(real_root().path_join("tools/studio.gd")).long_first(["a/test_a.gd", "a/test_last.gd", "b/test_b.gd"], facts.get("long", [])) == ["a/test_last.gd", "a/test_a.gd", "b/test_b.gd"], "a test that a kit calls long begins first, so nobody waits for it at the end")
	check(not "nothing new" in said, "a copy without its class list is imported, whatever the last import noted")
	check("never imported here" in said, "in a fresh copy it says that errors before the first import don't count")
	check(not "addons/" in said, "code of others in addons/ is not judged and its test_*.gd are not run")
	check("not run" in said and "test_hours" in said and "test_days" in said, "tests that the kit or the starter calls slow are left out, and it says so")
	check(own(["check", "test_mini"]) == 0 and "import: nothing new" in said, "no file is new and no class: the import, some seconds each time, is not done again")

	put("g ame/kit/low/low.gd", "class_name Low\nextends RefCounted\n\nvar n: int = 8\n")
	put("g ame/tests/test_quiet.gd", "extends SceneTree\n\n\nfunc _initialize() -> void:\n\tprint(\"PASS: x\")\n\tvar no: Variant = null\n\t_later.call_deferred()\n\tno.fall()\n\n\nfunc _later() -> void:\n\tprint(\"RESULT: PASS (1 checks)\")\n\tquit(0)\n")
	put("g ame/tests/test_mute.gd", "extends SceneTree\n\n\nfunc _initialize() -> void:\n\tquit(0)\n")
	check(own(["check", "test_quiet", "test_mute", "test_hours"]) == 1 and "CHECK: FAIL, 4 red" in said, "red: the exit code is 1")
	check(not "nothing new" in said, "new files are imported")
	check("RED   kit/low/tests/test_hours.gd" in said and not "not run" in said, "a slow test runs when it is named")
	check("RED   tests/test_quiet.gd" in said and "SCRIPT ERROR" in said, "an error in a script is red, even when the test says PASS and leaves with 0")
	check("RED   tests/test_mute.gd" in said, "a test that says nothing is red")
	check("RED   kit/low" in said and not "kit/top" in said, "a changed kit is red and named")
	check(not "test_mini" in said, "with words only the tests with one of them in their path run")

	put("g ame/unused.gd", "extends Node\n\nvar x: int = \"no number\"\n")
	check(studio(["check", "../g ame"]) == 1 and "unused.gd" in said, "from the studio: a script that nobody runs, but that can not be read, is red")
	put("g ame/unused.gd", "class_name Newcomer\nextends Node\n")
	put("g ame/kit/low/low.gd", "class_name Low\nextends RefCounted\n\nvar n: int = 7\n")
	put("g ame/tests/test_mini.gd", GOOD.replace("Low.new().n", "Newcomer.new().name"))
	check(own(["check", "test_mini"]) == 0 and not "nothing new" in said, "a script of before that is a class now is found by that name")

	put("g ame/game/addons/unused.gd", BAD)
	check(studio(["check", "../g ame"]) == 1 and "game/addons/unused.gd" in said and not "other/bad.gd" in said, "from the studio: a script of our own that nobody runs, but that can not be read, is red, beside an add-on too")


## proof/run-tests.sh on a made-up proof folder: the same rule for add-ons.
func _runner() -> void:
	if OS.execute("bash", ["--version"]) != 0:
		print("NOT CHECKED: proof/run-tests.sh, there is no bash here")
		return
	put("sh/proof/run-tests.sh", FileAccess.get_file_as_string(real_root().path_join("proof/run-tests.sh")))
	put("sh/proof/one/project.godot", "config_version=5\n")
	put("sh/proof/one/tests/test_mini.gd", GOOD.replace("Low.new().n", "7"))
	put("sh/proof/one/addons/other/test_scene.gd", GOOD.replace("PASS", "FAIL"))
	put("sh/shelf/addons/other/tests/test_example.gd", GOOD.replace("PASS", "FAIL"))
	check(_bash() == 0 and "ALL PASS: 1 test files" in said, "run-tests.sh leaves out the test_*.gd in addons/")
	put("sh/proof/one/game/addons/test_own.gd", GOOD.replace("PASS", "FAIL"))
	check(_bash() != 0 and "FAIL ./one/game/addons/test_own.gd" in said, "and still finds our own that fail")


## The words of `ready` for machines that are not this one, and the command itself, also inside a game.
func _ready_() -> void:
	var r: GDScript = load(real_root().path_join("tools/ready.gd"))
	var all := {"godot": [4, 7, 2, "stable"], "program": "/bin/godot", "system": "Linux", "drawn": true, "by": "Some Card", "screen": true, "xvfb": "", "node": "22.1.0", "python": "3.12.1", "parts": ["PIL", "numpy"], "ffmpeg": "/bin/ffmpeg", "folder": "/t", "templates": ["web_release.zip", "macos.zip"]}
	var signs := func(change: Dictionary) -> String: return " ".join(r.told(all.merged(change, true)).map(func(l: Array) -> String: return l[0]))
	var words := func(change: Dictionary) -> String: return "\n".join(r.told(all.merged(change, true)).map(func(l: Array) -> String: return l[1]))
	check(signs.call({}) == "ok ok ok ok ok ok" and "macOS, the web can be made, not yet for Windows" in words.call({}), "ready: with everything there it says ok six times, and for which systems a game can be made")
	check(signs.call({"python": "", "parts": [], "ffmpeg": "", "templates": []}) == "ok ok ok not here not here not here", "what is only good to have is not called missing")
	check("Pillow for Python 3.12.1" in words.call({"parts": ["numpy"]}) and "pip install Pillow" in words.call({"parts": ["numpy"]}), "it says which part of Python is not there and how to get it")
	check(signs.call({"godot": [4, 6, 1, "stable"]}).begins_with("MISSING") and "4.6.1, too old" in words.call({"godot": [4, 6, 1, "stable"]}) and "newer" in words.call({"godot": [4, 8, 0, "stable"]}), "an old Godot is missing, a newer one is told")
	check(signs.call({"node": "16.2.0"}) == "ok ok MISSING ok ok ok" and signs.call({"node": ""}) == "ok ok MISSING ok ok ok", "so is a Node that is too old or not there")
	check("apt install xvfb" in words.call({"drawn": false, "screen": false}) and "driver for OpenGL" in words.call({"drawn": false}), "no picture: it says whether a screen or a driver is missing")
	check(FileAccess.file_exists(game("tools/ready.gd")), "a new game has its own copy")
	var code := own(["ready"])
	check(code == int("MISSING" in said) and "Godot %s" % Engine.get_version_info().string.get_slice("-", 0) in said and "\nREADY: " in said, "the command says it for this machine, inside a game too")


func _bash() -> int:
	var out: Array = []
	var code := OS.execute("bash", [base.path_join("sh/proof/run-tests.sh")], out, true)
	said = out[0]
	return code


func _small_studio() -> void:
	put("studio/tools/studio.gd", FileAccess.get_file_as_string(real_root().path_join("tools/studio.gd")))
	put("studio/tools/ready.gd", FileAccess.get_file_as_string(real_root().path_join("tools/ready.gd")))
	put("studio/tools/godot/.gdignore", "")
	put("studio/tools/godot/cli.mjs", "// the tools\n")
	put("studio/tools/godot/editor-link/link.gd", "extends Nobody\nthis is no code; a check of the game must not even look at it\n")
	put("studio/tools/godot/tests/cli.test.mjs", "// their tests\n")
	put("studio/.mcp.json", "{}\n")
	put("studio/.codex/config.toml", "\n")
	put("studio/starters/mini/starter.json", '{"says": "one line about it", "kits": ["top"], "slow": ["test_days"]}')
	put("studio/starters/mini/project.godot", "config_version=5\n\n[application]\n\nconfig/name=\"{{name}}\"\n")
	put("studio/starters/mini/.gitignore", ".godot/\n")
	put("studio/starters/mini/AGENTS.md", "# {{title}}\n{{studio}}\n")
	put("studio/starters/mini/tests/test_mini.gd", GOOD)
	put("studio/starters/mini/tests/test_days.gd", GOOD.replace("PASS", "FAIL"))
	put("studio/proof/arcade/kit/low/tests/test_hours.gd", GOOD.replace("PASS", "FAIL"))
	put("studio/proof/arcade/kit/top/kit.json", KIT_JSON % ["1.0.0", '["low"]'])
	put("studio/proof/arcade/kit/top/top.gd", "class_name Top\nextends Low\n")
	put("studio/proof/arcade/kit/low/kit.json", KIT_JSON % ["2.1.0", "[]"])
	put("studio/proof/arcade/kit/low/low.gd", "class_name Low\nextends RefCounted\n\nvar n: int = 7\n")
	put("studio/proof/arcade/kit/alone/alone.gd", "class_name Alone\nextends RefCounted\n")


func put(path: String, text: String) -> void:
	var full := base.path_join(path)
	DirAccess.make_dir_recursive_absolute(full.get_base_dir())
	var f := FileAccess.open(full, FileAccess.WRITE)
	f.store_string(text)


func game(path: String) -> String:
	return base.path_join("g ame").path_join(path)


static func real_root() -> String:
	return ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()


func studio(words: Array) -> int:
	return _command(base.path_join("studio"), words)


## The command as someone types it in the folder of the game.
func own(words: Array) -> int:
	return _command(base.path_join("g ame"), words)


func _command(folder: String, words: Array) -> int:
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", folder, "-s", "tools/studio.gd", "--"] + words, out, true)
	said = out[0]
	return code
