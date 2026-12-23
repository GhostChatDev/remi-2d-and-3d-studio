extends TestKit
## A blow of a held button (ActFeel.gather): a tap cuts as always, a hand that stays gathers, letting go lets the great blow fly.

const A: int = ActInput.ATTACK
const TILE: int = 16
const FLOOR: float = 20.0 * TILE

var hero: ActHero
var map: ActMap
var bits: int = 0
var told: Array[String] = []
var blows: Array[String] = []


func run() -> void:
	await frames(2)
	await _tap_and_hold()
	await _let_go_early()
	await _broken_off()
	await _without()
	_picture()
	_names()
	hero.free()
	map.free()


func _setup(more: Dictionary = {}) -> void:
	if hero != null:
		hero.free()
		map.free()
	ActStep.reset()
	bits = 0
	map = ActMap.make(range(20).map(func(_i: int) -> String: return "#" + ".".repeat(58) + "#") + ["#".repeat(60)], TILE)
	root.add_child(map)
	hero = ActHero.new()
	var feel := ActFeel.preset("pixel480")
	feel.gather = {"move": "final", "early": "cut_3", "wait": 22, "full": 32, "at": 9}.merged(more, true)
	hero.set_feel(feel)
	root.add_child(hero)
	hero.place(Vector2(400, FLOOR))
	hero.control = func() -> int: return bits
	told = []
	blows = []
	hero.moved.connect(func(what: String, _how: Dictionary) -> void: told.append(what))
	hero.attacked.connect(func(move: String) -> void: blows.append(move))
	await frames(6)


func _hold(n: int, what: int = A) -> void:
	bits = what
	await frames(n)


func _tap_and_hold() -> void:
	await _setup()
	await _hold(3)
	await _hold(60, 0)
	check(blows == ["cut_1"] and not "gather" in told, "a tap is a cut and nothing else %s" % [blows])
	await _hold(22 + 16)
	check(hero.st == "gather" and hero.gathered() > 0.3 and hero.gathered() < 0.7, "a hand that stays gathers after the cut: %s, %.2f" % [hero.st, hero.gathered()])
	await _hold(30)
	check(hero.gathered() == 1.0 and hero.state().charge == 1.0 and told.count("gather") == 1 and told.count("gather_full") == 1, "full, and it is told once")
	var from := hero.position.x
	await _hold(20, A | ActInput.LEFT)
	check(hero.facing == -1 and is_equal_approx(hero.position.x, from), "he turns with the stick and does not walk")
	await _hold(1, 0)
	await _hold(1, 0)
	check(hero.st == "attack" and blows[-1] == "final" and hero.t >= 9, "letting go lets it fly, from the step where he held it: %s %d" % [blows, hero.t])
	await _hold(80, 0)
	check(hero.st == "stand" and hero.gathered() == 0.0, "and then he stands")


func _let_go_early() -> void:
	await _setup()
	await _hold(22 + 24)
	await _hold(50, 0)
	check(blows == ["cut_1", "cut_3"], "from half way on it is the lesser blow %s" % [blows])
	await _hold(22 + 8)
	await _hold(50, 0)
	check(blows == ["cut_1", "cut_3", "cut_1"], "before that it is nothing %s" % [blows])


func _broken_off() -> void:
	for way: String in ["air", "dash", "hurt"]:
		await _setup()
		await _hold(60)
		if way == "hurt":
			hero.take({"damage": 1, "dir": -1})
		await _hold(3, A | {"air": ActInput.JUMP, "dash": ActInput.DASH, "hurt": 0}[way])
		check(hero.st == way and hero.gathered() == 0.0, "%s breaks it off: %s" % [way, hero.st])
		await _hold(80, 0)
		check(not "final" in blows, "... and nothing flies afterwards %s" % [blows])


func _without() -> void:
	await _setup()
	hero.feel.gather = {}
	await _hold(120)
	check(hero.st == "stand" and not "gather" in told, "a hero without it cuts once, however long he holds")
	await _setup()
	hero.feel.lock("gather")
	await _hold(60)
	check(hero.st == "stand", "it can be locked until the game gives it away")
	hero.feel.unlock("gather")
	hero.feel.lock("final")
	await _hold(30)
	check(hero.st == "stand", "a blow he has not found yet can not be gathered either")


## With pictures of its own: gather_in, then gather round and round. Without them he holds the wind-up of the blow itself.
func _picture() -> void:
	hero.go("gather")
	hero.t = 3
	var s := hero.state()
	check(s.clip == "sword_final" and s.phase == "startup" and is_equal_approx(s.t, 3.5 / 12.0), "without a picture of its own he winds up the blow %s" % s)
	hero.t = 40
	s = hero.state()
	check(is_equal_approx(s.t, 9.5 / 12.0), "... and holds it there")
	hero.has_clip = func(clip: String) -> bool: return clip in ["idle", "gather", "gather_in", "sword_final"]
	hero.t = 2
	check(hero.state().clip == "gather_in" and hero.state().phase == "startup", "with its own: down into it")
	hero.t = 30
	check(hero.state().clip == "gather" and hero.state().phase == "loop", "... and there he breathes")


func _names() -> void:
	var f := ActFeel.preset("pixel480")
	check(f.problems().is_empty(), "nothing to say about a hero without it")
	f.gather = {"move": "crush", "early": "cut_9", "wait": 10, "full": 32, "at": 40}
	var said := " ".join(f.problems())
	check("crush" in said and "cut_9" in said, "blows that are not there are named: %s" % said)
	f.gather = {"move": "final", "wait": 10, "full": 32, "at": 12}
	said = " ".join(f.problems())
	check("wait" in said and "at" in said, "a wait that is over before the first cut, a hold after the wind-up: %s" % said)
