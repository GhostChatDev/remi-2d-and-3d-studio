extends RefCounted
## THE LOOK OF THE RIVAL: a gate keeper under a wide straw hat, broad coat, a heavy blade. Made to be changed, like hero_body.gd (its top says how to see and
## to bake; here body=res://game/foe_body.gd out=res://art/foe). As a black shape he must be another one than the hero: hat, shoulders, blade.

const BODY: Dictionary = {
	"own_moves": GameSteps.ALL, "own_poses": GameSteps.POSES,      # guard, low cut, throw, falling and getting up: steps.gd
	"bones": {
		"thigh": 16.0, "shin": 16.0, "upper": 11.5, "lower": 11.0, "neck": [0.6, -18.5], "head_size": 1.08, "reach": 48.0},
	"ramps": {
		"coat": ["#1c1030", "#4a1c3c", "#8c2f4a", "#c8564e", "#f0a070"],       # the colour of his waves: RIVAL_LIGHT in bout.gd
		"sash": ["#2a2018", "#5c4630", "#a08450", "#d8c080", "#fff0c0"],
		"hair": ["#3a2410", "#7a5424", "#c09040", "#e8c870", "#fff4b8"],       # the hat
		"skin": ["#0c1420", "#1c2c3c", "#34505c", "#5c8088", "#a0c4bc"],       # his mask
		"legs": ["#141226", "#2c2844", "#4c4668", "#786f90", "#b0a8bc"],
		"boot": ["#0c0a16", "#241c2c", "#443440", "#70565a", "#a88a80"],
		"steel": ["#281a34", "#5a4458", "#a08088", "#e0c8b8", "#ffffff"]},
	"order": ["sash_end", "sash", "upper_f", "lower_f", "hand_f", "thigh_f", "foot_f", "shin_f", "thigh_n", "foot_n", "shin_n", "trunk", "belt",
		"mantle", "head", "upper_n", "weapon", "lower_n", "hand_n"],
	# The skirts of his coat.
	"cloth": {
		"sash": {"on": "trunk", "at": [-5.0, -1.0], "long": 20.0, "pieces": 3, "weight": 1.6, "out": [-0.7, 0.9], "stiff": 0.12},
		"sash_end": {"on": "trunk", "at": [-1.0, 2.0], "long": 17.0, "pieces": 3, "weight": 1.6, "out": [-0.3, 1.0], "stiff": 0.14}},
	"groups": {
		"sash": {"on": "sash", "parts": [{"ramp": "coat", "ribbon": [5.0, 5.6, 5.8, 5.0], "round": 2.4, "lift": 0.04, "folds": [[0.6, -0.3]]}]},
		"sash_end": {"on": "sash_end", "parts": [{"ramp": "coat", "ribbon": [5.0, 5.4, 5.6, 4.6], "round": 2.2, "lift": -0.35}]},
		"upper": {"on": "upper", "parts": [{"ramp": "coat", "limb": [4.8, 4.2, 0.6], "round": 3.6}]},
		"lower": {"on": "lower", "parts": [
			{"ramp": "coat", "limb": [4.0, 4.6, 0.5], "round": 3.4},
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
			{"ramp": "coat", "round": 6.4, "folds": [[[[1.0, -17], [0.4, -2]], 0.6, -0.45]],
				"shape": [[-8.0, -20.0], [0.0, -21.6], [8.4, -20.0], [11.6, -14.0], [9.4, -6.0], [8.0, 3.0], [0.0, 5.0], [-8.4, 3.4], [-9.0, -6.0], [-11.0, -14.0]]},
			{"ramp": "sash", "round": 2.6, "lift": 0.1, "shape": [[-8.6, -4.4], [8.8, -4.8], [8.8, -0.6], [-8.8, 0.0]]},
			{"ramp": "sash", "round": 2.0, "lift": 0.05, "shape": [[-9.6, -20.4], [-4.0, -22.4], [-3.4, -18.4], [-9.8, -15.4]]}]},
		"head": {"on": "head", "parts": [
			{"ramp": "skin", "round": 3.6, "shape": [[-4.6, -5.0], [4.8, -5.4], [6.8, -1.6], [6.4, 3.6], [3.4, 7.8], [-1.6, 7.4], [-4.8, 3.0]]},
			{"stamp": ["gg", "g."], "at": [3.6, -1.4], "colours": {"g": "#ffc860"}},
			{"ramp": "hair", "round": 4.4, "folds": [[[[0.0, -13.0], [-8.0, -4.4]], 0.5, -0.45], [[[0.6, -13.0], [2.0, -4.0]], 0.5, -0.45], [[[1.0, -13.0], [11.0, -4.6]], 0.5, -0.45]],
				"shape": [[0.4, -15.0], [4.6, -11.4], [16.0, -4.6], [15.4, -2.4], [0.0, -3.4], [-15.6, -1.6], [-16.2, -3.8], [-4.4, -11.2]]}]},
		"weapon": {"on": "weapon", "parts": [
			{"ramp": "boot", "round": 1.8, "shape": [[-6.5, -1.4], [3, -1.4], [3, 1.4], [-6.5, 1.4]]},
			{"ramp": "sash", "round": 1.8, "shapes": [{"circle": [-7.6, 0, 2.2]}]},
			{"ramp": "steel", "round": 2.8, "lift": 0.2, "shape": [[3, -2.4], [18, -3.6], [34, -6.4], [44, -6.0], [48, 1.0], [40, 4.0], [20, 3.4], [3, 2.4]]},
			{"ramp": "steel", "round": 2.4, "seam": false, "flat": 0.0, "shape": [[3, 1.0], [20, 1.6], [40, 1.8], [48, 1.0], [40, 4.2], [20, 3.6], [3, 2.5]]},
			{"ramp": "sash", "round": 1.8, "shape": [[1.6, -4.2], [3.8, -4.2], [3.8, 4.2], [1.6, 4.2]]}]}}}
