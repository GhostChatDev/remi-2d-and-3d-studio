extends RefCounted
## THE LOOK OF THE FOE: a sparring post that got up, with a bucket on its head and a mallet. Made to be changed, like hero_body.gd (its top says how
## to see and to bake; here body=res://game/foe_body.gd out=res://art/foe). Its moves are the foe library: kit/draw/drw_foe_moves.gd.

const BODY: Dictionary = {
	"moves": DrwFoeMoves.ALL, "poses": DrwFoeMoves.POSES,
	"own_moves": GameMoves.FOE, "own_poses": GameMoves.FOE_POSES,      # how it takes a blow: moves.gd
	"bones": {
		"thigh": 10.5, "shin": 10.0, "ankle": 3.5,      # short legs: heavy and slow
		"upper": 12.0, "lower": 12.0,                   # long arms: a wide blow
		"neck": [1.0, -31.0], "shoulder_n": [-6.0, -24.0], "shoulder_f": [9.0, -24.0], "hip_n": [-5.0, 0.0], "hip_f": [5.0, -0.4],      # a barrel
		"head": 5.0, "head_size": 1.0, "grip": 8.0, "heel": -5.0, "ball": 5.0, "toe": 8.0,
		"reach": 36.0},                                 # of the mallet: give the box of its blow in game/data.gd the same
	# Five colours each, dark to light. Far away from those of the hero and of the wall, or one does not see it coming.
	"ramps": {
		"wood": ["#2a1230", "#5a2a44", "#93504e", "#c98a66", "#f0cfa0"],      # barrel and mallet
		"sack": ["#231a3a", "#4a3a5e", "#7f6a80", "#b8a49c", "#e6d8bc"],      # arms and legs, stuffed
		"iron": ["#10142e", "#2c3a5c", "#53708a", "#8fb4b8", "#e0f4e4"],      # bucket and hoops
		"paint": ["#4a0c30", "#9a1c3c", "#e0383c", "#ff7a56", "#ffc09a"],     # the ring on its belly
		"glow": ["#7a2c1c", "#e06a24", "#ffc23c", "#fff4a0", "#ffffff"]},     # its eyes
	"order": ["upper_f", "lower_f", "hand_f", "thigh_f", "shin_f", "foot_f", "thigh_n", "shin_n", "foot_n", "handle", "barrel", "hoops", "ring", "straw", "head", "weapon", "upper_n", "lower_n", "hand_n"],
	"groups": {
		"upper": {"on": "upper", "parts": [{"ramp": "sack", "limb": [4.4, 4.0, 0.8], "round": 3.6}]},
		"lower": {"on": "lower", "parts": [{"ramp": "sack", "limb": [4.0, 5.0, 0.8], "round": 3.8}]},
		"hand": {"on": "hand", "parts": [
			{"ramp": "wood", "round": 3.4, "shape": [[-3.4, -4.4], [2.6, -5.0], [5.6, -2.0], [5.4, 2.6], [2.0, 5.0], [-3.4, 4.4]]},
			{"ramp": "iron", "round": 2.0, "shape": [[-5.2, -4.4], [-2.8, -4.6], [-2.8, 4.6], [-5.2, 4.4]]}]},
		"thigh": {"on": "thigh", "parts": [{"ramp": "sack", "limb": [5.4, 5.0, 0.6], "round": 4.4}]},
		"shin": {"on": "shin", "parts": [{"ramp": "wood", "limb": [4.6, 5.0, 0.0], "round": 4.0}]},
		"foot": {"on": "foot", "parts": [{"ramp": "wood", "round": 2.8, "shape": [[-5.6, -2.6], [4.4, -3.2], [8.6, -0.6], [9.2, 3.4], [-5.8, 3.4]]}]},
		"handle": {"on": "trunk", "parts": []},
		"barrel": {"on": "trunk", "parts": [{"ramp": "wood", "round": 11.0,
			"folds": [[[[-7.5, -30], [-10.5, -14], [-8, 3]], 0.5, -0.45], [[[-1.0, -32], [-1.4, -14], [-1.0, 4]], 0.5, -0.45], [[[6.0, -31], [8.6, -14], [6.0, 3.6]], 0.5, -0.45]],
			"shape": [[-11.0, -31.0], [0.0, -33.0], [11.4, -31.0], [15.6, -22.0], [16.8, -13.0], [15.0, -3.0], [10.6, 5.0], [0.0, 6.2], [-10.6, 5.0], [-14.6, -3.0], [-16.0, -13.0], [-14.8, -22.0]]}]},
		"hoops": {"on": "trunk", "parts": [
			{"ramp": "iron", "round": 7.0, "shape": [[-13.6, -26.6], [0, -28.6], [14.0, -26.6], [15.2, -23.0], [0, -25.0], [-14.8, -23.0]]},
			{"ramp": "iron", "round": 7.0, "shape": [[-14.8, -3.4], [0, -1.4], [15.4, -3.4], [13.6, 0.4], [0, 2.4], [-13.0, 0.4]]}]},
		"ring": {"on": "trunk", "parts": [
			{"ramp": "paint", "round": 4.0, "seam": false, "shapes": [{"circle": [5.0, -11.4, 8.0, 0.86]}], "holes": [{"circle": [5.0, -11.4, 4.8, 0.86]}]},
			{"ramp": "paint", "round": 2.0, "seam": false, "shapes": [{"circle": [5.0, -11.4, 2.3, 0.86]}]}]},
		"straw": {"on": "trunk", "parts": [{"ramp": "glow", "round": 2.0, "lift": -0.3,
			"shape": [[-7, -31], [-9.5, -35.5], [-4.6, -33.6], [-4.0, -37.4], [-0.6, -34.0], [2.6, -37.8], [4.0, -34.0], [8.6, -36.4], [8.0, -31.0]]}]},
		"head": {"on": "head", "parts": [
			{"fly": [-14, -20, -160], "ramp": "iron", "round": 6.0, "folds": [[[[-3.0, -9], [-4.0, 6]], 0.5, -0.4]],
				"shape": [[-6.4, -10.6], [6.4, -10.6], [9.6, 5.4], [0.0, 7.4], [-9.6, 5.4]]},
			{"fly": [-14, -20, -160], "ramp": "iron", "round": 2.0, "lift": 0.1, "shape": [[-10.2, 3.4], [0, 5.4], [10.2, 3.4], [10.6, 6.6], [0, 8.8], [-10.6, 6.6]]},
			{"fly": [-14, -20, -160], "ramp": "glow", "flat": 0.75, "shapes": [[[1.2, -3.0], [3.8, -2.2], [3.6, 0.2], [1.2, 0.0]], [[5.6, -2.0], [7.8, -2.8], [8.2, -0.2], [5.8, 0.2]]]}]},
		"weapon": {"on": "weapon", "parts": [
			{"ramp": "sack", "round": 2.0, "shape": [[-10, -1.8], [26, -1.8], [26, 1.8], [-10, 1.8]]},
			{"ramp": "wood", "round": 6.0, "folds": [[[[24, -4], [36, -4]], 0.5, -0.45], [[[24, 3], [36, 3]], 0.5, -0.45]],
				"shape": [[23, -9.6], [36, -9.6], [37.6, 0], [36, 9.6], [23, 9.6], [21.6, 0]]},
			{"ramp": "iron", "round": 3.0, "shape": [[23.4, -10.0], [26.4, -10.0], [26.4, 10.0], [23.4, 10.0]]},
			{"ramp": "iron", "round": 3.0, "shape": [[33.0, -10.0], [36.0, -10.0], [36.0, 10.0], [33.0, 10.0]]}]}}}
