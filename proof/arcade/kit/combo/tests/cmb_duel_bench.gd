class_name CmbDuelBench
extends CmbBench
## Base of the tests of guard and duel: a yard with a hero who can guard, one who duels with plain numbers, and blows made by hand.

const G: int = CmbGuard.BIT
const BOOK: Dictionary = {
	"guard": {}, "small": {"usual": {"most": 34, "repel": 18}},
	"duelists": {"one": {"keeps": 1.0, "waits_at": 1.5, "rest": [30, 30], "wards": [2, 2],
		"body": {"tall": 1.1, "wide": 0.4, "health": 200, "damage": 12, "speed": 1.6, "weight": 0.5},
		"balance": {"most": 60, "back": 20, "waits": 30, "low": 0.1},
		"blows": {
			"right": {"side": "middle", "damage": 12, "active": 4, "box": [0.0, 0.2, 1.25, 1.0]}, "left": {"side": "low", "damage": 12, "active": 4, "box": [0.0, 0.0, 1.25, 0.8]},
			"thrust": {"side": "middle", "answer": "thrust", "damage": 20, "weight": "heavy", "active": 5, "comes": 1.0, "box": [0.0, 0.25, 1.6, 0.75]},
			"sweep": {"side": "low", "answer": "sweep", "damage": 20, "weight": "heavy", "active": 5, "box": [-0.4, 0.0, 1.35, 0.34]},
			"grab": {"side": "middle", "answer": "grab", "damage": 30, "weight": "heavy", "active": 5, "box": [0.0, 0.2, 1.1, 1.2]}},
		"rows": [{"id": "two", "warn": 30, "blows": ["right", "left"], "beats": [22], "open": 40}],
		"answers": [{"id": "answer", "warn": 18, "blows": ["right"], "beats": [], "open": 30}]}}}
const ONE: Dictionary = {"thrust": {"id": "t", "warn": 44, "blows": ["thrust"], "beats": [], "open": 40}, "sweep": {"id": "s", "warn": 44, "blows": ["sweep"], "beats": [], "open": 40}, "grab": {"id": "g", "warn": 44, "blows": ["grab"], "beats": [], "open": 40}}

var heard: Array[String] = []          # guarded, repelled 1, broke, answered thrust, final ...
var chains: Array[int] = []
var places: Array[Vector2] = []        # where wood met blade, from his feet, in body heights
var sides: Array[String] = []


func ring_yard() -> void:
	await yard()
	CmbDuel.book = BOOK.duplicate(true)
	CmbGuard.way = "duel"
	heard.clear()
	chains.clear()
	places.clear()
	sides.clear()
	var h := s.hero
	h.guards(BOOK.guard)
	h.guarded.connect(func(_hit: Dictionary) -> void: heard.append("guarded"))
	h.repelled.connect(func(_hit: Dictionary, chain: int, at_: Vector2) -> void:
		heard.append("repelled")
		chains.append(chain)
		places.append((at_ - h.position) / s.tall)
		sides.append(h.guard.side))
	h.guard_broke.connect(func() -> void: heard.append("broke"))
	h.was_hurt.connect(func(_d: int) -> void: heard.append("hurt"))
	h.answered.connect(func(what: String, _f: CmbFoe, _a: Vector2) -> void: heard.append(what))
	h.final_stroke.connect(func(_f: CmbFoe) -> void: heard.append("final"))
	h.fell.connect(func() -> void: heard.append("fell"))
	h.woke.connect(func() -> void: heard.append("woke"))
	await go([[0, 4]])


func one(far: float = 1.0) -> CmbFoe:
	var f := s.duelist("one", at(far))
	f.go("move")
	f.rest_left = 9999
	return f


## A blow from nowhere, now. The way it goes: -1 comes from before a hero who looks to the right.
func blow(way: int = -1, more: Dictionary = {}) -> String:
	return s.hero.take({"name": "test", "damage": 20, "dir": way, "kind": "blow", "weight": 2, "from": null, "at": s.hero.middle()}.merged(more, true))


## Until that many steps before the contact of the blow that comes.
func until(f: CmbFoe, before: int, buttons: int = 0) -> void:
	for i in 300:
		var c := f.duel.coming()
		if not c.is_empty() and int(c["in"]) <= before:
			return
		await go([[buttons, 1]])


## The time goes on again.
func thaw() -> void:
	for i in 60:
		if ActStep.running() and ActStep.left() == 0:
			return
		await go([[0, 1]])
