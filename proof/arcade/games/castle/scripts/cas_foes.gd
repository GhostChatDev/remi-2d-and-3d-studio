class_name CasFoes
extends RefCounted
## Everyone who lives in the house, as data for ActFoe and ActBoss. Names, health and habits; the numbers grow with `level`.

const LETTERS: Dictionary = {"b": "footman", "r": "archer", "f": "flitter", "h": "hound", "k": "wickling", "g": "maid", "p": "plate", "m": "crawler", "o": "biter", "y": "sitter", "e": "cook", "x": "butler"}
const ALL: Dictionary = {
	"footman": {"title": "Footman", "exp": 6, "brain": "walk", "size": Vector2i(14, 36), "hp": 13, "damage": 5, "speed": 0.55, "sight": 50, "rest": 44, "colour": Color("#e2d8bc"),
		"pattern": {"type": "strike", "warn": 26, "active": 6, "lunge": 1.3, "recover": 34, "box": Rect2i(-4, -36, 44, 30)}},
	"archer": {"title": "Gamekeeper", "exp": 8, "brain": "stand", "size": Vector2i(14, 36), "hp": 11, "damage": 4, "sight": 170, "sight_y": 60, "rest": 84, "colour": Color("#3f7a5a"),
		"pattern": {"type": "aimed", "warn": 36, "shots": 1, "recover": 34, "shot": {"weight": "heavy", "speed": 3.1, "clip": "bolt", "size": 5}}},
	"flitter": {"title": "Flitter", "exp": 4, "brain": "hover", "size": Vector2i(16, 14), "hp": 5, "damage": 4, "flies": true, "speed": 0.7, "sight": 120, "sight_y": 120, "rest": 64, "colour": Color("#9a62a6"),
		"pattern": {"type": "swoop", "warn": 24, "speed": 2.8, "steps": 38, "recover": 30}},
	"hound": {"title": "Cellar Hound", "exp": 9, "brain": "walk", "size": Vector2i(28, 22), "hp": 14, "damage": 6, "speed": 0.8, "sight": 130, "sight_y": 30, "rest": 50, "weight": 0.7, "colour": Color("#7a464a"),
		"pattern": {"type": "charge", "warn": 30, "speed": 3.3, "steps": 48, "recover": 34, "dizzy": 60}},
	"wickling": {"title": "Wickling", "exp": 5, "brain": "hop", "size": Vector2i(14, 20), "hp": 8, "damage": 4, "sight": 100, "sight_y": 60, "rest": 54, "colour": Color("#ff8a2a"),
		"pattern": {"type": "leap", "warn": 22, "steps": 34, "recover": 30}},
	"maid": {"title": "Grey Maid", "exp": 12, "brain": "hover", "size": Vector2i(14, 36), "hp": 16, "damage": 5, "flies": true, "touch": false, "speed": 0.5, "sight": 150, "sight_y": 90, "rest": 80, "colour": Color("#6a90b8"),
		"pattern": {"type": "lob", "warn": 32, "count": 2, "spread": 34.0, "steps": 46, "recover": 32, "shot": {"weight": "heavy", "clip": "dish", "size": 7}}},
	"plate": {"title": "Empty Plate", "exp": 16, "brain": "walk", "size": Vector2i(18, 40), "hp": 30, "damage": 8, "speed": 0.4, "sight": 44, "guard": true, "turn": 26, "rest": 50, "weight": 0.4, "poise": 6, "colour": Color("#8fa0b8"),
		"pattern": {"type": "strike", "warn": 30, "active": 7, "lunge": 1.4, "recover": 48, "box": Rect2i(-4, -40, 40, 36)}},
	"crawler": {"title": "Tallow Grub", "exp": 4, "brain": "walk", "size": Vector2i(24, 12), "hp": 8, "damage": 4, "speed": 0.4, "sight": 60, "rest": 90, "colour": Color("#d8c890"),
		"pattern": {"type": "lob", "warn": 26, "steps": 40, "recover": 24, "shot": {"weight": "heavy", "clip": "wax", "size": 6}}},
	"biter": {"title": "Overdue Book", "exp": 11, "brain": "hover", "size": Vector2i(18, 16), "hp": 11, "damage": 5, "flies": true, "speed": 0.8, "sight": 130, "sight_y": 110, "rest": 72, "colour": Color("#8a2f4a"),
		"pattern": {"type": "fan", "warn": 30, "count": 3, "spread": 40.0, "recover": 30, "shot": {"weight": "heavy", "speed": 1.9, "clip": "page", "size": 6}}},
	"sitter": {"title": "Sill Sitter", "exp": 14, "brain": "stand", "size": Vector2i(20, 28), "hp": 26, "damage": 7, "sight": 110, "sight_y": 100, "rest": 60, "weight": 0.5, "poise": 7, "colour": Color("#98a2b4"),
		"pattern": {"type": "leap", "warn": 28, "steps": 36, "shock": 30, "recover": 40}},
	"cook": {"title": "Under-Cook", "exp": 13, "brain": "walk", "size": Vector2i(18, 36), "hp": 24, "damage": 6, "speed": 0.4, "sight": 130, "sight_y": 60, "rest": 76, "weight": 0.7, "colour": Color("#8aa868"),
		"pattern": {"type": "lob", "warn": 32, "count": 3, "spread": 44.0, "steps": 48, "recover": 36, "shot": {"weight": "heavy", "clip": "cleaver", "size": 8}}},
	"butler": {"title": "First Butler", "exp": 30, "brain": "walk", "size": Vector2i(24, 48), "hp": 60, "damage": 9, "speed": 0.45, "sight": 96, "rest": 56, "weight": 0.25, "poise": 16, "colour": Color("#58546c"),
		"pattern": {"type": "wave", "warn": 40, "sides": 1, "speed": 2.4, "recover": 46}, "close": {"type": "strike", "warn": 32, "active": 7, "lunge": 1.0, "recover": 46, "box": Rect2i(-8, -56, 58, 54)}},
}
const LORDS: Dictionary = {
	"doorman": {"title": "Vaun, the Doorman", "exp": 80, "size": Vector2i(30, 60), "hp": 130, "damage": 7, "stay": 60, "speed": 0.7, "colour": Color("#e8bc58"),
		"patterns": {"swing": {"type": "strike", "warn": 32, "active": 8, "lunge": 1.6, "recover": 40, "box": Rect2i(-6, -66, 76, 66)}, "bull": {"type": "charge", "warn": 38, "speed": 3.4, "steps": 90, "dizzy": 86, "recover": 34},
			"fall": {"type": "leap", "warn": 32, "steps": 42, "shock": 52, "recover": 40}, "crack": {"type": "wave", "warn": 34, "sides": 1, "speed": 2.6, "recover": 40}},
		"phases": [{"from": 1.0, "order": ["swing", "bull", "crack"], "rest": 40}, {"from": 0.5, "order": ["fall", "swing", "crack", "bull"], "rest": 26, "speed": 0.95}]},
	"tallow": {"title": "Mother Tallow", "exp": 110, "size": Vector2i(48, 72), "hp": 170, "damage": 7, "brain": "stand", "turn": 40, "rest": 44, "colour": Color("#f0e2b4"),
		"patterns": {"drip": {"type": "rain", "warn": 38, "columns": 6, "gap": 42.0, "every": 9, "recover": 30, "shot": {"weight": "heavy", "clip": "wax", "size": 8}}, "spit": {"type": "lob", "warn": 32, "count": 4, "spread": 46.0, "steps": 52, "recover": 36, "shot": {"weight": "heavy", "clip": "wax", "size": 8}},
			"slap": {"type": "strike", "warn": 34, "active": 8, "lunge": 0.0, "recover": 44, "box": Rect2i(-10, -52, 92, 52)}, "brood": {"type": "brood", "warn": 36, "kind": "wickling", "most": 2, "recover": 50, "clip": "super_pose"}, "melt": {"type": "wave", "warn": 36, "sides": 2, "speed": 2.2, "recover": 40}},
		"phases": [{"from": 1.0, "order": ["spit", "slap", "drip", "melt"], "rest": 44}, {"from": 0.55, "order": ["brood", "drip", "slap", "spit", "melt"], "rest": 30}, {"from": 0.25, "pick": ["drip", "melt", "slap", "spit"], "rest": 18}]},
	"archivist": {"title": "Ossory, the Archivist", "exp": 160, "size": Vector2i(18, 52), "hp": 190, "damage": 8, "flies": true, "stay": 96, "speed": 1.0, "colour": Color("#40b490"),
		"patterns": {"pages": {"type": "fan", "warn": 32, "count": 5, "spread": 66.0, "shots": 2, "every": 24, "recover": 34, "shot": {"weight": "heavy", "speed": 1.9, "clip": "page", "size": 6}}, "index": {"type": "blink", "warn": 28, "steps": 26, "away": 34, "active": 8, "recover": 46, "box": Rect2i(-6, -52, 52, 50)},
			"orbit": {"type": "spiral", "warn": 40, "arms": 3, "steps": 96, "every": 9, "recover": 50, "shot": {"weight": "heavy", "speed": 1.5, "clip": "page", "size": 6}}, "shelf": {"type": "rain", "warn": 38, "columns": 7, "gap": 38.0, "every": 8, "recover": 30, "shot": {"weight": "heavy", "clip": "tome", "size": 9}},
			"stoop": {"type": "swoop", "warn": 32, "speed": 3.2, "steps": 46, "recover": 40}},
		"phases": [{"from": 1.0, "order": ["pages", "index", "stoop"], "rest": 40}, {"from": 0.6, "order": ["shelf", "index", "pages", "stoop"], "rest": 30}, {"from": 0.3, "order": ["orbit", "index", "shelf", "stoop"], "rest": 22, "speed": 1.2}]},
	"host": {"title": "The Host", "exp": 300, "size": Vector2i(18, 54), "hp": 300, "damage": 9, "stay": 76, "speed": 0.9, "colour": Color("#38b89c"),
		"patterns": {"greet": {"type": "strike", "warn": 28, "active": 7, "lunge": 2.4, "recover": 34, "box": Rect2i(-6, -52, 66, 46)}, "guest": {"type": "blink", "warn": 26, "steps": 24, "away": 38, "active": 8, "recover": 40, "box": Rect2i(-6, -52, 60, 50)},
			"toast": {"type": "fan", "warn": 30, "count": 7, "spread": 90.0, "shots": 2, "every": 28, "recover": 34, "shot": {"weight": "heavy", "speed": 2.0, "clip": "glass", "size": 6}}, "carpet": {"type": "wave", "shot": {"weight": "heavy"}, "warn": 32, "sides": 2, "speed": 2.8, "recover": 32},
			"candles": {"type": "rain", "warn": 36, "columns": 8, "gap": 36.0, "every": 7, "recover": 26, "shot": {"weight": "heavy", "clip": "taper", "size": 8}}, "stare": {"type": "beam", "warn": 44, "active": 34, "high": 16, "recover": 44},
			"dance": {"type": "spiral", "warn": 40, "arms": 4, "steps": 108, "every": 10, "recover": 50, "shot": {"weight": "heavy", "speed": 1.5, "clip": "dish", "size": 6}}, "rush": {"type": "charge", "warn": 30, "speed": 3.8, "steps": 80, "dizzy": 60, "recover": 30}},
		"phases": [{"from": 1.0, "order": ["greet", "toast", "guest", "carpet"], "rest": 36}, {"from": 0.65, "order": ["stare", "guest", "candles", "greet", "rush"], "rest": 26}, {"from": 0.3, "order": ["dance", "guest", "candles", "rush", "toast", "carpet"], "rest": 16, "speed": 1.2}]},
}
## The turning house: who stands on the digits, for each of its three floors.
const FLOORS: Array[Dictionary] = [
	{"zone": "hall", "1": ["footman", "wickling", "crawler"], "2": ["archer"], "3": ["flitter"], "4": ["plate", "hound"], "lord": "doorman"},
	{"zone": "cellar", "1": ["wickling", "cook", "crawler", "hound"], "2": ["archer", "cook"], "3": ["flitter", "maid"], "4": ["butler", "plate"], "lord": "tallow"},
	{"zone": "library", "1": ["footman", "sitter", "hound"], "2": ["archer", "biter"], "3": ["biter", "maid"], "4": ["butler", "sitter", "plate"], "lord": "host"},
]


static func make(kind: String, health: float = 1.0, harm: float = 1.0) -> CasFoe:
	var f := CasFoe.new()
	var data: Dictionary = (ALL[kind] as Dictionary).duplicate(true)
	data.hp = roundi(data.hp * health)
	data.damage = roundi(data.damage * harm)
	f.setup(kind, data)
	return f


static func lord(kind: String, health: float = 1.0, harm: float = 1.0) -> ActBoss:
	var data: Dictionary = (LORDS[kind] as Dictionary).duplicate(true)
	data.hp = roundi(data.hp * health)
	data.damage = roundi(data.damage * harm)
	var b := ActBoss.from(data)
	b.kind = kind
	CasFoeView.dress(b, kind)
	return b


## A pattern of our own: calls foes of the castle, which look and fight like the others.
static func brood(a: ActFoe, p: Dictionary, _t: int) -> bool:
	a.children = a.children.filter(func(c: Variant) -> bool: return is_instance_valid(c) and c.st != "dead")
	for side: int in [-1, 1]:
		if a.children.size() >= int(p.get("most", 2)):
			break
		var foe := make(p.kind, 0.7)
		a.get_parent().add_child(foe)
		foe.place(a.position + Vector2(side * (a.size.x / 2 + 16), 0))
		if ActWorld.solid(foe.box()):
			foe.place(a.position)
		foe.set_meta("called", true)
		ActJuice.burst(foe.middle(), 8, foe.data.colour)
		a.children.append(foe)
	a.fired.emit("brood")
	return true
