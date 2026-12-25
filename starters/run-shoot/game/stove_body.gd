extends RefCounted
## THE LOOK OF THE STOVE THAT CHARGES: low, black, a fire behind its teeth. See and bake: hero_body.gd, here body=res://game/stove_body.gd out=res://art/stove.

const BODY: Dictionary = {
	"moves": GameFoeMoves.STOVE, "poses": DrwFoeMoves.POSES,
	"bones": {"thigh": 8.0, "shin": 7.5, "ankle": 3.5, "upper": 6.0, "lower": 6.0, "neck": [-9.0, -32.0], "shoulder_n": [-8.0, -20.0], "shoulder_f": [9.0, -20.0], "hip_n": [-11.0, 0.0], "hip_f": [11.0, -0.4],
		"head": 2.0, "head_size": 1.0, "heel": -5.0, "ball": 4.0, "toe": 7.4, "reach": 10.0},
	"ramps": {
		"plate": ["#100c20", "#3a2440", "#6c3a50", "#a8605c", "#ecb088"],       # rusty red iron
		"iron": ["#0c1024", "#28324c", "#4c627c", "#86a4b0", "#dcf0e8"],
		"glow": ["#7a2c1c", "#e06a24", "#ffc23c", "#fff4a0", "#ffffff"]},
	"order": ["thigh_f", "shin_f", "foot_f", "head", "box", "top", "teeth", "thigh_n", "shin_n", "foot_n"],
	"groups": {
		"thigh": {"on": "thigh", "parts": [{"ramp": "iron", "limb": [5.2, 4.8, 0.0], "round": 3.0}]},
		"shin": {"on": "shin", "parts": [{"ramp": "iron", "limb": [4.8, 5.0, 0.0], "round": 3.4}]},
		"foot": {"on": "foot", "parts": [{"ramp": "iron", "round": 2.8, "shape": [[-5.0, -2.4], [3.6, -3.2], [8.0, -0.6], [8.6, 3.2], [-5.2, 3.2]]}]},
		"box": {"on": "trunk", "parts": [
			{"ramp": "plate", "round": 8.0, "shape": [[-23, -28], [20, -30], [27, -22], [28, -8], [23, 3], [-20, 3.6], [-26, -6], [-26, -20]]},
			{"ramp": "iron", "round": 2.0, "lift": 0.2, "shapes": [{"circle": [-20, -22, 1.8]}, {"circle": [-20, -3, 1.8]}, {"circle": [-6, -23, 1.8]}, {"circle": [-6, -2, 1.8]}]}]},
		"top": {"on": "trunk", "parts": [
			{"ramp": "iron", "round": 3.0, "shape": [[-26, -32], [24, -34], [30, -28.6], [-26, -26.4]]},
			{"ramp": "iron", "round": 2.6, "shape": [[23, -31], [30, -39], [36, -42], [33.4, -35], [30, -28]]}]},
		"teeth": {"on": "trunk", "parts": [
			{"ramp": "glow", "flat": 0.25, "seam": false, "shape": [[2, -18], [26, -19], [27, -7], [3, -6]]},
			{"ramp": "iron", "round": 1.6, "shapes": [[[6, -19], [9, -19], [9.4, -5], [6.4, -5]], [[12.6, -19.6], [15.6, -19.6], [16, -5], [13, -5]], [[19.4, -20], [22.4, -20], [23, -5.6], [20, -5.4]]]},
			{"ramp": "glow", "flat": 0.9, "seam": false, "shapes": [[[8, -26.4], [15, -24.4], [14, -21.4], [8.6, -23]], [[20.6, -24.2], [26, -26.4], [26.4, -22.6], [21, -21.6]]]}]},
		"head": {"on": "head", "parts": [
			{"fly": [-14, -24, -150], "ramp": "iron", "round": 3.6, "shape": [[-4, 6], [-4, -12], [4, -12], [4, 6]]},
			{"fly": [-14, -24, -150], "ramp": "plate", "round": 3.0, "shape": [[-7, -10], [-5, -14.6], [5, -14.6], [7, -10]]}]}}}
