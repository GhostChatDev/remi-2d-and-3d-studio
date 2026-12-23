extends RefCounted
## THE LOOK OF THE HERO, all of it: colours, proportions, parts. Made to be changed: give the person's own hero another one, from top to bottom.
## See it at once, no screen needed (each step three times as big, below it the black shape):
##   godot --headless -s kit/draw/tools/draw.gd -- body=res://game/hero_body.gd look=shots/look.png clips=idle,run,sword_1
## Bake it for the game, about a minute, then import:
##   godot --headless -s kit/draw/tools/draw.gd -- body=res://game/hero_body.gd out=res://art/hero
##   godot --headless --import
## Points are px on their bone, [x, y], the body looks right, y goes down. All words: kit/draw/drw_body.gd. All moves: kit/draw/drw_moves.gd.

const BODY: Dictionary = {
	"bones": {
		"thigh": 17.0, "shin": 16.5,       # longer legs: bigger steps, a slimmer hero. Every move fits by itself
		"upper": 10.5, "lower": 10.5,      # the two parts of an arm
		"neck": [0.4, -17.0],              # how long the trunk is (the second number)
		"head_size": 1.12,                 # 1.3 is a child or a toy, 0.9 a tall grown-up
		"reach": 45.0},                    # of the blade, from the fist: give the boxes in game/data.gd the same
	# Five colours each, dark to light: line, shadow, body, light, edge. Shadows go towards blue or violet, never only darker.
	"ramps": {
		"coat": ["#43163a", "#94393a", "#dc8327", "#fbc13c", "#fff0a0"],       # mantle and sleeves: the colour one remembers from afar
		"sash": ["#33285c", "#7470a6", "#b9bfd8", "#f1efe6", "#ffffff"],       # the cloth that flies, collar, belt: much lighter or darker than the coat
		"hair": ["#120d26", "#261f48", "#3d3f74", "#6480b0", "#b2dcea"],       # hair: dark against the coat, so the head stays readable
		"skin": ["#3a1830", "#7d3d42", "#c47a58", "#f0b482", "#ffe2b8"],       # face and hands
		"legs": ["#1e1a40", "#454576", "#7376a6", "#a9b2d0", "#e0e8f0"],       # trousers: lighter than the wall behind, or the run can not be read
		"boot": ["#160c22", "#38203a", "#63394a", "#99604f", "#d6a06c"],       # boots, forearms, grip of the blade
		"steel": ["#1d2a5e", "#3f6fb8", "#86c4ec", "#dcf6ff", "#ffffff"]},     # the blade; the colours of its light: FEEL in game/data.gd
	"order": ["sash_end", "sash", "upper_f", "lower_f", "hand_f", "thigh_f", "foot_f", "shin_f", "thigh_n", "foot_n", "shin_n", "trunk", "belt",      # back to front
		"head", "upper_n", "mantle", "weapon", "lower_n", "hand_n"],
	# What flies behind by itself: where it hangs, how long, in how many pieces.
	"cloth": {
		"sash": {"on": "trunk", "at": [-4.4, -3.0], "long": 34.0, "pieces": 4, "weight": 1.3, "out": [-1.0, 0.5], "stiff": 0.06},
		"sash_end": {"on": "trunk", "at": [-3.4, -3.6], "long": 24.0, "pieces": 3, "weight": 1.1, "out": [-1.0, 0.1], "stiff": 0.10}},
	"groups": {
		"sash": {"on": "sash", "parts": [{"ramp": "sash", "ribbon": [2.0, 2.6, 2.8, 3.0, 2.0], "round": 2.4, "lift": 0.04, "folds": [[0.6, -0.3]]}]},
		"sash_end": {"on": "sash_end", "parts": [{"ramp": "sash", "ribbon": [1.8, 2.2, 2.4, 1.6], "round": 2.2, "lift": -0.35}]},
		"upper": {"on": "upper", "parts": [{"ramp": "coat", "limb": [3.2, 2.8, 0.4], "round": 2.8}]},
		"lower": {"on": "lower", "parts": [
			{"ramp": "coat", "limb": [2.8, 2.4, 0.3], "round": 2.4},
			{"ramp": "boot", "round": 2.4, "shape": [[3.2, -3.0], [9.4, -2.7], [9.4, 2.7], [3.2, 3.0]]}]},
		"hand": {"on": "hand", "parts": [{"ramp": "skin", "shape": [[-2.0, -2.2], [2.4, -1.9], [2.6, 1.7], [-2.0, 2.2]], "round": 2.0, "lift": 0.1}]},
		"thigh": {"on": "thigh", "parts": [{"ramp": "legs", "limb": [4.8, 4.6, 0.8], "round": 3.8}]},
		"foot": {"on": "foot", "parts": [{"ramp": "boot", "round": 2.6, "lift": 0.05,
			"shape": [[-3.8, -3.0], [1.8, -3.2], [5.2, -1.2], [8.6, 0.2], [9.2, 2.9], [-3.4, 2.9], [-4.2, 0.4]]}]},
		"shin": {"on": "shin", "parts": [
			{"ramp": "legs", "round": 3.4, "shape": [[-2.4, -4.6], [3.0, -4.9], [6.0, -3.6], [6.0, 3.6], [2.6, 4.4], [-2.4, 4.4]]},
			{"ramp": "boot", "round": 2.8, "shape": [[5.4, -3.8], [9.0, -4.0], [1, 1, -2.7], [1, 1, 2.7], [9.0, 3.4], [5.4, 3.6]]},
			{"ramp": "sash", "round": 2.0, "shape": [[4.4, -4.2], [6.8, -4.3], [6.8, 4.1], [4.4, 4.0]]}]},
		"trunk": {"on": "trunk", "parts": [{"ramp": "legs", "round": 4.6, "folds": [[[[2.0, -14], [2.6, -6], [2.2, 3]], 0.55, -0.5]],
			"shape": [[-4.8, -15.5], [-1, -17.5], [4.0, -16], [5.6, -11], [4.8, -5], [5.6, 0], [6.0, 4.0], [1.0, 5.0], [-5.0, 3.6], [-4.6, -3], [-4.2, -8]]}]},
		"belt": {"on": "trunk", "parts": [
			{"ramp": "sash", "round": 3.0, "shape": [[-5.0, -5.6], [5.2, -6.0], [5.6, -1.4], [-5.2, -1.2]]},
			{"ramp": "sash", "round": 1.8, "lift": 0.1, "shape": [[-6.6, -4.6], [-3.4, -5.4], [-2.8, -1.6], [-6.0, -1.0]]}]},
		"mantle": {"on": "trunk", "parts": [
			{"ramp": "sash", "round": 2.6, "lift": -0.1, "shape": [[-5.0, -18.5], [6.4, -18.0], [11.4, -9.4], [10.2, -3.6], [4.0, -4.6], [-3.0, -2.6, -1.2, -0.4], [-13.4, 0.4, -3.2, -0.5], [-10.0, -11, -0.6, 0.0]]},
			{"ramp": "coat", "round": 5.4, "folds": [[[[-1.6, -16], [-5.0, -6]], 0.7, -0.45], [[[3.6, -16], [5.0, -8]], 0.55, -0.4]],
				"shape": [[-4.6, -19.6], [5.8, -19.0], [11.0, -10.4], [9.6, -5.2], [3.8, -6.4], [-3.2, -4.4, -1.2, -0.4], [-12.8, -1.8, -3.2, -0.5], [-9.6, -12, -0.6, 0.0]]},
			{"ramp": "sash", "round": 2.4, "lift": 0.05, "shape": [[-5.0, -21.8], [0.0, -19.8], [6.6, -20.6], [7.0, -17.4], [2.0, -16.0], [-3.6, -16.4], [-6.4, -18.6]]}]},
		"head": {"on": "head", "parts": [
			{"ramp": "skin", "round": 3.4, "lift": 0.08, "steps": [-0.3, 0.05, 0.5, 0.95],
				"shape": [[-3, -6], [4.4, -6.4], [6.4, -3.0], [6.6, -0.6], [8.4, 1.8], [6.6, 2.8], [6.8, 4.8], [5.0, 7.2], [0.6, 7.6], [-3.6, 3]]},
			{"ramp": "hair", "round": 4.0, "lift": 0.08, "folds": [[[[3.0, -8.4], [-4.0, -7.8], [-10.6, -9.6]], 0.5, -0.5], [[[0.0, -5.0], [-5.0, -3.6], [-11.0, -3.4]], 0.5, -0.5]],
				"shape": [[7.6, -5.0], [9.4, -8.4], [5.4, -10.4], [0.4, -11.8], [-5.4, -11.4], [-13.4, -14.0], [-10.4, -8.6], [-17.0, -7.0], [-10.6, -3.6], [-13.6, 1.4], [-6.8, 1.4], [-5.4, 5.6], [-2.6, 3.4], [-2.4, -0.4], [-0.6, 2.4], [0.6, -2.4], [3.0, -4.4]]},
			{"stamp": ["dd", "de", "d."], "at": [3.8, -2.0], "colours": {"d": "#2a1030", "e": "#ffffff"}}]},
		"weapon": {"on": "weapon", "parts": [
			{"ramp": "boot", "round": 1.8, "shape": [[-6.5, -1.4], [3, -1.4], [3, 1.4], [-6.5, 1.4]]},
			{"ramp": "sash", "round": 1.8, "shapes": [{"circle": [-7.6, 0, 2.2]}]},
			{"ramp": "steel", "round": 2.8, "lift": 0.2, "shape": [[3, -2.0], [16, -2.4], [31, -4.0], [38, -5.0], [45, 1.4], [30, 2.6], [14, 1.8], [3, 2.0]]},
			{"ramp": "steel", "round": 2.4, "seam": false, "flat": 0.0, "shape": [[3, 0.6], [16, 0.5], [32, 0.4], [45, 1.0], [30, 2.8], [14, 2.0], [3, 2.1]]},
			{"ramp": "sash", "round": 1.8, "shape": [[1.6, -4.2], [3.8, -4.2], [3.8, 4.2], [1.6, 4.2]]}]}},
	# Moves of his own, written as those of kit/draw/drw_moves.gd are. gather_in and gather: coiled low, both hands far behind, as one holds a heavy door
	# before he throws it shut. crush: out of the hips, low past the back foot and flat through whoever stands there, then on over the shoulder.
	"own_moves": {
		"gather": {"phases": {"loop": 24}, "pictures": 6, "keys": [[0.0, {"from": "ready", "hip": [-0.24, -0.68], "lean": 20, "curl": 16, "twist": -1, "stretch": 0.95, "neck": -14, "look": -4,
			"hand_n": [-0.84, 0.28], "hand_f": [-0.45, 0.5], "bend_f": 1, "grip": 1, "blade": -170, "foot_n": [-0.62, 0, 8], "foot_f": [0.38, 0, 0], "wind": [-5, -8]}]], "tracks": {
			"hip": [[0.0, [-0.24, -0.68]], [0.5, [-0.27, -0.66]]], "blade": [[0.0, -170.0], [0.25, -173.0], [0.5, -169.0], [0.75, -174.0]], "wind": [[0.0, [-4, -6]], [0.5, [-7, -12]]]}},
		"gather_in": {"phases": {"startup": 7}, "whole": true, "keys": [[-1, {"from": "ready", "blade": -330}],
			[2.5, {"from": "ready", "hip": [-0.10, -0.78], "lean": 14, "twist": -0.4, "hand_n": [0.05, 0.92], "hand_f": [0.0, 0.7], "grip": 0.5, "blade": -262, "foot_n": [-0.45, -0.08, 20], "foot_f": [0.32, 0, 0], "wind": [2, -6]}, "in"],
			[6, {"hip": [-0.24, -0.68], "lean": 20, "curl": 16, "twist": -1, "neck": -14, "look": -4, "hand_n": [-0.84, 0.28], "hand_f": [-0.45, 0.5], "grip": 1, "blade": -170, "foot_n": [-0.62, 0, 8], "foot_f": [0.38, 0, 0]}, "out"]]},
		"crush": {"phases": {"startup": 7, "active": 6, "recovery": 24}, "keys": [
			[-1, {"from": "ready", "hip": [-0.24, -0.68], "lean": 20, "curl": 16, "twist": -1, "neck": -14, "look": -4, "hand_n": [-0.84, 0.28], "hand_f": [-0.45, 0.5], "grip": 1, "blade": -170, "foot_n": [-0.62, 0, 8], "foot_f": [0.38, 0, 0]}],
			[2, {"hip": [-0.34, -0.64], "lean": 6, "curl": 10, "twist": -1, "stretch": 0.95, "neck": 0, "hand_n": [-0.95, 0.02], "hand_f": [-0.5, 0.3], "grip": 1, "blade": -164, "foot_f": [0.30, -0.14, -18], "wind": [-2, -4]}, {"ease": "out", "hold": 1}],
			[4, {"hip": [-0.20, -0.84], "lean": 10, "foot_n": [-0.70, -0.14, 46], "foot_f": [0.44, -0.30, -14], "blade": -158, "air": 1}, "both"],
			[5.8, {"hip": [0.10, -0.70], "lean": 24, "curl": 4, "twist": 0.2, "neck": -8, "hand_n": [-0.55, 0.62], "blade": -215, "foot_n": [-0.74, -0.05, 40], "foot_f": [0.80, -0.10, -10], "wind": [-10, -6]}, "in"],
			[7, {"hip": [0.36, -0.68], "lean": 32, "curl": 8, "twist": 1, "stretch": 1.08, "neck": -10, "look": 0, "hand_n": [0.98, 0.05], "hand_f": [0.8, 0.12], "bend_f": 1, "grip": 1, "blade": -364, "foot_n": [-0.76, 0, 50], "foot_f": [0.86, 0, 0], "air": 0,
				"wind": [-16, -8]}, {"ease": "linear", "hold": 3}],
			[12, {"hip": [0.36, -0.82], "lean": -6, "curl": -16, "twist": -0.4, "stretch": 1.06, "neck": 8, "look": -6, "hand_n": [0.10, -0.98], "hand_f": [0.1, -0.9], "bend_f": -1, "blade": -490, "wind": [6, -14]}, {"ease": "out", "hold": 8, "drift": 0.10}],
			[28, {"from": "ready", "hip": [0.10, -0.84], "lean": 12, "hand_n": [0.62, 0.10], "hand_f": [0.0, 0.7], "grip": 0, "blade": -385, "foot_n": [-0.46, 0, 14], "foot_f": [0.56, 0, 0]}, "both"],
			[36, {"from": "ready", "blade": -330}, "out"]]}}}
