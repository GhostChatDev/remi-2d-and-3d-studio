class_name RunScore
extends RefCounted
## Points, lives and the freed musicians of one game, the count at the end, and the best result on disk.

const LIVES: int = 3
const EXTRA_LIFE: int = 60000            # points for one more life, again and again
const PER_CAPTIVE: int = 5000
const PER_LIFE: int = 10000
const PAR_SECONDS: int = 420             # each second faster than this is worth something
const PER_SECOND: int = 100
const RANKS: Array = [[260000, "GOLDEN BATON"], [190000, "BAND LEADER"], [130000, "FIRST TRUMPET"], [70000, "DRUMMER"], [0, "TRIANGLE PLAYER"]]

static var path: String = "user://brass_and_boots.json"     # tests use their own

var points: Array[int] = [0, 0]
var lives: Array[int] = [LIVES - 1, LIVES - 1]               # more after the one that is played now
var freed: Dictionary = {}
var continues: int = 0
var steps: int = 0
var _next_life: Array[int] = [EXTRA_LIFE, EXTRA_LIFE]


## True when it brought one more life.
func add(who: int, amount: int) -> bool:
	points[who] += amount
	if points[who] < _next_life[who]:
		return false
	_next_life[who] += EXTRA_LIFE
	lives[who] += 1
	return true


func set_free(kind: String) -> void:
	freed[kind] = int(freed.get(kind, 0)) + 1


func band() -> int:
	return freed.values().reduce(func(a: int, b: int) -> int: return a + b, 0)


## One life is gone. False: that was the last one.
func lose(who: int) -> bool:
	lives[who] -= 1
	return lives[who] >= 0


## Going on after the last life: new lives, the points start again, the band stays free.
func go_on() -> void:
	continues += 1
	points = [0, 0]
	lives = [LIVES - 1, LIVES - 1]
	_next_life = [EXTRA_LIFE, EXTRA_LIFE]


func total() -> int:
	return points[0] + points[1]


## The lines of the count: [words, how many, points for each].
func count(two: bool) -> Array:
	return [["MUSICIANS FREE", band(), PER_CAPTIVE], ["LIVES LEFT", lives[0] + (lives[1] if two else 0), PER_LIFE], ["SECONDS SAVED", maxi(PAR_SECONDS - steps / 60, 0), PER_SECOND]]


static func rank(value: int) -> String:
	for r: Array in RANKS:
		if value >= r[0]:
			return r[1]
	return ""


## {"points", "band", "seconds"} or an empty Dictionary. A broken file counts as none.
static func best() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary or not json.data.has("points"):
		return {}
	return json.data


## Keeps the result if it is better. True: a new best.
func save() -> bool:
	if total() <= int(best().get("points", 0)):
		return false
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"points": total(), "band": band(), "seconds": steps / 60}))
	return true
