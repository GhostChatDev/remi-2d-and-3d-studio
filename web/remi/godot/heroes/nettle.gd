extends RefCounted
## THE LOOK OF THE HERO: Nettle, in a pointed hood and a long cape. Made to be changed: colours, proportions, parts.
## See it at once, no screen needed (each step three times as big, below it the black shape):
##   godot --headless -s kit/draw/tools/draw.gd -- body=res://game/hero_body.gd look=shots/look.png clips=idle,run,sword_1
## Bake it for the game, about a minute, then import:
##   godot --headless -s kit/draw/tools/draw.gd -- body=res://game/hero_body.gd out=res://art/hero
##   godot --headless --import
## Points are px on their bone, [x, y], the body looks right, y goes down. All words: kit/draw/drw_body.gd. All moves: kit/draw/drw_moves.gd.
const BODY: Dictionary = {
	"bones": {
		"thigh": 16.0, "shin": 15.5,       # longer legs: bigger steps, a slimmer hero. Every move fits by itself
		"upper": 10.5, "lower": 10.5,      # the two parts of an arm
		"neck": [0.4, -17.0],              # how long the trunk is (the second number)
		"head_size": 1.16,                 # 1.3 is a child or a toy, 0.9 a tall grown-up
		"reach": 45.0},                    # of the blade, from the fist: give the boxes in game/data.gd the same
	# Five colours each, dark to light: line, shadow, body, light, edge. Shadows go towards blue or violet, never only darker.
	"ramps": {
		"coat": ["#26124a", "#54308a", "#8a54c4", "#bd8ae6", "#f0ccff"],       # hood and cape: the colour one remembers from afar
		"sash": ["#2c4a4a", "#5f9a7c", "#a6d69a", "#e2f6c0", "#ffffff"],       # the lining and the ribbon
		"hair": ["#3a2a5a", "#8a7ab0", "#cfc4ea", "#f4eeff", "#ffffff"],       # the lock of hair under the hood
		"skin": ["#33203c", "#74485a", "#b88070", "#eabf98", "#ffecd0"],       # face and hands
		"legs": ["#1c1838", "#3e3a66", "#6c6a98", "#a4a6cc", "#dfe4f4"],       # stockings
		"boot": ["#150e26", "#32204a", "#5a3e6e", "#8c6a94", "#ccaac4"],       # boots
		"steel": ["#143a3a", "#2f8a72", "#7ad8a4", "#d4fbd0", "#ffffff"]},     # the blade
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
			{"ramp": "sash", "round": 2.8, "lift": -0.2, "shape": [[-5.0, -18.5], [6.0, -18.0], [10.0, -8.0], [9.4, 4.0, -1.0, -0.3], [2.0, 6.0, -3.0, -0.5], [-6.0, 8.0, -5.0, -0.8], [-15.0, 7.4, -6.6, -1.2], [-10.6, -8, -1.0, 0.0]]},
			{"ramp": "coat", "round": 6.0, "folds": [[[[-2.0, -15], [-6.4, 2.0, -3.0, -0.4]], 0.7, -0.45], [[[3.6, -16], [5.4, 0.0, -1.0, -0.2]], 0.55, -0.4]],
				"shape": [[-4.6, -19.6], [5.8, -19.0], [10.6, -9.6], [10.0, 1.6, -1.0, -0.3], [4.2, 3.0, -2.0, -0.4], [-1.6, 5.0, -3.4, -0.5], [-8.0, 5.4, -5.0, -0.8], [-14.6, 5.2, -6.6, -1.2], [-10.4, -9, -1.0, 0.0]]},
			{"ramp": "sash", "round": 2.0, "lift": 0.05, "shape": [[-4.6, -20.8], [0.0, -19.0], [6.2, -19.8], [6.6, -17.0], [2.0, -15.6], [-3.2, -16.0], [-5.8, -18.0]]}]},
		"head": {"on": "head", "parts": [
			{"ramp": "coat", "round": 4.0, "lift": -0.35, "shape": [[7.0, -7.0], [8.8, 1.0], [6.0, 8.0], [-2.0, 9.0], [-5.0, 2.0], [-2.0, -8.0]]},
			{"ramp": "skin", "round": 3.4, "lift": 0.08, "steps": [-0.3, 0.05, 0.5, 0.95],
				"shape": [[-2, -6], [4.4, -6.4], [6.4, -3.0], [6.6, -0.6], [8.2, 1.8], [6.6, 2.8], [6.6, 4.8], [4.6, 7.0], [0.6, 7.4], [-3.0, 3]]},
			{"ramp": "hair", "round": 2.6, "lift": 0.05, "shape": [[8.6, -7.0], [7.0, -2.0], [3.0, -3.6], [1.6, 0.6], [1.2, 6.8], [-1.6, 3.0], [-1.6, -5.0], [2.6, -8.4]]},
			{"ramp": "coat", "round": 5.0, "lift": 0.06, "folds": [[[[2.0, -10.6], [-6.0, -9.4], [-13.4, -12.6]], 0.55, -0.5], [[[-3.6, -2.0], [-6.6, 3.0]], 0.5, -0.4]],
				"shape": [[9.8, -6.2], [6.6, -11.6], [0.0, -14.0], [-7.4, -14.2], [-15.0, -18.4], [-22.4, -17.0], [-15.6, -11.6], [-10.6, -5.6], [-9.0, 2.0], [-6.0, 8.8], [0.2, 9.8], [-2.2, 5.0], [-1.8, -1.6], [2.4, -7.0]]},
			{"stamp": ["dd", "de", "d."], "at": [3.8, -2.0], "colours": {"d": "#2a1030", "e": "#ffffff"}}]},
		"weapon": {"on": "weapon", "parts": [
			{"ramp": "boot", "round": 1.8, "shape": [[-6.5, -1.4], [3, -1.4], [3, 1.4], [-6.5, 1.4]]},
			{"ramp": "sash", "round": 1.8, "shapes": [{"circle": [-7.6, 0, 2.2]}]},
			{"ramp": "steel", "round": 2.8, "lift": 0.2, "shape": [[3, -2.0], [16, -2.4], [31, -4.0], [38, -5.0], [45, 1.4], [30, 2.6], [14, 1.8], [3, 2.0]]},
			{"ramp": "steel", "round": 2.4, "seam": false, "flat": 0.0, "shape": [[3, 0.6], [16, 0.5], [32, 0.4], [45, 1.0], [30, 2.8], [14, 2.0], [3, 2.1]]},
			{"ramp": "sash", "round": 1.8, "shape": [[1.6, -4.2], [3.8, -4.2], [3.8, 4.2], [1.6, 4.2]]}]}}}
