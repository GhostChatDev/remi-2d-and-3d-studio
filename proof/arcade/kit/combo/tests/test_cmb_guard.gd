extends CmbDuelBench
## Block and repel: in time, too early, too late; out of his own strokes and during a freeze; pressing wildly never pays; from behind it does not help; bites go through;
## his own balance; in the air; shots go home; the three ways to play. And a hero without a guard is the one of before.


func run() -> void:
	await _in_time()
	await _wildly()
	await _block()
	await _behind()
	await _out_of_strokes()
	await _freeze()
	await _breaks()
	await _chain()
	await _in_the_air()
	await _shots()
	await _ways()
	await _wakes()
	await _without()
	CmbGuard.way = "duel"
	s.clear()


## The window is as long as it says, to the step: pressed so many steps before, a tap.
func _in_time() -> void:
	for early: Array in [[1, "repel"], [5, "repel"], [10, "repel"], [11, ""], [14, ""]]:
		await ring_yard()
		await go([[G, 1]])
		check(s.hero.st == "guard", "the answer comes in the very step of the press")
		if int(early[0]) > 1:
			await go([[0, int(early[0]) - 1]])
		var got := blow()
		check((got == "repel") == (early[1] == "repel"), "a tap %d steps before the blow: %s" % [early[0], got])
		check(s.hero.hp == {"repel": 100, "hit": 80}.get(got), "health %d" % s.hero.hp)
	await ring_yard()
	check(blow() == "hit", "not pressed at all: hit")
	await go([[G, 1]])
	check(s.hero.st == "hurt", "too late: he is hit already, and the press does not undo it")


## 10, 7, 4, nothing; thirty steps without a press and it is whole.
func _wildly() -> void:
	for many: Array in [[1, 10], [2, 7], [3, 4], [4, 0], [7, 0]]:
		await ring_yard()
		for i in int(many[0]) - 1:
			await go([[G, 1], [0, 7]])
		await go([[G, 1]])
		check(s.hero.guard._open == many[1], "press number %d without a rest catches for %d steps: %d" % [many[0], many[1], s.hero.guard._open])
	await go([[0, 31], [G, 1]])
	check(s.hero.guard._open == 10, "after thirty steps without a press it is whole again")


func _block() -> void:
	await ring_yard()
	await go([[G, 15]])
	check(blow() == "block" and s.hero.hp == 95, "held too early: a block, a quarter goes through: %d" % s.hero.hp)
	check(heard == ["guarded"] and s.hero.st == "guard_hit" and s.hero.guard.balance.now > 10.0, "it shakes him: %s, %.0f" % [heard, s.hero.guard.balance.now])
	var x := s.hero.position.x
	await go([[G, 20]])
	check(s.hero.position.x < x - 8.0 and s.hero.st == "guard", "he is pushed back and stands in his guard again")
	s.hero.hp = 3
	blow(-1, {"damage": 90})
	check(s.hero.hp == 1 and s.hero.st != "dead", "a block never lets him die")
	await go([[0, 40]])
	check(s.hero.st == "stand", "let go: he stands")
	await ring_yard()
	s.hero.start_attack("reed_1")
	await go([[G, 60]])
	check(s.hero.st == "guard" and s.hero.guard._open == 0, "still held after something else it is up again, but only as a block")
	await go([[J, 2]])
	check(s.hero.st == "air", "he jumps out of it")


func _behind() -> void:
	await ring_yard()
	await go([[G, 1]])
	check(blow(1) == "hit" and s.hero.hp == 80, "from behind a guard does not help")
	await ring_yard()
	await go([[G | L, 1]])
	check(blow(1) == "repel" and s.hero.guard.side == "back" and s.hero.facing == -1, "the stick towards it turns him with the press: %s" % s.hero.guard.side)
	for word: Array in [[{"pierces_guard": true}, "hit"], [{"pierces_guard": true, "danger": "sweep"}, "hit"], [{"pierces_guard": true, "danger": "grab"}, "hit"], [{"danger": "thrust"}, "repel"]]:
		await ring_yard()
		await go([[G, 1]])
		var got := blow(-1, word[0])
		check(got == word[1], "%s in time: %s" % [word[0], got])
	await ring_yard()
	await go([[G, 20]])
	check(blow(-1, {"danger": "thrust"}) == "hit", "a thrust goes through a block, only a repel or a step into it helps")


## In the wind-up at once, in the first steps of the contact it waits, after it at once.
func _out_of_strokes() -> void:
	for step: int in [1, 3, 8, 12, 18]:
		await ring_yard()
		await go([[A, 1]])
		while s.hero.st == "attack" and s.hero.t < step:
			await go([[0, 1]])
		var a := s.hero.attack
		var hits := a != null and a.is_active(s.hero.t + 1) and s.hero.t + 1 < a.startup + 4
		await go([[G, 1]])
		check(s.hero.st == "guard" or hits, "out of step %d of his stroke in the very next step" % step)
		for i in 4:
			if s.hero.st != "guard":
				await go([[G, 1]])
		check(s.hero.st == "guard" and s.hero.guard._open >= 6, "and at the latest when it has struck, with the window whole")
	await ring_yard()
	await go([[A, 1], [A | G, 1]])
	await go([[0, 14]])
	check(blows.size() == 1, "a stroke pressed before the guard does not break out of it: %s" % [blows])


## A press while the time stands still counts from when it goes on.
func _freeze() -> void:
	await ring_yard()
	ActStep.freeze(10)
	await go([[0, 6], [G, 1], [0, 2]])
	check(s.hero.st != "guard", "the time stands still")
	await go([[0, 3]])
	check(s.hero.st == "guard" and blow() == "repel", "pressed a few steps early, in the freeze: kept")


func _breaks() -> void:
	await ring_yard()
	await go([[G, 15]])
	for i in 3:
		blow(-1, {"weight": 3})
		await go([[G, 16]])
		if i == 1:
			check(not "broke" in heard, "two heavy ones he holds")
	check(heard.count("guarded") == 3 and "broke" in heard, "three heavy blows in a row break his guard: %s" % [heard])
	await ring_yard()
	s.hero.guard.balance.now = 95.0
	await go([[G, 15]])
	blow()
	check(s.hero.st == "guard_break", "he sits down")
	var sits := 0
	while s.hero.st == "guard_break" and sits < 90:
		await go([[A, 1]])
		sits += 1
	check(sits >= 28 and sits <= 32, "for half a second: %d steps" % sits)
	check(s.hero.guard.balance.now == 0.0, "then he is whole")
	await ring_yard()
	s.hero.guard.balance.now = 99.0
	await go([[G, 1]])
	check(blow(-1, {"weight": 4}) == "repel" and s.hero.st == "repel", "a repel in time never breaks him")
	await go([[0, 200]])
	check(s.hero.guard.balance.now < 80.0, "time mends it: %.0f" % s.hero.guard.balance.now)


func _chain() -> void:
	await ring_yard()
	for i in 4:
		await go([[G, 2], [0, 2]])
		check(blow(-1, {"last": i == 3}) == "repel" and s.hero.guard.last == (i == 3), "repel %d" % (i + 1))
		await go([[0, 2]])
		check(not ActStep.running(), "the time stands still for a moment")
		if i == 2:
			check(blow() == "repel", "a second foe in the same moment is caught too")
		await go([[0, 14]])
	check(chains == [1, 2, 3, 4, 5], "the chain is counted: %s" % [chains])
	for i in range(1, sides.size()):
		check(sides[i] != sides[i - 1], "never the same picture twice: %s" % [sides])
	for way in places:
		check(way.x > 0.25 and way.x < 0.7 and way.y < 0.0 and way.y > -1.1, "wood meets blade before him: %s" % way)
	await go([[0, 90], [G, 2]])
	blow()
	check(chains[-1] == 1, "after a pause a new chain begins")
	blow(-1)
	await go([[G, 30]])
	blow()
	check(s.hero.guard.chain == 0, "a block ends it")


func _in_the_air() -> void:
	await ring_yard()
	await go([[J, 14], [0, 1], [J, 3], [0, 8]])
	check(s.hero.air_jumps == 0, "both jumps are used up")
	await go([[G, 1]])
	var falls := s.hero.vel.y
	check(s.hero.st == "guard" and blow() == "repel" and s.hero.guard.side == "air", "he repels in the air")
	check(s.hero.vel.y < 0.0 and s.hero.vel.y < falls and s.hero.air_jumps == 1, "it lifts him a little and gives him his second jump back")
	await go([[0, 40], [J, 14], [0, 1], [G, 1]])
	blow()
	await go([[0, 12], [G, 1]])
	falls = s.hero.vel.y
	check(not s.hero.on_floor and blow() == "repel" and s.hero.vel.y >= 0.0, "a second one in the same leap repels, but does not hold him up")


func _shots() -> void:
	await ring_yard()
	var foe := s.foe("dummy", at(3.0), {"health": 100})
	s.shots.fire(ActBox.FOE, s.hero.middle() + Vector2(300, 0), Vector2(-18, 0), {"owner": foe, "damage": 6, "size": 20})
	for i in 40:
		if s.shots.list.is_empty() or s.shots.list[0].at.x - s.hero.position.x < 130.0:
			break
		await go([[0, 1]])
	await go([[G, 2], [0, 60]])
	check("repelled" in heard and s.hero.hp == 100, "a shot springs off: %s" % [heard])
	check(foe.hp == 88, "and flies back to the one who shot, twice as hard: %d" % foe.hp)


func _ways() -> void:
	for way: Array in [["duel", 10, 20], ["journey", 16, 15], ["story", 24, 7]]:
		await ring_yard()
		CmbGuard.way = way[0]
		await go([[G, 1]])
		check(s.hero.guard._open == way[1], "%s: %d steps to repel" % [way[0], s.hero.guard._open])
		await go([[0, 40]])
		blow()
		check(100 - s.hero.hp == way[2], "%s: a blow of 20 costs %d" % [way[0], 100 - s.hero.hp])
	CmbGuard.way = "duel"


## Once, where he fell.
func _wakes() -> void:
	await ring_yard()
	s.hero.guard.wakes = 1
	blow(-1, {"damage": 500})
	check(s.hero.st == "fallen" and heard.count("fell") == 1 and s.hero.hp > 0, "he lies, but he is not beaten")
	check(blow(-1, {"damage": 500}) == "miss", "nobody strikes who lies there")
	await go([[0, 100]])
	check("woke" in heard and s.hero.hp == 50 and s.hero.st == "stand", "Up again with half of his health: %d, %s" % [s.hero.hp, s.hero.st])
	s.hero.hurt.safe = 0
	blow(-1, {"damage": 500})
	check(s.hero.st == "dead", "but only once")


func _without() -> void:
	await yard()
	check(s.hero.guard == null and not s.hero.buf.has(G), "without a duel file he has no guard")
	await go([[G, 4]])
	check(s.hero.st == "stand" and s.hero.take({"damage": 20, "dir": -1, "kind": "blow"}) == "hit" and s.hero.hp == 80, "and the button does nothing")
	ActInput.setup()
	CmbGuard.setup()
	check(InputMap.has_action("act_guard") and G & 1023 == 0, "the button has a bit of its own")
	Input.action_press("act_guard")
	check(CmbGuard.read() & G != 0, "and is read")
	Input.action_release("act_guard")
