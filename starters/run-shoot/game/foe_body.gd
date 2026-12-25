extends RefCounted
## THE LOOK OF THE KETTLE: copper, a lid that dances, a long spout. Made to be changed, like hero_body.gd (its top says how to see and to bake; here
## body=res://game/foe_body.gd out=res://art/foe). Its moves: foe_moves.gd. The others: flyer_body.gd, stove_body.gd, boiler_body.gd.

const BODY: Dictionary = {
	"moves": GameFoeMoves.KETTLE, "poses": DrwFoeMoves.POSES,
	"bones": {"thigh": 8.5, "shin": 8.0, "ankle": 3.5, "upper": 6.0, "lower": 6.0, "neck": [0.0, -33.0], "shoulder_n": [-8.0, -20.0], "shoulder_f": [9.0, -20.0], "hip_n": [-6.0, 0.0], "hip_f": [6.0, -0.4],
		"head": 3.0, "head_size": 1.0, "heel": -5.0, "ball": 4.0, "toe": 7.4, "reach": 10.0},
	# Five colours each, dark to light. Warm and bright: the roofs are cold and dark, so one sees it from afar.
	"ramps": {
		"copper": ["#2c0f22", "#6e2634", "#b4503a", "#e88a4c", "#ffd08a"],      # belly and lid
		"iron": ["#0c1024", "#28324c", "#4c627c", "#86a4b0", "#dcf0e8"],        # legs, handle, rim
		"glow": ["#7a2c1c", "#e06a24", "#ffc23c", "#fff4a0", "#ffffff"]},       # what boils in it
	"order": ["thigh_f", "shin_f", "foot_f", "handle", "spout", "belly", "rim", "face", "head", "thigh_n", "shin_n", "foot_n"],
	"groups": {
		"thigh": {"on": "thigh", "parts": [{"ramp": "iron", "limb": [4.2, 3.8, 0.0], "round": 3.0}]},
		"shin": {"on": "shin", "parts": [{"ramp": "iron", "limb": [3.8, 4.0, 0.0], "round": 3.4}]},
		"foot": {"on": "foot", "parts": [{"ramp": "iron", "round": 2.8, "shape": [[-5.0, -2.4], [3.6, -3.2], [8.0, -0.6], [8.6, 3.2], [-5.2, 3.2]]}]},
		"handle": {"on": "trunk", "parts": [{"ramp": "iron", "round": 2.6, "shape": [[-14, -12], [-24, -14], [-29, -24], [-27, -35], [-18, -42], [-6, -41], [-6, -36.6], [-16, -37], [-22, -32], [-24, -24], [-20, -18.4], [-13, -17]]}]},
		"spout": {"on": "trunk", "parts": [
			{"ramp": "copper", "round": 4.6, "shape": [[10, -24], [18, -23], [23, -29], [25, -36], [32.6, -39.6], [33.6, -35.6], [31, -31.6], [30, -21], [23, -10], [10, -6]]},
			{"ramp": "glow", "flat": 0.6, "shape": [[31.4, -39.4], [34.4, -40.4], [35.4, -35.8], [32.8, -34.8]]}]},
		"belly": {"on": "trunk", "parts": [{"ramp": "copper", "round": 13.0, "folds": [[[[-10, -29], [-14, -14], [-10, 0]], 0.5, -0.4]],
			"shape": [[-11, -32], [0, -34], [11, -32], [17, -25], [20, -15], [18, -5], [11, 3.6], [0, 5.4], [-11, 3.6], [-18, -5], [-20, -15], [-17, -25]]}]},
		"rim": {"on": "trunk", "parts": [
			{"ramp": "iron", "round": 3.0, "shape": [[-12.4, -33.4], [0, -35.6], [12.4, -33.4], [13, -30.4], [0, -32.4], [-13, -30.4]]},
			{"ramp": "iron", "round": 3.0, "shape": [[-14, 0], [0, 2.4], [14, 0], [11, 4.6], [0, 6.6], [-11, 4.6]]}]},
		"face": {"on": "trunk", "parts": [
			{"ramp": "copper", "flat": -0.8, "seam": false, "shape": [[-0.6, -24.4], [9.0, -21.8], [18.4, -24.0], [19.0, -15.0], [10.6, -13.6], [1.0, -14.6]]},
			{"ramp": "glow", "flat": 0.8, "seam": false, "shapes": [[[2.0, -22.0], [8.0, -19.6], [7.6, -16.0], [3.0, -17.0]], [[12.6, -19.4], [17.0, -21.6], [17.4, -17.0], [13.2, -15.8]]]},
			{"ramp": "glow", "flat": 0.3, "seam": false, "shape": [[3.0, -10.6], [6.4, -8.8], [9.6, -10.4], [13.0, -8.8], [15.6, -10.2], [14.6, -5.4], [9.4, -3.8], [4.4, -5.6]]}]},
		"head": {"on": "head", "parts": [
			{"fly": [-8, -26, -170], "ramp": "copper", "round": 5.0, "shape": [[-11.4, 1.8], [-8.6, -3.4], [0, -5.6], [8.6, -3.4], [11.4, 1.8], [0, 3.6]]},
			{"fly": [-8, -26, -170], "ramp": "iron", "round": 2.4, "shapes": [{"circle": [0, -8.0, 3.2]}]}]}}}
