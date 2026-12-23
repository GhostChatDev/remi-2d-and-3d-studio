class_name InkFilm
extends RefCounted
## A small fight as a list. at = step of 60 a second, in/on/out = steps of a blow, go = metres towards the other one.

static var ALL: Dictionary = {
	"bout": {"long": 330, "men": [
		{"who": "tavita", "x": -0.95, "side": 1.0, "colour": "c98552", "list": [
			{"at": 0, "clip": "tavita_stand", "loop": 56.0, "mood": "hard"},
			{"at": 34, "clip": "walk_f", "loop": 26.0, "go": 0.22, "over": 24, "mood": "hard", "hold": 3},
			{"at": 58, "clip": "block_high", "loop": 40.0, "mood": "grit"},
			{"at": 98, "clip": "tavita_stand", "loop": 56.0, "mood": "hard"},
			{"at": 106, "clip": "ink_swing", "in": 15, "on": 5, "out": 20, "go": 0.22, "over": 14, "mood": "shout", "joint": "hand_r", "wide": 0.15, "smear": 3},
			{"at": 146, "clip": "tavita_stand", "loop": 56.0, "mood": "hard"},
			{"at": 172, "clip": "ink_reel", "stun": 26, "go": -0.30, "over": 16, "mood": "hit"},
			{"at": 200, "clip": "tavita_stand", "loop": 56.0, "mood": "hard"},
			{"at": 216, "clip": "high_kick", "in": 14, "on": 5, "out": 22, "go": 0.35, "over": 14, "mood": "shout", "joint": "foot_r", "wide": 0.20, "smear": 3},
			{"at": 258, "clip": "tavita_stand", "loop": 56.0, "mood": "hard"},
			{"at": 284, "clip": "win", "loop": 60.0, "mood": "smile"}]},
		{"who": "ramiro", "x": 0.95, "side": -1.0, "colour": "d8362c", "list": [
			{"at": 0, "clip": "ramiro_stand", "loop": 48.0, "mood": "calm"},
			{"at": 56, "clip": "jab_l", "in": 6, "on": 3, "out": 9, "go": 0.18, "over": 6, "mood": "grit", "joint": "hand_l", "wide": 0.20, "smear": 2},
			{"at": 74, "clip": "ink_cross", "in": 9, "on": 4, "out": 13, "go": 0.05, "over": 8, "mood": "grit", "joint": "hand_r", "wide": 0.22, "smear": 2},
			{"at": 100, "clip": "ramiro_stand", "loop": 48.0, "mood": "calm"},
			{"at": 121, "clip": "ink_reel", "stun": 30, "go": -0.42, "over": 18, "mood": "hit"},
			{"at": 152, "clip": "ramiro_stand", "loop": 48.0, "mood": "hard"},
			{"at": 162, "clip": "ink_cross", "in": 10, "on": 4, "out": 16, "go": 0.42, "over": 10, "mood": "grit", "joint": "hand_r", "wide": 0.22, "smear": 2},
			{"at": 192, "clip": "ramiro_stand", "loop": 48.0, "mood": "hard"},
			{"at": 230, "clip": "knockdown", "stun": 40, "go": -0.55, "over": 30, "mood": "out"},
			{"at": 270, "clip": "lie", "loop": 60.0, "mood": "out"}]}],
		"hits": [
			{"at": 62, "by": 1, "joint": "hand_l", "size": 0.62, "stop": 4, "cheer": false},
			{"at": 83, "by": 1, "joint": "hand_r", "size": 0.72, "stop": 5, "cheer": false},
			{"at": 121, "by": 0, "joint": "hand_r", "size": 1.15, "stop": 9, "great": true},
			{"at": 172, "by": 1, "joint": "hand_r", "size": 1.0, "stop": 7},
			{"at": 230, "by": 0, "joint": "foot_r", "size": 1.35, "stop": 11, "great": true}],
		"dust": [{"at": 108, "x": -1.15, "size": 0.35}, {"at": 240, "x": 1.55, "size": 0.75}, {"at": 242, "x": 2.05, "size": 0.55}, {"at": 246, "x": 0.95, "size": 0.45}],
		"won": 280},
}
