extends TestKit
## tools/fetch.gd without the net: what is fetched is kept only when it is the very same that was looked at.

var fetch: GDScript = load(ProjectSettings.globalize_path("res://").path_join("../tools/fetch.gd").simplify_path())
var temp: DirAccess = DirAccess.create_temp("shelf_fetch")
var box: String = temp.get_current_dir()


func run() -> void:
	_store("src/Lamp-1/addons/lamp/lamp.gd", "extends Node\n")
	_store("src/Lamp-1/addons/lamp/.hidden", "dot\n")
	_store("src/Lamp-1/addons/lamp/tests/t.gd", "extends Node\n")
	_store("src/Lamp-1/LICENSE", "MIT License\n")
	_store("src/Lamp-1/huge.txt", "not wanted\n")
	check(OS.execute("tar", ["-czf", box + "/lamp.tgz", "-C", box + "/src", "Lamp-1"]) == 0, "an archive as GitHub makes them")
	var zip := ZIPPacker.new()
	zip.open(box + "/lamp.zip")
	for file: String in ["addons/lamp/lamp.gd", "addons/lamp/.hidden", "addons/lamp/tests/t.gd", "LICENSE", "../out.txt"]:
		zip.start_file(file)
		zip.write_file(FileAccess.get_file_as_bytes(box + "/src/Lamp-1/" + file) if not file.begins_with("..") else "bad".to_utf8_buffer())
		zip.close_file()
	zip.close()
	_store("right/addons/lamp/lamp.gd", "extends Node\n")
	_store("right/addons/lamp/.hidden", "dot\n")
	_store("right/addons/lamp/LICENSE", "MIT License\n")
	var sum: String = fetch.sum(box + "/right")
	var item := {"name": "lamp", "url": "file://" + box + "/lamp.tgz", "sum": sum, "take": [["addons/lamp", "addons/lamp"], ["LICENSE", "addons/lamp/LICENSE"]], "drop": ["addons/lamp/tests"]}
	var one: RefCounted = fetch.new(item, box + "/cache")
	check(one.get_it() and one.why == "" and fetch.files(one.folder) == ["addons/lamp/.hidden", "addons/lamp/LICENSE", "addons/lamp/lamp.gd"], "it comes, with its licence, without what is not wanted")
	DirAccess.rename_absolute(box + "/lamp.tgz", box + "/away.tgz")
	check(fetch.new(item, box + "/cache").get_it(), "a second time it needs no net")
	_store("cache/%s/addons/lamp/lamp.gd" % one.folder.get_file(), "extends Node2D\n")
	one = fetch.new(item, box + "/cache")
	check(not one.get_it() and "download failed" in one.why, "a changed one in the cache does not count: " + one.why.left(40))
	DirAccess.rename_absolute(box + "/away.tgz", box + "/lamp.tgz")
	check(one.get_it() and FileAccess.get_file_as_string(one.folder + "/addons/lamp/lamp.gd") == "extends Node\n", "and is fetched anew")
	item.url = "file://" + box + "/lamp.zip"
	check(fetch.new(item, box + "/zip").get_it() and not FileAccess.file_exists(box.get_base_dir() + "/out.txt"), "a zip too, and nothing gets out of its folder")
	var other: Dictionary = item.merged({"sum": "0".repeat(64)}, true)
	one = fetch.new(other, box + "/bad")
	check(not one.get_it() and "not the files" in one.why and not DirAccess.dir_exists_absolute(one.folder), "other files than those that were looked at are not kept")
	one = fetch.new(item.merged({"take": [["addons/none", "addons/none"]], "sum": "1".repeat(64)}, true), box + "/none")
	check(not one.get_it() and "addons/none is not in" in one.why, "a folder that is gone is said")


func _store(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(box.path_join(path).get_base_dir())
	var file := FileAccess.open(box.path_join(path), FileAccess.WRITE)
	file.store_string(text)
