extends TestKit
## tools/studio.gd, the one command, on a tiny made-up studio in a temporary folder: what it copies, what it refuses, what it calls red.

const KIT_JSON: String = '{"version": "%s", "godot": "4.7", "needs": %s, "says": "made up", "slow": ["test_hours"]}'
const GOOD: String = "extends SceneTree\n\n\nfunc _initialize() -> void:\n\tprint(\"PASS: \", Low.new().n)\n\tprint(\"RESULT: PASS (1 checks)\")\n\tquit(0)\n"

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


func _make() -> void:
	check(studio(["new", "mini", "../g ame", "Moss & Iron's"]) == 0, "new makes a game and its tests pass")
	check("CHECK: PASS" in said, "and says so")
	check(FileAccess.file_exists(game("kit/top/top.gd")) and FileAccess.file_exists(game("kit/low/low.gd")), "a kit brings the kit it needs")
	check(not FileAccess.file_exists(game("kit/alone/alone.gd")), "a kit nobody needs stays away")
	check(FileAccess.file_exists(game(".gitignore")) and not FileAccess.file_exists(game("starter.json")), "hidden files come too, the starter's own note does not")
	check(FileAccess.file_exists(game("tools/studio.gd")), "the game has its own copy of the command")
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
	check(own(["check"]) == 0 and "CHECK: PASS" in said and "test_mini" in said, "check works inside the game, without the studio; other line ends are no change of a kit")
	check("not run" in said and "test_hours" in said and "test_days" in said, "tests that the kit or the starter calls slow are left out, and it says so")

	put("g ame/kit/low/low.gd", "class_name Low\nextends RefCounted\n\nvar n: int = 8\n")
	put("g ame/tests/test_quiet.gd", "extends SceneTree\n\n\nfunc _initialize() -> void:\n\tprint(\"PASS: x\")\n\tvar no: Variant = null\n\t_later.call_deferred()\n\tno.fall()\n\n\nfunc _later() -> void:\n\tprint(\"RESULT: PASS (1 checks)\")\n\tquit(0)\n")
	put("g ame/tests/test_mute.gd", "extends SceneTree\n\n\nfunc _initialize() -> void:\n\tquit(0)\n")
	check(own(["check", "test_quiet", "test_mute", "test_hours"]) == 1 and "CHECK: FAIL, 4 red" in said, "red: the exit code is 1")
	check("RED   kit/low/tests/test_hours.gd" in said and not "not run" in said, "a slow test runs when it is named")
	check("RED   tests/test_quiet.gd" in said and "SCRIPT ERROR" in said, "an error in a script is red, even when the test says PASS and leaves with 0")
	check("RED   tests/test_mute.gd" in said, "a test that says nothing is red")
	check("RED   kit/low" in said and not "kit/top" in said, "a changed kit is red and named")
	check(not "test_mini" in said, "with words only the tests with one of them in their path run")

	put("g ame/unused.gd", "extends Node\n\nvar x: int = \"no number\"\n")
	check(studio(["check", "../g ame"]) == 1 and "unused.gd" in said, "from the studio: a script that nobody runs, but that can not be read, is red")


func _small_studio() -> void:
	put("studio/tools/studio.gd", FileAccess.get_file_as_string(real_root().path_join("tools/studio.gd")))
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
