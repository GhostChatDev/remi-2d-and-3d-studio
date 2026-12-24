class_name WarSave
extends RefCounted
## What the player has done, and the settings. One JSON file in user:// with a second copy; a broken file is noticed and the copy used.

static var path: String = "user://warden.json"      ## tests write somewhere else

var hearth: String = ""              ## "" = a new game, on the beach
var lit: Array = []
var embers: Array = []
var shards: Array = []
var opened: Array = []
var fallen: Array = []               ## great foes that stay dead, by their number in WarSpots.FOES
var told: Array = []                 ## talks and hints already heard
var steps: int = 0
var deaths: int = 0
var best: Dictionary = {}            ## {"steps", "deaths", "shards"} of the best finished run
var options: Dictionary = {"music": 0.7, "sfx": 0.8, "calm": false, "quality": "medium", "grain": false, "sense": 1.0, "flip_y": false}

const RUN: Array[String] = ["hearth", "lit", "embers", "shards", "opened", "fallen", "told", "steps", "deaths"]


func started() -> bool:
	return hearth != "" or steps > 0


func new_run() -> void:
	hearth = ""
	steps = 0
	deaths = 0
	for list: Array in [lit, embers, shards, opened, fallen, told]:
		list.clear()


## Counts a finished run. True if it is the best so far: fewer minutes win, among equals fewer deaths.
func finish() -> bool:
	var better: bool = best.is_empty() or steps < int(best.steps) or (steps == int(best.steps) and deaths < int(best.deaths))
	if better:
		best = {"steps": steps, "deaths": deaths, "shards": shards.size()}
	return better


func store() -> void:
	var d: Dictionary = {"best": best, "options": options}
	for k: String in RUN:
		d[k] = get(k)
	var text: String = JSON.stringify(d)
	var whole: String = JSON.stringify({"sum": text.md5_text(), "data": text})
	if FileAccess.file_exists(path) and not _open(path).is_empty():
		DirAccess.copy_absolute(path, path + ".old")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(whole)


static func _open(file: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file)) != OK or not json.data is Dictionary:
		return {}
	var text: String = str((json.data as Dictionary).get("data", ""))
	if text.md5_text() != (json.data as Dictionary).get("sum", "") or json.parse(text) != OK or not json.data is Dictionary:
		return {}
	return json.data


static func read() -> WarSave:
	var s := WarSave.new()
	var d: Dictionary = _open(path)
	if d.is_empty():
		d = _open(path + ".old")
	for k: String in d:
		if k == "options":
			(s.options as Dictionary).merge(d[k], true)
		elif k in ["steps", "deaths"]:
			s.set(k, int(d[k]))
		elif k == "best" or k in RUN:
			s.set(k, d[k])
	for i in s.fallen.size():
		s.fallen[i] = int(s.fallen[i])
	return s


static func clock(n: int) -> String:
	return "%d:%02d" % [n / 3600, n / 60 % 60]
