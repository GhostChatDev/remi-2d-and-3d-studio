class_name GameData
extends RefCounted
## Every number, colour, word and the room itself. Change it here, run `check`, play.
## Lengths in px of the picture, times in steps (60 a second), speeds in px a step. The hero is 72 px tall, a tile of the room 24.

## How much of the world one sees. The window (project.godot) is a whole multiple of it. ROOM must be at least as large.
const PICTURE: Vector2i = Vector2i(480, 270)

## Of the room and the words. Those of the hero and the foe stand in hero_body.gd and foe_body.gd. The room is darker, bluer and duller than they are.
const COLOURS: Dictionary = {
	"sky": Color("#2b4a63"), "far": Color("#34566e"), "near": Color("#26415a"), "light": Color("#ffe2a0"), "goal": Color("#ffd15c"),
	"wall": Color("#1f2c49"), "deep": Color("#18223b"), "edge": Color("#7fa9b0"), "wood": Color("#c08a5a"),
	"line": Color("#10142a"), "ink": Color("#f4f0e0"), "soft": Color("#8fb4bc"), "health": Color("#ff6a4d"),
}

## The hero: all numbers of this preset (kit/action/act_feel.gd shows them), and here those that you want different. Every name of ActFeel may stand here.
## chain: X, X, X. air_chain: the same in the air. specials: "up" (up + X), "crouch" (down + X), "dash" (X in a dash), "air_up", "air_down".
## gather: X held: after `wait` steps he winds up, `full` steps later it is ready; letting go gives `move`, from half way on `early`.
const PRESET: String = "pixel480"
const HERO: Dictionary = {
	"max_hp": 12,
	"run_speed": 5.75, "run_steps": 5, "stop_steps": 4,
	"jump_height": 138.0, "rise_steps": 20, "fall_ratio": 1.5, "apex_part": 0.5, "jump_cut": 0.35,
	"dash_speed": 10.0, "dash_steps": 18, "air_dash_steps": 14, "dash_rest": 4,
	"chain": ["cut_1", "cut_2", "cut_3"], "air_chain": ["air_1", "air_2", "air_3"],
	"specials": {"up": "lift", "air_down": "drop", "crouch": "final", "air_up": "final"},
	"gather": {"move": "crush", "early": "cut_3", "wait": 22, "full": 32},
}

## Blows of your own, or one of the preset written anew. The preset has cut_1 cut_2 cut_3 lift air_1 air_2 air_3 drop final: copy a line of it.
## clip: its picture (kit/draw/drw_moves.gd, or own_moves in hero_body.gd). startup: winds up, active: hits, recovery: open. box: from the feet, facing right.
## weight: "light", "mid", "heavy" or "finisher": how long the world stops, shake, sparks and sound all follow from it. cancel: from which step on what may start.
const MOVES: Array[Dictionary] = [
	{"name": "final", "clip": "sword_final", "startup": 12, "active": 6, "recovery": 28, "box": Rect2i(-40, -120, 180, 156), "weight": "finisher", "damage": 12, "knock": 9.0, "launch": 11.0,
		"freeze": 12, "shake": 0.24, "still": true, "cancel_hit": {"dash": 24, "jump": 24}},
	{"name": "crush", "clip": "crush", "startup": 7, "active": 6, "recovery": 24, "box": Rect2i(-20, -104, 176, 108), "weight": "finisher", "damage": 16, "knock": 13.0, "launch": 7.0, "stun": 40, "lunge": 22.0, "lunge_in": 3,
		"freeze": 14, "shake": 0.3, "cuts_shots": true, "pierces_guard": true, "cancel_hit": {"dash": 20, "jump": 20}},
]

## The light that a blade, a hit and a dash leave: FxStyle (kit/feel/fx_style.gd). Five colours each, dark to light. signature: the blow that gets everything.
const FEEL: Dictionary = {
	"blade": ["1d2a5e", "3f6fb8", "86c4ec", "dcf6ff", "ffffff"], "ghost": ["4f86b8", "3a5f8c", "2f4a72"], "signature": ["final", "crush"],
}

## The foe: any number of ActFoe.REST and KINDS (kit/action/act_foe.gd). material: what it sounds and breaks like. warn: steps between the sign and the blow.
const FOE: Dictionary = {
	"kind": "walker", "size": Vector2i(34, 62), "hp": 18, "damage": 2, "touch": false, "speed": 1.5, "sight": 104, "rest": 50, "juggle": 12, "bounce": 0.5, "material": "wood",
	"pattern": {"type": "strike", "warn": 28, "active": 6, "lunge": 4.0, "recover": 34, "box": Rect2i(0, -56, 72, 56)},
}

## One sign is one tile. # wall, - platform to jump through, ^ spikes, P hero, f foe, G goal, a..e and g words of SIGNS,
## 1 2 3 ...: the way the test bot walks (two tiles away from an edge it falls over). More signs: kit/action/act_map.gd.
const TILE: int = 24
const ROOM: Array[String] = [
	"############################################################",
	"#..........................................................#",
	"#..........................................................#",
	"#..........................................................#",
	"#..........................................................#",
	"#.....................................d....................#",
	"#..........................................................#",
	"#..........................................................#",
	"#..........................................................#",
	"#..............................7...........f.......6.......#",
	"#..............................########################....#",
	"#..............................########################....#",
	"#.....................................................#....#",
	"#.....................................................#....#",
	"#............G........................................#....#",
	"#..........------.....................................#....#",
	"#.....................................................#....#",
	"#.....a....................b..........c......g.......e...5.#",
	"#........................................................--#",
	"#..........................................................#",
	"#..............................####........................#",
	"#...P........1.................####..2...f...3....f....4...#",
	"############################################################",
	"############################################################",
]
const WAY_NEEDS: Array[String] = ["dash", "wall", "attack"]      # what the way must ask for (states or blows of the hero); the bot test checks it
const SIGNS: Dictionary = {"a": "ARROWS", "b": "Z JUMP", "c": "X X X, UP + X", "d": "C DASH", "e": "JUMP OFF WALLS", "g": "HOLD X"}

const MUSIC: String = "res://game/tune.res"          # made from game/tune.txt, see there. "" for none


static func feel() -> ActFeel:
	var f := ActFeel.preset(PRESET)
	f.add(MOVES)
	for key: String in HERO:
		if not key in f:
			push_error("GameData.HERO: ActFeel knows no '%s'" % key)
		elif HERO[key] is Array:
			f.get(key).assign(HERO[key])
		else:
			f.set(key, HERO[key])
	return f
