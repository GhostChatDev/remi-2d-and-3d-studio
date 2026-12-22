extends TestKit
## The hero of 72 px for 480 x 270: as quick as the blade hero in body heights, and his whole song played by a bot with the buttons:
## three cuts, up, behind it, three cuts in the air, down on its head.

const J: int = ActInput.JUMP
const A: int = ActInput.ATTACK
const UP: int = ActInput.UP
const DOWN: int = ActInput.DOWN
const R: int = ActInput.RIGHT
const TILE: int = 16
const FLOOR: float = 40.0 * TILE

var hero: ActHero
var map: ActMap
var foe: ActFoe
var bits: int = 0
var told: Array[Dictionary] = []       # the hero's words
var foe_told: Array[String] = []


func run() -> void:
	await frames(2)
	await _in_bodies()
	await _song()
	await _side_by_side()
	await _slow_hands()
	await _again()
	await _final()
	await _alone_in_the_air()
	_clean()


func _clean() -> void:
	for n: Node in [hero, map, foe]:
		if n != null:
			n.free()
	hero = null
	map = null
	foe = null


func _setup(foe_at: float = 0.0) -> void:
	_clean()
	ActStep.reset()
	bits = 0
	var lines: Array = range(40).map(func(_i: int) -> String: return "#" + ".".repeat(78) + "#")
	map = ActMap.make(lines + ["#".repeat(80)], TILE)
	root.add_child(map)
	hero = ActHero.new()
	hero.set_feel(ActFeel.preset("pixel480"))
	root.add_child(hero)
	hero.place(Vector2(400, FLOOR))
	hero.control = func() -> int: return bits
	told = []
	foe_told = []
	hero.moved.connect(func(what: String, how: Dictionary) -> void:
		told.append({"what": what, "how": how, "up": FLOOR - hero.position.y, "foe": FLOOR - foe.position.y if foe != null else 0.0}))
	if foe_at > 0.0:
		foe = ActFoe.make("walker", {"hp": 999, "speed": 0.0, "touch": false, "rest": 99999, "sight": 0, "bounce": 0.5}).scaled(hero.feel.grown)
		foe.moved.connect(func(what: String, _how: Dictionary) -> void: foe_told.append(what))
		root.add_child(foe)
		foe.place(Vector2(400 + foe_at, FLOOR))
	await steps(4)


func steps(n: int, what: int = 0) -> void:
	bits = what
	await frames(n)
	await process_frame


func hits() -> Array:
	return told.filter(func(e: Dictionary) -> bool: return e.what == "hit")


func _in_bodies() -> void:
	await _setup()
	var f := hero.feel
	var blade := ActFeel.preset("blade").in_bodies()
	var mine := f.in_bodies()
	check(f.size.y == 72 and f.problems().is_empty(), "72 px, nothing to complain about %s" % [f.problems()])
	await steps(20, R)
	var x := hero.position.x
	await steps(30, R)
	var run_ := (hero.position.x - x) * 2.0 / 72.0
	check(run_ >= 4.6 and run_ >= blade.run, "he runs %.2f body heights a second (blade %.2f)" % [run_, blade.run])
	await steps(20)
	var top := FLOOR
	var air := 0
	for i in 60:
		await steps(1, J)
		top = minf(top, hero.position.y)
		air += int(not hero.on_floor)
	near((FLOOR - top) / 72.0, 1.9, 0.05, "he jumps so many body heights, %d steps in the air (blade %.2f)" % [air, blade.jump])
	near(mine.reach, blade.reach, 0.1, "reach of the first cut")
	print("dash %.2f body heights (blade %.2f)" % [mine.dash, blade.dash])
	for part: Array in [[f.chain, [1, 2, 3]], [f.air_chain, [1, 2, 3]], [["lift", "drop", "final"], [3, 4, 4]]]:
		check(part[0].map(func(n: String) -> int: return f.attacks[n].weight) == part[1], "%s climb in weight: %s" % part)


## Presses every 4 steps like a hand that hammers, and chooses the way by what is on. Says how many blows had hit when the foe first landed.
func _sing(last: int, late: int = 0) -> int:
	await _setup(60.0)
	var up_since := 0
	var first_down := -1
	for i in 220:
		var now: String = hero.attack.name if hero.attack != null else ""
		up_since = 0 if hero.on_floor else up_since + int(ActStep.running())
		var tap := A if i % 4 < 2 and (up_since == 0 or up_since > late) else 0
		var hit := hero.connected and hero.attack != null
		bits = J if now == "lift" and hit else 0 if now in ["lift", "drop", "final"] or hits().size() >= 8 else tap | (UP if now == "cut_3" and hit else last if now == "air_3" and hit else 0) | (J if not hero.on_floor else 0)
		await frames(1)
		await process_frame
		if first_down < 0 and "land" in foe_told:
			first_down = hits().size()
	return first_down


func _song() -> void:
	var first_down: int = await _sing(DOWN)
	var got := hits()
	check(got.map(func(e: Dictionary) -> String: return e.how.move) == ["cut_1", "cut_2", "cut_3", "lift", "air_1", "air_2", "air_3", "drop"], "the whole song: %s" % [got.map(func(e: Dictionary) -> String: return e.how.move)])
	check(got.map(func(e: Dictionary) -> int: return e.how.combo) == [1, 2, 3, 4, 5, 6, 7, 8], "one row of 8, counted")
	if got.size() < 8:
		return
	check(got.slice(4, 7).all(func(e: Dictionary) -> bool: return e.up > 20.0 and absf(e.foe - e.up) < 40.0), "in the air both stay beside each other: %s" % [got.slice(4, 7).map(func(e: Dictionary) -> String: return "%d and %d px up" % [e.up, e.foe])])
	check(first_down == 8 and "bounce" in foe_told, "it does not touch the floor before the drop throws it there, and springs up: %s" % [foe_told])
	var after := told.slice(told.find(got[7])).filter(func(e: Dictionary) -> bool: return e.what in ["apex", "land"])
	check(after.size() >= 2 and after[0].what == "apex" and after[0].up > got[7].up + 30.0, "and he bounces off it, %d px higher" % (after[0].up - got[7].up))


## Hit in the air, lower or higher than he is: after `hold` steps the foe is at the height of the higher one.
func _side_by_side() -> void:
	for off: float in [-34.0, 34.0]:
		await _setup(60.0)
		await steps(16, J)
		foe.take({"damage": 0, "launch": 6.0, "weight": 1, "dir": 1})
		foe.place(hero.position + Vector2(50, -off))
		foe.vel = Vector2.ZERO
		bits = J | A
		while hits().is_empty() and hero.st != "stand":
			await steps(1, J | A)
		if hits().is_empty():
			check(false, "air_1 hits a foe %d px higher" % off)
			continue
		var top := maxf(hits()[0].up, hits()[0].foe)
		var left := hero.feel.attacks["air_1"].hold as int
		while left > 0:
			await steps(1, J)
			left -= int(ActStep.running())
		near(FLOOR - foe.position.y, top, 6.0, "a foe that hangs %s than he: %d px up at the hit, he %d; after %d steps" % ["lower" if off < 0.0 else "higher", hits()[0].foe, hits()[0].up, hero.feel.attacks["air_1"].hold])


## Slow hands and quick ones: the air chain finds the foe all the same, because each blow brings it back to his height.
func _slow_hands() -> void:
	for late: int in [6, 12, 18]:
		await _sing(DOWN, late)
		var got := hits().map(func(e: Dictionary) -> String: return e.how.move)
		check(got.slice(3) == ["lift", "air_1", "air_2", "air_3", "drop"], "the first cut in the air %d steps after he left the floor: %s" % [late, got.slice(3)])


## Launched and left alone it comes down slowly enough for a second launcher.
func _again() -> void:
	await _setup(50.0)
	await steps(2, UP | A)
	var times := 0
	for i in 120:
		var close := foe.st == "fly" and foe.vel.y > 0.0 and FLOOR - foe.position.y < 110.0 and hero.st == "stand"
		await steps(1, UP | A if close else 0)
		times = maxi(times, foe.juggled)
		if times == 2:
			break
	check(times == 2 and not "land" in foe_told, "a second launcher catches it before the floor")


func _final() -> void:
	await _setup(80.0)
	await steps(2, DOWN | A)
	var still := 0
	for i in 60:
		var t := hero.t
		await steps(1)
		still += int(hero.t == t and hero.attack != null)
	check(hits().size() == 1 and hits()[0].how.move == "final" and still == 12, "down and blow on the floor is the final: the world stands still for %d steps" % still)
	await _sing(UP)
	var got := hits()
	check(got.size() == 8 and got[7].how.move == "final" and got[7].up > 40.0 and absf(got[7].foe - got[7].up) < 50.0, "or at the end of the song, %d px up in the air" % (got[-1].up if not got.is_empty() else 0.0))


func _alone_in_the_air() -> void:
	await _setup()
	await steps(14, J)
	var i := 0
	while not hero.on_floor and i < 200:
		i += 1
		await steps(1, J | (A if i % 4 < 2 else 0))
	check(i < 110, "who hammers in the air without a foe comes down all the same, after %d steps" % i)
	await _setup()
	hero.feel.lock("final")
	await steps(2, DOWN | A)
	check(hero.attack == null or hero.attack.name != "final", "locked, nobody can do it yet")
