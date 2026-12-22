class_name CasSave
extends RefCounted
## One small file for both modes, with a check number and a second copy, so a broken write never costs a game.

const PATH: String = "user://castle.json"

static var path: String = PATH          # a test writes somewhere else


static func write(all: Dictionary) -> bool:
	var body := JSON.stringify(all)
	var text := JSON.stringify({"check": body.md5_text(), "body": body})
	if FileAccess.file_exists(path) and not _read(path).is_empty():
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".old"))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	return true


## Everything that was saved; {} when there is nothing.
static func read() -> Dictionary:
	var now := _read(path)
	return now if not now.is_empty() else _read(path + ".old")


static func _read(from: String) -> Dictionary:
	if not FileAccess.file_exists(from):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(from)) != OK or not json.data is Dictionary:
		return {}
	var body: String = json.data.get("body", "")
	if body.md5_text() != json.data.get("check", "") or json.parse(body) != OK:
		return {}
	return json.data


static func forget() -> void:
	for p: String in [path, path + ".old"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
