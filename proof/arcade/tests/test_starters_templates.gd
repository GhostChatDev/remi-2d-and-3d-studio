extends "res://tests/templates_checks.gd"
## The flat templates, and the whole check of one of them. The checks: templates_checks.gd.


func run() -> void:
	templates(false)
	var home := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	var box := DirAccess.create_temp("templates_check")
	var game := box.get_current_dir().path_join("village")
	godot(home, ["-s", "tools/studio.gd", "--", "new", "village", game, "Moss Lantern"])
	var said := godot(game, ["-s", "tools/studio.gd", "--", "check"])
	check("CHECK: PASS" in said, "the tests of its game are green inside a template%s" % ("" if "CHECK: PASS" in said else "\n" + said))
