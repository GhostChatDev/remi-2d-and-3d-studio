extends TestKit
## Every starter of the studio: one command makes a whole game of it in a temporary folder, its own tests play that game, and it is ready to be exported.

## What each kind must have, and what is said with the command. A kind that is not here has to be a whole game, played by a bot.
const KINDS: Dictionary = {
	"empty": {"words": ["kits=fight,rig,sound"], "tests": ["test_start"], "files": ["game/main.gd", "game/main.tscn", "kit/fight/kit.json", "kit/rig/kit.json"]},
}
const WHOLE: Dictionary = {"words": [], "tests": ["test_play", "test_rules"], "files": ["tools/film.gd", "game/data.gd", "game/hero_body.gd", "game/foe_body.gd", "art/hero.png", "art/foe.json"]}

## What people ask for first, in the lines that say so: [file, what stands there, what comes instead]. The tests of a new game must stay green with all of it.
const WISHES: Dictionary = {
	"side-action": [
		["game/data.gd", '"chain": ["cut_1", "cut_2", "cut_3"]', '"chain": ["cut_1", "cut_2", "stab", "cut_3"]'],
		["game/data.gd", '	{"name": "final",', '	{"name": "stab", "clip": "sword_1", "startup": 6, "active": 4, "recovery": 14, "box": Rect2i(0, -80, 104, 80), "weight": "mid", "damage": 3, "stun": 26, "lunge": 2.4, "cancel_hit": {"next": 12}},\n	{"name": "final",'],
		["game/data.gd", '"jump_height": 138.0', '"jump_height": 160.0'],
		["game/data.gd", '"size": Vector2i(34, 62), "hp": 18', '"size": Vector2i(44, 74), "hp": 44'],
		["game/data.gd", '#...P........1.................####', '#...P......f.1.................####'],
		["game/data.gd", '#.....a....................b....', '#.....a....------..........b....'],
		["game/data.gd", 'PICTURE: Vector2i = Vector2i(480, 270)', 'PICTURE: Vector2i = Vector2i(640, 360)'],
	],
}


func run() -> void:
	var home := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	var box := DirAccess.create_temp("starters_test")
	for kind in DirAccess.get_directories_at(home.path_join("starters")):
		var must: Dictionary = KINDS.get(kind, WHOLE)
		var game := box.get_current_dir().path_join(kind)
		var from := Time.get_ticks_msec()
		var out: Array = []
		var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", home, "-s", "tools/studio.gd", "--", "new", kind, game, "Moss Lantern"] + must.words, out, true)
		var seconds := (Time.get_ticks_msec() - from) / 1000.0
		if code != 0:
			print(out[0])
		check(code == 0 and "CHECK: PASS" in out[0], "%s: one command, everything green after %.0f s" % [kind, seconds])
		check(seconds < 60.0, "%s: in less than a minute" % kind)
		check(must.tests.all(func(test: String) -> bool: return "ok    tests/%s.gd" % test in out[0]), "%s: its own tests ran, %s" % [kind, must.tests])
		for file in ["project.godot", "AGENTS.md", "CLAUDE.md", "GAME-BRIEF.md", ".gitignore", "studio.json", "export_presets.cfg", "tools/godot/server.mjs", "tools/godot/cli.mjs", "tools/godot/.gdignore", ".mcp.json", ".cursor/mcp.json", ".codex/config.toml"] + must.files:
			check(FileAccess.file_exists(game.path_join(file)), "%s: %s" % [kind, file])
		check(FileAccess.get_file_as_string(game.path_join("AGENTS.md")).length() <= 3000, "%s: AGENTS.md has at most 3,000 characters" % kind)
		_skills(kind, game, home)
		check("node tools/godot/cli.mjs" in FileAccess.get_file_as_string(game.path_join("AGENTS.md")), "%s: AGENTS.md says how to reach the Godot tools" % kind)
		_settings(kind, game)
		_packed(kind, game)
		var number := RegEx.create_from_string("\\b(480|270)\\b")
		for folder: String in ["game", "tools"]:
			for file in DirAccess.get_files_at(game.path_join(folder)):
				check(file == "data.gd" or number.search(FileAccess.get_file_as_string(game.path_join(folder).path_join(file))) == null, "%s: %s/%s asks how large the picture is, instead of knowing it" % [kind, folder, file])
		if WISHES.has(kind):
			_wishes(kind, game)


## One page for each job, in every folder where AI apps look, and named for those that do not look.
func _skills(kind: String, game: String, home: String) -> void:
	var agents := FileAccess.get_file_as_string(game.path_join("AGENTS.md"))
	var without: Array = JSON.parse_string(FileAccess.get_file_as_string(home.path_join("starters/%s/starter.json" % kind))).get("without", [])
	var wanted := Array(DirAccess.get_directories_at(home.path_join(".agents/skills"))).filter(func(skill: String) -> bool: return not skill in without)
	check("play-and-look" in wanted and ".agents/skills/<name>/SKILL.md" in agents, "%s: AGENTS.md says how to open a skill" % kind)
	for place: String in [".agents/skills", ".claude/skills"]:
		check(Array(DirAccess.get_directories_at(game.path_join(place))) == wanted, "%s: %s has the skills that this kind of game needs" % [kind, place])
	for skill: String in wanted:
		check(skill in agents, "%s: AGENTS.md names %s" % [kind, skill])
		check(FileAccess.get_file_as_string(game.path_join(".claude/skills").path_join(skill).path_join("SKILL.md")) == FileAccess.get_file_as_string(home.path_join(".agents/skills").path_join(skill).path_join("SKILL.md")), "%s: %s is whole" % [kind, skill])
	var put := FileAccess.open(game.path_join(".agents/skills/play-and-look/steps.json"), FileAccess.WRITE)      # `include_filter` takes every *.json; _packed looks for it
	put.store_string("{}")
	put.close()


func _settings(kind: String, game: String) -> void:
	var project := ConfigFile.new()
	project.load(game.path_join("project.godot"))
	check(project.get_value("application", "config/name") == "Moss Lantern", "%s: the game has its name" % kind)
	check(project.get_value("rendering", "renderer/rendering_method") == "gl_compatibility" and project.get_value("physics", "common/physics_ticks_per_second") == 60, "%s: Compatibility, 60 steps a second" % kind)
	var presets := ConfigFile.new()
	check(presets.load(game.path_join("export_presets.cfg")) == OK, "%s: export presets" % kind)
	var names: Array = []
	for part in presets.get_sections():
		if presets.has_section_key(part, "platform"):
			names.append(presets.get_value(part, "name"))
			var inside: String = presets.get_value(part, "include_filter")
			var outside: String = presets.get_value(part, "exclude_filter")
			check("*.json" in inside and "*.txt" in inside and "tests/*" in outside and "tools/*" in outside and ".mcp.json,opencode.json" in outside, "%s: %s takes data files along and leaves tests, tools and the settings of AI apps at home" % [kind, names[-1]])
	check(names == ["Web", "Windows", "macOS", "Linux"], "%s: web, Windows, macOS, Linux" % kind)
	check(presets.get_value("preset.2.options", "application/bundle_identifier") == "com.example.mosslantern", "%s: a bundle name of its own" % kind)


## What a player gets, with the link to the editor switched on as a person may have it: the game, and nothing of the workshop.
func _packed(kind: String, game: String) -> void:
	var project := FileAccess.open(game.path_join("project.godot"), FileAccess.READ_WRITE)
	project.seek_end()
	project.store_string("\n[editor_plugins]\n\nenabled=PackedStringArray(\"res://tools/godot/editor-link/plugin.cfg\")\n")
	project.close()
	var pack := game.path_join("build/all.zip")
	DirAccess.make_dir_recursive_absolute(pack.get_base_dir())
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", game, "--export-pack", "Linux", pack], out, true)
	var zip := ZIPReader.new()
	check(code == 0 and zip.open(pack) == OK and not "ERROR" in out[0], "%s: it can be packed" % kind)
	var files := Array(zip.get_files())
	check("project.binary" in files and files.any(func(f: String) -> bool: return f.begins_with("game/")), "%s: the game is in the pack" % kind)
	var strange := files.filter(func(f: String) -> bool: return f.begins_with("tools/") or f.begins_with("tests/") or f.begins_with(".agents/") or f.begins_with(".claude/") or f.get_extension() in ["mjs", "toml", "md"] or f.get_file() in [".mcp.json", "mcp.json", "opencode.json", "settings.json"])
	check(strange.is_empty(), "%s: no tools, no tests, no skills and no settings of an AI app are in it %s" % [kind, strange])


func _wishes(kind: String, game: String) -> void:
	for wish: Array in WISHES[kind]:
		var text := FileAccess.get_file_as_string(game.path_join(wish[0]))
		check(text.count(wish[1]) == 1, "%s: '%s' stands once in %s" % [kind, wish[1], wish[0]])
		var file := FileAccess.open(game.path_join(wish[0]), FileAccess.WRITE)
		file.store_string(text.replace(wish[1], wish[2]))
		file.close()
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", game, "-s", "tools/studio.gd", "--", "check", "test_rules", "test_play"], out, true)
	if code != 0:
		print(out[0])
	check(code == 0 and "CHECK: PASS" in out[0], "%s: still green with a chain of four, a higher jump, a bigger foe that stands beside the start, a platform above it and a larger picture" % kind)
