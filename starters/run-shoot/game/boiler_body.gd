extends RefCounted
## THE LOOK OF THE BIG ONE AT THE END: a boiler as high as two heroes, with fists, a fire in its belly and a chimney for a hat.
## See and bake: hero_body.gd, here body=res://game/boiler_body.gd out=res://art/boiler.

const BODY: Dictionary = {
	"moves": GameFoeMoves.BIG, "poses": DrwFoeMoves.POSES, "far": 0.55,
	"bones": {"thigh": 15.0, "shin": 14.0, "ankle": 7.0, "upper": 27.0, "lower": 27.0, "neck": [2.0, -88.0], "shoulder_n": [-18.0, -66.0], "shoulder_f": [28.0, -66.0], "hip_n": [-17.0, 0.0], "hip_f": [17.0, -0.6],
		"head": 8.0, "head_size": 1.0, "heel": -11.0, "ball": 9.0, "toe": 16.0, "reach": 20.0},
	"ramps": {
		"copper": ["#2c0f22", "#6e2634", "#b4503a", "#e88a4c", "#ffd08a"],
		"plate": ["#0e0c22", "#2e2848", "#5a4a68", "#947c88", "#dcc8b4"],       # the belly: dark, so that the fire is the brightest thing
		"iron": ["#0c1024", "#28324c", "#4c627c", "#86a4b0", "#dcf0e8"],
		"glow": ["#7a2c1c", "#e06a24", "#ffc23c", "#fff4a0", "#ffffff"]},
	"order": ["upper_f", "lower_f", "hand_f", "thigh_f", "shin_f", "foot_f", "pipes", "head", "belly", "bands", "door", "face", "thigh_n", "shin_n", "foot_n", "upper_n", "lower_n", "hand_n"],
	"groups": {
		"upper": {"on": "upper", "parts": [{"ramp": "copper", "limb": [8.0, 7.6, 0.0], "round": 7.0}]},
		"lower": {"on": "lower", "parts": [{"ramp": "copper", "limb": [7.6, 9.0, 0.0], "round": 7.4}, {"ramp": "iron", "round": 4.0, "shape": [[15, -10.6], [21, -11], [21, 11], [15, 10.6]]}]},
		"hand": {"on": "hand", "parts": [{"ramp": "iron", "round": 8.0, "folds": [[[[2, -8], [14, -7]], 0.6, -0.4], [[[2, 1], [15, 1]], 0.6, -0.4]],
			"shape": [[-5, -10], [6, -13], [15, -9], [18, 0], [15, 9], [5, 12.6], [-5, 10]]}]},
		"thigh": {"on": "thigh", "parts": [{"ramp": "iron", "limb": [9.0, 8.4, 0.0], "round": 7.0}]},
		"shin": {"on": "shin", "parts": [{"ramp": "iron", "limb": [8.4, 9.6, 0.0], "round": 7.4}]},
		"foot": {"on": "foot", "parts": [{"ramp": "copper", "round": 5.6, "shape": [[-12, -5], [7, -7], [17, -2], [18.6, 7], [-12.6, 7]]}]},
		"pipes": {"on": "trunk", "parts": [
			{"ramp": "copper", "round": 5.0, "shape": [[-34, -40], [-50, -42], [-55, -56], [-54, -92], [-43, -92], [-43, -58], [-40, -52], [-32, -50]]},
			{"ramp": "iron", "round": 3.0, "shape": [[-57, -98], [-40, -98], [-41, -90], [-56, -90]]}]},
		"belly": {"on": "trunk", "parts": [
			{"ramp": "plate", "round": 30.0, "folds": [[[[-22, -86], [-30, -40], [-22, 4]], 0.7, -0.4]],
				"shape": [[-30, -90], [0, -96], [32, -90], [42, -72], [46, -44], [42, -14], [30, 8], [0, 13], [-30, 8], [-41, -14], [-44, -44], [-40, -72]]}]},
		"bands": {"on": "trunk", "parts": [
			{"ramp": "copper", "round": 5.0, "shape": [[-39.6, -77], [0, -83], [41.6, -77], [43.4, -69], [0, -75], [-42, -69]]},
			{"ramp": "copper", "round": 5.0, "shape": [[-41, -16], [0, -10], [42.4, -16], [39.4, -7], [0, -1], [-37.6, -7]]},
			{"ramp": "iron", "round": 2.0, "lift": 0.3, "shapes": [{"circle": [-30, -75, 2.2]}, {"circle": [-14, -78, 2.2]}, {"circle": [18, -77.6, 2.2]}, {"circle": [33, -75, 2.2]}, {"circle": [-28, -10, 2.2]}, {"circle": [-10, -7, 2.2]}, {"circle": [32, -9.6, 2.2]}]}]},
		"door": {"on": "trunk", "parts": [
			{"ramp": "iron", "round": 5.0, "shape": [[-6, -48], [12, -53], [32, -48], [36, -34], [31, -19], [12, -15], [-6, -19], [-11, -34]]},
			{"ramp": "glow", "flat": 0.3, "seam": false, "shape": [[-3, -44], [12, -48], [28.6, -44], [31.6, -34], [27.6, -23], [12, -19.6], [-3, -23], [-7, -34]]},
			{"ramp": "glow", "flat": 0.85, "seam": false, "shape": [[2, -22.6], [4, -34], [8, -29], [12, -40], [17, -28], [22, -35], [24, -23.4], [12, -21]]},
			{"ramp": "iron", "round": 2.0, "shapes": [[[2, -50], [5, -50], [5, -18], [2, -18]], [[11, -52], [14, -52], [14, -16], [11, -16]], [[20, -50], [23, -50], [23, -18], [20, -18]]]}]},
		"face": {"on": "trunk", "parts": [
			{"ramp": "glow", "flat": 0.9, "seam": false, "shapes": [[[4, -70], [17, -65.4], [15.6, -58.6], [5, -61]], [[25, -65], [36, -70], [37, -61.6], [26, -58.4]]]}]},
		"head": {"on": "head", "parts": [
			{"fly": [-10, -40, -140], "ramp": "copper", "round": 8.0, "shape": [[-20, 9], [-15, -3], [0, -7], [15, -3], [20, 9]]},
			{"fly": [-20, -60, -160], "ramp": "iron", "round": 6.0, "shape": [[-9, -2], [-8, -24], [8, -24], [9, -2]]},
			{"fly": [-20, -60, -160], "ramp": "copper", "round": 4.0, "shape": [[-13, -21], [-12, -29], [12, -29], [13, -21]]}]}}}
