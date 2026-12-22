class_name GameData
extends RefCounted
## Every number, colour, word and the room itself. Change it here, run `check`, play.
## Lengths in px of the picture, times in steps (60 a second), speeds in px a step.

## How much of the world one sees. 480 x 270 shows more, everybody stays as tall as they are; then make the window a whole multiple of it too
## (project.godot, 1440 x 810). ROOM must be at least as large.
const PICTURE: Vector2i = Vector2i(320, 180)

const COLOURS: Dictionary = {
	"coat": Color("#3557c9"), "trim": Color("#8fb4ff"), "scarf": Color("#ff5a4d"), "face": Color("#181428"), "eye": Color("#fff3b8"), "leg": Color("#3a4488"),
	"blade": Color("#f2fbff"), "line": Color("#0c0d18"), "foe": Color("#c65a86"), "foe_dark": Color("#5f2348"), "warn": Color("#ffd23f"), "goal": Color("#ffd977"),
	"sky": Color("#23252c"), "far": Color("#2b2e37"), "near": Color("#343843"), "wall": Color("#5b606e"), "edge": Color("#b9c0cf"), "deep": Color("#484c59"), "ink": Color("#e6eaf5"),
}

## The hero. Every number of ActFeel (kit/action/act_feel.gd) may stand here.
## chain: X, X, X. air_chain: the same in the air. specials: "up" (up + X), "crouch" (down + X), "dash" (X in a dash), "air_up", "air_down".
const HERO: Dictionary = {
	"max_hp": 10, "size": Vector2i(12, 26),
	"run_speed": 2.3, "run_steps": 5, "stop_steps": 4,
	"jump_height": 52.0, "rise_steps": 19, "fall_ratio": 1.25, "jump_cut": 0.4,
	"dash_speed": 4.6, "dash_steps": 14, "air_dash_steps": 12, "dash_safe": Vector2i(0, 9), "dash_rest": 6,
	"chain": ["cut", "back_cut", "lift"], "air_chain": ["air_cut", "air_back"], "specials": {"up": "lift"}, "gun": {},
}

## Blows (kit/action/act_attack.gd). startup: winds up, active: hits, recovery: open. box: seen from the feet, facing right.
## weight: "light", "mid", "heavy" or "finisher". How long the world stops, shake, sparks, push and sound all follow from it (kit/action/act_weight.gd);
## a number of your own beside it wins: freeze, knock, stun. launch: px a step up. cancel: from which step something else may start.
const MOVES: Array[Dictionary] = [
	{"name": "cut", "startup": 4, "active": 3, "recovery": 13, "box": Rect2i(2, -30, 34, 28), "weight": "mid", "damage": 2, "stun": 20, "lunge": 1.0,
		"cancel": {"next": 10, "dash": 9, "jump": 9}, "cancel_hit": {"next": 8, "dash": 5, "jump": 7}},
	{"name": "back_cut", "startup": 4, "active": 3, "recovery": 14, "box": Rect2i(2, -32, 36, 28), "weight": "mid", "damage": 2, "stun": 24, "lunge": 1.5,
		"cancel": {"next": 11, "dash": 10, "jump": 10}, "cancel_hit": {"next": 9, "dash": 5, "jump": 7}},
	{"name": "lift", "startup": 7, "active": 4, "recovery": 18, "box": Rect2i(0, -50, 34, 50), "weight": "finisher", "damage": 3, "knock": 0.5, "launch": 5.4, "stun": 30, "lunge": 1.2, "shake": 0.15,
		"cancel": {"dash": 20}, "cancel_hit": {"jump": 9, "dash": 10}},
	{"name": "air_cut", "startup": 3, "active": 3, "recovery": 9, "box": Rect2i(0, -34, 36, 40), "weight": "mid", "damage": 2, "knock": 0.5, "launch": 2.8, "stun": 26, "hang": true,
		"cancel": {"next": 10, "dash": 8}, "cancel_hit": {"next": 7, "dash": 5}},
	{"name": "air_back", "startup": 4, "active": 3, "recovery": 12, "box": Rect2i(0, -38, 38, 42), "weight": "heavy", "damage": 3, "launch": 3.0, "stun": 26, "hang": true,
		"cancel": {"dash": 10}, "cancel_hit": {"dash": 6}},
]

## The foe: any number of ActFoe.REST and KINDS (kit/action/act_foe.gd). warn: steps between the sign and the blow.
const FOE: Dictionary = {
	"kind": "walker", "size": Vector2i(18, 20), "hp": 12, "damage": 2, "touch": false, "speed": 0.7, "sight": 44, "rest": 36, "juggle": 8,
	"pattern": {"type": "strike", "warn": 26, "active": 6, "lunge": 2.4, "recover": 34, "box": Rect2i(0, -20, 30, 18)},
}

## One sign is one tile of 16 px. # wall, - platform to jump through, ^ spikes, P hero, f foe, G goal, a..e words of SIGNS,
## 1 2 3 ...: the way the test bot walks. More signs: kit/action/act_map.gd.
const ROOM: Array[String] = [
	"##########################################",
	"#........................................#",
	"#........................................#",
	"#........................................#",
	"#........................................#",
	"#........................................#",
	"#...................d..................e.#",
	"#............G.7.........6...f.....5.....#",
	"#..........######.......#############....#",
	"#..........######.......#############....#",
	"#...................................#....#",
	"#...................................#..4.#",
	"#....a......b..........c............#..--#",
	"#................---.....................#",
	"#..P......1...##.....2.....f..........3..#",
	"##########################################",
	"##########################################",
]
const WAY_NEEDS: Array[String] = ["dash", "wall", "attack"]      # what the way must ask for (states or blows of the hero); the bot test checks it
const SIGNS: Dictionary = {"a": "ARROWS", "b": "Z JUMP", "c": "X X X CUT", "d": "C DASH", "e": "JUMP OFF WALLS"}

## Own sounds, written like those in kit/sound/snd_fx.gd. All others come from there by name.
const SOUNDS: Dictionary = {
	"land": {"len": 0.16, "loud": 0.15, "squash": 0.8, "voices": [
		{"wave": "sine", "f0": 190.0, "f1": 58.0, "bend": 30.0, "len": 0.14, "decay": 22.0, "vol": 1.4},
		{"wave": "noise", "f0": 5200.0, "f1": 1400.0, "bend": 20.0, "len": 0.09, "decay": 40.0, "vol": 0.7, "lp": 3200.0}]},
	"growl": {"len": 0.3, "loud": 0.13, "squash": 0.9, "voices": [
		{"wave": "saw", "f0": 95.0, "f1": 240.0, "bend": 3.0, "len": 0.28, "attack": 0.03, "decay": 5.0, "vol": 0.8, "lp": 1300.0, "vib": 1.2, "vib_hz": 28.0}]},
}
const MUSIC: String = "run_gun"          # a tune of kit/sound, "" for none


static func feel() -> ActFeel:
	var f := ActFeel.new()
	f.add(MOVES)
	for key: String in HERO:
		if not key in f:
			push_error("GameData.HERO: ActFeel knows no '%s'" % key)
		elif HERO[key] is Array:
			f.get(key).assign(HERO[key])
		else:
			f.set(key, HERO[key])
	return f


## Makes the sounds of SOUNDS once, at the start.
static func make_sounds() -> void:
	for id: String in SOUNDS:
		var samples := SndChip.silence(SOUNDS[id].len, SndFx.RATE)
		for voice: Dictionary in SOUNDS[id].voices:
			SndChip.voice(samples, SndFx.RATE, voice)
		SndBox.add(id, SndChip.stream(SndChip.finish(samples, SndFx.RATE, SOUNDS[id].loud, SOUNDS[id].squash), SndFx.RATE))
