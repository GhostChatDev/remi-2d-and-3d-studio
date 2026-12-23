extends TestKit
## Slopes: feet stay on the ground up, down and over the top, as fast as on the flat; nobody sticks or sinks in; stairs let you through from below.

const DOWN: int = ActInput.DOWN
const RIGHT: int = ActInput.RIGHT
const LEFT: int = ActInput.LEFT
const HILLS: Array = [
	"                                        ",
	"         /##\\        ,'',               ",
	"  P    ,'####\\     ,'####',             ",
	"##############################',,'##\\/##",
	"########################################"]
const STAIRS: Array = [
	"                    ",
	"       /----',      ",
	"      /       ',    ",
	"  P  /          ',  ",
	"####################"]

var dice := RandomNumberGenerator.new()


func run() -> void:
	await frames(1)
	dice.seed = 11
	_test_signs()
	_test_hills()
	await _test_hero()
	_test_stairs()
	_test_random_hills()
	_test_random_noise()
	await _test_foe_and_shapes()


func _map(rows: Array, tile: int = 16) -> ActMap:
	var m := ActMap.make(rows, tile)
	root.add_child(m)
	return m


func _body(at: Vector2, size: Vector2i = Vector2i(12, 24)) -> ActBody:
	var b := ActBody.new()
	b.size = size
	root.add_child(b)
	b.place(at)
	return b


func _test_signs() -> void:
	var m := _map(HILLS)
	check(m.kind(9, 1) == ActMap.RISE and m.kind(12, 1) == ActMap.FALL and m.kind(7, 2) == ActMap.RISE_LOW and m.kind(8, 2) == ActMap.RISE_HIGH and m.kind(23, 1) == ActMap.FALL_HIGH and m.kind(24, 1) == ActMap.FALL_LOW, "signs become slopes, and ,' and ', know their way")
	check(m.floor_at(9 * 16, 0) == 31 and m.floor_at(9 * 16 + 15, 0) == 16 and m.floor_at(7 * 16, 0) == 47 and m.floor_at(9 * 16 - 1, 0) == 32 and m.floor_at(3, 0) == 48, "floor_at() goes up a px in every px, on a gentle slope in every second one")
	check(m.floor_at(3, 60) == 60 and _lone_floor() == [12, ActMap.NONE], "floor_at() finds the next floor below, and says so when there is none")
	check(ActMap.problems(HILLS).is_empty() and ActMap.problems(["P,'',", "#####"]).is_empty() and ActMap.problems(["P,,'", "####"]).size() == 1 and ActMap.problems(["P,'/", "####"]).size() == 1, "problems() finds half a gentle slope, and slopes that do not meet")
	var s := _map(STAIRS)
	check(s.kind(7, 1) == ActMap.STAIR and s.kind(5, 3) == ActMap.STAIR and s.outline().size() == 1, "slopes that hang free are stairs")
	var area := 0.0
	var line := m.outline()[0]
	for i in line.size():
		area += line[i].cross(line[(i + 1) % line.size()]) * 0.5
	check(m.outline().size() == 1 and area == 256.0 * ("".join(HILLS).count("#") + 0.5 * ("".join(HILLS).count("/") + "".join(HILLS).count("\\")) + 1.0 * "".join(HILLS).count(",")), "outline() goes along the slopes: %d px" % area)
	m.free()
	s.free()


func _lone_floor() -> Array:
	var m := ActMap.make(["..", "-.", ".."], 12)
	var out := [m.floor_at(3, 5), m.floor_at(15, 5)]
	m.free()
	return out


## Over the hills and back, slow, running and dashing: always on the ground, always the same way in a step.
func _test_hills() -> void:
	var m := _map(HILLS)
	for speed: float in [0.4, 1.6, 2.75, 5.0]:
		for size: Vector2i in [Vector2i(12, 24), Vector2i(20, 30), Vector2i(44, 60)]:
			var b := _body(m.spawn("P"), size)
			var bad := {"air": 0, "off": 0, "slow": 0, "told": 0}
			b.moved.connect(func(_what: String, _how: Dictionary) -> void: bad.told += 1)
			for way: int in [1, -1]:
				var from := b.position.x
				var n := int(560.0 / speed)
				for i in n:
					b.vel = Vector2(speed * way, 0.0)
					b.move(b.vel)
					bad.air += int(not b.on_floor)
					bad.off += int(m.floor_at(int(b.position.x), int(b.position.y) - 3) != int(b.position.y))
				bad.slow += int(absf(absf(b.position.x - from) - n * speed) > 1.0)
			check(bad == {"air": 0, "off": 0, "slow": 0, "told": 0}, "%.2f px a step, %d px wide, over the hills and back: %s" % [speed, size.x, bad])
			b.free()
	m.free()


func _hero(m: ActMap, keys: Array) -> ActHero:
	var h := ActHero.new()
	h.feel = ActFeel.preset("blade")
	h.control = func() -> int: return keys[0]
	root.add_child(h)
	h.place(m.spawn("P"))
	return h


## The real hero with real buttons: runs, dashes and jumps on hills.
func _test_hero() -> void:
	var m := _map(HILLS)
	var keys := [RIGHT]
	var h := _hero(m, keys)
	var told: Array[String] = []
	var leans := {}
	h.moved.connect(func(what: String, _how: Dictionary) -> void: told.append(what))
	for i in 150:
		await physics_frame
		leans[h.on_slope] = true
		if i in [20, 60, 90]:
			keys[0] = RIGHT | ActInput.DASH
		elif i in [24, 64, 94]:
			keys[0] = RIGHT
	check(h.position.x > 330.0 and not "land" in told and not "jump" in told and told.count("dash") == 3, "the hero runs and dashes over the hills and never leaves the ground (x %d, %s)" % [h.position.x, told.filter(func(w: String) -> bool: return w != "step")])
	check(leans.size() == 3, "on_slope says 1, 0 and -1 on the way: %s" % [leans.keys()])
	h.place(Vector2(9 * 16 + 8, 24))
	keys[0] = RIGHT | ActInput.JUMP
	told.clear()
	for i in 60:
		await physics_frame
	check(h.on_floor and "jump" in told and "land" in told, "he jumps from a slope and lands")
	h.free()
	m.free()


func _test_stairs() -> void:
	var m := _map(STAIRS)
	var b := _body(m.spawn("P"))
	var top := 1000.0
	var air := 0
	for i in 260:
		b.vel = Vector2(1.0, 0.0)
		b.move(b.vel)
		air += int(not b.on_floor)
		top = minf(top, b.position.y)
	check(top == 16.0 and air == 0 and b.position == Vector2(300, 64), "up the stairs, along the landing and down the other side (highest %d, air %d, now %s)" % [top, air, b.position])
	b.place(Vector2(160, 64))
	for i in 130:
		b.vel = Vector2(-1.0, 0.0)
		b.move(b.vel)
	check(b.position == Vector2(30, 64), "under the stairs he comes through at the bottom: %s" % b.position)
	b.place(Vector2(7 * 16 + 4, 64))
	b.vel = Vector2(0.0, -6.0)
	var through := false
	for i in 60:
		b.vel.y += 0.3
		b.move(b.vel)
		through = through or b.position.y < 16.0
	check(through and b.on_floor and b.position.y == 27.0, "a jump from below goes through a stair, and lands on it (y %d)" % b.position.y)
	b.drop = 4
	b.on_floor = false
	for i in 40:
		b.drop = maxi(b.drop - 1, 0)
		b.vel.y += 0.3
		b.move(b.vel)
	check(b.position.y == 64.0, "down and jump goes through it again (y %d)" % b.position.y)
	b.free()
	m.free()
	m = _map(["      ", "   /##", "  /   ", "######"])
	b = _body(Vector2(60, 19))
	b.drop = 4
	b.vel.y = 1.0
	b.move(b.vel)
	check(b.on_floor and b.position.y == 19.0, "beside a wall a stair does not let him down: he would end up in the wall (y %d)" % b.position.y)
	b.free()
	m.free()


## 1500 lands by dice, hills, stairs and valleys without a wall: a walk to the end and back never leaves the ground.
func _test_random_hills() -> void:
	var bad := {"air": 0, "inside": 0, "short": 0}
	for n in 1500:
		var rows := _land(18, 7)
		var m := _map(rows)
		var b := _body(Vector2(10, m.floor_at(10, 0)), Vector2i([10, 12, 20][n % 3], 20))
		var speed: float = [1.6, 3.0, 5.5][(n / 3) % 3]
		var was: Dictionary = bad.duplicate()
		for way: int in [1, -1]:
			var steps := ceili(270.0 / speed)
			for i in steps:
				b.vel = Vector2(speed * way, 0.0)
				b.move(b.vel)
				bad.air += int(not b.on_floor)
			bad.inside += int(m.solid(b.box()))
			bad.short += int(absf(b.position.x - (280.0 if way > 0 else 10.0)) > 6.0)
		if bad != was and bad.short < 3:
			print("\n".join(rows), " ", bad, " at ", b.position)
		b.free()
		m.free()
	check(bad == {"air": 0, "inside": 0, "short": 0}, "1500 lands by dice, there and back: %s" % bad)


## Lines of a land: every tile goes on where the last one ended.
func _land(wide: int, high: int) -> Array:
	var rows: Array = []
	for y in high:
		rows.append(" ".repeat(wide))
	var y := dice.randi_range(3, high - 1)                       # the row with the ground
	var x := 0
	while x < wide:
		var what := dice.randi() % 6
		var piece := "#"
		if x > 1 and x < wide - 3:
			if what == 1 and y > 3:
				piece = "/"
				y -= 1
			elif what == 2 and y < high - 1:
				piece = "\\"
			elif what == 3 and y > 3:
				piece = ",'"
				y -= 1
			elif what == 4 and y < high - 1:
				piece = "',"
		for i in piece.length():
			rows[y] = (rows[y] as String).left(x) + piece[i] + (rows[y] as String).substr(x + 1)
			for below in range(y + 1, high):
				rows[below] = (rows[below] as String).left(x) + "#" + (rows[below] as String).substr(x + 1)
			x += 1
		if piece in ["\\", "',"]:
			y += 1
	return rows


## 500 maps of signs by dice, and a body that runs, jumps and drops in them: it is never in the ground, and what it stands on holds.
func _test_random_noise() -> void:
	var bad := {"inside": 0, "stuck": 0}
	for n in 500:
		var rows: Array = []
		for y in 7:
			var line := ""
			for x in 14:
				line += " " if y < 2 else "  #/\\,'-%/\\#"[dice.randi() % 12]
			rows.append(line)
		rows.append("#".repeat(14))
		var m := _map(rows)
		var b := _body(Vector2(30 + dice.randi() % 160, 24), Vector2i(10, 18))
		b.corner = 4
		var way := 1
		var was: Dictionary = bad.duplicate()
		for i in 120:
			if dice.randi() % 20 == 0:
				way = -way
			if b.on_floor and dice.randi() % 12 == 0:
				if dice.randi() % 2 == 0:
					b.vel.y = -5.0
				else:
					b.drop = 4
			b.drop = maxi(b.drop - 1, 0)
			b.vel = Vector2(way * 2.2, minf(b.vel.y + 0.3, 6.0))
			b.move(b.vel)
			bad.inside += int(m.solid(b.box()))
		for side: int in [-1, 1]:              # what holds him must be a wall: 2 px higher he would still be in it
			b.vel = Vector2.ZERO
			if b.wall_near(side) and not m.solid(Rect2i(b.box().position + Vector2i(side, -1), b.size)):
				bad.stuck += 1
		if bad != was and bad.inside < 200:
			print("\n".join(rows), " ", bad, " at ", b.position)
		b.free()
		m.free()
	check(bad == {"inside": 0, "stuck": 0}, "500 maps of signs by dice: %s" % bad)


func _test_foe_and_shapes() -> void:
	var m := _map(["              ", "   /####\\     ", "  /######\\    ", "##############"])
	var b := _body(Vector2(56, 40))
	b.place(Vector2(56, m.floor_at(56, 0)))
	check(b.ground_ahead(1) and b.ground_ahead(-1) and not b.wall_near(1, 3) and not b.wall_near(-1, 3), "a foe sees ground before it on a slope, and no wall")
	b.free()
	await frames(3)
	var hits := [56, 136].map(func(x: int) -> float: return m.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x + 0.5, 0), Vector2(x + 0.5, 90))).get("position", Vector2.ZERO).y)
	check(absf(hits[0] - 23.5) < 0.6 and absf(hits[1] - 24.5) < 0.6, "rays and loose stones of the engine find the slope: %s" % [hits])
	m.free()
	m = _map(["   ", " / ", "## "])
	b = _body(Vector2(26, 30))
	check(not b.ground_ahead(1, 8), "but none where it ends")
	b.free()
	m.free()
