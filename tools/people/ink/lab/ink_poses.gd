class_name InkPoses
extends RefCounted
## Own stances of the three, and the list of stills.

const CLIPS: Dictionary = {
	# a wall of a man: arms wide, chest out, on both feet
	"bohdan_stand": {"kind": "loop", "keys": [
		[0.0, {"base": "guard", "p": [0.0, -0.15, 0.0], "r": [4, -28, 0], "s": [6, 6, 0], "c": [10, 10, 0], "h": [8, 2, 0], "F": [0.75, 0.75, 0.2],
			"L": [-0.24, -0.02, -0.38], "R": [0.30, -0.14, -0.22], "el": [-1, -0.5, 0.2], "er": [1, -0.5, 0.3], "hl": [0, 0, 60], "hr": [0, 0, 50],
			"fl": [-0.24, 0, -0.30], "fr": [0.27, 0, 0.16], "tl": [0, 8, 0], "tr": [6, -50, 0]}],
		[0.5, {"p": [0.0, -0.165, 0.0], "c": [12, 10, 0]}],
		[1.0, {"p": [0.0, -0.15, 0.0], "c": [10, 10, 0]}]]},
	# low and open, one hand before him, the other back: a dancer who can wait
	"tavita_stand": {"kind": "loop", "keys": [
		[0.0, {"base": "guard", "p": [0.02, -0.17, 0.02], "r": [2, -52, 0], "s": [4, 8, 0], "c": [4, 14, 0], "h": [4, 0, 0], "F": [0.25, 0.9, 0.1],
			"L": [-0.14, 0.02, -0.50], "R": [0.20, -0.18, -0.13], "el": [-0.8, -0.9, 0.2], "er": [0.9, -0.3, 0.8], "hl": [0, 0, -10], "hr": [0, 0, 60],
			"fl": [-0.13, 0, -0.38], "fr": [0.17, 0, 0.20], "tl": [0, 0, 0], "tr": [10, -58, 0]}],
		[0.5, {"p": [0.02, -0.185, 0.02], "L": [-0.14, 0.05, -0.49]}],
		[1.0, {"p": [0.02, -0.17, 0.02], "L": [-0.14, 0.02, -0.50]}]]},
	# upright and proud, the old school: long left, right at the chin, weight on the back foot
	"ramiro_stand": {"kind": "loop", "keys": [
		[0.0, {"base": "guard", "p": [0.0, -0.055, 0.05], "r": [-2, -48, 0], "s": [-2, 4, 0], "c": [0, 8, 0], "h": [-2, 2, 0], "F": [1, 1, 0],
			"L": [-0.10, -0.10, -0.45], "R": [0.05, -0.17, -0.27], "el": [-0.5, -1, 0.1], "er": [0.7, -1, 0.2], "hl": [0, 0, 80], "hr": [0, 0, 60],
			"fl": [-0.08, 0, -0.30], "fr": [0.13, 0, 0.19], "tl": [0, 0, 0], "tr": [10, -62, 0]}],
		[0.5, {"p": [0.0, -0.07, 0.05], "L": [-0.08, -0.06, -0.43], "R": [0.02, -0.05, -0.25]}],
		[1.0, {"p": [0.0, -0.055, 0.05], "L": [-0.08, -0.03, -0.44], "R": [0.02, -0.08, -0.25]}]]},
	# the long right hand: everything from the back foot to the glove is one line
	"ink_cross": {"kind": "move", "strike": "hand_r", "keys": [
		[0.0, {"base": "guard", "p": [0.0, -0.055, 0.05], "r": [-2, -48, 0], "L": [-0.08, -0.03, -0.44], "R": [0.02, -0.08, -0.25], "fl": [-0.08, 0, -0.30], "fr": [0.13, 0, 0.19], "tr": [10, -62, 0]}],
		[0.50, {"p": [0.05, -0.18, 0.10], "r": [6, -66, 0], "s": [6, -6, 0], "c": [10, -10, 0], "h": [6, 4, 0], "R": [0.19, -0.05, -0.05], "er": [0.9, -0.5, 0.6], "L": [-0.05, 0.05, -0.38], "hr": [0, 0, 50], "tr": [16, -62, 0]}],
		[1.0, {"p": [-0.02, -0.21, -0.36], "r": [16, 24, -4], "s": [8, 12, -4], "c": [4, 20, 0], "h": [4, -20, 0], "RW": [-0.10, 1.50, -1.46], "hr": [0, 0, 88], "er": [0.8, -0.8, 0.1], "L": [-0.10, 0.02, -0.17], "el": [-0.5, -1, 0], "fl": [-0.10, 0, -0.70], "tl": [0, 4, 0], "fr": [0.15, 0, 0.36], "tr": [54, -12, 0]}, "hit"],
		[1.5, {"p": [-0.03, -0.215, -0.40], "r": [17, 32, -4], "c": [4, 25, 0], "RW": [-0.16, 1.51, -1.52]}],
		[2.0, {"RW": [-0.10, 1.50, -1.42]}],
		[2.5, {"p": [0.0, -0.13, -0.10], "r": [6, -20, 0], "s": [6, 4, 0], "c": [6, 8, 0], "R": [0.10, -0.06, -0.28], "hr": [0, 0, 50], "L": [-0.09, 0.02, -0.34], "fl": [-0.09, 0, -0.42], "fr": [0.14, 0, 0.24], "tr": [24, -40, 0]}],
		[3.0, {"base": "guard", "p": [0.0, -0.055, 0.05], "r": [-2, -48, 0], "L": [-0.08, -0.03, -0.44], "R": [0.02, -0.08, -0.25], "fl": [-0.08, 0, -0.30], "fr": [0.13, 0, 0.19], "tr": [10, -62, 0]}]]},
	# a wide swing that comes round from behind the hip; the skirt follows
	"ink_swing": {"kind": "move", "strike": "hand_r", "keys": [
		[0.0, {"base": "guard", "p": [0.02, -0.25, 0.02], "r": [2, -52, 0], "F": [0.25, 0.9, 0.1], "L": [-0.14, 0.02, -0.50], "R": [0.20, -0.18, -0.13], "fl": [-0.16, 0, -0.46], "fr": [0.22, 0, 0.27], "tr": [14, -58, 0]}],
		[0.55, {"p": [0.10, -0.30, 0.14], "r": [2, -86, 4], "s": [2, -14, 4], "c": [2, -18, 0], "h": [6, 6, 0], "F": [0.3, 1, 0], "R": [0.42, -0.10, 0.14], "er": [1, 0.1, 0.8], "hr": [0, 0, 40], "L": [-0.16, 0.10, -0.46], "fl": [-0.16, 0, -0.40], "tr": [6, -76, 0]}],
		[0.82, {"p": [0.02, -0.27, -0.10], "r": [8, -20, 0], "s": [6, 4, 0], "c": [4, 4, 0], "RW": [0.66, 1.32, -0.52], "er": [1, 0.5, 0.3]}],
		[1.0, {"p": [-0.04, -0.23, -0.28], "r": [12, 36, -6], "s": [8, 14, -4], "c": [4, 18, 0], "h": [4, 0, 0], "RW": [0.06, 1.47, -1.12], "hr": [6, 0, 86], "er": [0.9, 0.5, 0.3], "L": [-0.26, -0.12, 0.02], "el": [-0.9, -0.4, 0.7], "fl": [-0.16, 0, -0.60], "tl": [0, 8, 0], "fr": [0.18, 0, 0.26], "tr": [50, -4, 0]}, "hit"],
		[1.5, {"p": [-0.06, -0.24, -0.32], "r": [13, 62, -8], "c": [4, 28, 0], "RW": [-0.36, 1.42, -0.94], "tr": [56, 14, 0]}],
		[2.0, {"RW": [-0.50, 1.38, -0.70], "r": [12, 70, -8]}],
		[2.5, {"p": [0.0, -0.25, -0.08], "r": [6, 0, 0], "s": [6, 6, 0], "c": [6, 8, 0], "R": [0.10, -0.10, -0.26], "L": [-0.16, 0.0, -0.36], "fl": [-0.16, 0, -0.50], "tr": [28, -30, 0]}],
		[3.0, {"base": "guard", "p": [0.02, -0.25, 0.02], "r": [2, -52, 0], "F": [0.25, 0.9, 0.1], "L": [-0.14, 0.02, -0.50], "R": [0.20, -0.18, -0.13], "fl": [-0.16, 0, -0.46], "fr": [0.22, 0, 0.27], "tr": [14, -58, 0]}]]},
	# hit on the jaw: the head goes first, the arms are late, one foot leaves the ground
	"ink_reel": {"kind": "stun", "keys": [
		[0.0, {"base": "guard", "p": [0.0, -0.09, 0.12], "r": [-12, -26, 6], "s": [-10, -8, 4], "c": [-12, -12, 4], "h": [-16, -58, -16], "F": [0.6, 0.6, 0.2],
			"L": [-0.52, -0.14, -0.22], "R": [0.50, -0.10, 0.12], "el": [-0.6, -0.8, 0.6], "er": [0.7, -0.4, 0.8], "hl": [0, 0, 20], "hr": [0, 0, 10], "fl": [-0.16, 0.05, -0.36], "tl": [-24, 4, 0], "fr": [0.24, 0, 0.30], "tr": [6, -60, 0]}],
		[0.35, {"p": [0.0, -0.16, 0.26], "r": [-16, -20, 6], "s": [-8, -10, 4], "h": [-10, -40, -8], "L": [-0.42, 0.0, -0.20], "R": [0.48, -0.06, -0.02], "fl": [-0.18, 0, -0.24], "tl": [0, 4, 0], "fr": [0.24, 0, 0.44], "tr": [20, -60, 0]}],
		[1.0, {"base": "guard", "p": [0.0, -0.15, 0.10], "h": [8, 0, 0]}]]},
}

const STILLS: Dictionary = {
	"stance": {"eye": Vector3(0, 1.12, 5.0), "look": Vector3(0, 0.94, 0), "fov": 26.5, "crowd": 0, "men": {
		"tavita": {"at": Vector3(-1.18, 0, 0.15), "side": 1.0, "turn": -26.0, "clip": "tavita_stand", "phase": "loop", "t": 0.0, "mood": "hard"},
		"bohdan": {"at": Vector3(0.02, 0, -0.45), "side": -1.0, "turn": 52.0, "clip": "bohdan_stand", "phase": "loop", "t": 0.0, "mood": "hard"},
		"ramiro": {"at": Vector3(1.18, 0, 0.15), "side": -1.0, "turn": 22.0, "clip": "ramiro_stand", "phase": "loop", "t": 0.0, "mood": "calm"}}},
	"fight": {"eye": Vector3(0.10, 1.18, 3.55), "look": Vector3(0.10, 1.02, 0), "fov": 36.0, "crowd": 2, "men": {
		"ramiro": {"at": Vector3(-0.95, 0, 0), "side": 1.0, "clip": "ink_cross", "phase": "active", "t": 0.25, "mood": "grit"},
		"bohdan": {"at": Vector3(0.75, 0, 0), "side": -1.0, "clip": "ink_reel", "phase": "stun", "t": 0.0, "mood": "hit"}},
		"meet": {"a": "ramiro", "joint": "hand_r", "b": "bohdan", "on": "head", "off": Vector3(-0.21, 0, 0)},
		"burst": {"who": "ramiro", "joint": "hand_r", "off": Vector3(0.12, 0.03, -0.12), "size": 1.25, "age": 1.0, "way": Vector2(1, 0.25)}},
	"swing": {"eye": Vector3(0.10, 1.18, 3.55), "look": Vector3(0.10, 1.02, 0), "fov": 36.0, "crowd": 2, "men": {
		"tavita": {"at": Vector3(-0.70, 0, 0), "side": 1.0, "clip": "ink_swing", "phase": "active", "t": 0.15, "mood": "shout"},
		"ramiro": {"at": Vector3(0.75, 0, 0), "side": -1.0, "clip": "ink_reel", "phase": "stun", "t": 0.0, "mood": "hit"}},
		"meet": {"a": "tavita", "joint": "hand_r", "b": "ramiro", "on": "head", "off": Vector3(-0.15, 0, 0)}},
}

const FACES: Dictionary = {
	"face_tavita": {"who": "tavita", "side": 1.0, "turn": 205.0, "clip": "tavita_stand", "mood": "shout", "key": Vector3(-0.55, 0.60, 0.55), "eye": Vector3(0.0, 0.05, 1.75), "look": Vector3(0.0, -0.035, 0), "fov": 16.0, "one": "e9b64c", "two": "d98a3a", "rays": 1.0},
	"face_bohdan": {"who": "bohdan", "side": 1.0, "turn": 195.0, "clip": "bohdan_stand", "mood": "pain", "key": Vector3(-0.55, 0.60, 0.55), "eye": Vector3(0.0, 0.05, 1.75), "look": Vector3(0.0, -0.055, 0), "fov": 17.0, "one": "7fb8b0", "two": "6aa6a2"},
	"face_ramiro": {"who": "ramiro", "side": -1.0, "turn": 160.0, "clip": "ramiro_stand", "mood": "calm", "key": Vector3(-0.55, 0.60, 0.55), "eye": Vector3(0.0, 0.05, 1.75), "look": Vector3(0.0, -0.035, 0), "fov": 16.0, "one": "f1e2ba", "two": "e6d2a2"},
}

const STRIP: Array = [
	{"clip": "tavita_stand", "phase": "loop", "t": 0.0, "x": 0.0, "mood": "hard", "bclip": "ramiro_stand", "bphase": "loop", "bt": 0.0, "bx": 0.0, "bmood": "calm", "crowd": 0},
	{"clip": "ink_swing", "phase": "startup", "t": 0.32, "x": 0.03, "mood": "hard", "bclip": "ramiro_stand", "bphase": "loop", "bt": 0.2, "bx": 0.0, "bmood": "calm", "crowd": 0},
	{"clip": "ink_swing", "phase": "startup", "t": 0.58, "x": 0.06, "mood": "grit", "bclip": "ramiro_stand", "bphase": "loop", "bt": 0.4, "bx": 0.0, "bmood": "calm", "crowd": 1},
	{"clip": "ink_swing", "phase": "startup", "t": 0.78, "x": 0.14, "mood": "shout", "bclip": "ramiro_stand", "bphase": "loop", "bt": 0.5, "bx": 0.0, "bmood": "hard", "crowd": 1, "smear": 0.60, "swing": -0.05},
	{"clip": "ink_swing", "phase": "active", "t": 0.0, "x": 0.22, "mood": "shout", "bclip": "ink_reel", "bphase": "stun", "bt": 0.0, "bx": 0.0, "bmood": "hit", "crowd": 2, "age": 1.0, "swing": -0.04},
	{"clip": "ink_swing", "phase": "active", "t": 0.55, "x": 0.22, "mood": "shout", "bclip": "ink_reel", "bphase": "stun", "bt": 0.12, "bx": 0.12, "bmood": "hit", "crowd": 2, "age": 2.0, "swing": 0.05},
	{"clip": "ink_swing", "phase": "recovery", "t": 0.35, "x": 0.22, "mood": "grit", "bclip": "ink_reel", "bphase": "stun", "bt": 0.35, "bx": 0.30, "bmood": "hit", "crowd": 2, "swing": 0.02},
	{"clip": "tavita_stand", "phase": "loop", "t": 0.0, "x": 0.22, "mood": "hard", "bclip": "ink_reel", "bphase": "stun", "bt": 0.72, "bx": 0.36, "bmood": "grit", "crowd": 2},
]
