extends "res://tests/templates_checks.gd"
## The 3D templates, and a studio as one file, which has none of the pictures: a template fetches them. The checks: templates_checks.gd.

const COMMIT: String = "0123456789012345678901234567890123456789"


func run() -> void:
	templates(true)
	_fetched()


func _fetched() -> void:
	var real := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
	var box := DirAccess.create_temp("templates_fetch")
	var at := box.get_current_dir()
	for tool: String in ["studio.gd", "cast.gd", "comet.gd", "level.gd"]:
		_put(at.path_join("studio/tools").path_join(tool), FileAccess.get_file_as_string(real.path_join("tools").path_join(tool)))
	_put(at.path_join("studio/starters/mini/starter.json"), '{"says": "s", "game": "mini", "kits": [], "where": [], "read": "01 §1"}')
	_put(at.path_join("studio/starters/mini/project.godot"), 'config_version=5\n\n[application]\n\nconfig/name="{{name}}"\n')
	_put(at.path_join("studio/proof/arcade/games/mini/dot.txt.import"), "x")
	_put(at.path_join("studio/design/source/copy-of.txt"), "commit: %s\n" % COMMIT)
	_put(at.path_join("net/%s/proof/arcade/games/mini/dot.txt" % COMMIT), "the picture")
	var args := ["-s", "tools/studio.gd", "--", "new", "mini"]
	OS.set_environment("STUDIO_FILES", "file://" + at.path_join("nowhere"))
	var said := godot(at.path_join("studio"), args + [at.path_join("lost"), "Lost"])
	check("REFUSED" in said and "did not come" in said and not DirAccess.dir_exists_absolute(at.path_join("lost/games")), "what does not come is told, and nothing half is left\n" + said)
	OS.set_environment("STUDIO_FILES", ("file://" if at.begins_with("/") else "file:///") + at.path_join("net"))
	said = godot(at.path_join("studio"), args + [at.path_join("made"), "Made"])
	check(FileAccess.get_file_as_string(at.path_join("made/games/mini/dot.txt")) == "the picture", "what a copy lacks is fetched, by the commit it names\n" + said)
	OS.unset_environment("STUDIO_FILES")


func _put(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
