extends TestKit
## Every starter of the studio: one command makes a whole game of it in a temporary folder, its own tests play that game, and it is ready to be exported.

func run() -> void:
	var home := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	var box := DirAccess.create_temp("starters_test")
	for kind in DirAccess.get_directories_at(home.path_join("starters")):
		var game := box.get_current_dir().path_join(kind)
		var from := Time.get_ticks_msec()
		var out: Array = []
		var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", home, "-s", "tools/studio.gd", "--", "new", kind, game, "Moss Lantern"], out, true)
		var seconds := (Time.get_ticks_msec() - from) / 1000.0
		if code != 0:
			print(out[0])
		check(code == 0 and "CHECK: PASS" in out[0], "%s: one command, everything green after %.0f s" % [kind, seconds])
		check(seconds < 60.0, "%s: in less than a minute" % kind)
		check("ok    tests/test_play.gd" in out[0] and "ok    tests/test_rules.gd" in out[0], "%s: a bot played it to the goal, its rules hold" % kind)
		for file in ["project.godot", "AGENTS.md", "CLAUDE.md", ".gitignore", "studio.json", "export_presets.cfg", "tools/film.gd", "game/data.gd"]:
			check(FileAccess.file_exists(game.path_join(file)), "%s: %s" % [kind, file])
		check(FileAccess.get_file_as_string(game.path_join("AGENTS.md")).length() <= 3000, "%s: AGENTS.md has at most 3,000 characters" % kind)
		_settings(kind, game)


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
			check("*.json" in inside and "*.txt" in inside and "tests/*" in outside and "tools/*" in outside, "%s: %s takes data files along and leaves tests and tools at home" % [kind, names[-1]])
	check(names == ["Web", "Windows", "macOS", "Linux"], "%s: web, Windows, macOS, Linux" % kind)
	check(presets.get_value("preset.2.options", "application/bundle_identifier") == "com.example.mosslantern", "%s: a bundle name of its own" % kind)
