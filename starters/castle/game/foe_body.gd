extends RefCounted
## THE LOOK OF THE WALKER: a tall clock that got up, with the key that winds it as a club. Made to be changed, like hero_body.gd (its top says how
## to see and to bake; here body=res://game/foe_body.gd out=res://art/foe). Its moves are the foe library: kit/draw/drw_foe_moves.gd.

const BODY: Dictionary = {
	"moves": DrwFoeMoves.ALL, "poses": DrwFoeMoves.POSES,
	"bones": {
		"thigh": 9.0, "shin": 8.5, "ankle": 3.5,        # short legs under a tall case
		"upper": 12.0, "lower": 12.0,                   # long arms: a wide blow
		"neck": [1.0, -33.0], "shoulder_n": [-5.0, -25.0], "shoulder_f": [8.0, -25.0], "hip_n": [-5.0, 0.0], "hip_f": [5.0, -0.4],
		"head": 6.0, "head_size": 1.0, "grip": 8.0, "heel": -5.0, "ball": 5.0, "toe": 8.0,
		"reach": 36.0},                                 # of the key: give the box of its blow in game/data.gd the same
	# Five colours each, dark to light. Far away from those of the hero and of the wall, or one does not see it coming.
	"ramps": {
		"case": ["#2a0f2a", "#5e2140", "#9a3c46", "#d07052", "#f6b880"],      # red wood
		"dark": ["#170c24", "#2e1a3c", "#4c2f54", "#74506e", "#a88294"],      # arms, legs, behind the glass
		"brass": ["#4a2420", "#9a5a24", "#dc9a34", "#ffd468", "#fff6c0"],     # key, pendulum, hoops
		"dial": ["#5a4a6a", "#a89a9c", "#e6d8b8", "#fbf2d2", "#ffffff"],      # its face
		"glow": ["#4a0c30", "#a01c3c", "#f04a3c", "#ff9a5a", "#fff0c0"]},     # what looks out of it
	"order": ["upper_f", "lower_f", "hand_f", "thigh_f", "shin_f", "foot_f", "thigh_n", "shin_n", "foot_n", "case", "glass", "pendulum", "head", "weapon", "upper_n", "lower_n", "hand_n"],
	"groups": {
		"upper": {"on": "upper", "parts": [{"ramp": "dark", "limb": [3.2, 3.0, 0.4], "round": 2.8}]},
		"lower": {"on": "lower", "parts": [{"ramp": "dark", "limb": [3.0, 3.6, 0.4], "round": 3.0}]},
		"hand": {"on": "hand", "parts": [
			{"ramp": "case", "round": 3.2, "shape": [[-3.4, -4.2], [2.6, -4.8], [5.4, -2.0], [5.2, 2.6], [2.0, 4.8], [-3.4, 4.2]]},
			{"ramp": "brass", "round": 2.0, "shape": [[-5.2, -4.2], [-2.8, -4.4], [-2.8, 4.4], [-5.2, 4.2]]}]},
		"thigh": {"on": "thigh", "parts": [{"ramp": "dark", "limb": [4.6, 4.2, 0.4], "round": 3.8}]},
		"shin": {"on": "shin", "parts": [{"ramp": "case", "limb": [4.0, 4.6, 0.0], "round": 3.6}]},
		"foot": {"on": "foot", "parts": [{"ramp": "case", "round": 2.8, "shape": [[-5.0, -2.8], [3.6, -3.4], [8.2, -0.8], [8.8, 3.4], [-5.4, 3.4]]}]},
		"case": {"on": "trunk", "parts": [
			{"ramp": "case", "round": 7.0, "shape": [[-10.0, -33.0], [12.0, -33.0], [12.4, 1.0], [15.4, 4.0], [15.4, 8.4], [-13.4, 8.4], [-13.4, 4.0], [-10.4, 1.0]]},
			{"ramp": "case", "round": 2.4, "lift": 0.18, "shape": [[-12.4, -35.0], [14.4, -35.0], [13.0, -30.6], [-11.0, -30.6]]},
			{"ramp": "brass", "round": 2.0, "shape": [[-13.0, 3.0], [15.0, 3.0], [15.0, 5.4], [-13.0, 5.4]]}]},
		"glass": {"on": "trunk", "parts": [{"ramp": "dark", "round": 1.6, "lift": -0.3, "shape": [[-4.4, -26.4], [1.0, -28.6], [7.0, -26.4], [7.0, -1.6], [-4.4, -1.6]]}]},
		"pendulum": {"on": "trunk", "parts": [
			{"fly": [6, 10, 80], "ramp": "brass", "round": 1.0, "shape": [[0.6, -26.0], [2.2, -26.0], [3.2, -9.0], [1.6, -9.0]]},
			{"fly": [6, 10, 80], "ramp": "brass", "round": 3.2, "lift": 0.2, "shapes": [{"circle": [2.6, -8.0, 4.0]}]}]},
		"head": {"on": "head", "parts": [
			{"fly": [-14, -20, -160], "ramp": "case", "round": 6.0, "shape": [[-11.6, 7.4], [-11.6, -6.0], [-7.6, -10.6], [-3.4, -12.0], [0.6, -17.0], [4.6, -12.0], [8.8, -10.6], [12.4, -6.0], [12.4, 7.4]]},
			{"fly": [-14, -20, -160], "ramp": "brass", "round": 2.0, "shapes": [{"circle": [0.6, -18.4, 2.6]}]},
			{"fly": [-14, -20, -160], "ramp": "dial", "round": 3.0, "lift": 0.16, "shapes": [{"circle": [1.4, -2.4, 8.4]}]},
			{"fly": [-14, -20, -160], "ramp": "glow", "flat": 0.62, "seam": false, "shapes": [[[-1.6, -7.2], [2.0, -4.6], [2.0, -2.2], [-2.2, -3.6]], [[8.2, -7.2], [4.8, -4.6], [4.8, -2.2], [8.6, -3.6]]]},
			{"fly": [-14, -20, -160], "ramp": "dark", "flat": 0.25, "seam": false, "shapes": [[[0.0, 1.0], [6.8, 1.0], [6.0, 2.8], [0.8, 2.8]]]}]},
		"weapon": {"on": "weapon", "parts": [
			{"ramp": "brass", "round": 2.2, "shape": [[-9, -2.0], [35, -2.0], [35, 2.0], [-9, 2.0]]},
			{"ramp": "brass", "round": 3.4, "lift": 0.1, "shapes": [{"circle": [-13.0, 0.0, 6.4]}], "holes": [{"circle": [-13.0, 0.0, 2.6]}]},
			{"ramp": "brass", "round": 3.0, "lift": 0.1, "shape": [[21, 1], [36.6, 1], [36.6, 13.6], [31.6, 13.6], [31.6, 8.0], [26.6, 8.0], [26.6, 13.6], [21, 13.6]]},
			{"ramp": "brass", "round": 2.0, "shape": [[17.6, -4.0], [20.4, -4.0], [20.4, 4.0], [17.6, 4.0]]}]}}}
