extends RefCounted
## THE LOOK OF THE ONE THAT FLIES: a tea egg with two spoons for wings. See and bake: hero_body.gd, here body=res://game/flyer_body.gd out=res://art/flyer.

const BODY: Dictionary = {
	"moves": GameFoeMoves.WINGS, "poses": DrwFoeMoves.POSES,
	"bones": {"thigh": 8.0, "shin": 7.0, "ankle": 3.0, "upper": 12.0, "lower": 12.0, "neck": [0.0, -20.0], "shoulder_n": [-5.0, -15.0], "shoulder_f": [5.0, -15.0], "hip_n": [-3.0, 0.0], "hip_f": [3.0, 0.0],
		"head": 2.0, "head_size": 1.0, "reach": 8.0},
	"ramps": {
		"tin": ["#141030", "#443a78", "#7a6cb4", "#b8b0e0", "#f4f0ff"],         # the egg: violet, so nobody takes it for the kettle
		"iron": ["#0c1024", "#28324c", "#4c627c", "#86a4b0", "#dcf0e8"],
		"glow": ["#7a2c1c", "#e06a24", "#ffc23c", "#fff4a0", "#ffffff"]},
	"order": ["upper_f", "lower_f", "hand_f", "upper_n", "lower_n", "hand_n", "egg", "face", "head"],
	"groups": {
		"upper": {"on": "upper", "parts": [{"ramp": "iron", "limb": [1.8, 1.6, 0.0], "round": 1.8}]},
		"lower": {"on": "lower", "parts": [{"ramp": "iron", "limb": [1.6, 1.4, 0.0], "round": 1.6}]},
		"hand": {"on": "hand", "parts": [{"ramp": "iron", "round": 4.0, "lift": 0.15, "shape": [[-2, -2.4], [3, -5.2], [9, -5.6], [13.4, -2.6], [14.0, 1.4], [10, 5.0], [4, 5.2], [-2, 2.4]]}]},
		"egg": {"on": "trunk", "parts": [
			{"ramp": "tin", "round": 9.0, "shape": [[-8, -21], [0, -23], [8, -21], [13, -14], [13.6, -7], [9.6, 1], [0, 5], [-9.6, 1], [-13.6, -7], [-13, -14]]},
			{"ramp": "iron", "round": 2.0, "shape": [[-14.2, -12.4], [0, -9.8], [14.2, -12.4], [14.2, -9.4], [0, -6.8], [-14.2, -9.4]]},
			{"ramp": "iron", "round": 2.0, "shape": [[-3.0, 3.4], [3.0, 3.4], [2.4, 8.6], [-2.4, 8.6]]}]},
		"face": {"on": "trunk", "parts": [
			{"ramp": "glow", "flat": 0.8, "seam": false, "shapes": [[[0.8, -18.4], [5.0, -17.0], [4.6, -13.8], [1.2, -14.4]], [[7.4, -17.0], [10.8, -18.6], [11.0, -14.8], [7.8, -13.8]]]},
			{"ramp": "glow", "flat": 0.2, "seam": false, "shapes": [{"circle": [1.0, -2.4, 1.5]}, {"circle": [6.0, -3.0, 1.5]}, {"circle": [-4.0, -3.0, 1.5]}, {"circle": [3.4, 0.8, 1.3]}]}]},
		"head": {"on": "head", "parts": [
			{"fly": [-6, -18, -170], "ramp": "tin", "round": 3.0, "shape": [[-7.6, 1.8], [-5.4, -2.6], [0, -4.0], [5.4, -2.6], [7.6, 1.8]]},
			{"fly": [-6, -18, -170], "ramp": "iron", "round": 1.6, "shapes": [{"circle": [0, -6.4, 2.6]}], "holes": [{"circle": [0, -6.4, 1.0]}]}]}}}
