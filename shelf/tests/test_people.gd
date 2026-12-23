extends TestKit
## The people of the shelf on the kit `rig`, which is not in this folder: a small game with the kit is made, and tests/parts/people_part.gd runs there.

const KITS: String = "../proof/arcade/kit"
## The licence of the body data as its makers wrote it, LICENSE.ASSETS.md at the pinned commit.
const LICENCE: String = "f6089cba01cb570a24712b41ab8a586ccd3cc5ef53dc266ca50b95c288956d2c"


func run() -> void:
	var here := ProjectSettings.globalize_path("res://").trim_suffix("/")
	var people := here.path_join("art/shelf/people")
	check(FileAccess.get_sha256(people.path_join("LICENSE.txt")) == LICENCE, "the licence is that of the makers, byte for byte")
	var temp := DirAccess.create_temp("shelf_people")
	var game := temp.get_current_dir()
	for kit: String in ["rig", "test"]:
		_copy(here.path_join(KITS).simplify_path().path_join(kit), game.path_join("kit").path_join(kit))
	DirAccess.copy_absolute(here.path_join("tests/parts/people_part.gd"), game.path_join("part.gd"))
	var file := FileAccess.open(game.path_join("project.godot"), FileAccess.WRITE)
	file.store_string("config_version=5\n[application]\nconfig/name=\"People\"\n")
	file.close()
	var out: Array = []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", game, "--import"], out, true)
	check(not "SCRIPT ERROR" in out[0], "the kit rig can be read alone")
	out.clear()
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", game, "--fixed-fps", "60", "-s", "part.gd", "--", people], out, true)
	for line: String in (out[0] as String).split("\n"):
		if line.begins_with("PASS:") or line.begins_with("FAIL:") or "ERROR" in line:
			check(line.begins_with("PASS:"), line.trim_prefix("PASS: "))
	check(code == 0 and "RESULT: PASS" in out[0], "the whole part ran")


func _copy(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for file in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(file), to.path_join(file))
	for folder in DirAccess.get_directories_at(from):
		_copy(from.path_join(folder), to.path_join(folder))
