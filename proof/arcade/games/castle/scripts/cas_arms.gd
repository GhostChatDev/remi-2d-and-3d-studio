class_name CasArms
extends RefCounted
## The arms of the house as data: six weapons that differ in reach, speed and weight, and the things to throw.
## Steps are sixtieths of a second. Boxes are seen from the feet, facing right, in px. `power` is the damage of the first blow,
## `weight` how all blows of the arm feel (ActWeight); a blow that feels different names its own as its last value.

const ALL: Dictionary = {
	"blade": {"title": "Warden's Blade", "line": "Honest reach, honest weight. The second cut opens when the first one hits.", "power": 4, "weight": "mid", "colour": "bfe0ff", "arc": "cut",
		"chain": [["cut_1", 5, 4, 13, Rect2i(2, -36, 42, 26), 1.0, 1.6], ["cut_2", 5, 4, 16, Rect2i(0, -36, 44, 26), 1.25, 2.4]],
		"air": ["cut_air", 4, 6, 10, Rect2i(-2, -34, 42, 36), 1.0, 1.4], "low": ["cut_low", 5, 4, 12, Rect2i(2, -20, 40, 16), 0.8, 1.2]},
	"knife": {"title": "Paring Knife", "line": "Hardly longer than a hand, but it never rests. Good for bleeding things dry.", "power": 2, "weight": "light", "colour": "fff0d0", "arc": "stab",
		"chain": [["stab_1", 3, 3, 6, Rect2i(4, -33, 26, 14), 1.0, 0.5], ["stab_2", 3, 3, 6, Rect2i(4, -33, 26, 16), 1.0, 0.5], ["stab_1", 4, 3, 10, Rect2i(4, -33, 32, 14), 1.8, 1.8, "mid"]],
		"air": ["stab_air", 3, 4, 7, Rect2i(0, -30, 28, 22), 1.0, 0.6], "low": ["stab_low", 3, 3, 8, Rect2i(2, -19, 28, 12), 1.0, 0.6]},
	"lance": {"title": "Long Snuffer", "line": "A brass cap on seven feet of ash. Puts out candles, and other things, from far away.", "power": 5, "weight": "mid", "colour": "ffe2a0", "arc": "stab",
		"chain": [["lance_1", 9, 4, 17, Rect2i(6, -34, 64, 11), 1.0, 2.6]],
		"air": ["lance_air", 7, 6, 12, Rect2i(4, -26, 60, 16), 1.0, 1.8], "low": ["lance_low", 8, 4, 14, Rect2i(4, -21, 62, 11), 0.8, 1.8]},
	"maul": {"title": "Cellar Maul", "line": "Made to open casks. It asks for patience and pays for it. Shields do not matter to it.", "power": 11, "weight": "finisher", "colour": "ffd0b0", "arc": "cut", "guard": true, "shake": 0.35,
		"chain": [["maul_1", 14, 5, 24, Rect2i(-4, -48, 48, 48), 1.0, 3.4]],
		"air": ["maul_air", 10, 7, 16, Rect2i(-4, -40, 44, 46), 0.9, 2.6], "low": ["maul_low", 12, 5, 20, Rect2i(2, -26, 42, 26), 0.9, 2.6]},
	"rope": {"title": "Bell Rope", "line": "Nine yards of hemp with a clapper at the end. Nothing in the house reaches further.", "power": 4, "weight": "mid", "colour": "f0d8a8", "arc": "rope",
		"chain": [["rope_1", 9, 6, 13, Rect2i(8, -34, 78, 14), 1.0, 1.2]],
		"air": ["rope_air", 8, 6, 11, Rect2i(6, -32, 74, 18), 1.0, 1.0], "low": ["rope_low", 8, 6, 12, Rect2i(6, -18, 74, 12), 0.9, 1.0]},
	"chime": {"title": "Thirteenth Chime", "line": "Cast from the hour that does not exist. Long, light, and three blows deep.", "power": 7, "weight": "heavy", "colour": "a0ffe8", "arc": "cut",
		"chain": [["chime_1", 5, 5, 12, Rect2i(0, -42, 54, 36), 1.0, 1.4], ["chime_2", 5, 5, 13, Rect2i(0, -40, 56, 32), 1.0, 1.4], ["chime_3", 8, 6, 22, Rect2i(-6, -54, 60, 54), 1.8, 3.6, "finisher"]],
		"air": ["chime_air", 4, 7, 11, Rect2i(-4, -42, 54, 46), 1.0, 1.4], "low": ["chime_low", 5, 5, 13, Rect2i(2, -22, 54, 18), 0.9, 1.2]},
}
## Things thrown. cost: drops of wax in the house. rest: steps until the next one in the turning house.
const THROWN: Dictionary = {
	"taper": {"title": "Taper Knives", "line": "Straight and quick.", "cost": 1, "rest": 90, "power": 4, "colour": "fff4d0"},
	"oil": {"title": "Lamp Oil", "line": "Breaks into a burning puddle that stays.", "cost": 3, "rest": 260, "power": 3, "colour": "ff9a3a"},
	"halo": {"title": "Saint's Plate", "line": "Goes out, and comes back to your hand. It cuts both ways.", "cost": 2, "rest": 200, "power": 4, "colour": "ffd860"},
	"moths": {"title": "Jar of Moths", "line": "Three moths that look for the nearest foe by themselves.", "cost": 4, "rest": 300, "power": 3, "colour": "c8b0ff"},
	"bell": {"title": "Frost Bell", "line": "One cold note. Everything near you stands still.", "cost": 5, "rest": 420, "power": 2, "colour": "a0e8ff"},
	"guard": {"title": "Candle Guard", "line": "Turns a blow away in its first moments and leaves the foe open.", "cost": 0, "rest": 40, "power": 0, "colour": "ffffff"},
	"thorn": {"title": "Wax Thorns", "line": "A row of spikes that runs along the floor, away from you.", "cost": 2, "rest": 220, "power": 5, "colour": "f4e0b0"},
}
const DROP: Dictionary = {"name": "drop", "clip": "drop", "startup": 3, "active": 40, "recovery": 6, "box": Rect2i(-8, -8, 16, 12), "weight": "mid", "damage": 3, "slam": 4.5, "bounce": 4.6, "knock": 0.0}
const SLAM: Dictionary = {"name": "slam", "clip": "drop", "startup": 8, "active": 60, "recovery": 12, "box": Rect2i(-10, -18, 20, 22), "weight": "heavy", "damage": 5, "slam": 7.5, "launch": 3.0, "knock": 1.5, "land_box": Rect2i(-32, -14, 64, 16), "shake": 0.4}
const THROW: Dictionary = {"name": "throw", "clip": "throw_item", "startup": 7, "active": 2, "recovery": 9, "box": Rect2i(), "weight": "light", "damage": 0, "breaks": false}
const RUN_PACE: float = 0.75          # the turning house swings faster


## Puts all arms into a feel. `pace` below 1 makes every swing shorter.
static func teach(feel: ActFeel, pace: float = 1.0) -> void:
	feel.attacks = {}
	for id: String in ALL:
		var w: Dictionary = ALL[id]
		for i in w.chain.size():
			feel.add([_blow(w, "%s_%d" % [id, i + 1], w.chain[i], pace, i + 1 < w.chain.size())])
		feel.add([_blow(w, id + "_air", w.air, pace, false), _blow(w, id + "_low", w.low, pace, false)])
	feel.add([DROP, SLAM, THROW])


static func _blow(w: Dictionary, id: String, b: Array, pace: float, more: bool) -> Dictionary:
	var s := maxi(roundi(b[1] * pace), 2)
	var a: int = b[2]
	var r := maxi(roundi(b[3] * pace), 4)
	var free := s + a + r * 2 / 3
	var d := {"name": id, "clip": b[0], "startup": s, "active": a, "recovery": r, "box": b[4], "damage": maxi(roundi(w.power * b[5]), 1), "knock": b[6], "stun": 14, "weight": b[7] if b.size() > 7 else w.weight,
		"pierces_guard": w.get("guard", false), "shake": w.get("shake", 0.0), "cancel": {"dash": free, "slide": free}, "cancel_hit": {"dash": s + a, "jump": s + a}}
	if more:
		d.cancel["next"] = free
		d.cancel_hit["next"] = s + a + 1
	return d


## What a hero does with this weapon in the hand.
static func hold(feel: ActFeel, id: String, down: String) -> void:
	feel.chain = []
	for i in ALL[id].chain.size():
		feel.chain.append("%s_%d" % [id, i + 1])
	feel.air_chain = [id + "_air"]
	feel.specials = {"crouch": id + "_low", "air_down": down}


static func of_attack(attack_name: String) -> String:
	var id := attack_name.get_slice("_", 0)
	return id if ALL.has(id) else ""


## Whole steps from the button to the end, for the words in the menu.
static func speed(id: String) -> int:
	var b: Array = ALL[id].chain[0]
	return b[1] + b[2] + b[3]


static func reach(id: String) -> int:
	return (ALL[id].chain[0][4] as Rect2i).end.x


static func colour(id: String) -> Color:
	return Color("#" + ((ALL[id] if ALL.has(id) else THROWN[id]).colour as String))
