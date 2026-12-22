class_name StrSave
extends RefCounted
## What stays between two evenings: buttons, volumes, options, best times. One JSON file in user://.

const DEFAULTS: Dictionary = {"music": 0.8, "sfx": 0.9, "calm": false, "level": 2, "best": {}, "cleared": {}, "streak": 0, "name": "LAMPLIGHTER", "address": "127.0.0.1", "pads": [{}, {}]}

static var place: String = "user://street.json"      # tests write somewhere else

var path: String = ""
var data: Dictionary = {}


func _init(from: String = "") -> void:
	path = from if from != "" else place
	data = DEFAULTS.duplicate(true)
	if FileAccess.file_exists(path):
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if read is Dictionary:
			for key: String in DEFAULTS:
				if read.has(key) and _alike(read[key], DEFAULTS[key]):
					data[key] = read[key]
	if data.pads.size() != 2 or not data.pads[0] is Dictionary or not data.pads[1] is Dictionary:
		data.pads = [{}, {}]
	data.level = clampi(int(data.level), 1, 5)


func _alike(a: Variant, b: Variant) -> bool:
	return typeof(a) == typeof(b) or (a is float and b is int) or (a is int and b is float)


func write() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "\t"))


## A finished arcade run in steps. True when it is the best one of this fighter.
func finished(id: String, steps: int, level: int) -> bool:
	data.cleared[id] = maxi(int(data.cleared.get(id, 0)), level)
	var better: bool = not data.best.has(id) or steps < int(data.best[id])
	if better:
		data.best[id] = steps
	write()
	return better


static func clock(steps: int) -> String:
	@warning_ignore("integer_division")
	return "%d:%02d.%02d" % [steps / 3600, steps / 60 % 60, steps % 60 * 100 / 60]
