class_name ArnSave
extends RefCounted
## What stays between two evenings: options, keys, best results. One small JSON file; a broken one is replaced by a fresh start.

const FRESH: Dictionary = {
	"music": 7, "sound": 9, "calm": false, "mirror": true, "rounds": 3, "level": 2, "pad_first": 1,
	"name": "Guest", "address": "", "keys": {}, "best": {}, "longest": 0, "lesson": 0, "wins": 0, "ended": {},
}

static var path: String = "user://arena.json"
static var data: Dictionary = {}


static func load_all() -> void:
	data = FRESH.duplicate(true)
	if not FileAccess.file_exists(path):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return
	for key: String in FRESH:
		var kept: Variant = json.data.get(key)
		if kept == null:
			continue
		match typeof(FRESH[key]):
			TYPE_INT:
				if kept is float or kept is int:
					data[key] = int(kept)
			TYPE_STRING:
				if kept is String:
					data[key] = kept.left(40)
			TYPE_BOOL:
				if kept is bool:
					data[key] = kept
			TYPE_DICTIONARY:
				if kept is Dictionary:
					data[key] = kept
	data.music = clampi(data.music, 0, 10)
	data.sound = clampi(data.sound, 0, 10)
	data.rounds = clampi(data.rounds, 1, 3)
	data.level = clampi(data.level, 1, 5)


static func write() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "\t"))


static func use_volumes() -> void:
	SndBox.set_volume("Music", data.music / 10.0)
	SndBox.set_volume("Sfx", data.sound / 10.0)


## A finished ladder. Better: a harder level, then fewer tries, then less time. Returns true for a new best.
static func ladder_done(id: String, level: int, tries: int, seconds: int) -> bool:
	data.ended[id] = true
	var old: Dictionary = data.best.get(id, {})
	var better: bool = old.is_empty() or level > int(old.level) or level == int(old.level) and (tries < int(old.tries) or tries == int(old.tries) and seconds < int(old.seconds))
	if better:
		data.best[id] = {"level": level, "tries": tries, "seconds": seconds}
	write()
	return better


static func combo_done(hits: int) -> void:
	data.longest = maxi(data.longest, hits)
