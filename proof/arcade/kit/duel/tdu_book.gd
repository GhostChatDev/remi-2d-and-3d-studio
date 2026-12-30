class_name TduBook
extends RefCounted
## THE DUEL as numbers: the blows everybody has, the rounds, the bar that decides. WHO fights and WHERE says the book of a game, a script with only constants:
##   TduBook.open(preload("res://game/people.gd"))        before anything else of this kit, in _init() of the game
## The rules are the kit `fight`; what makes it a duel (repel, sway, stagger, finish) is tdu_fight.gd.
##
## THE BOOK OF A GAME
## TITLE, LINE (under it), WON (all bosses beaten), SAVE (user://...json), ART (folder with a painted figure for each `art`, and its face.webp), LESSON {left, right, stage} of LEARN.
## ORDER: who can be chosen. BOSSES: [{who, stage, level 1..5}], the way through the game. ARCADE: the scene LEAVE goes to, only where there is one.
## PEOPLE: who -> {name, title, art, tall (as in figure.txt), hp, walk_f, walk_b, dash, backdash, jump_f, jump_b (mm a step), reach (1 is a sword), voice (1 usual, lower is deeper),
##   colour, matter: ink water coin flame bait (tdu_fx.gd MATTER; what his blows, shots, light and finishing move are made of), hand: true if he strikes without a weapon,
##   head: [its middle over its joint, how thick with hair and hat] in body heights, for the K.O.; face: [ahead, up, how high, step] for tools/faces.gd
##   talk: [before a duel, after a won one, [lines of his ending]], clips: blow -> clip of the figure,
##   skills: three on the skill button (LK alone, 6+LK towards, 2+LK down) and the great one (AUX2) on a full meter; fx: shot ring pillar ice cross river quake pillars}
## STAGES: which -> {name, path of a painted place, x: its middle in px, half: mm to each side, hour, song, boards: [middle, half its width, height] in mm, planks over their heads:
##   one jumps up through them, stands on them, drops through}
## SEEN: who -> {blow: mm it counts, where the drawn weapon goes farther or less far than `reach` says}. tools/reach.gd measures it.
## RULES, POSTURE, MATTER: only the words that shall be different from here.
## Lengths are mm (whoever is `tall` 1.0 has 1,750), speeds mm a step, times steps (60 a second). What the words of a move mean: chapter 32, section 2.

const PX: float = 0.150                ## px of the painted world for one mm
const REMI: float = 262.0              ## px whoever is `tall` 1.0 has

const _RULES: Dictionary = {"rounds_to_win": 2, "round_steps": 60 * 80, "start_gap": 3000, "push_radius": 560, "ko_steps": 130, "intro_steps": 100, "stun_decay_after": 5,
	"pause_steps": [0, 4, 6, 9, 13], "half_x": 6200, "max_gap": 5600, "gravity": 8, "jump_vy": 150, "hop_vy": 100, "low_health_damage": 100, "meter_max": 1000}

## The bar that decides. The words: tdu_fight.gd. meter_hit, meter_repel, meter_sway: what a blow that lands, a repel and a dodge give for the skills (1000 is full).
const _POSTURE: Dictionary = {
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

## THE FINISHING MOVES, one for each matter. A person takes that of its matter, or the word `end` in its entry names another, or is a whole one of its own like these.
## The rules only hold both for `hold` steps of the move; all below is what one sees. The clips of ink are those of every person (kit/paint/poses/hero.txt), water moves with a hand,
## coin, flame and bait have a long pole: their clips stand in the poses.txt of such a figure.
## way: [step, mm from the other one, minus is before him, mm high] of whoever does it. blows: [clip, step it begins, step it lands]. his: [step, mm along, mm high, what he looks like] of the other one, turns: [step, 1 or -1]:
## open (he sways), hurt, up (thrown), ice (he can not move), down. The last way says where the rules leave the winner. What flies and shines at a step stands in tdu_ends.gd.
const ENDS: Dictionary = {
	"ink": {"name": "The last line", "turns": [[78, -1]], "way": [[0, -1500, 0], [14, -1750, 0], [24, -950, 0], [38, -950, 0], [46, -1000, 0], [54, -900, 0], [66, 0, 1500], [78, 1350, 0], [84, 1350, 0], [92, -1900, 0]],
		"blows": [["reed_1", 0, 24], ["reed_2", 30, 44], ["wing_mill", 54, 66], ["lunge", 79, 90]], "his": [[0, 0, 0, "open"], [24, 60, 0, "hurt"], [44, 120, 0, "hurt"], [58, 60, 0, "open"], [90, 0, 0, "hurt"], [100, 0, 0, "down"]]},
	"water": {"name": "The last winter", "way": [[0, -1500, 0], [16, -1900, 0], [58, -1900, 0], [82, -1900, 0], [88, 1700, 0]],
		"blows": [["great_round", 0, 30], ["wind_dash", 58, 87]], "his": [[0, 0, 0, "open"], [30, 0, 0, "ice"], [100, 0, 0, "hurt"], [106, 0, 0, "down"]]},
	"coin": {"name": "Paid in full", "way": [[0, -1500, 0], [14, -1500, 0], [40, -1400, 0], [58, -1400, 0], [66, -1300, 0], [76, -1250, 1200], [84, -1250, 1200], [90, -1250, 0]],
		"blows": [["sweep", 0, 26], ["tock", 34, 52], ["crash", 58, 88]], "his": [[0, 0, 0, "open"], [26, 0, 0, "up"], [40, 60, 900, "up"], [52, 80, 900, "up"], [64, 160, 1500, "up"], [84, 100, 1250, "up"], [90, 0, 0, "down"]]},
	"flame": {"name": "The last lamp", "turns": [[45, -1], [57, 1], [69, -1]], "way": [[0, -1500, 0], [18, -1700, 0], [44, -1700, 0], [46, 1500, 0], [56, 1500, 0], [58, -1500, 0], [68, -1500, 0], [70, 1500, 0], [96, 1500, 0], [98, 1500, 0]],
		"blows": [["turn", 0, 30], ["left", 44, 54], ["right", 56, 66], ["over", 70, 92]], "his": [[0, 0, 0, "open"], [30, 0, 0, "open"], [54, -90, 0, "hurt"], [66, 90, 0, "hurt"], [92, 0, 0, "hurt"], [102, 0, 0, "down"]]},
	"bait": {"name": "The great catch", "way": [[0, -1500, 0], [16, -2300, 0], [92, -2300, 0]],
		"blows": [["over", 0, 26], ["left", 34, 48], ["crash", 66, 92]], "his": [[0, 0, 0, "open"], [26, 0, 0, "open"], [46, -120, 0, "hurt"], [58, -250, 1300, "up"], [88, -250, 1450, "up"], [94, -60, 0, "down"]]}}

const JUMP_TWO: int = 142              ## mm a step up for the second jump, in the air
const LIES: int = 480                    ## mm that must be left to the end of a board for whoever falls onto it on his back
const SINKS: int = 13                  ## steps that down is held on a board until he drops through it
const RED: Color = Color("#ff3b30")
const COMBOS: Array[Dictionary] = [{"start": ["cut"], "then": ["cut_2"]}]

static var book: Script
static var TITLE: String
static var LINE: String
static var WON: String
static var SAVE: String
static var ART: String
static var ARCADE: String
static var LESSON: Dictionary
static var ORDER: Array
static var BOSSES: Array
static var PEOPLE: Dictionary
static var STAGES: Dictionary
static var SEEN: Dictionary
static var RULES: Dictionary = _RULES
static var POSTURE: Dictionary = _POSTURE

static var _all: Dictionary = {}


static func open(a_book: Script) -> void:
	book = a_book
	var has := book.get_script_constant_map()
	TITLE = has.get("TITLE", "")
	LINE = has.get("LINE", "")
	WON = has.get("WON", "YOU BEAT THEM ALL")
	SAVE = has.get("SAVE", "user://duel.json")
	ART = has.get("ART", "res://art/")
	ARCADE = has.get("ARCADE", "")
	PEOPLE = has.PEOPLE
	STAGES = has.STAGES
	ORDER = has.get("ORDER", PEOPLE.keys())
	BOSSES = has.get("BOSSES", [])
	LESSON = has.get("LESSON", {"left": ORDER[0], "right": ORDER[-1], "stage": STAGES.keys()[0]})
	SEEN = has.get("SEEN", {})
	RULES = _RULES.merged(has.get("RULES", {}), true)
	POSTURE = _POSTURE.merged(has.get("POSTURE", {}), true)
	TduFx.MATTER = TduFx.MATTERS.merged(has.get("MATTER", {}), true)
	TduSave.path = SAVE
	_all.clear()


## For the tools: book=res://... among the words, else the book of a game that stands alone. Tells whether there is one.
static func open_by_words() -> bool:
	var path := "res://game/people.gd"
	for word in OS.get_cmdline_user_args():
		if word.begins_with("book="):
			path = word.trim_prefix("book=")
	if not ResourceLoader.exists(path):
		print("which game? book=res://games/tide_duel/scripts/tide_book.gd for example")
		return false
	open(load(path))
	return true


## The finishing move of somebody.
static func end_of(who: String) -> Dictionary:
	var one: Dictionary = PEOPLE[who]
	var is_: Variant = one.get("end", one.matter)
	return is_ if is_ is Dictionary else ENDS[is_]


## What is painted and heard for it: a word of ENDS, or "" for one of a game's own.
static func end_word(who: String) -> String:
	var is_: Variant = PEOPLE[who].get("end", PEOPLE[who].matter)
	return is_ if is_ is String else ""


static func face(who: String) -> Texture2D:
	return load(ART + "%s/face.webp" % PEOPLE[who].art)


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
