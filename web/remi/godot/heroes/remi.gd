extends RefCounted
## THE LOOK OF THE HERO: Remi, the workshop frog, with a pencil for a blade. Made to be changed: colours, proportions, parts.
## See it at once, no screen needed (each step three times as big, below it the black shape):
##   godot --headless -s kit/draw/tools/draw.gd -- body=res://game/hero_body.gd look=shots/look.png clips=idle,run,sword_1
## Bake it for the game, about a minute, then import:
##   godot --headless -s kit/draw/tools/draw.gd -- body=res://game/hero_body.gd out=res://art/hero
##   godot --headless --import
## Points are px on their bone, [x, y], the body looks right, y goes down. All words: kit/draw/drw_body.gd. All moves: kit/draw/drw_moves.gd.

const BODY: Dictionary = {
	"line": "#132b27",
	"bones": {
		"thigh": 13.5, "shin": 14.0, "ankle": 3.0,         # short legs, long feet: a frog
		"upper": 10.0, "lower": 10.5,
		"neck": [0.8, -16.0], "shoulder_n": [-2.5, -13.0], "shoulder_f": [4.0, -13.2],
		"head": 11.0, "head_size": 1.0, "heel": -4.0, "ball": 5.0, "toe": 10.5,
		"reach": 45.0},
	# Five colours each, dark to light: line, shadow, body, light, edge.
	"ramps": {
		"skin": ["#17463a", "#2f9168", "#4db87a", "#86db93", "#c9f2b4"],       # the frog himself
		"apron": ["#7a2f1c", "#d8652a", "#f5863a", "#ffa659", "#ffd29a"],      # his apron, and the pencil
		"belly": ["#6b8f5a", "#a3c97e", "#c6e198", "#e8f5bc", "#fbffe4"],      # chin
		"pad": ["#9a5a3a", "#dca06a", "#ffd29a", "#ffe6bd", "#fff6e0"],        # finger tips, bare wood
		"gold": ["#8a5a1e", "#d9962e", "#ffc24b", "#ffe28a", "#fff6cf"],       # round his eyes
		"rose": ["#8a3a4a", "#d9705f", "#ffa596", "#ffc9bd", "#ffe9e2"],       # the rubber on the pencil
		"ink": ["#0c1718", "#1b2a2b", "#2c4244", "#4a6a6a", "#7fa0a0"]},       # pupils, the point of the pencil
	"order": ["bow", "bow_end", "upper_f", "lower_f", "hand_f", "thigh_f", "foot_f", "shin_f", "thigh_n", "foot_n", "shin_n", "trunk", "apron", "head", "upper_n", "weapon", "lower_n", "hand_n"],
	# The strings of the apron fly behind.
	"cloth": {
		"bow": {"on": "trunk", "at": [-7.0, -4.0], "long": 22.0, "pieces": 4, "weight": 1.2, "out": [-1.0, 0.3], "stiff": 0.06},
		"bow_end": {"on": "trunk", "at": [-7.0, -4.6], "long": 15.0, "pieces": 3, "weight": 1.0, "out": [-1.0, -0.1], "stiff": 0.10}},
	"groups": {
		"bow": {"on": "bow", "parts": [{"ramp": "apron", "ribbon": [1.4, 1.8, 2.0, 2.2, 1.4], "round": 2.0, "lift": 0.1}]},
		"bow_end": {"on": "bow_end", "parts": [{"ramp": "apron", "ribbon": [1.4, 1.8, 2.0, 1.2], "round": 1.8, "lift": -0.2}]},
		"upper": {"on": "upper", "parts": [{"ramp": "skin", "limb": [3.6, 3.0, 0.4], "round": 3.0}]},
		"lower": {"on": "lower", "parts": [{"ramp": "skin", "limb": [3.0, 2.7, 0.3], "round": 2.8}]},
		"hand": {"on": "hand", "parts": [
			{"ramp": "skin", "shape": [[-2.6, -2.8], [2.0, -3.2], [4.0, -0.6], [3.4, 2.4], [-2.4, 2.8]], "round": 2.4, "lift": 0.1},
			{"ramp": "pad", "round": 1.4, "shapes": [{"circle": [3.6, -2.4, 1.7]}, {"circle": [4.6, 0.6, 1.7]}, {"circle": [2.8, 3.0, 1.6]}]}]},
		"thigh": {"on": "thigh", "parts": [{"ramp": "skin", "limb": [6.2, 4.4, 1.2], "round": 4.4}]},
		"shin": {"on": "shin", "parts": [{"ramp": "skin", "limb": [4.0, 2.8, 0.4], "round": 3.2}]},
		"foot": {"on": "foot", "parts": [
			{"ramp": "skin", "round": 2.4, "lift": 0.05, "shape": [[-4.4, -2.4], [1.0, -3.6], [6.0, -2.0], [11.6, 0.2], [12.0, 2.9], [-4.0, 2.9], [-5.0, 0.6]]},
			{"ramp": "pad", "round": 1.4, "shapes": [{"circle": [12.2, 1.3, 1.9]}, {"circle": [8.4, 1.5, 1.6]}]}]},
		"trunk": {"on": "trunk", "parts": [{"ramp": "skin", "round": 6.4,
			"shape": [[-6.4, -14.6], [-1.0, -17.0], [5.4, -15.8], [8.4, -10.0], [9.4, -3.0], [8.4, 3.4], [2.0, 5.8], [-5.8, 4.8], [-9.0, 0.0], [-8.4, -8.0]]}]},
		"apron": {"on": "trunk", "parts": [
			{"ramp": "apron", "round": 5.6, "folds": [[[[0.6, -4.6], [6.4, -4.8]], 0.5, -0.5], [[[0.6, -4.6], [1.0, 0.0], [5.6, 0.0], [6.4, -4.8]], 0.45, -0.4]],
				"shape": [[-2.6, -14.0], [5.6, -14.4], [8.0, -9.0], [10.2, -3.0, -0.5, -0.2], [9.6, 5.6, -1.6, -0.6], [2.0, 7.4, -1.6, -0.6], [-5.4, 5.4, -1.4, -0.4], [-6.4, -2.0], [-4.4, -8.0]]},
			{"ramp": "belly", "round": 1.6, "seam": false, "shape": [[-3.0, -13.2], [-1.6, -13.4], [-3.8, -7.6], [-5.2, -7.2]]},
			{"ramp": "apron", "round": 1.8, "lift": -0.15, "shape": [[-9.0, -5.8], [-4.4, -6.6], [-4.2, -3.2], [-9.2, -2.4]]}]},
		"head": {"on": "head", "parts": [
			{"ramp": "skin", "round": 4.6, "lift": -0.12, "shapes": [{"circle": [10.2, -9.4, 6.0]}]},
			{"ramp": "gold", "round": 3.0, "shapes": [{"circle": [11.4, -9.6, 4.5]}]},
			{"stamp": [".ddd.", "deddd", "ddddd", "ddddd", ".ddd."], "at": [11.0, -11.6], "colours": {"d": "#1b2a2b", "e": "#ffffff"}},
			{"ramp": "skin", "round": 8.0, "lift": 0.04, "folds": [[[[-9.4, 3.6], [-2.0, 6.4], [7.0, 5.4], [15.0, 1.6]], 0.75, -0.95]],
				"shape": [[-14.0, -2.6], [-11.0, -8.6], [-4.0, -10.4], [4.6, -10.0], [11.4, -7.6], [16.0, -2.4], [17.0, 2.6], [13.0, 8.2], [4.0, 11.0], [-6.0, 10.4], [-13.0, 5.6]]},
			{"ramp": "belly", "round": 4.0, "seam": false, "lift": 0.05, "shape": [[16.4, 3.2], [13.0, 8.0], [4.0, 10.6], [-5.6, 9.8], [-10.6, 5.2], [-2.4, 7.8], [7.2, 6.8], [14.4, 3.4]]},
			{"ramp": "skin", "round": 5.4, "lift": 0.06, "shapes": [{"circle": [-1.6, -9.6, 7.6]}]},
			{"ramp": "gold", "round": 4.0, "shapes": [{"circle": [-0.4, -9.8, 5.8]}]},
			{"stamp": [".ddddd.", "ddddddd", "deedddd", "deedddd", "ddddddd", "ddddded", ".ddddd."], "at": [0.0, -12.8], "colours": {"d": "#1b2a2b", "e": "#ffffff"}},
			{"stamp": ["g.g", "...", ".g."], "at": [-9.6, -0.6], "colours": {"g": "#ffc24b"}},
			{"stamp": ["d.d"], "at": [12.6, -2.6], "colours": {"d": "#17463a"}}]},
		"weapon": {"on": "weapon", "parts": [
			{"ramp": "rose", "round": 2.0, "shape": [[-9.0, -2.6], [-7.4, -3.2], [-4.6, -3.2], [-4.6, 3.2], [-7.4, 3.2], [-9.0, 2.6]]},
			{"ramp": "belly", "round": 2.0, "shape": [[-4.8, -3.3], [-2.0, -3.3], [-2.0, 3.3], [-4.8, 3.3]]},
			{"ramp": "apron", "round": 3.2, "lift": 0.12, "folds": [[[[-1.0, 0.9], [33.0, 0.9]], 0.5, -0.4]], "shape": [[-2.0, -3.3], [33.4, -3.3], [32.0, 0.0], [33.4, 3.3], [-2.0, 3.3]]},
			{"ramp": "pad", "round": 2.4, "shape": [[32.8, -3.3], [40.6, -1.3], [40.6, 1.3], [32.8, 3.3], [34.4, 1.2], [32.4, 0.0], [34.4, -1.2]]},
			{"ramp": "ink", "round": 1.4, "seam": false, "shape": [[40.0, -1.5], [45.0, 0.0], [40.0, 1.5]]}]}}}
