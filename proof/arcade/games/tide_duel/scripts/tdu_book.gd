class_name TduBook
extends RefCounted
## THE DUEL as numbers: five painted people, their blows, their skills, the rounds. The rules are the kit `fight`; what makes it a duel (repel, sway, stagger, finish) is tdu_fight.gd.
## Lengths are mm (Remi is 1,750 tall), speeds mm a step, times steps (60 a second). What the words of a move mean: chapter 32, section 2.

const PX: float = 0.150                ## px of the painted world for one mm
const REMI: float = 262.0              ## px he is tall; the others by the `tall` of their figure

const RULES: Dictionary = {"rounds_to_win": 2, "round_steps": 60 * 80, "start_gap": 3000, "push_radius": 560, "ko_steps": 190, "intro_steps": 100, "stun_decay_after": 5,
	"pause_steps": [0, 4, 6, 9, 13], "half_x": 6200, "max_gap": 5600, "gravity": 8, "jump_vy": 150, "hop_vy": 100, "low_health_damage": 100, "meter_max": 1000}

## The bar that decides. The words: tdu_fight.gd. meter_hit, meter_repel, meter_sway: what a blow that lands, a repel and a dodge give for the skills (1000 is full).
const POSTURE: Dictionary = {
	"most": 1000, "guard": 100, "hit": 42, "repel": 150, "repel_cost": 25, "rest": 50, "back": 3, "hasty": 18,
	"cross": 1500, "repel_stop": [0, 8, 9, 10, 12], "repel_free": 8, "back_light": 14, "back_heavy": 28,
	"sway_steps": 24, "sway_free": 9, "sway_safe": 17, "sway_near": 350, "swayed": 90, "edge": 60, "edge_steps": 45,
	"stagger": 90, "last": 170, "break_stop": 14, "finish_near": 2100, "sore": 4, "answer": 30, "shrug": 70, "meter_repel": 90, "meter_sway": 120}

## Blows that everybody has. frames: [startup, active, recovery]; clip is the blow of the painted figure and stands in PEOPLE. red: no guard stops it, only a sway or a jump.
const MOVES: Dictionary = {
	"cut": {"name": "First cut", "cmd": "LP", "frames": [6, 2, 14], "level": "high", "damage": 26, "posture": 70, "adv": [4, -3], "push": [130, 110], "go": [[1, 6, 44]], "next": [{"cmd": "LP", "to": "cut_2", "at": 9, "window": [1, 20]}], "cancel": ["special", "super"]},
	"cut_2": {"name": "Second cut", "kind": "string", "frames": [6, 2, 15], "level": "high", "damage": 28, "posture": 80, "adv": [4, -3], "push": [130, 110], "go": [[1, 6, 50]], "next": [{"cmd": "LP", "to": "cut_3", "at": 10, "window": [1, 21]}], "cancel": ["special", "super"]},
	"cut_3": {"name": "Last cut", "kind": "string", "frames": [9, 3, 24], "level": "mid", "weight": 3, "damage": 52, "posture": 160, "adv": [-2, -10], "push": [900, 600], "go": [[1, 9, 46]], "cancel": ["special", "super"]},
	"heavy": {"name": "Great cut", "cmd": "RP", "frames": [18, 3, 28], "level": "overhead", "weight": 3, "damage": 95, "posture": 220, "adv": [0, -14], "push": [800, 560], "go": [[4, 18, 24]]},
	"thrust": {"name": "Red thrust", "cmd": "6+RP", "frames": [26, 4, 32], "level": "mid", "weight": 3, "damage": 115, "posture": 260, "adv": [0, -18], "push": [900, 700], "go": [[20, 27, 80]], "red": true},
	"low": {"name": "Low cut", "cmd": "2+LP", "frames": [12, 3, 20], "level": "low", "weight": 2, "damage": 44, "posture": 110, "adv": [2, -8]},
	"rise": {"name": "Rising cut", "cmd": "2+RP", "frames": [9, 5, 26], "level": "mid", "weight": 3, "damage": 84, "posture": 150, "adv": [0, -12], "effect": "launch", "vy": 112, "cancel": ["special", "super"]},
	"air_cut": {"name": "Air cut", "cmd": "LP", "from": "air", "frames": [6, 8, 8], "level": "overhead", "damage": 50, "posture": 100, "adv": [6, 2]},
	"air_heavy": {"name": "Falling cut", "cmd": "RP", "from": "air", "frames": [9, 7, 10], "level": "overhead", "weight": 3, "damage": 85, "posture": 180, "adv": [8, 4]},
	"throw": {"name": "Throw", "cmd": "RK", "kind": "throw", "level": "throw", "frames": [8, 2, 28], "damage": 90, "posture": 150, "break": "RK", "window": 10, "hold": 44},
	# the end of whoever staggers: no button of its own, tdu_fight.gd begins it
	"finish": {"name": "The last stroke", "kind": "throw", "level": "throw", "frames": [5, 2, 24], "damage": 380, "hold": 132},
}
const BOXES: Dictionary = {            ## [low, high] of a blow in mm; from here to its reach. The reach of each person: PEOPLE
	"cut": [700, 1500], "cut_2": [700, 1500], "cut_3": [500, 1500], "heavy": [150, 1900], "thrust": [500, 1400], "low": [0, 480], "rise": [400, 2600], "air_cut": [-500, 1200], "air_heavy": [-700, 1300]}

## How far a blow counts (mm) where that is not the reach above: as far as the drawn weapon is seen to go, measured with tools/reach.gd. Whoever is touched by it is hit.
const SEEN: Dictionary = {
	"remi": {"cut": 1910, "cut_2": 1640, "cut_3": 2100, "heavy": 2160, "thrust": 2230, "low": 2170, "rise": 1600, "air_cut": 1760, "air_heavy": 2300},
	"nerin": {"cut_2": 1820, "cut_3": 2080, "heavy": 1810, "thrust": 2040, "low": 1500, "rise": 1430, "air_heavy": 1670},
	"toll_keeper": {"heavy": 2110, "thrust": 3040, "low": 2610, "air_cut": 1800, "air_heavy": 2100},
	"warden": {"cut": 2000, "heavy": 2320, "thrust": 3350, "low": 2860, "rise": 2180, "air_cut": 2180, "air_heavy": 2310},
	"fisher": {"cut": 1990, "cut_2": 2130, "heavy": 2810, "thrust": 3550, "low": 3020, "rise": 2060, "air_cut": 2110, "air_heavy": 2450},
}

## THE FINISHING MOVES, one for each of the five. The rules only hold both for `hold` steps of the move; all below is what one sees.
## way: [step, mm from the other one, minus is before him, mm high] of whoever does it. blows: [clip, step it begins, step it lands]. his: [step, mm along, mm high, what he looks like] of the other one, turns: [step, 1 or -1]:
## open (he sways), hurt, up (thrown), ice (he can not move), down. The last way says where the rules leave the winner. What flies and shines at a step stands in tdu_ends.gd.
const ENDS: Dictionary = {
	"remi": {"name": "The last line", "turns": [[78, -1]], "way": [[0, -1500, 0], [14, -1750, 0], [24, -950, 0], [38, -950, 0], [46, -1000, 0], [54, -900, 0], [66, 0, 1500], [78, 1350, 0], [84, 1350, 0], [92, -1900, 0]],
		"blows": [["reed_1", 0, 24], ["reed_2", 30, 44], ["wing_mill", 54, 66], ["lunge", 79, 90]], "his": [[0, 0, 0, "open"], [24, 60, 0, "hurt"], [44, 120, 0, "hurt"], [58, 60, 0, "open"], [90, 0, 0, "hurt"], [100, 0, 0, "down"]]},
	"nerin": {"name": "The last winter", "way": [[0, -1500, 0], [16, -1900, 0], [58, -1900, 0], [82, -1900, 0], [88, 1700, 0]],
		"blows": [["great_round", 0, 30], ["wind_dash", 58, 87]], "his": [[0, 0, 0, "open"], [30, 0, 0, "ice"], [100, 0, 0, "hurt"], [106, 0, 0, "down"]]},
	"toll_keeper": {"name": "Paid in full", "way": [[0, -1500, 0], [14, -1500, 0], [40, -1400, 0], [58, -1400, 0], [66, -1300, 0], [76, -1250, 1200], [84, -1250, 1200], [90, -1250, 0]],
		"blows": [["sweep", 0, 26], ["tock", 34, 52], ["crash", 58, 88]], "his": [[0, 0, 0, "open"], [26, 0, 0, "up"], [40, 60, 900, "up"], [52, 80, 900, "up"], [64, 160, 1500, "up"], [84, 100, 1250, "up"], [90, 0, 0, "down"]]},
	"warden": {"name": "The last lamp", "turns": [[45, -1], [57, 1], [69, -1]], "way": [[0, -1500, 0], [18, -1700, 0], [44, -1700, 0], [46, 1500, 0], [56, 1500, 0], [58, -1500, 0], [68, -1500, 0], [70, 1500, 0], [96, 1500, 0], [98, 1500, 0]],
		"blows": [["turn", 0, 30], ["left", 44, 54], ["right", 56, 66], ["over", 70, 92]], "his": [[0, 0, 0, "open"], [30, 0, 0, "open"], [54, -90, 0, "hurt"], [66, 90, 0, "hurt"], [92, 0, 0, "hurt"], [102, 0, 0, "down"]]},
	"fisher": {"name": "The great catch", "way": [[0, -1500, 0], [16, -2300, 0], [92, -2300, 0]],
		"blows": [["over", 0, 26], ["left", 34, 48], ["crash", 66, 92]], "his": [[0, 0, 0, "open"], [26, 0, 0, "open"], [46, -120, 0, "hurt"], [58, -250, 1300, "up"], [88, -250, 1450, "up"], [94, -60, 0, "down"]]}}

## Everybody: clips of the blows, how far they reach (mm), what is his own. skills: three on the skill button (alone, towards, down), and the great one on a full meter.
## talk: what he says before a duel, after one that he won, and how it ends when he has beaten all bosses.
## fx: what tdu_fx.gd paints for it: matter, and "shot", "wave", "burst", "pillar".
const PEOPLE: Dictionary = {
	"remi": {"name": "Remi", "title": "the frog with the pencil", "talk": ["One line is enough.", "Good. Now I can draw you.", ["Three lights drift home over the water.", "Remi sharpens the pencil and draws them all,", "before anybody can ask him to."]], "art": "remi", "tall": 1.0, "hp": 950, "walk_f": 40, "walk_b": 32, "dash": 122, "backdash": 108, "jump_f": 52, "jump_b": 46, "reach": 1.0,
		"matter": "ink", "colour": "f4902e", "voice": 1.25,
		"clips": {"cut": "reed_1", "cut_2": "reed_2", "cut_3": "reed_3", "heavy": "ferry", "thrust": "lunge", "low": "undertow", "rise": "rise", "air_cut": "wing_1", "air_heavy": "wing_3", "throw": "reed_2", "finish": "lunge"},
		"skills": {
			"remi_line": {"name": "Ink line", "cmd": "LK", "kind": "special", "clip": "reed_2", "frames": [14, 2, 24], "level": "mid", "weight": 2, "damage": 62, "posture": 130, "adv": [2, -4], "cost": 200, "gain": 0, "box": [500, 700], "shot": {"speed": 74, "life": 80, "y": 800, "size": 340}, "push": [500, 420], "fx": "shot"},
			"remi_round": {"name": "Compass", "cmd": "6+LK", "kind": "special", "clip": "twister", "frames": [13, 6, 22], "level": "mid", "weight": 3, "damage": 104, "posture": 220, "adv": [0, -9], "cost": 300, "gain": 0, "box": [0, 1500, 200, 1700], "effect": "knockdown", "go": [[4, 17, 96]], "armor": [4, 13, 1], "fx": "ring"},
			"remi_pond": {"name": "Pond leap", "cmd": "2+LK", "kind": "special", "clip": "fount", "frames": [7, 8, 30], "level": "mid", "weight": 3, "damage": 98, "posture": 190, "adv": [0, -22], "cost": 250, "gain": 0, "box": [0, 1150, 200, 2700], "effect": "launch", "vy": 122, "rise": [7, 40, 900], "safe": [1, 7], "fx": "pillar"},
			"remi_great": {"name": "Crossed out", "cmd": "AUX2", "kind": "super", "clip": "cross", "frames": [16, 5, 46], "level": "mid", "weight": 4, "damage": 290, "posture": 420, "adv": [0, -26], "cost": 1000, "gain": 0, "box": [0, 2500, 0, 2100], "effect": "knockdown", "go": [[6, 18, 130]], "safe": [1, 14], "fx": "cross"}}},
	"nerin": {"name": "Nerin", "title": "water and ice", "talk": ["Mind the ice.", "The river says thank you.", ["The river has its lights again.", "Nerin lets the last ice melt between her fingers,", "and for once the water stands still to look."]], "art": "nerin", "tall": 1.36, "hp": 900, "walk_f": 38, "walk_b": 34, "dash": 116, "backdash": 116, "jump_f": 50, "jump_b": 48, "reach": 1.04,
		"matter": "water", "colour": "38c6cf", "voice": 1.1, "hand": true,
		"clips": {"cut": "tip", "cut_2": "swing", "cut_3": "eraser_end", "heavy": "great_swing", "thrust": "dart", "low": "bell", "rise": "upstroke", "air_cut": "air_stroke_1", "air_heavy": "over_stroke", "throw": "shield", "finish": "wind_dash"},
		"skills": {
			"nerin_wave": {"name": "Tide", "cmd": "LK", "kind": "special", "clip": "ink_wave", "frames": [15, 2, 24], "level": "low", "weight": 2, "damage": 58, "posture": 150, "adv": [3, -3], "cost": 200, "gain": 0, "box": [500, 700], "shot": {"speed": 60, "life": 100, "y": 420, "size": 460}, "push": [620, 500], "fx": "shot"},
			"nerin_lance": {"name": "Ice lance", "cmd": "6+LK", "kind": "special", "clip": "dart", "frames": [15, 4, 24], "level": "mid", "weight": 3, "damage": 108, "posture": 230, "adv": [0, -10], "cost": 300, "gain": 0, "box": [0, 1900, 600, 1500], "effect": "crumple", "go": [[8, 16, 110]], "fx": "ice"},
			"nerin_fount": {"name": "Spring", "cmd": "2+LK", "kind": "special", "clip": "fountain", "frames": [10, 8, 28], "level": "mid", "weight": 3, "damage": 92, "posture": 180, "adv": [0, -20], "cost": 250, "gain": 0, "box": [0, 1500, 0, 2800], "effect": "launch", "vy": 118, "safe": [1, 6], "fx": "pillar"},
			"nerin_great": {"name": "Frozen river", "cmd": "AUX2", "kind": "super", "clip": "great_round", "frames": [18, 6, 44], "level": "mid", "weight": 4, "damage": 280, "posture": 420, "adv": [0, -26], "cost": 1000, "gain": 0, "box": [0, 3600, 0, 1700], "effect": "knockdown", "safe": [1, 14], "fx": "river"}}},
	"toll_keeper": {"name": "Toll Keeper", "title": "he still wants his coin", "talk": ["Coins first. Then you.", "Paid in full. You may pass.", ["Nobody pays at the bridge tonight.", "The Toll Keeper lays one coin on the rail, for himself,", "and walks over to see the other side."]], "art": "toll_keeper", "tall": 1.22, "boss": true, "hp": 1080, "walk_f": 30, "walk_b": 24, "dash": 92, "backdash": 84, "jump_f": 40, "jump_b": 36, "reach": 1.16,
		"matter": "coin", "colour": "d9583c", "voice": 0.75,
		"clips": {"cut": "right", "cut_2": "left", "cut_3": "butt", "heavy": "over", "thrust": "thrust", "low": "sweep", "rise": "tock", "air_cut": "right", "air_heavy": "over", "throw": "grab", "finish": "turn"},
		"skills": {
			"toll_coins": {"name": "Your change", "cmd": "LK", "kind": "special", "clip": "butt", "frames": [18, 2, 26], "level": "high", "weight": 2, "damage": 60, "posture": 140, "adv": [2, -4], "cost": 200, "gain": 0, "box": [500, 700], "shot": {"speed": 88, "life": 70, "y": 1200, "size": 260}, "push": [480, 400], "fx": "shot"},
			"toll_turn": {"name": "Turnstile", "cmd": "6+LK", "kind": "special", "clip": "turn", "frames": [20, 6, 26], "level": "mid", "weight": 3, "damage": 116, "posture": 240, "adv": [0, -10], "cost": 300, "gain": 0, "box": [0, 1900, 200, 1700], "effect": "knockdown", "go": [[6, 24, 74]], "armor": [6, 20, 1], "fx": "ring"},
			"toll_bar": {"name": "Barrier", "cmd": "2+LK", "kind": "special", "clip": "tick", "frames": [12, 6, 28], "level": "mid", "weight": 3, "damage": 96, "posture": 200, "adv": [0, -18], "cost": 250, "gain": 0, "box": [0, 1600, 200, 2600], "effect": "launch", "vy": 114, "fx": "pillar"},
			"toll_great": {"name": "The bridge falls", "cmd": "AUX2", "kind": "super", "clip": "crash", "frames": [24, 5, 50], "level": "overhead", "weight": 4, "damage": 300, "posture": 450, "adv": [0, -26], "cost": 1000, "gain": 0, "box": [0, 3000, 0, 2200], "effect": "knockdown", "go": [[10, 24, 60]], "safe": [1, 12], "fx": "quake"}}},
	"warden": {"name": "Lamp Warden", "title": "his lantern drinks light", "talk": ["You are too bright.", "That will do. Good night.", ["The street is dark, and nobody minds.", "The Lamp Warden opens his lantern a little,", "and gives every window one light back."]], "art": "warden", "tall": 1.34, "boss": true, "hp": 1120, "walk_f": 32, "walk_b": 26, "dash": 98, "backdash": 92, "jump_f": 42, "jump_b": 38, "reach": 1.2,
		"matter": "flame", "colour": "8e9bff", "voice": 0.7,
		"clips": {"cut": "tick", "cut_2": "tock", "cut_3": "right", "heavy": "over", "thrust": "thrust", "low": "sweep", "rise": "left", "air_cut": "left", "air_heavy": "over", "throw": "grab", "finish": "turn"},
		"skills": {
			"warden_wisp": {"name": "Stolen light", "cmd": "LK", "kind": "special", "clip": "left", "frames": [17, 2, 26], "level": "mid", "weight": 2, "damage": 66, "posture": 140, "adv": [2, -4], "cost": 200, "gain": 0, "box": [500, 700], "shot": {"speed": 46, "life": 150, "y": 1000, "size": 380}, "push": [500, 420], "fx": "shot"},
			"warden_lamp": {"name": "Lamp swing", "cmd": "6+LK", "kind": "special", "clip": "turn", "frames": [19, 6, 26], "level": "high", "weight": 3, "damage": 118, "posture": 250, "adv": [0, -10], "cost": 300, "gain": 0, "box": [0, 2000, 500, 1800], "effect": "knockdown", "go": [[6, 23, 66]], "fx": "ring"},
			"warden_out": {"name": "Lights out", "cmd": "2+LK", "kind": "special", "clip": "crash", "frames": [16, 6, 30], "level": "low", "weight": 3, "damage": 98, "posture": 210, "adv": [0, -18], "cost": 250, "gain": 0, "box": [0, 2300, 0, 900], "effect": "launch", "vy": 112, "fx": "quake"},
			"warden_great": {"name": "No more evening", "cmd": "AUX2", "kind": "super", "clip": "over", "frames": [24, 6, 48], "level": "mid", "weight": 4, "damage": 300, "posture": 450, "adv": [0, -26], "cost": 1000, "gain": 0, "box": [0, 3400, 0, 2600], "effect": "knockdown", "safe": [1, 14], "fx": "pillars"}}},
	"fisher": {"name": "Light Fisher", "title": "three cold lights on a rod", "talk": ["Something bites.", "A good catch. Back you go.", ["The line hangs still, and nothing bites.", "The Light Fisher puts the three lights in the water,", "and watches which way they swim."]], "art": "fisher", "tall": 1.42, "boss": true, "hp": 1160, "walk_f": 34, "walk_b": 30, "dash": 104, "backdash": 100, "jump_f": 44, "jump_b": 42, "reach": 1.24,
		"matter": "bait", "colour": "6fb6e6", "voice": 0.62,
		"clips": {"cut": "left", "cut_2": "tick", "cut_3": "tock", "heavy": "crash", "thrust": "thrust", "low": "sweep", "rise": "right", "air_cut": "right", "air_heavy": "over", "throw": "grab", "finish": "turn"},
		"skills": {
			"fisher_cast": {"name": "Cast", "cmd": "LK", "kind": "special", "clip": "over", "frames": [18, 2, 26], "level": "high", "weight": 2, "damage": 64, "posture": 150, "adv": [2, -4], "cost": 200, "gain": 0, "box": [500, 700], "shot": {"speed": 104, "life": 60, "y": 1150, "size": 280}, "push": [120, 100], "fx": "shot"},
			"fisher_net": {"name": "Undertow", "cmd": "6+LK", "kind": "special", "clip": "sweep", "frames": [20, 6, 26], "level": "low", "weight": 3, "damage": 112, "posture": 230, "adv": [0, -12], "cost": 300, "gain": 0, "box": [0, 2300, 0, 700], "effect": "knockdown", "go": [[8, 24, 62]], "fx": "ring"},
			"fisher_pull": {"name": "Pulled up", "cmd": "2+LK", "kind": "special", "clip": "right", "frames": [12, 7, 28], "level": "mid", "weight": 3, "damage": 100, "posture": 200, "adv": [0, -18], "cost": 250, "gain": 0, "box": [0, 1700, 100, 2900], "effect": "launch", "vy": 124, "fx": "pillar"},
			"fisher_great": {"name": "Three lights", "cmd": "AUX2", "kind": "super", "clip": "turn", "frames": [24, 6, 48], "level": "mid", "weight": 4, "damage": 310, "posture": 450, "adv": [0, -26], "cost": 1000, "gain": 0, "box": [0, 4200, 0, 2300], "effect": "knockdown", "safe": [1, 14], "fx": "pillars"}}},
}
const ORDER: Array[String] = ["remi", "nerin", "toll_keeper", "warden", "fisher"]
const BOSSES: Array[Dictionary] = [            ## the way through the game: who, where, how good (1 to 5)
	{"who": "toll_keeper", "stage": "toll", "level": 2}, {"who": "warden", "stage": "street", "level": 3}, {"who": "fisher", "stage": "roof", "level": 4}]
## x: the middle of the stage in px of its place; half: mm to each side; boards: [middle, half its width, height] in mm, planks over their heads: one jumps up through them, stands on them, drops through.
const STAGES: Dictionary = {
	"toll": {"name": "The toll house", "path": "res://games/tide_duel/stages/ferry_road/toll_house", "x": 4060.0, "half": 6200, "boards": [[-3000, 1150, 1900], [3000, 1150, 1900], [0, 1150, 3700]]},
	"roof": {"name": "The paper roof", "path": "res://games/tide_duel/stages/paper_tower/tower_roof", "x": 2500.0, "half": 6200, "boards": [[-2500, 1300, 1900], [2500, 1300, 1900]]},
	"street": {"name": "The lamp street", "path": "res://kit/world/places/village", "x": 2630.0, "half": 4300, "hour": 20.6, "boards": [[0, 1500, 1900]]},
}
const JUMP_TWO: int = 142              ## mm a step up for the second jump, in the air
const LIES: int = 480                    ## mm that must be left to the end of a board for whoever falls onto it on his back
const SINKS: int = 13                  ## steps that down is held on a board until he drops through it
const RED: Color = Color("#ff3b30")
const COMBOS: Array[Dictionary] = [{"start": ["cut"], "then": ["cut_2"]}]

static var _all: Dictionary = {}


## The entry of a move by its id, of anybody.
static func entry(id: String) -> Dictionary:
	if _all.is_empty():
		_all = MOVES.duplicate(true)
		for one: Dictionary in PEOPLE.values():
			_all.merge(one.skills)
	return _all.get(id, {})


static func rules() -> FightRules:
	var r := FightRules.classic_2d()
	for key: String in RULES:
		r.set(key, PackedInt32Array(RULES[key]) if key == "pause_steps" else RULES[key])
	return r


## slow: steps more to wind up, so that a beginner sees his blows come. TduMind.LEVELS says how many.
static func fighter(id: String, slow: int = 0) -> FightData:
	var one: Dictionary = PEOPLE[id]
	var moves: Dictionary = MOVES.duplicate(true)
	for name: String in BOXES:
		var far: int = {"thrust": 1750, "heavy": 1650, "air_cut": 1450, "air_heavy": 1450, "rise": 1300}.get(name, 1600)
		moves[name]["box"] = [-200 if name.begins_with("air") else 0, SEEN.get(id, {}).get(name, roundi(far * float(one.reach))), BOXES[name][0], BOXES[name][1]]
	moves.throw["box"] = [0, 900]
	moves.finish["box"] = [0, 640]
	moves.merge(one.skills.duplicate(true))
	for name: String in moves:
		var m: Dictionary = moves[name]
		m["clip"] = m.get("clip", one.clips.get(name, "reed_1"))
		if slow > 0 and m.get("kind", "") != "throw" and m.get("from", "") != "air":
			var part := slow if m.frames[0] < 10 else slow / 2
			m.frames[0] += part
			for go: Array in m.get("go", []):
				go[0] += part
				go[1] += part
			for way: Dictionary in m.get("next", []):
				way.at += part
				way.window[1] += part
		if m.get("kind", "") in ["", "string"]:
			m["armor"] = [1, m.frames[0], 0]          # tdu_fight.gd says when
		for own: String in ["red", "posture", "fx"]:
			m.erase(own)
	var d := {"id": id, "kind": "classic_2d", "moves": moves, "combos": COMBOS.duplicate(true)}
	for key: String in ["name", "hp", "walk_f", "walk_b", "dash", "backdash", "jump_f", "jump_b"]:
		d[key] = one[key]
	return FightData.from_dict(d)


static func sim(a: String, b: String, level: int = 2, number: int = 1, stage: String = "") -> TduFight:
	var how: Dictionary = TduMind.LEVELS[clampi(level, 1, 5)]
	var r := rules()
	r.half_x = STAGES.get(stage, {}).get("half", r.half_x)
	var f := TduFight.new(r, fighter(a), fighter(b, how.slow), number)
	f.window = PackedInt32Array([how.window, 3])
	f.boards = STAGES.get(stage, {}).get("boards", [])
	for one in f.fighters:
		one.meter = 250                        # one skill at once, so that everybody sees one early
	return f
