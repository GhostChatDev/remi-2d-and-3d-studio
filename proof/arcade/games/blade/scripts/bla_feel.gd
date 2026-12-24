class_name BlaFeel
extends RefCounted
## The courier's numbers: the "blade" preset of the kit made faster, and her own blows. Lengths px, speeds px a step, times steps.
## Three blows are won from the wardens and stay locked until then: "anvil", "gale", "rush".

const SKILLS: Array[String] = ["anvil", "gale", "rush"]
const MAX_HP: int = 20
const LAMP_HP: int = 2              # health more for each hidden lamp
const POWER: int = 34               # steps to hold the attack button for the great slash
const RUSH_REST: int = 34           # steps until the next rush
const BLOWS: Array[Dictionary] = [
	{"name": "slash_1", "clip": "sword_1", "startup": 2, "active": 4, "recovery": 12, "box": Rect2i(-4, -30, 42, 28), "weight": "mid", "damage": 2, "lunge": 1.0, "cuts_shots": true, "breaks": false, "stun": 20,
		"cancel": {"next": 8, "dash": 8, "jump": 8, "rush": 8}, "cancel_hit": {"next": 6, "dash": 4, "jump": 4, "rise": 5, "rush": 5}},
	{"name": "slash_2", "clip": "sword_2", "startup": 2, "active": 4, "recovery": 13, "box": Rect2i(-6, -28, 46, 24), "weight": "mid", "damage": 2, "lunge": 1.2, "cuts_shots": true, "breaks": false, "stun": 22,
		"cancel": {"next": 8, "dash": 9, "jump": 9, "rush": 9}, "cancel_hit": {"next": 6, "dash": 4, "jump": 4, "rise": 5, "rush": 5}},
	{"name": "slash_3", "clip": "sword_3", "startup": 5, "active": 5, "recovery": 18, "box": Rect2i(-12, -44, 58, 46), "weight": "heavy", "damage": 5, "knock": 3.2, "launch": 2.4, "lunge": 1.8, "cuts_shots": true, "breaks": false,
		"cancel": {"dash": 18, "rush": 18}, "cancel_hit": {"dash": 9, "jump": 10, "rush": 9}},
	{"name": "rise", "clip": "sword_up", "startup": 3, "active": 7, "recovery": 14, "box": Rect2i(-6, -52, 36, 52), "weight": "mid", "damage": 3, "knock": 0.35, "launch": 5.4, "stun": 34, "cuts_shots": true, "breaks": false,
		"cancel": {"dash": 18}, "cancel_hit": {"jump": 5, "dash": 7, "rush": 7}},
	{"name": "air_slash", "clip": "sword_air", "startup": 2, "active": 5, "recovery": 9, "box": Rect2i(-14, -38, 52, 46), "weight": "mid", "damage": 2, "knock": 0.7, "launch": 2.7, "stun": 28, "hang": true, "cuts_shots": true, "breaks": false,
		"cancel": {"next": 9, "dash": 7, "jump": 9, "rush": 7}, "cancel_hit": {"next": 7, "dash": 4, "jump": 5, "rush": 5, "gale": 5, "anvil": 5}},
	{"name": "dash_cut", "clip": "sword_2", "startup": 2, "active": 7, "recovery": 12, "box": Rect2i(-8, -26, 54, 22), "weight": "mid", "damage": 3, "knock": 2.0, "launch": 2.0, "lunge": 3.5, "cuts_shots": true, "breaks": false, "stun": 24,
		"cancel": {"jump": 7, "dash": 15}, "cancel_hit": {"jump": 4, "dash": 8, "next": 8, "rise": 7, "rush": 7}},
	{"name": "great", "clip": "sword_3", "startup": 4, "active": 6, "recovery": 17, "box": Rect2i(-26, -52, 86, 56), "weight": "finisher", "damage": 8, "knock": 3.4, "launch": 3.6, "lunge": 1.0, "cuts_shots": true, "breaks": false, "shake": 0.25,
		"cancel": {"dash": 16}, "cancel_hit": {"dash": 10, "jump": 11}},
	{"name": "anvil", "clip": "sword_air", "startup": 7, "active": 70, "recovery": 12, "box": Rect2i(-12, -20, 24, 26), "weight": "finisher", "damage": 6, "slam": 8.0, "launch": 3.4, "knock": 1.4, "land_box": Rect2i(-40, -18, 80, 20), "shake": 0.35, "cuts_shots": true, "breaks": true},
	{"name": "gale", "clip": "sword_up", "startup": 2, "active": 15, "recovery": 6, "box": Rect2i(-24, -46, 48, 50), "weight": "mid", "damage": 2, "hits": 3, "knock": 0.2, "launch": 4.4, "stun": 30, "hop": 5.4, "freeze": 2, "cuts_shots": true, "breaks": false,
		"cancel": {"dash": 14, "next": 16}, "cancel_hit": {"dash": 9, "next": 14, "anvil": 12}},
	{"name": "rush", "clip": "dash", "startup": 3, "active": 16, "recovery": 8, "box": Rect2i(-20, -28, 50, 26), "weight": "heavy", "damage": 5, "knock": 0.6, "launch": 2.6, "stun": 30, "cuts_shots": true, "breaks": false,
		"cancel": {"next": 20, "jump": 20, "dash": 20}, "cancel_hit": {"next": 17, "jump": 15, "dash": 17}},
]


static func make(skills: Array = [], lamps: int = 0) -> ActFeel:
	var f := ActFeel.preset("blade")
	f.title = "courier"
	f.max_hp = MAX_HP + lamps * LAMP_HP
	f.run_speed = 2.15
	f.run_steps = 3
	f.dash_speed = 4.0
	f.dash_steps = 20
	f.air_dash_steps = 15
	f.dash_hold = true
	f.kick_speed = 2.6
	f.hurt_steps = 16
	f.safe_steps = 80
	f.attacks = {}
	f.add(BLOWS)
	f.chain = ["slash_1", "slash_2", "slash_3"]
	f.air_chain = ["air_slash", "air_slash", "air_slash"]
	f.specials = {"up": "rise", "dash": "dash_cut", "air_up": "gale", "air_down": "anvil"}
	f.gun = {"speed": 6.0, "every": 9, "max": 3, "damage": 1, "auto": false, "size": 6, "clip": "dart", "charge": 40,
		"charged": {"damage": 4, "weight": "heavy", "size": 12, "pierce": true, "speed": 6.5, "freeze": 4, "clip": "lance"}}
	for skill in SKILLS:
		if not skill in skills:
			f.lock(skill)
	return f
