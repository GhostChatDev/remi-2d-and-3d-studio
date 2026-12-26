extends RefCounted
## THE LOOK OF THE ONE THAT FLIES: an old umbrella with the ways of a bat. See and bake: hero_body.gd, here body=res://game/flyer_body.gd out=res://art/flyer.
## Its cloth hangs on its arms, so it opens and folds with every beat (game/flap.gd).

const BODY: Dictionary = {
	"moves": GameFlap.ALL, "poses": DrwFoeMoves.POSES,
	"bones": {"thigh": 8.0, "shin": 7.0, "ankle": 3.0, "upper": 13.0, "lower": 15.0, "neck": [0.0, -16.0], "shoulder_n": [-2.0, -13.0], "shoulder_f": [2.0, -13.0], "hip_n": [-3.0, 0.0], "hip_f": [3.0, 0.0],
		"head": 2.0, "head_size": 1.0, "reach": 8.0},
	"ramps": {
		"cloth": ["#1c0c34", "#48226a", "#8440a0", "#c274cc", "#f6c4ee"],      # violet, so nobody takes it for the clock
		"wood": ["#2a1a28", "#6a4038", "#ac7448", "#e4b06c", "#ffe8b0"],
		"glow": ["#7a2c1c", "#e06a24", "#ffc23c", "#fff4a0", "#ffffff"]},
	"order": ["stick", "upper_f", "lower_f", "upper_n", "lower_n", "bud", "head", "face"],
	"far": 0.6,
	"groups": {
		"upper": {"on": "upper", "parts": [
			{"ramp": "cloth", "round": 3.0, "shape": [[-3, -2.0], [13.5, -2.0], [13.5, 8.0], [9.0, 12.6], [4.0, 9.0], [-1.0, 12.0], [-4.0, 7.0]]},
			{"ramp": "wood", "limb": [1.2, 1.1, 0.0], "round": 1.0}]},
		"lower": {"on": "lower", "parts": [
			{"ramp": "cloth", "round": 3.0, "shape": [[-1.5, -2.0], [16.6, -1.2], [12.4, 4.2], [9.4, 4.0], [5.0, 9.4], [2.0, 6.8], [-1.5, 9.0]]},
			{"ramp": "wood", "limb": [1.1, 0.9, 0.0], "round": 1.0},
			{"ramp": "wood", "round": 1.4, "shapes": [{"circle": [16.0, 0.0, 1.8]}]}]},
		"stick": {"on": "trunk", "parts": [
			{"ramp": "wood", "round": 1.6, "shape": [[-1.4, -14.0], [1.4, -14.0], [1.4, 9.0], [2.2, 12.2], [5.0, 13.0], [7.0, 11.0], [7.0, 8.0], [9.6, 8.0], [9.6, 12.0], [6.0, 15.8], [1.6, 15.2], [-1.0, 12.0], [-1.4, 9.0]]}]},
		"bud": {"on": "trunk", "parts": [{"ramp": "cloth", "round": 5.0, "lift": 0.1, "folds": [[[[-1.6, -20], [-2.4, -8], [-1.0, 1]], 0.5, -0.4], [[[2.6, -20], [3.6, -8], [1.6, 1]], 0.5, -0.4]],
			"shape": [[-4.4, -20], [0, -23], [4.4, -20], [7.8, -13], [7.0, -6], [3.0, 3.0], [0, 4.6], [-3.0, 3.0], [-7.0, -6], [-7.8, -13]]}]},
		"head": {"on": "trunk", "parts": [
			{"ramp": "wood", "round": 1.4, "shape": [[-1.6, -22], [1.6, -22], [0.8, -30], [-0.8, -30]]},
			{"ramp": "cloth", "round": 1.6, "shapes": [[[-6.4, -18.0], [-7.6, -25.0], [-2.4, -21.6]], [[6.4, -18.0], [7.6, -25.0], [2.4, -21.6]]]}]},
		"face": {"on": "trunk", "parts": [
			{"ramp": "glow", "flat": 0.8, "seam": false, "shapes": [[[-1.4, -16.4], [2.0, -14.6], [1.6, -12.0], [-1.6, -13.0]], [[7.4, -16.4], [4.2, -14.6], [4.4, -12.0], [7.2, -13.0]]]}]}}}
