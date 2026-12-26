class_name GameBout
extends RefCounted
## THE DUEL as numbers: both fighters, their moves, the rounds, the rival. The rules themselves are the kit `fight` and stay as they are.
## Here lengths are mm (he is 1,750 tall), speeds mm a step, times steps (60 a second). What the words of a move mean: chapter 32, section 2.

const PX: float = 0.0412               ## px of the picture for one mm: 1,750 mm are the 72 px that he is tall
const EDGE: float = 66.0               ## px from the end of ROOM to where nobody gets any further
const RIVAL: int = 2                   ## how good the other one is, 1 to 5: 1 loses to anybody, 3 wants guarding, 5 hardly forgives (kit/fight/fight_cpu.gd)

## All of it at once, how many times what stands below: health and damage of both, the clock, the width of the stage.
const TIMES: Dictionary = {"health": 1.0, "harm": 1.0, "clock": 1.0, "stage": 1.0}

## What is different from the rules of the kit (kit/fight/fight_rules.gd): any of its numbers may stand here.
const RULES: Dictionary = {"rounds_to_win": 2, "round_steps": 60 * 60, "start_gap": 2600, "push_radius": 300, "meter_max": 1000}

## frames: [startup, active, recovery]. adv: steps he may move sooner after it hit, and after it was guarded. box: [from, to] ahead and [low, high], mm.
## cmd: which buttons (BUTTONS), 2+ is down, "from": "air" in a jump. clip: its picture.
const MOVES: Dictionary = {
	"cut": {"name": "Cut", "gain": 70, "cmd": "LP", "clip": "sword_1", "frames": [5, 3, 20], "level": "mid", "damage": 48, "adv": [3, -5], "box": [0, 1690, 500, 1500], "cancel": ["heavy", "special", "super"]},
	"heavy": {"name": "Great cut", "gain": 130, "cmd": "RP", "clip": "sword_3", "frames": [17, 3, 30], "level": "mid", "weight": 3, "damage": 105, "adv": [0, -16], "box": [0, 1730, 200, 1700], "go": [[4, 17, 19]], "cancel": ["super"]},
	"low": {"name": "Low cut", "gain": 60, "cmd": "2+LP", "clip": "crouch_kick", "frames": [7, 3, 13], "level": "low", "damage": 40, "adv": [2, -2], "box": [0, 1670, 0, 500], "low": true, "cancel": ["special", "super"]},
	"rise": {"name": "Rising cut", "gain": 110, "cmd": "2+RP", "clip": "crouch_upper", "frames": [9, 5, 26], "level": "mid", "weight": 3, "damage": 95, "adv": [0, -12], "effect": "knockdown", "box": [0, 1030, 500, 2500], "low": true},
	"air_cut": {"name": "Air cut", "gain": 80, "cmd": "LP", "from": "air", "clip": "sword_air", "frames": [6, 8, 8], "level": "overhead", "damage": 60, "adv": [6, 2], "box": [-200, 1590, -300, 1100]},
	"air_heavy": {"name": "Falling cut", "gain": 120, "cmd": "RP", "from": "air", "clip": "sword_air", "frames": [9, 7, 10], "level": "overhead", "weight": 3, "damage": 95, "adv": [8, 4], "box": [0, 1590, -400, 1100]},
	"wave": {"name": "Wave", "cmd": "LK", "kind": "special", "cost": 150, "gain": 0, "clip": "sword_2", "frames": [18, 2, 36], "level": "mid", "weight": 2, "damage": 50, "adv": [0, -6], "box": [450, 900], "shot": {"speed": 60, "life": 44, "y": 800, "size": 160}},
	"wave_2": {"name": "Great wave", "cmd": "236+LP", "kind": "special", "cost": 150, "gain": 0, "clip": "sword_2", "frames": [15, 2, 34], "level": "mid", "weight": 2, "damage": 62, "adv": [1, -4], "box": [450, 900], "shot": {"speed": 84, "life": 40, "y": 800, "size": 160}},
	"throw": {"name": "Throw", "gain": 100, "cmd": "RK", "kind": "throw", "level": "throw", "clip": "throw", "frames": [5, 2, 24], "damage": 105, "box": [0, 640], "break": "RK", "window": 10, "hold": 60, "swap": true},
	"super": {"name": "Moonfall", "cmd": "236236+RP", "kind": "super", "clip": "super_pose", "frames": [10, 6, 44], "level": "mid", "weight": 4, "damage": 190, "adv": [0, -26], "effect": "knockdown", "box": [0, 1640, 0, 2300], "go": [[3, 14, 90]], "cost": 600, "gain": 0, "safe": [1, 10], "points": 0},
}
const COMBOS: Array[Dictionary] = [{"start": ["heavy"], "cost": 600, "then": ["super"]}, {"start": ["cut"], "then": ["heavy", "wave"]}, {"start": ["low"], "then": ["wave"]}]

## Two people. Everything that is not named is the same for both; "moves" changes single numbers of a move above.
const PEOPLE: Array[Dictionary] = [
	{"id": "hero", "name": "Hero", "hp": 640, "walk_f": 38, "walk_b": 28, "dash": 110, "backdash": 100, "jump_f": 48, "jump_b": 42, "moves": {}},
	{"id": "rival", "name": "Rival", "hp": 660, "walk_f": 33, "walk_b": 25, "dash": 96, "backdash": 88, "jump_f": 42, "jump_b": 38,
		"moves": {"cut": {"frames": [5, 3, 19], "damage": 50, "adv": [1, -5], "box": [0, 1780, 500, 1500]}, "heavy": {"frames": [19, 3, 32], "damage": 120, "box": [0, 1830, 200, 1700]}, "wave": {"shot": {"speed": 50, "life": 60, "y": 800, "size": 160}}, "low": {"box": [0, 1780, 0, 500]}, "rise": {"box": [0, 1100, 500, 2500]}, "air_cut": {"box": [-200, 1700, -300, 1100]}, "air_heavy": {"box": [0, 1700, -400, 1100]}, "super": {"damage": 145, "box": [0, 1730, 0, 2300]}}},
]
## A picture that the rules ask for -> the one that these two have.
const CLIPS: Dictionary = {"guard_idle": "idle", "walk_b": "walk_f", "crouch_kick": "low_cut", "crouch_upper": "sword_up", "super_pose": "sword_final", "hit_high": "hurt", "hit_mid": "hurt", "hit_low": "hurt",
	"hit_crouch": "hurt", "hit_air": "launched", "thrown": "launched"}
const RIVAL_LIGHT: Array[String] = ["3a1430", "8c2f4a", "e2604a", "ffb27a", "ffffff"]       # of his waves and his bar, dark to light

## Rows of the kit's strict test (FightCheck) that a small game does without.
const WITHOUT: Array[String] = ["lantern", "snuff", "command", "launch"]

## A button of the hero (kit/action/act_input.gd) -> a button of the rules. Jump is up. Down and wave with a full bar: the super.
const BUTTONS: Dictionary = {ActInput.LEFT: FightInput.LEFT, ActInput.RIGHT: FightInput.RIGHT, ActInput.UP: FightInput.UP, ActInput.DOWN: FightInput.DOWN, ActInput.JUMP: FightInput.UP,
	ActInput.ATTACK: FightInput.LP, ActInput.DASH: FightInput.RP, ActInput.SHOOT: FightInput.LK, ActInput.SPECIAL: FightInput.RK}


## His run and his jump stand in HERO in game/data.gd, in px like those of every hero of the studio: here they are turned into the measure of the rules.
static func rules() -> FightRules:
	var r := FightRules.classic_2d()
	for key: String in RULES:
		r.set(key, RULES[key])
	r.round_steps = roundi(r.round_steps * TIMES.clock)
	# the walls stand near the ends of ROOM, and both always fit into the picture: a camera shows nobody nearer to its edge than 12 % of it
	r.half_x = int((GameData.ROOM[0].length() * GameData.TILE * 0.5 - EDGE) / PX * TIMES.stage)
	r.max_gap = int(GameData.PICTURE.x * 0.75 / PX)
	var f := GameData.feel()
	var up := f.rise_steps * 0.95                      # a jump of a fighter is a little shorter than that of a runner
	r.gravity = maxi(roundi(2.0 * f.jump_height * 0.43 / PX / (up * up)), 2)
	r.jump_vy = roundi(sqrt(2.0 * r.gravity * f.jump_height * 0.43 / PX))
	r.hop_vy = roundi(r.jump_vy * 0.68)                # up only tapped: a small jump
	var cut: ActAttack = f.attacks.cut_3                # how much heavier than tested a blow feels, as everywhere in the studio
	var weight: float = cut.freeze / float(ActWeight.freeze(cut.felt())) if cut.freeze >= 0 else 1.0
	for i in r.pause_steps.size():
		r.pause_steps[i] = roundi(r.pause_steps[i] * weight)
	return r


static func fighter(who: int) -> FightData:
	var d: Dictionary = PEOPLE[who].duplicate(true)
	var own: Dictionary = d.moves
	d.merge({"kind": "classic_2d", "moves": MOVES.duplicate(true), "combos": COMBOS.duplicate(true)}, true)
	for id: String in own:
		d.moves[id].merge(own[id], true)
	d.hp = maxi(roundi(d.hp * TIMES.health), 100)
	for m: Dictionary in d.moves.values():
		m.damage = maxi(roundi(m.damage * TIMES.harm), 1)
	if who == 0:
		var f := GameData.feel()
		for one: Array in [["walk_f", f.run_speed / 5.75], ["walk_b", f.run_speed / 5.75], ["dash", f.dash_speed / 10.0], ["backdash", f.dash_speed / 10.0], ["jump_f", f.run_speed / 5.75], ["jump_b", f.run_speed / 5.75]]:
			d[one[0]] = maxi(roundi(d[one[0]] * one[1]), 6)
	return FightData.from_dict(d)


static func sim(number: int = 1) -> FightSim:
	return FightSim.new(rules(), fighter(0), fighter(1), number)


## The buttons held in a step, as the rules want them.
static func bits(held: int, meter: int) -> int:
	var out := 0
	for one: int in BUTTONS:
		if held & one:
			out |= BUTTONS[one]
	if held & ActInput.DOWN and held & ActInput.SHOOT and meter >= int(MOVES.super.cost):
		out = out & ~FightInput.LK | FightInput.AUX2
	return out
