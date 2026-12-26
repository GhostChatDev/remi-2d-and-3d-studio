extends TestKit
## Every starter of the studio has a test file of its own, test_starters_<kind>.gd, that makes a whole game of it and plays it (starters_checks.gd).
## Here: none is forgotten.


func run() -> void:
	var home := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	var kinds := DirAccess.get_directories_at(home.path_join("starters"))
	check(kinds.size() >= 3, "there are starters: %s" % [kinds])
	for kind in kinds:
		var file := "res://tests/test_starters_%s.gd" % kind.replace("-", "_")
		check(FileAccess.file_exists(file) and 'starter = "%s"' % kind in FileAccess.get_file_as_string(file), "%s has a test of its own: %s" % [kind, file])
