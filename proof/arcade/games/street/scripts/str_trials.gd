class_name StrTrials
extends RefCounted
## The combos of the four, from easy to hard, as lists of moves. Damage and length are not written down but played:
## StrHands plays each one in the real rules, so what the pages say is always true.

const FILE: String = "res://games/street/data/trials.json"

static var _all: Dictionary = {}
static var _played: Dictionary = {}


static func of(id: String) -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _all[id]


## {"moves", "hits", "damage", "steps"} as it really comes out against someone who guards as soon as he can.
static func played(id: String, n: int) -> Dictionary:
	var key := "%s%d" % [id, n]
	if not _played.has(key):
		var trial: Dictionary = of(id)[n]
		_played[key] = StrHands.play(StrRoster.data(id), StrRoster.data(rival(id)), trial.moves, int(trial.get("gap", 700)), 1000)
	return _played[key]


static func rival(id: String) -> String:
	return "juno" if id == "bram" else "bram"


## The same as tasks for StrCoach.
static func tasks(id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for trial: Dictionary in of(id):
		var need: Array[Dictionary] = []
		for move: String in trial.moves:
			var m := StrRoster.data(id).get_move(move)
			need.append({"text": m.name, "cmd": m.cmd, "air": m.from == FightMove.From.AIR, "move": move})
		out.append({"title": trial.name, "text": trial.tip, "need": need, "chain": true, "gap": int(trial.get("gap", 700)), "show": trial.moves, "dummy": "stand"})
	return out
