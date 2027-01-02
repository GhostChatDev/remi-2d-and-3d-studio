extends SceneTree
## Writes moves.json: the tested moves of the heroes as a few key poses each, so that somebody can change them in Remi Game Studio. The numbers come out of
## the kit (kit/draw/drw_moves.gd); make_choices.py puts them into choices.json. In the web game that build.js made:
##   godot --headless --path <game> -s <this file> -- out=web/remi/moves.json
## A move that is written there in key poses keeps its own. One that is written channel by channel (standing, running) is read at even places instead.

const NAMES: Dictionary = {
	"idle": ["Stand", "ground"], "run": ["Run", "ground"], "start": ["Set off", "ground"], "turn": ["Turn round", "ground"], "skid": ["Stop", "ground"], "crouch": ["Duck", "ground"],
	"jump": ["Jump", "air"], "apex": ["Top of the jump", "air"], "fall": ["Fall", "air"], "land": ["Land", "air"], "land_hard": ["Land hard", "air"], "wall_slide": ["Slide down a wall", "air"],
	"dash": ["Dash", "air"], "dash_end": ["End of a dash", "air"],
	"sword_1": ["First blow", "blow"], "sword_2": ["Second blow", "blow"], "sword_3": ["Third blow", "blow"], "sword_up": ["Blow upwards", "blow"], "sword_final": ["The big blow", "blow"],
	"sword_air": ["First blow in the air", "blow"], "sword_air_2": ["Second blow in the air", "blow"], "sword_air_3": ["Third blow in the air", "blow"], "sword_down": ["Dive", "blow"],
	"hurt": ["Get hit", "blow"], "ko": ["Go down", "blow"], "cheer": ["Victory dance", "light"]}
## The one move that the library does not have: he dances when he has reached the light (game/hero.gd, "glad"). Down and up on one leg and on the other,
## low, a jump with both arms, and the blade held high.
const CHEER: Dictionary = {"phases": {"loop": 100}, "pictures": 28, "keys": [
	[0.0, {"from": "ready", "grip": 0, "hip": [-0.02, -0.80], "lean": 12, "curl": 8, "look": 6, "stretch": 0.95, "hand_n": [0.80, 0.42], "hand_f": [-0.62, 0.42], "blade": -46}],
	[0.12, {"from": "ready", "grip": 0, "hip": [0.06, -0.99], "lean": -8, "curl": -10, "look": -16, "stretch": 1.08, "hand_n": [0.80, -0.58], "hand_f": [-0.70, -0.64], "blade": -78, "foot_n": [-0.50, -0.34, 46], "foot_f": [0.10, 0, 0]}],
	[0.25, {"from": "ready", "grip": 0, "hip": [0.02, -0.80], "lean": 12, "curl": 8, "look": 6, "stretch": 0.95, "hand_n": [0.82, 0.36], "hand_f": [-0.62, 0.46], "blade": -50}],
	[0.37, {"from": "ready", "grip": 0, "hip": [-0.10, -0.99], "lean": -6, "curl": -10, "look": -16, "stretch": 1.08, "hand_n": [0.86, -0.46], "hand_f": [-0.80, -0.50], "blade": -66, "foot_n": [-0.12, 0, 0], "foot_f": [0.46, -0.36, -14]}],
	[0.52, {"from": "ready", "grip": 0, "hip": [-0.04, -0.62], "lean": 30, "curl": 14, "neck": -8, "look": 2, "stretch": 0.92, "hand_n": [0.62, 0.74], "hand_f": [-0.72, 0.56], "blade": 12}],
	[0.64, {"from": "ready", "grip": 0, "hip": [0.0, -1.44], "lean": 2, "curl": -14, "look": -18, "stretch": 1.12, "hand_n": [0.72, -0.68], "hand_f": [-0.66, -0.72], "blade": -86, "foot_n": [-0.40, -0.56, 58], "foot_f": [0.28, -0.60, 22], "air": 1}],
	[0.76, {"from": "ready", "grip": 0, "hip": [-0.02, -0.64], "lean": 24, "curl": 14, "look": 4, "stretch": 0.92, "hand_n": [0.86, 0.22], "hand_f": [-0.80, 0.10], "blade": -34}],
	[0.88, {"from": "ready", "grip": 0, "hip": [-0.04, -0.95], "lean": -5, "curl": -6, "look": -10, "stretch": 1.04, "hand_n": [0.84, -0.44], "hand_f": [-0.50, 0.70], "blade": -62}]]}
## Only whoever shoots has these (starters/run-shoot/game/aims.gd); they lie in choices.json with that kind of game. The two in which he runs are written in
## tracks that go on with the legs of the run: they stay as they are.
const AIMS: Dictionary = {
	"aim_f": "Shoot ahead", "aim_upf": "Shoot up and ahead", "aim_up": "Shoot straight up", "crouch_aim": "Duck and shoot",
	"air_f": "In the air: ahead", "air_upf": "In the air: up and ahead", "air_up": "In the air: straight up", "air_downf": "In the air: down and ahead", "air_down": "In the air: straight down"}
const EVEN: Dictionary = {"run": [0, 2, 5, 8, 11, 13, 16, 19]}      # contact, down, passing, up; twice
const KEEPS: Array[String] = ["phases", "stride", "way", "whole", "blown", "pictures"]


func _init() -> void:
	var out := {}
	for clip: String in NAMES:
		out[clip] = about(clip)
	for clip: String in AIMS:
		out[clip] = about(clip).merged({"kind": "run-shoot"})
	for word in OS.get_cmdline_user_args():
		if word.begins_with("out="):
			var f := FileAccess.open(word.trim_prefix("out="), FileAccess.WRITE)
			f.store_string("{\n" + ",\n".join(out.keys().map(func(c: String) -> String: return "\"%s\": %s" % [c, JSON.stringify(out[c], "", false)])) + "\n}\n")
	quit()


static func about(clip: String) -> Dictionary:
	var data: Dictionary = GameAims.ALL[clip] if AIMS.has(clip) else DrwMoves.ALL.get(clip, CHEER)
	var move := DrwMove.make(data, DrwMoves.POSES, DrwMoves.ALL)
	var kit := {}
	for word: String in KEEPS:
		if data.has(word):
			kit[word] = data[word]
	var keys := []
	if data.has("tracks"):
		var n := 4 if move.length <= 16 else 6
		for at: int in EVEN.get(clip, range(n).map(func(i: int) -> int: return roundi(float(i) * move.length / n))):
			keys.append({"at": at, "pose": RemiMoves.whole(move, at), "ease": "flow", "hold": 0})
	else:
		for k: Array in data.keys:
			var how: Dictionary = {"ease": k[2]} if k.size() > 2 and k[2] is String else (k[2] if k.size() > 2 else {})
			keys.append({"at": snappedf(k[0] * (move.length if move.round_ else 1), 0.1), "pose": _named(DrwMove.full(k[1], DrwMoves.POSES, DrwMoves.ALL)), "ease": how.get("ease", "flow" if move.round_ else "both"), "hold": snappedf(how.get("hold", 0), 0.1)})
	return {"name": NAMES[clip][0] if NAMES.has(clip) else AIMS[clip], "group": NAMES[clip][1] if NAMES.has(clip) else "gun", "steps": move.length, "loop": move.round_, "contact": int(move.contact), "kit": kit, "keys": keys}


## What a key names, no more: what it leaves out goes on to the next key that names it.
static func _named(pose: Dictionary) -> Dictionary:
	var out := {}
	for channel: String in DrwBody.REST:
		if pose.has(channel):
			var v: Array = (pose[channel] if pose[channel] is Array else [pose[channel]]).map(func(n: float) -> float: return roundf(n * 1000.0) / 1000.0)
			out[channel] = v if v.size() > 1 else v[0]
	return out
