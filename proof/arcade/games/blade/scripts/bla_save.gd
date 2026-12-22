class_name BlaSave
extends RefCounted
## What is kept between days in user://blade.json: beaten wardens, skills, hidden lamps, best letters and times, trials, settings.

static var path: String = "user://blade.json"

const EMPTY: Dictionary = {"wardens": [], "skills": [], "lamps": [], "best": {}, "trials": {}, "won": false, "seen": [], "music": 0.8, "sfx": 0.9, "calm": false}

var data: Dictionary = EMPTY.duplicate(true)


static func open() -> BlaSave:
	var s := BlaSave.new()
	if FileAccess.file_exists(path):
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
			for key: String in EMPTY:           # only what we know, only of the right kind
				var value: Variant = json.data.get(key)
				if typeof(value) == typeof(EMPTY[key]) or (value is int and EMPTY[key] is float):
					s.data[key] = value
	return s


func write() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t") + "\n")


## Everything of the journey is forgotten; best marks, trials and settings stay.
func new_journey() -> void:
	for key: String in ["wardens", "skills", "lamps", "seen"]:
		data[key] = []


func add(list: String, what: String) -> bool:
	if what in data[list]:
		return false
	data[list].append(what)
	return true


func skills() -> Array:
	return data.skills


## Keeps the better letter and the better time; true when one of them is new.
func result(id: String, letter: String, seconds: float) -> bool:
	var old: Dictionary = data.best.get(id, {"letter": "", "time": INF})
	var best := {"letter": BlaRank.better(letter, old.letter), "time": minf(seconds, old.time)}
	var news: bool = best.letter != old.letter or best.time < old.time
	data.best[id] = best
	return news
