extends TestKit
## The templates of the studio (starters/<kind> with "game" or "whole"): one command makes each, it opens and PLAY leads into the game. The rules of those games
## are tested where the games live (games/, proof/). test_starters_templates.gd takes the flat ones, test_starters_templates_deep.gd the 3D ones.


func templates(three: bool) -> void:
	var home := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	var box := DirAccess.create_temp("templates_test")
	var seen := 0
	for kind in DirAccess.get_directories_at(home.path_join("starters")):
		var about: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(home.path_join("starters/%s/starter.json" % kind)))
		if not (about.has("game") or about.has("whole")) or about.get("3d", false) != three:
			continue
		seen += 1
		var game := box.get_current_dir().path_join(kind)
		var said := godot(home, ["-s", "tools/studio.gd", "--", "new", kind, game, "Moss Lantern"])
		check("can be played" in said, "%s: one command makes it %s" % [kind, "" if "can be played" in said else "\n" + said])
		said = godot(game, ["--fixed-fps", "60", "-s", ProjectSettings.globalize_path("res://tests/template_opens.gd")])
		var bad := RegEx.create_from_string("(?m)^(FAIL:|ERROR|.*SCRIPT ERROR).*").search(said)
		check("OPENED" in said and bad == null, "%s: it opens, PLAY leads into the game%s" % [kind, "" if bad == null else ": " + bad.get_string()])
		var page := FileAccess.get_file_as_string(game.path_join("AGENTS.md"))
		check(page.length() > 500 and page.length() <= 3000 and not "{{" in page and "CLAUDE.md" in DirAccess.get_files_at(game), "%s: its page for an AI is whole, at most 3,000 characters" % kind)
		check('config/name="Moss Lantern"' in FileAccess.get_file_as_string(game.path_join("project.godot")), "%s: the game has its name" % kind)
	check(seen >= 4, "there are templates: %d" % seen)


func godot(project: String, args: Array) -> String:
	var out: Array = []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", project] + args, out, true)
	return out[0]
