extends FightBench
## The rules one by one: heights, guards, side steps, counters, armour, throws, juggles, walls, the lantern, the super.

const LP := FightInput.LP
const RP := FightInput.RP
const LK := FightInput.LK
const RK := FightInput.RK


func run() -> void:
	_guards()
	_side_step()
	_steps_and_jumps()
	_buffer()
	_counter_and_armor()
	_throws()
	_juggle()
	_wall()
	_floor()
	_lantern()
	_super_and_anger()
	_classic()


## What this move does to someone who holds that direction.
func _result(kind: String, id: String, move_id: String, stick: int, apart: int = 750) -> String:
	var sim := bout(kind, id, id, apart)
	hold(sim, 5, 0, 2, stick)
	sim.fighters[1].x = sim.fighters[0].x + apart
	var m: FightMove = sim.fighters[0].data.get_move(move_id)
	do_move(sim, m, stick)
	for i in 60:
		for e: Dictionary in sim.events:
			if e.id in ["hit", "counter", "block", "throw"]:
				return e.id
		sim.step(0, bits(sim, 1, stick))
	return "miss"


func _guards() -> void:
	var table: Array = [
		["arena_3d", "tove", "jab", 5, "block"], ["arena_3d", "tove", "jab", 4, "block"], ["arena_3d", "tove", "jab", 6, "hit"], ["arena_3d", "tove", "jab", 1, "miss"], ["arena_3d", "tove", "jab", 2, "miss"],
		["arena_3d", "tove", "boot", 5, "block"], ["arena_3d", "tove", "boot", 1, "hit"], ["arena_3d", "tove", "boot", 2, "hit"],
		["arena_3d", "tove", "shin", 5, "hit"], ["arena_3d", "tove", "shin", 4, "hit"], ["arena_3d", "tove", "shin", 1, "block"],
		["arena_3d", "tove", "grapple_l", 4, "throw"], ["arena_3d", "tove", "grapple_l", 1, "miss"],
		["classic_2d", "suna", "heavy_punch", 5, "hit"], ["classic_2d", "suna", "heavy_punch", 4, "block"], ["classic_2d", "suna", "heavy_punch", 1, "block"], ["classic_2d", "suna", "heavy_punch", 2, "hit"],
		["classic_2d", "suna", "crouch_light_kick", 4, "hit"], ["classic_2d", "suna", "crouch_light_kick", 1, "block"],
		["classic_2d", "suna", "spindle", 1, "hit"], ["classic_2d", "suna", "spindle", 4, "block"], ["classic_2d", "suna", "light_punch", 1, "block"]]
	for row: Array in table:
		var apart: int = 700 if row[0] == "arena_3d" else 560
		var got := _result(row[0], row[1], row[2], row[3], apart)
		check(got == row[4], "%s: %s against stick %d gives %s (%s)" % [row[0], row[2], row[3], got, row[4]])


## A tap up or down at the right moment walks around a straight punch, not around a homing kick.
func _side_step() -> void:
	for way: int in [8, 2]:
		for pair: Array in [["cross", false], ["crane", false], ["beacon", true], ["weather_vane", true]]:
			var id: String = "idris" if pair[0] == "weather_vane" else "tove"
			var sim := bout("arena_3d", id, id, 900)
			sim.step(0, bits(sim, 1, way))
			sim.step(0, bits(sim, 1, way))
			var m: FightMove = sim.fighters[0].data.get_move(pair[0])
			for part: Array in m.presses():
				hold(sim, part[0], part[1], 1)
			var touched: bool = false
			for i in 45:
				sim.step(0, 0)
				touched = touched or has_event(sim, "hit") or has_event(sim, "block") or has_event(sim, "counter")
			check(touched == pair[1], "side step %s and %s: %s" % ["into the picture" if way == 8 else "out of it", pair[0], "caught" if touched else "missed"])
	# whoever steps too early or too late is hit
	var sim := bout("arena_3d", "tove", "tove", 900)
	do_move(sim, sim.fighters[0].data.get_move("cross"))
	hold(sim, 5, 0, 5)
	sim.step(0, bits(sim, 1, 8))
	check(until(sim, "hit", 20) > 0 or has_event(sim, "block"), "a step that comes too late does not help")


func _steps_and_jumps() -> void:
	var sim := bout("arena_3d", "tove", "idris", 1500)
	var me: FightBody = sim.fighters[0]
	hold(sim, 8, 0, 3)
	hold(sim, 5, 0, 20)
	check(me.z < -500 and me.y == 0, "a tap up steps into the picture (%d mm)" % me.z)
	check(sim.right_z != 0 and absi(FightMath.length(sim.right_x, sim.right_z) - 1000) <= 2, "the line between the two has turned with it")
	sim = bout("arena_3d", "tove", "idris", 1500)
	me = sim.fighters[0]
	hold(sim, 2, 0, 3)
	hold(sim, 5, 0, 20)
	check(me.z > 500, "a tap down steps out of it (%d mm)" % me.z)
	sim = bout("arena_3d", "tove", "idris", 1500)
	me = sim.fighters[0]
	var top: int = 0
	for i in 30:
		sim.step(bits(sim, 0, 9), 0)
		top = maxi(top, me.y)
	check(top > 700 and me.z == 0, "holding up jumps (%d mm high)" % top)
	sim = bout("arena_3d", "tove", "idris", 1500)
	me = sim.fighters[0]
	hold(sim, 8, 0, 2)
	hold(sim, 5, 0, 2)
	hold(sim, 8, 0, 40)
	check(me.state == S.SIDEWALK and me.z < -900, "tap and hold walks around (%d mm)" % me.z)
	sim = bout("arena_3d", "tove", "idris", 3000)
	me = sim.fighters[0]
	hold(sim, 6, 0, 2)
	hold(sim, 5, 0, 2)
	hold(sim, 6, 0, 3)
	check(me.state == S.DASH, "two taps forward dash")
	hold(sim, 6, 0, 20)
	check(me.state == S.RUN, "and held on, run")
	hold(sim, 6, 0, 60)
	check(sim.gap >= sim.rules.push_radius * 2 - 10, "nobody runs through the other (%d mm)" % sim.gap)
	var heights: Array[int] = []
	for held: int in [2, 12]:
		sim = bout("classic_2d", "suna", "bram", 1500)
		top = 0
		for i in 50:
			sim.step(bits(sim, 0, 8) if i < held else 0, 0)
			top = maxi(top, sim.fighters[0].y)
		heights.append(top)
	check(heights[0] > 400 and heights[0] * 3 < heights[1] * 2, "2D: a tap hops %d mm, a held up jumps %d mm" % heights)
	sim = bout("classic_2d", "suna", "bram", 600)
	hold(sim, 9, 0, 60)
	check(sim.fighters[0].x > sim.fighters[1].x and sim.flip == 1 and sim.fighters[0].face_x == -1000 and sim.fighters[1].face_x == 1000, "2D: jumping over changes sides and both turn around")


func _buffer() -> void:
	for early: int in [8, 10]:
		var sim := bout("arena_3d", "tove", "tove", 3000)
		FightAct.start(sim, sim.fighters[0], sim.fighters[0].data.place("boot"), true)
		var m: FightMove = sim.fighters[0].move()
		hold(sim, 5, 0, m.total - early)
		hold(sim, 5, RP, 1)
		hold(sim, 5, 0, early + 1)
		check((sim.fighters[0].move_name() == "cross") == (early == 8), "a press %d steps early: %s" % [early, sim.fighters[0].move_name()])
	var sim := bout("arena_3d", "tove", "tove", 3000)
	hold(sim, 5, LP, 1)
	hold(sim, 5, LP | RP, 1)
	check(sim.fighters[0].move_name() == "icebreaker" and sim.fighters[0].t == 1, "two buttons one step apart are one press")
	sim = bout("classic_2d", "suna", "bram", 1500)
	hold(sim, 2, 0, 2)
	hold(sim, 3, RP, 2)
	hold(sim, 6, 0, 1)
	check(sim.fighters[0].move_name() == "shot_heavy", "a button two steps before the end of the motion still gives the special: %s" % sim.fighters[0].move_name())


func _counter_and_armor() -> void:
	var sim := bout("arena_3d", "tove", "tove", 800)
	FightAct.start(sim, sim.fighters[1], sim.fighters[1].data.place("anvil"), true)
	do_move(sim, sim.fighters[0].data.get_move("hook"), 5)
	check(until(sim, "counter", 30) > 0 and sim.fighters[1].state == S.CRUMPLE, "a hook into a slow move is a counter hit and makes the knees give in")
	check(sim.fighters[1].hp == sim.fighters[1].data.hp - 16 * 120 / 100, "with a fifth more damage")
	sim = bout("arena_3d", "tove", "tove", 800)
	FightAct.start(sim, sim.fighters[1], sim.fighters[1].data.place("icebreaker"), true)
	hold(sim, 5, 0, 3)
	hold(sim, 5, RP, 1)
	check(until(sim, "armor", 20) > 0 and sim.fighters[1].hp < 180, "armour takes the punch, but not without pain")
	check(until(sim, "hit", 40) > 0 or has_event(sim, "counter"), "and hits back")
	sim = bout("arena_3d", "tove", "tove", 800)
	FightAct.start(sim, sim.fighters[0], sim.fighters[0].data.place("shin"), true)
	hold(sim, 5, 0, 4)
	FightAct.start(sim, sim.fighters[1], sim.fighters[1].data.place("icebreaker"), true)
	check(until(sim, "counter", 20) > 0, "a low goes under armour")


func _throws() -> void:
	for row: Array in [["grapple_l", LP, 20, true], ["grapple_l", LP, 21, false], ["grapple_l", RP, 5, false], ["grapple_r", RP, 17, true], ["grapple_r", RP, 18, false], ["grapple_run", LP | RP, 14, true], ["grapple_run", LP, 10, false]]:
		var sim := bout("arena_3d", "tove", "idris", 750)
		do_move(sim, sim.fighters[0].data.get_move(row[0]))
		check(until(sim, "throw", 40) > 0 or has_event(sim, "throw"), "%s catches" % row[0])
		for i in int(row[2]) - 1:
			sim.step(0, 0)
		var free: bool = false
		for i in 90:
			sim.step(0, row[1] if i < 2 else 0)
			free = free or has_event(sim, "tech")
		check(free == row[3], "%s, button %d on step %d: %s" % [row[0], row[1], row[2], "broken" if free else "thrown"])
		check((sim.fighters[1].hp == sim.fighters[1].data.hp) == free, "and health says the same")
	var sim := bout("arena_3d", "tove", "idris", 750)
	do_move(sim, sim.fighters[0].data.get_move("grapple_l"))
	hold(sim, 5, 0, 130)
	check(sim.flip == 1, "the turning throw changes sides")
	sim = bout("arena_3d", "tove", "tove", 750)
	for i in 30:
		sim.step((LP | LK) if i == 0 else 0, (LP | LK) if i == 0 else 0)
		if has_event(sim, "tech"):
			break
	check(has_event(sim, "tech") and sim.fighters[0].hp == sim.fighters[0].data.hp and sim.fighters[1].hp == sim.fighters[0].data.hp, "two throws at once cancel out")


func _juggle() -> void:
	var sim := bout("arena_3d", "tove", "idris", 750)
	do_move(sim, sim.fighters[0].data.get_move("crane"), 6)
	check(until(sim, "launch", 30, 5, 6) > 0, "the lift launches")
	var gravity: Array[int] = []
	var damage: Array[int] = []
	var they: FightBody = sim.fighters[1]
	for i in 14:   # a machine that hits on and on with no recovery at all: the rules alone must end it
		var hp: int = they.hp
		they.x = sim.fighters[0].x + 700
		they.y = 700
		FightAct.start(sim, sim.fighters[0], sim.fighters[0].data.place("elbow"), true)
		sim.fighters[0].t = 12
		sim.fighters[0].pause = 0
		they.pause = 0
		sim.step(0, 0)
		var before: int = they.vy
		they.pause = 0
		sim.step(0, 0)
		if they.hp < hp:
			damage.append(hp - they.hp)
			gravity.append(before - they.vy)
		elif damage.size() > 0:
			break
	check(gravity[-2] > gravity[0], "gravity grows with every second hit: %s" % str(gravity))
	check(damage[-1] < damage[0] and damage.size() <= 9, "damage shrinks and the rules end the juggle after %d hits: %s" % [damage.size(), damage])
	check(they.locked == 1 or they.state == S.DOWN, "after that the body falls and cannot be touched")
	# one bounce for each combo
	sim = bout("arena_3d", "tove", "idris", 750)
	they = sim.fighters[1]
	var bounds: int = 0
	FightAct.start(sim, sim.fighters[0], sim.fighters[0].data.place("crane"), true)
	hold(sim, 5, 0, 60, 6)
	for i in 3:
		they.y = maxi(they.y, 500)
		they.state = S.LAUNCHED
		they.locked = 0
		they.x = sim.fighters[0].x + 700
		FightAct.start(sim, sim.fighters[0], sim.fighters[0].data.place("dock_hammer"), true)
		sim.fighters[0].t = 15
		for k in 40:
			sim.step(0, 0)
			bounds += 1 if has_event(sim, "bound") else 0
	check(bounds == 1, "only one floor bounce in a combo (%d)" % bounds)


func _wall() -> void:
	for apart: int in [900, 4000]:
		var sim := bout("arena_3d", "tove", "idris", 800)
		sim.fighters[1].x = sim.rules.half_x - (apart - 800)
		sim.fighters[0].x = sim.fighters[1].x - 800
		sim.step(0, 0)
		FightAct.start(sim, sim.fighters[0], sim.fighters[0].data.place("gangway"), true)
		var splat: int = until(sim, "wall", 70, 5, 6)
		check((splat > 0) == (apart == 900), "a rush %d mm from the wall: %s" % [apart - 800, "splat" if splat > 0 else "only a fall"])
		if splat > 0:
			check(sim.fighters[1].state == S.SPLAT and sim.fighters[1].extender == 1, "the wall holds the body and is used up for this combo")
			var hits: int = 0
			for i in 200:
				sim.step(RP if i % 5 == 0 else 0, 0)
				hits += 1 if has_event(sim, "hit") else 0
			check(hits >= 1 and hits <= 5, "it can be hit there, but not for ever (%d)" % hits)
	for kind: String in ["arena_3d", "classic_2d"]:
		var id: String = "tove" if kind == "arena_3d" else "suna"
		var moved: Array[int] = []
		for at_wall: bool in [false, true]:
			var sim := bout(kind, id, id, 700)
			if at_wall:
				sim.fighters[1].x = sim.rules.half_x
				sim.fighters[0].x = sim.rules.half_x - 700
				sim.step(0, 0)
			var x: int = sim.fighters[0].x
			do_move(sim, sim.fighters[0].data.get_move("cross" if kind == "arena_3d" else "light_punch"), 4)
			hold(sim, 5, 0, 40, 4)
			moved.append(sim.fighters[0].x - x)
			check(absi(sim.fighters[1].x) <= sim.rules.half_x, "%s: nobody leaves the arena" % kind)
		check(moved[0] == 0 and moved[1] < -80, "%s: with the back to the wall the push goes to the attacker (%d and %d mm)" % [kind, moved[0], moved[1]])
	var sim := bout("classic_2d", "suna", "bram", 3000)
	for i in 120:
		sim.step(FightInput.LEFT, FightInput.RIGHT)
	check(sim.gap == sim.rules.max_gap, "2D: the picture holds both, never more than %d mm apart (%d)" % [sim.rules.max_gap, sim.gap])


## Lying down and four ways to stand up.
func _floor() -> void:
	for row: Array in [[5, 0, S.GETUP, "waiting"], [6, 0, S.GETUP, "forward"], [8, 0, S.ROLL, "roll in"], [2, 0, S.ROLL, "roll out"], [4, 0, S.ROLL, "roll back"], [5, RK, S.ATTACK, "kick"]]:
		var sim := bout("arena_3d", "tove", "idris", 750)
		var they: FightBody = sim.fighters[1]
		FightAct.start(sim, sim.fighters[0], sim.fighters[0].data.place("beacon"), true)
		for i in 120:
			sim.step(0, bits(sim, 1, 6))
			if they.state == S.DOWN:
				break
		var z: int = they.z
		var steps: int = 0
		while they.state == S.DOWN and steps < 100:
			sim.step(0, bits(sim, 1, row[0], row[1] if steps % 4 == 0 else 0))
			steps += 1
		check(they.state == row[2] and (steps > 50) == (row[3] == "waiting"), "on the floor, %s: %s after %d steps" % [row[3], they.state_name(), steps])
		hold(sim, 5, 0, 30)
		if row[3].begins_with("roll ") and row[0] != 4:
			check(absi(they.z - z) > 500, "and rolls %d mm to the side" % (they.z - z))
	var sim := bout("arena_3d", "tove", "idris", 750)
	var they: FightBody = sim.fighters[1]
	FightAct.start(sim, sim.fighters[0], sim.fighters[0].data.place("beacon"), true)
	for i in 90:
		sim.step(0, bits(sim, 1, 6, LP if i > 25 and i % 6 == 0 else 0))
		if has_event(sim, "quick"):
			break
	check(has_event(sim, "quick") and they.state == S.GETUP, "a button at the landing gives a quick rise")
	sim = bout("arena_3d", "tove", "idris", 750)
	they = sim.fighters[1]
	FightAct.start(sim, sim.fighters[0], sim.fighters[0].data.place("beacon"), true)
	hold(sim, 5, 0, 25, 6)
	hold(sim, 5, 0, 50)
	var hp: int = they.hp
	they.x = sim.fighters[0].x + 800
	for id: String in ["jab", "dock_hammer", "dock_hammer"]:
		they.t = 0
		FightAct.start(sim, sim.fighters[0], sim.fighters[0].data.place(id), true)
		hold(sim, 5, 0, 35)
	check(they.state == S.DOWN and hp - they.hp == 15, "someone on the floor is hit once, and only by a move made for it (%d)" % (hp - they.hp))


func _lantern() -> void:
	var sim := bout("arena_3d", "tove", "idris", 750)
	var me: FightBody = sim.fighters[0]
	var they: FightBody = sim.fighters[1]
	hold(sim, 5, FightInput.AUX1, 2, 4)
	check(until(sim, "glow", 30, 5, 4) > 0 and me.glow == 600, "the lantern is lit")
	hold(sim, 5, 0, 50, 4)
	check(me.marks == 1, "a touch with it burning leaves a mark, guarded or not")
	var hp: int = they.hp
	apart_by(sim, 750)
	do_move(sim, me.data.get_move("boot"), 4)
	hold(sim, 5, 0, 50, 4)
	check(me.marks == 2 and they.hp < hp, "guarding hurts a little now (%d)" % (hp - they.hp))
	apart_by(sim, 750)
	do_move(sim, me.data.get_move("elbow"), 4)
	hold(sim, 5, 0, 50, 4)
	apart_by(sim, 750)
	hold(sim, 5, RP | LK, 2, 6)
	check(me.move_name() == "snuff" and me.glow == 0, "the same buttons put it out")
	check(until(sim, "launch", 30, 5, 6) > 0 and me.marks == 0, "with three marks that is a launcher")
	hold(sim, 5, 0, 150)
	hold(sim, 5, RP | LK, 2)
	hold(sim, 5, 0, 3)
	check(me.move_name() != "lantern", "only once a round")


func _super_and_anger() -> void:
	var sim := bout("arena_3d", "tove", "idris", 750)
	hold(sim, 2, LP | RP, 2)
	check(sim.fighters[0].move_name() != "super", "no super without meter")
	sim = bout("arena_3d", "tove", "idris", 750)
	sim.fighters[0].meter = 1000
	hold(sim, 2, LP | RP, 1, 6)
	check(sim.fighters[0].move_name() == "super" and sim.fighters[0].meter == 0 and has_event(sim, "super") and sim.flash > 20, "with it the world stops for a moment")
	check(until(sim, "hit", 80, 5, 6) > 0 and sim.fighters[1].hp == sim.fighters[1].data.hp - 48, "and it hits hard")
	var lost: Array[int] = []
	for hp: int in [180, 40]:
		sim = bout("arena_3d", "tove", "idris", 750)
		sim.fighters[0].hp = hp
		do_move(sim, sim.fighters[0].data.get_move("anvil"), 6)
		until(sim, "hit", 40, 5, 6)
		lost.append(175 - sim.fighters[1].hp)
	check(lost[1] > lost[0] and lost[1] * 100 <= lost[0] * 112, "with little health left a hit does a tenth more: %d, %d" % lost)


func _classic() -> void:
	var sim := bout("classic_2d", "suna", "bram", 560)
	hold(sim, 5, LP, 1)
	var said: Array[String] = []
	var script: Array = [[2, 0, 3], [3, 0, 2], [6, RP, 2]]
	var at: int = 0
	var left: int = 0
	hold(sim, 5, 0, 4)
	for i in 90:
		if left == 0 and at < script.size():
			left = script[at][2]
			at += 1
		sim.step(bits(sim, 0, script[at - 1][0], script[at - 1][1]) if left > 0 else 0, 0)
		left = maxi(0, left - 1)
		for e: Dictionary in sim.events:
			said.append("%s:%s" % [e.id, e.get("move", e.get("hits", ""))])
	check(said.has("shot:") and said.has("hit:shot_heavy") and said.has("combo:2"), "a light punch is cancelled into a shot, two hits: %s" % str(said))
	sim = bout("classic_2d", "suna", "suna", 2600)
	for who: int in 2:
		FightAct.start(sim, sim.fighters[who], sim.fighters[who].data.place("shot_light"), true)
	check(until(sim, "clash", 60) > 0 and sim.shots.is_empty(), "two shots put each other out")
	sim = bout("classic_2d", "suna", "bram", 3400)
	FightAct.start(sim, sim.fighters[0], sim.fighters[0].data.place("shot_light"), true)
	hold(sim, 5, 0, 48)
	do_move(sim, sim.fighters[0].data.get_move("shot_heavy"))
	check(sim.shots.size() == 1 and sim.fighters[0].move_name() == "spindle", "one shot at a time")
	sim = bout("classic_2d", "suna", "bram", 700)
	FightAct.start(sim, sim.fighters[1], sim.fighters[1].data.place("heavy_punch"), true)
	hold(sim, 5, 0, 5)
	FightAct.start(sim, sim.fighters[0], sim.fighters[0].data.place("rise_heavy"), true)
	check(until(sim, "counter", 20) > 0 and sim.events[-1].who == 0, "the dragon goes through an attack")
	sim = bout("classic_2d", "bram", "suna", 600)
	do_move(sim, sim.fighters[0].data.get_move("grip_light"), 4)
	check(until(sim, "throw", 20, 5, 4) > 0 or has_event(sim, "throw"), "the big grip catches someone who guards")
	var hp: int = sim.fighters[1].hp
	for i in 90:
		sim.step(0, (LP | LK) if i % 3 == 0 else 0)
	check(hp - sim.fighters[1].hp == 170, "and there is no way out of it")
