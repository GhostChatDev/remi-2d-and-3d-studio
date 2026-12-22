class_name FrontSave
extends RefCounted
## What the front page remembers: the last game, the games whose keys you have seen, and sound on or off.

static var path: String = "user://arcade.json"
static var last: String = ""
static var seen: Array[String] = []
static var sound: bool = true


static func read() -> void:
	last = ""
	seen.clear()
	sound = true
	if not FileAccess.file_exists(path):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return
	last = str(json.data.get("last", ""))
	sound = json.data.get("sound", true) != false
	if json.data.get("seen") is Array:
		for id: Variant in json.data.seen:
			seen.append(str(id))


static func write() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"last": last, "seen": seen, "sound": sound}))
