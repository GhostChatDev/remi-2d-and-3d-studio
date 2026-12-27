extends RefCounted
## THE LOOK OF THE HERO: Nettle, long silver hair with a green bow, an open violet coat over a pale dress. Made to be changed: colours, proportions, parts.
## See it at once, no screen needed (each step three times as big, below it the black shape):
##   godot --headless -s kit/draw/tools/draw.gd -- body=res://game/hero_body.gd look=shots/look.png clips=idle,run,sword_1
## Bake it for the game, about a minute, then import:
##   godot --headless -s kit/draw/tools/draw.gd -- body=res://game/hero_body.gd out=res://art/hero
##   godot --headless --import
## Points are px on their bone, [x, y], the body looks right, y goes down. All words: kit/draw/drw_body.gd. All moves: kit/draw/drw_moves.gd.

const BODY: Dictionary = {
	"line": "#1e1236",                  # round everything: dark, but never black
	"head_still": {"at": 4, "till": 30, "step": 45, "px": [0.16, 0.97], "lies": [-48, 66]},      # the same face in every picture, px for px; only a real fall turns the head
	"bones": {
		"thigh": 19.0, "shin": 18.5,       # longer legs: bigger steps, a slimmer hero. Every move fits by itself
		"upper": 10.5, "lower": 10.5,      # the two parts of an arm
		"neck": [0.4, -16.5], "shoulder_n": [-1.4, -13.2], "shoulder_f": [2.4, -13.4],      # how long the trunk is (the second number of neck), and how broad
		"head": 9.2, "head_size": 1.1,        # 1.3 is a child or a toy, 0.9 a tall grown-up
		"reach": 45.0},                    # of the blade, from the fist: give the boxes in game/data.gd the same
	# Five colours each, dark to light: line, shadow, body, light, edge. Shadows go towards blue or violet, never only darker.
	"ramps": {
		"coat": ["#26104a", "#52308c", "#8450c0", "#b684e2", "#ecc8ff"],       # the coat: the colour one remembers from afar
		"sash": ["#2c4a4a", "#5f9a7c", "#a6d69a", "#e2f6c0", "#ffffff"],       # scarf, bow, buckle and hilt
		"hair": ["#4a3a6e", "#8d7cb8", "#c4b6e4", "#eee6fc", "#ffffff"],       # hair
		"skin": ["#b4685c", "#dc9678", "#f6c2a0", "#ffdfc2", "#fff0e0"],       # face and hands; its darkest tone is soft, or the cheek looks cut
		"shirt": ["#3c3a5c", "#7c7aa4", "#bcbed4", "#ececf0", "#ffffff"],       # the dress and the cuffs
		"legs": ["#17122c", "#2c2448", "#463a66", "#6a5a8c", "#a08cc0"],       # stockings
		"boot": ["#1a0e2a", "#382050", "#5c3a78", "#8a629e", "#c49ad0"],       # boots, grip of the blade
		"steel": ["#1d2a5e", "#3f6fb8", "#86c4ec", "#dcf6ff", "#ffffff"]},       # the blade; the colours of its light: FEEL in game/data.gd
	"order": ["sash_end", "sash", "mane", "under", "hair_b", "upper_f", "lower_f", "hand_f", "thigh_f", "foot_f", "shin_f", "trunk",      # back to front
		"thigh_n", "foot_n", "shin_n", "skirt", "tails", "coat", "collar", "head", "eyes", "weapon", "upper_n", "lower_n", "hand_n"],
	# What flies behind by itself: where it hangs, how long, in how many pieces.
	"cloth": {
		"sash": {"on": "trunk", "at": [-3.4, -15.2], "long": 28.0, "pieces": 4, "weight": 1.2, "out": [-1.0, 0.35], "stiff": 0.08},
		"sash_end": {"on": "trunk", "at": [-2.8, -15.8], "long": 19.0, "pieces": 3, "weight": 1.0, "out": [-1.0, 0.0], "stiff": 0.1},
		"tails": {"on": "trunk", "at": [-3.0, -1.6], "long": 28.0, "pieces": 2, "weight": 8.0, "out": [0.4, 1.0], "stiff": 0.5},
		"under": {"on": "trunk", "at": [1.8, -1.0], "long": 25.0, "pieces": 2, "weight": 8.0, "out": [0.8, 1.0], "stiff": 0.5},
		"mane": {"on": "head", "at": [-6.6, 3.0], "long": 34.0, "pieces": 4, "weight": 1.3, "out": [-0.55, 1.0], "stiff": 0.16}},
	"groups": {
		# the scarf
		"sash": {"on": "sash", "parts": [{"ramp": "sash", "ribbon": [1.8, 2.4, 2.8, 2.8, 1.4], "round": 2.4, "lift": 0.04, "folds": [[0.6, -0.3]]}]},
		"sash_end": {"on": "sash_end", "parts": [{"ramp": "sash", "ribbon": [1.6, 2.0, 2.2, 1.2], "round": 2.2, "lift": -0.35}]},
		# long hair that flies
		"mane": {"on": "mane", "parts": [{"ramp": "hair", "ribbon": [4.6, 5.4, 5.4, 4.0, 1.0], "round": 3.4, "lift": -0.1, "folds": [[0.35, -0.45], [-0.3, -0.4]]}]},
		# the skirt of the coat, or the cape
		"tails": {"on": "tails", "parts": [{"ramp": "coat", "ribbon": [3.2, 5.4, 6.8], "round": 5.0, "folds": [[0.3, -0.45], [-0.45, -0.3]]}]},
		# the far side of the coat
		"under": {"on": "under", "parts": [{"ramp": "coat", "ribbon": [2.8, 4.4, 5.2], "round": 4.4, "folds": [[0.3, -0.3]], "lift": -0.42}]},
		"upper": {"on": "upper", "parts": [{"ramp": "coat", "limb": [3.1, 2.7, 0.3], "round": 2.6}]},
		"lower": {"on": "lower", "parts": [
			{"ramp": "coat", "limb": [2.7, 3.5, 0.0], "round": 2.6},
			{"ramp": "shirt", "round": 1.8, "shape": [[7.2, -3.6], [9.6, -3.5], [9.6, 3.5], [7.2, 3.6]]}]},
		"hand": {"on": "hand", "parts": [{"ramp": "skin", "round": 2.0, "shape": [[-2.2, -1.8], [2.0, -1.8], [2.6, -0.4], [2.2, 1.4], [-2.0, 1.8]], "lift": 0.25}]},
		"thigh": {"on": "thigh", "parts": [{"ramp": "legs", "limb": [3.7049999999999996, 3.1, 0.5], "round": 3.2}]},
		"foot": {"on": "foot", "parts": [{"ramp": "boot", "round": 2.6, "shape": [[-3.2, -3.0], [1.6, -3.2], [4.6, -1.4], [7.4, 0.0], [8.0, 2.9], [-3.0, 2.9], [-3.6, 0.4]], "lift": 0.08}]},
		"shin": {"on": "shin", "parts": [
			{"ramp": "legs", "round": 2.8, "shape": [[-2.0, -3.0], [3.0, -3.4], [9.0, -2.9], [9.0, 2.4], [2.6, 2.9], [-2.0, 3.0]]},
			{"ramp": "boot", "round": 2.6, "shape": [[7.4, -3.1], [1, 1, -2.6], [1, 1, 2.6], [7.4, 2.8]]},
			{"ramp": "shirt", "round": 1.8, "shape": [[6.0, -4.0], [8.8, -4.1], [8.8, 3.8], [6.0, 3.7]], "lift": 0.1}]},
		"trunk": {"on": "trunk", "parts": [
			{"ramp": "skin", "round": 2.4, "shape": [[-2.0, -22.5], [3.6, -22.5], [3.8, -14], [-2.0, -14]], "lift": -0.12},
			{"ramp": "shirt", "round": 4.4, "shape": [[-3.6, -15.0], [3.4, -15.4], [5.0, -11.0], [3.6, -5.4], [4.4, 0], [4.6, 3.4], [0.6, 4.2], [-3.8, 3.0], [-3.4, -5]]},
			{"ramp": "sash", "round": 1.4, "shape": [[-3.6, -4.2], [4.0, -4.6], [4.4, -2.4], [-3.6, -2.0]]}]},
		"skirt": {"on": "trunk", "parts": [
			{"ramp": "shirt", "round": 4.4, "shape": [[-3.8, -3.4], [4.2, -3.8], [6.2, 1.6], [9.6, 10.6, -0.4, 0], [6.0, 12.2, -0.5, 0], [2.0, 11.2, -0.5, 0], [-2.0, 12.4, -0.6, 0], [-6.8, 10.8, -0.6, 0], [-5.2, 2.0]], "folds": [[[[-1.0, 0], [-2.2, 11]], 0.6, -0.55], [[[2.8, 0], [4.8, 11]], 0.6, -0.55]]},
			{"ramp": "sash", "round": 1.4, "shape": [[-4.0, -4.8], [4.4, -5.2], [4.8, -2.6], [-4.0, -2.2]]}]},
		# open in front: one part behind, one narrow part before
		"coat": {"on": "trunk", "parts": [
			{"ramp": "coat", "round": 4.6, "shape": [[-4.8, -14.2], [-1.0, -16.2], [1.8, -15.6], [2.4, -10.6], [0.6, -5.4], [1.6, 1.4], [-1.2, 2.6], [-5.4, 1.6], [-3.8, -5.4], [-5.0, -9.6]], "folds": [[[[-1.0, -11], [-1.8, -3]], 0.6, -0.4]]},
			{"ramp": "coat", "round": 2.0, "shape": [[4.0, -15.0], [5.9, -12.2], [4.8, -5.4], [6.2, 1.6], [4.4, 1.8], [3.2, -5.2], [4.2, -10.6]], "lift": 0.15}]},
		"collar": {"on": "trunk", "parts": [{"ramp": "sash", "round": 2.8, "shape": [[-5.0, -18.0], [-2.4, -19.2], [1.0, -17.4], [4.8, -18.4], [6.2, -16.0], [4.6, -13.4], [0.6, -12.4], [-4.0, -13.2], [-5.8, -15.4]], "lift": 0.06, "folds": [[[[-3.8, -15.8], [1.0, -14.4], [5.2, -15.6]], 0.5, -0.4]]}]},
		# hair behind the head
		"hair_b": {"on": "head", "parts": [{"ramp": "hair", "round": 3.8, "shape": [[3, -9.6], [-6, -10], [-10, -5], [-10.6, 2], [-9.4, 9], [-4.6, 10], [-1, 8], [1, 2]], "lift": -0.32}]},
		# face, ear, then the hair strand by strand: each a part of its own, so that a dark line lies between them
		"head": {"on": "head", "parts": [
			{"ramp": "skin", "round": 3.0, "shape": [[-4.6, -4.4], [7.4, -4.6], [8.0, 0.4], [7.9, 3.4], [7.0, 5.6], [5.4, 6.9], [2.0, 7.0], [-0.6, 6.2], [-3.0, 4.4], [-4.4, 2.0]], "lift": 0.5, "folds": [[[[-2, -2.0], [7.6, -2.2]], 0.9, -0.34]]},
			{"ramp": "skin", "round": 1.6, "shape": [[-4.4, 0.0], [-2.2, -0.4], [-1.9, 2.4], [-3.4, 3.4], [-4.6, 2.0]], "lift": 0.1},
			{"ramp": "hair", "round": 2.4, "shape": [[4.8, -9.8], [9.0, -7.0], [10.4, -2.0], [10.0, 3.8], [8.8, 7.4], [8.0, 3.0], [7.4, -1.8], [5.0, -5.4]], "lift": 0.08},
			{"ramp": "hair", "round": 3.4, "shape": [[-1.6, -11.0], [-7.4, -9.8], [-10.4, -5.0], [-10.0, 1.0], [-8.8, 6.0], [-6.0, 5.0], [-3.6, 1.0], [-3.0, -5]], "lift": -0.02, "folds": [[[[-6.0, -8.0], [-7.4, 3.0]], 0.4, -0.5]]},
			{"ramp": "hair", "round": 2.0, "shape": [[-3.6, -6.4], [-5.4, -1.0], [-5.4, 5.0], [-4.6, 11.6], [-2.8, 10.0], [-2.0, 4.0], [-2.0, 0.0], [-1.0, -5.4]], "lift": 0.06},
			{"ramp": "hair", "round": 2.8, "shape": [[1.0, -11.2], [6.2, -9.4], [8.4, -4.6], [7.4, -0.8], [6.0, -1.6], [5.2, -0.4], [3.6, -1.8], [2.4, -5]], "lift": 0.08},
			{"ramp": "hair", "round": 3.2, "shape": [[3.4, -11.0], [0.6, -11.8], [-3.8, -11.4], [-6.0, -8.0], [-4.0, -4.0], [-2.6, -0.4], [-1.0, -1.8], [0.6, -0.2], [2.0, -1.8], [3.2, -0.8], [3.4, -5.0], [2.6, -8.0]], "lift": 0.04},
			{"ramp": "hair", "round": 1.2, "shape": [[-0.6, -11.2], [0.4, -14.6], [3.4, -15.4], [1.6, -13.6], [1.2, -11.2]]},
			{"ramp": "hair", "flat": 0.95, "seam": false, "need": 0.4, "shape": [[-6.6, -6.6], [-3.8, -8.0], [-0.4, -7.4], [3.0, -8.0], [6.4, -6.4], [3.2, -6.6], [-0.2, -5.8], [-3.8, -6.6]]},
			{"ramp": "sash", "round": 1.4, "shape": [[-6.6, -8.6], [-9.4, -11.4], [-10.2, -7.6], [-7.2, -6.8]], "lift": 0.1},
			{"ramp": "sash", "round": 1.4, "shape": [[-6.4, -8.0], [-3.8, -11.0], [-3.0, -7.4], [-5.8, -6.4]], "lift": 0.1}]},
		# painted over the hair, or the fringe swallows them. Letters are single px: L lash, w white, D I i the eye from dark to light, h its spark, n nose, m mouth, b blush
		"eyes": {"on": "head", "parts": [
			{"stamp": ["LLLL", "LwDD", ".wIh", ".iii"], "at": [-0.6, 0.0], "colours": {"L": "#1c1028", "w": "#ffffff", "D": "#1c4a34", "I": "#3aa060", "i": "#9cf08c", "h": "#ffffff"}},
			{"stamp": ["LLL", "wDL", "wIh", ".i."], "at": [4.9, 0.0], "colours": {"L": "#1c1028", "w": "#ffffff", "D": "#1c4a34", "I": "#3aa060", "i": "#9cf08c", "h": "#ffffff"}},
			{"stamp": ["n"], "at": [4.4, 4.0], "colours": {"n": "#e0906e"}},
			{"stamp": ["mm"], "at": [3.2, 5.9], "colours": {"m": "#a8453f"}},
			{"stamp": ["bb"], "at": [-0.8, 3.9], "colours": {"b": "#f8a090"}}]},
		"weapon": {"on": "weapon", "parts": [
			{"ramp": "boot", "round": 1.8, "shape": [[-6.5, -1.4], [3, -1.4], [3, 1.4], [-6.5, 1.4]]},
			{"ramp": "sash", "round": 1.8, "shapes": [{"circle": [-7.6, 0, 1.9]}]},
			{"ramp": "steel", "round": 2.6, "shape": [[3, -1.7], [16, -2.0], [31, -3.2], [38, -4.2], [45, 1.2], [30, 2.2], [14, 1.6], [3, 1.7]], "lift": 0.2},
			{"ramp": "sash", "round": 1.8, "shape": [[1.6, -3.8], [3.6, -3.8], [3.6, 3.8], [1.6, 3.8]]}]}}}
