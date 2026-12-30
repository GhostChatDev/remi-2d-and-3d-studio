class_name TideBook
extends RefCounted
## TIDE DUEL as data: who fights, what each of them can do, where, and in what order. The game round it and all rules are the kit `duel` (kit/duel/tdu_book.gd says what every word means).

const TITLE: String = "TIDE DUEL"
const LINE: String = "deflect, dodge, strike back"
const WON: String = "THE TIDE IS YOURS"
const SAVE: String = "user://tide_duel.json"
const ART: String = "res://games/tide_duel/art/"
const ARCADE: String = "res://main.tscn"      ## where LEAVE leads. A copy of this game that stands alone has none, and in a browser there is nowhere to go
const LESSON: Dictionary = {"left": "remi", "right": "toll_keeper", "stage": "street"}

const ORDER: Array[String] = ["remi", "nerin", "toll_keeper", "warden", "fisher"]
const BOSSES: Array[Dictionary] = [            ## the way through the game: who, where, how good (1 to 5)
	{"who": "toll_keeper", "stage": "toll", "level": 2}, {"who": "warden", "stage": "street", "level": 3}, {"who": "fisher", "stage": "roof", "level": 4}]

const PEOPLE: Dictionary = {
	"remi": {"name": "Remi", "title": "the frog with the pencil", "talk": ["One line is enough.", "Good. Now I can draw you.", ["Three lights drift home over the water.", "Remi sharpens the pencil and draws them all,", "before anybody can ask him to."]], "art": "remi", "head": [0.13, 0.17], "face": [0.045, 0.105, 0.64, 130], "tall": 1.0, "hp": 950, "walk_f": 40, "walk_b": 32, "dash": 122, "backdash": 108, "jump_f": 52, "jump_b": 46, "reach": 1.0,
		"matter": "ink", "wins": "dance", "colour": "f4902e", "voice": 1.25,
		"clips": {"cut": "reed_1", "cut_2": "reed_2", "cut_3": "reed_3", "heavy": "ferry", "thrust": "lunge", "low": "undertow", "rise": "rise", "air_cut": "wing_1", "air_heavy": "wing_3", "throw": "reed_2", "finish": "lunge"},
		"skills": {
			"remi_line": {"name": "Ink line", "cmd": "LK", "kind": "special", "clip": "reed_2", "frames": [14, 2, 24], "level": "mid", "weight": 2, "damage": 62, "posture": 130, "adv": [2, -4], "cost": 200, "gain": 0, "box": [500, 700], "shot": {"speed": 74, "life": 80, "y": 800, "size": 340}, "push": [500, 420], "fx": "shot"},
			"remi_round": {"name": "Compass", "cmd": "6+LK", "kind": "special", "clip": "twister", "frames": [13, 6, 22], "level": "mid", "weight": 3, "damage": 104, "posture": 220, "adv": [0, -9], "cost": 300, "gain": 0, "box": [0, 1500, 200, 1700], "effect": "knockdown", "go": [[4, 17, 96]], "armor": [4, 13, 1], "fx": "ring"},
			"remi_pond": {"name": "Pond leap", "cmd": "2+LK", "kind": "special", "clip": "fount", "frames": [7, 8, 30], "level": "mid", "weight": 3, "damage": 98, "posture": 190, "adv": [0, -22], "cost": 250, "gain": 0, "box": [0, 1150, 200, 2700], "effect": "launch", "vy": 122, "rise": [7, 40, 900], "safe": [1, 7], "fx": "pillar"},
			"remi_great": {"name": "Crossed out", "cmd": "AUX2", "kind": "super", "clip": "cross", "frames": [16, 5, 46], "level": "mid", "weight": 4, "damage": 290, "posture": 420, "adv": [0, -26], "cost": 1000, "gain": 0, "box": [0, 2500, 0, 2100], "effect": "knockdown", "go": [[6, 18, 130]], "safe": [1, 14], "fx": "cross"}}},
	"nerin": {"name": "Nerin", "title": "water and ice", "talk": ["Mind the ice.", "The river says thank you.", ["The river has its lights again.", "Nerin lets the last ice melt between her fingers,", "and for once the water stands still to look."]], "art": "nerin", "head": [0.07, 0.1], "face": [-0.01, 0.055, 0.46, 260], "tall": 1.36, "hp": 900, "walk_f": 38, "walk_b": 34, "dash": 116, "backdash": 116, "jump_f": 50, "jump_b": 48, "reach": 1.04,
		"matter": "water", "colour": "38c6cf", "voice": 1.1, "hand": true,
		"clips": {"cut": "tip", "cut_2": "swing", "cut_3": "eraser_end", "heavy": "great_swing", "thrust": "dart", "low": "bell", "rise": "upstroke", "air_cut": "air_stroke_1", "air_heavy": "over_stroke", "throw": "shield", "finish": "wind_dash"},
		"skills": {
			"nerin_wave": {"name": "Tide", "cmd": "LK", "kind": "special", "clip": "ink_wave", "frames": [15, 2, 24], "level": "low", "weight": 2, "damage": 58, "posture": 150, "adv": [3, -3], "cost": 200, "gain": 0, "box": [500, 700], "shot": {"speed": 60, "life": 100, "y": 420, "size": 460}, "push": [620, 500], "fx": "shot"},
			"nerin_lance": {"name": "Ice lance", "cmd": "6+LK", "kind": "special", "clip": "dart", "frames": [15, 4, 24], "level": "mid", "weight": 3, "damage": 108, "posture": 230, "adv": [0, -10], "cost": 300, "gain": 0, "box": [0, 1900, 600, 1500], "effect": "crumple", "go": [[8, 16, 110]], "fx": "ice"},
			"nerin_fount": {"name": "Spring", "cmd": "2+LK", "kind": "special", "clip": "fountain", "frames": [10, 8, 28], "level": "mid", "weight": 3, "damage": 92, "posture": 180, "adv": [0, -20], "cost": 250, "gain": 0, "box": [0, 1500, 0, 2800], "effect": "launch", "vy": 118, "safe": [1, 6], "fx": "pillar"},
			"nerin_great": {"name": "Frozen river", "cmd": "AUX2", "kind": "super", "clip": "great_round", "frames": [18, 6, 44], "level": "mid", "weight": 4, "damage": 280, "posture": 420, "adv": [0, -26], "cost": 1000, "gain": 0, "box": [0, 3600, 0, 1700], "effect": "knockdown", "safe": [1, 14], "fx": "river"}}},
	"toll_keeper": {"name": "Toll Keeper", "title": "he still wants his coin", "talk": ["Coins first. Then you.", "Paid in full. You may pass.", ["Nobody pays at the bridge tonight.", "The Toll Keeper lays one coin on the rail, for himself,", "and walks over to see the other side."]], "art": "toll_keeper", "head": [0.08, 0.12], "face": [0.01, 0.045, 0.54, 200], "tall": 1.22, "boss": true, "hp": 1080, "walk_f": 30, "walk_b": 24, "dash": 92, "backdash": 84, "jump_f": 40, "jump_b": 36, "reach": 1.16,
		"matter": "coin", "colour": "d9583c", "voice": 0.75,
		"clips": {"cut": "right", "cut_2": "left", "cut_3": "butt", "heavy": "over", "thrust": "thrust", "low": "sweep", "rise": "tock", "air_cut": "right", "air_heavy": "over", "throw": "grab", "finish": "turn"},
		"skills": {
			"toll_coins": {"name": "Your change", "cmd": "LK", "kind": "special", "clip": "butt", "frames": [18, 2, 26], "level": "high", "weight": 2, "damage": 60, "posture": 140, "adv": [2, -4], "cost": 200, "gain": 0, "box": [500, 700], "shot": {"speed": 88, "life": 70, "y": 1200, "size": 260}, "push": [480, 400], "fx": "shot"},
			"toll_turn": {"name": "Turnstile", "cmd": "6+LK", "kind": "special", "clip": "turn", "frames": [20, 6, 26], "level": "mid", "weight": 3, "damage": 116, "posture": 240, "adv": [0, -10], "cost": 300, "gain": 0, "box": [0, 1900, 200, 1700], "effect": "knockdown", "go": [[6, 24, 74]], "armor": [6, 20, 1], "fx": "ring"},
			"toll_bar": {"name": "Barrier", "cmd": "2+LK", "kind": "special", "clip": "tick", "frames": [12, 6, 28], "level": "mid", "weight": 3, "damage": 96, "posture": 200, "adv": [0, -18], "cost": 250, "gain": 0, "box": [0, 1600, 200, 2600], "effect": "launch", "vy": 114, "fx": "pillar"},
			"toll_great": {"name": "The bridge falls", "cmd": "AUX2", "kind": "super", "clip": "crash", "frames": [24, 5, 50], "level": "overhead", "weight": 4, "damage": 300, "posture": 450, "adv": [0, -26], "cost": 1000, "gain": 0, "box": [0, 3000, 0, 2200], "effect": "knockdown", "go": [[10, 24, 60]], "safe": [1, 12], "fx": "quake"}}},
	"warden": {"name": "Lamp Warden", "title": "his lantern drinks light", "talk": ["You are too bright.", "That will do. Good night.", ["The street is dark, and nobody minds.", "The Lamp Warden opens his lantern a little,", "and gives every window one light back."]], "art": "warden", "head": [0.1, 0.11], "face": [0.03, 0.045, 0.54, 200], "tall": 1.34, "boss": true, "hp": 1120, "walk_f": 32, "walk_b": 26, "dash": 98, "backdash": 92, "jump_f": 42, "jump_b": 38, "reach": 1.2,
		"matter": "flame", "colour": "8e9bff", "voice": 0.7,
		"clips": {"cut": "tick", "cut_2": "tock", "cut_3": "right", "heavy": "over", "thrust": "thrust", "low": "sweep", "rise": "left", "air_cut": "left", "air_heavy": "over", "throw": "grab", "finish": "turn"},
		"skills": {
			"warden_wisp": {"name": "Stolen light", "cmd": "LK", "kind": "special", "clip": "left", "frames": [17, 2, 26], "level": "mid", "weight": 2, "damage": 66, "posture": 140, "adv": [2, -4], "cost": 200, "gain": 0, "box": [500, 700], "shot": {"speed": 46, "life": 150, "y": 1000, "size": 380}, "push": [500, 420], "fx": "shot"},
			"warden_lamp": {"name": "Lamp swing", "cmd": "6+LK", "kind": "special", "clip": "turn", "frames": [19, 6, 26], "level": "high", "weight": 3, "damage": 118, "posture": 250, "adv": [0, -10], "cost": 300, "gain": 0, "box": [0, 2000, 500, 1800], "effect": "knockdown", "go": [[6, 23, 66]], "fx": "ring"},
			"warden_out": {"name": "Lights out", "cmd": "2+LK", "kind": "special", "clip": "crash", "frames": [16, 6, 30], "level": "low", "weight": 3, "damage": 98, "posture": 210, "adv": [0, -18], "cost": 250, "gain": 0, "box": [0, 2300, 0, 900], "effect": "launch", "vy": 112, "fx": "quake"},
			"warden_great": {"name": "No more evening", "cmd": "AUX2", "kind": "super", "clip": "over", "frames": [24, 6, 48], "level": "mid", "weight": 4, "damage": 300, "posture": 450, "adv": [0, -26], "cost": 1000, "gain": 0, "box": [0, 3400, 0, 2600], "effect": "knockdown", "safe": [1, 14], "fx": "pillars"}}},
	"fisher": {"name": "Light Fisher", "title": "three cold lights on a rod", "talk": ["Something bites.", "A good catch. Back you go.", ["The line hangs still, and nothing bites.", "The Light Fisher puts the three lights in the water,", "and watches which way they swim."]], "art": "fisher", "head": [0.08, 0.12], "face": [0.03, 0.03, 0.54, 200], "tall": 1.42, "boss": true, "hp": 1160, "walk_f": 34, "walk_b": 30, "dash": 104, "backdash": 100, "jump_f": 44, "jump_b": 42, "reach": 1.24,
		"matter": "bait", "colour": "6fb6e6", "voice": 0.62,
		"clips": {"cut": "left", "cut_2": "tick", "cut_3": "tock", "heavy": "crash", "thrust": "thrust", "low": "sweep", "rise": "right", "air_cut": "right", "air_heavy": "over", "throw": "grab", "finish": "turn"},
		"skills": {
			"fisher_cast": {"name": "Cast", "cmd": "LK", "kind": "special", "clip": "over", "frames": [18, 2, 26], "level": "high", "weight": 2, "damage": 64, "posture": 150, "adv": [2, -4], "cost": 200, "gain": 0, "box": [500, 700], "shot": {"speed": 104, "life": 60, "y": 1150, "size": 280}, "push": [120, 100], "fx": "shot"},
			"fisher_net": {"name": "Undertow", "cmd": "6+LK", "kind": "special", "clip": "sweep", "frames": [20, 6, 26], "level": "low", "weight": 3, "damage": 112, "posture": 230, "adv": [0, -12], "cost": 300, "gain": 0, "box": [0, 2300, 0, 700], "effect": "knockdown", "go": [[8, 24, 62]], "fx": "ring"},
			"fisher_pull": {"name": "Pulled up", "cmd": "2+LK", "kind": "special", "clip": "right", "frames": [12, 7, 28], "level": "mid", "weight": 3, "damage": 100, "posture": 200, "adv": [0, -18], "cost": 250, "gain": 0, "box": [0, 1700, 100, 2900], "effect": "launch", "vy": 124, "fx": "pillar"},
			"fisher_great": {"name": "Three lights", "cmd": "AUX2", "kind": "super", "clip": "turn", "frames": [24, 6, 48], "level": "mid", "weight": 4, "damage": 310, "posture": 450, "adv": [0, -26], "cost": 1000, "gain": 0, "box": [0, 4200, 0, 2300], "effect": "knockdown", "safe": [1, 14], "fx": "pillars"}}},
}

const STAGES: Dictionary = {
	"toll": {"song": "fight_1", "name": "The toll house", "path": "res://games/tide_duel/stages/ferry_road/toll_house", "x": 4060.0, "half": 6200, "boards": [[-3000, 1150, 1900], [3000, 1150, 1900], [0, 1150, 3700]]},
	"roof": {"song": "boss", "name": "The paper roof", "path": "res://games/tide_duel/stages/paper_tower/tower_roof", "x": 2500.0, "half": 6200, "boards": [[-2500, 1300, 1900], [2500, 1300, 1900]]},
	"street": {"song": "fight_2", "name": "The lamp street", "path": "res://kit/world/places/village", "x": 2630.0, "half": 4300, "hour": 20.6, "boards": [[0, 1500, 1900]]},
}

## How far a blow counts (mm) where that is not the reach of PEOPLE: as far as the drawn weapon is seen to go, measured with kit/duel/tools/reach.gd. Whoever is touched by it is hit.
const SEEN: Dictionary = {
	"remi": {"cut": 1910, "cut_2": 1640, "cut_3": 2100, "heavy": 2160, "thrust": 2230, "low": 2170, "rise": 1600, "air_cut": 1760, "air_heavy": 2300},
	"nerin": {"cut_2": 1820, "cut_3": 2080, "heavy": 1810, "thrust": 2040, "low": 1500, "rise": 1430, "air_heavy": 1670},
	"toll_keeper": {"heavy": 2110, "thrust": 3040, "low": 2610, "air_cut": 1800, "air_heavy": 2100},
	"warden": {"cut": 2000, "heavy": 2320, "thrust": 3350, "low": 2860, "rise": 2180, "air_cut": 2180, "air_heavy": 2310},
	"fisher": {"cut": 1990, "cut_2": 2130, "heavy": 2810, "thrust": 3550, "low": 3020, "rise": 2060, "air_cut": 2110, "air_heavy": 2450},
}
