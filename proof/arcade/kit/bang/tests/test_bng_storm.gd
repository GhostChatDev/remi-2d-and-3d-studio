extends TestKit
## The loose bits: they fall, bounce, rest on the ground, go in time, never more than there is room for, and cost next to nothing.

var world: Node2D
var landed: Array = []


func run() -> void:
	world = Node2D.new()
	root.add_child(world)
	world.add_child(ActSolid.make(Rect2i(-400, 200, 800, 40)))
	world.add_child(ActSolid.make(Rect2i(300, 0, 20, 200)))
	var shelf := ActSolid.make(Rect2i(40, 120, 60, 8))
	shelf.one_way = true
	world.add_child(shelf)
	await frames(1)
	await _falls()
	await _time()
	await _many()
	await _town()


## A level full of blocks and shelves costs no more than an empty one, and a shelf that is taken away lets what falls through. Own time of this thread.
func _town() -> void:
	var town := Node2D.new()
	root.add_child(town)
	var blocks: Array[ActSolid] = []
	for i in 40:
		blocks.append(ActSolid.make(Rect2i(1000 + i * 40, 150 - i % 3 * 30, 24, 8), i % 2 == 0))
		town.add_child(blocks[-1])
	town.add_child(ActSolid.make(Rect2i(900, 200, 1800, 40)))
	await frames(1)
	var s := BngStorm.on(town)
	s.set_physics_process(false)
	for i in 600:
		s.bit("shard", Vector2(1000 + i * 2.6, 60 + i % 50), Vector2(sin(i) * 3.0, -4.0 - cos(i * 7.0)))
	var took := INF
	for turn in 4:                                 # the best of four: other programs on the machine make it slower, never faster
		var start := _own_time()
		for i in 25:
			s._physics_process(0.0)
		took = minf(took, (_own_time() - start) / 25.0)
	check(took < 1.0, "among 40 blocks a step of 600 bits takes %.2f ms" % took)
	check(s._flies.count(1) < 500, "and they do come down there, %d still fly" % s._flies.count(1))
	town.free()
	await frames(1)


func _own_time() -> float:
	var f := FileAccess.open("/proc/self/schedstat", FileAccess.READ)          # on Linux what this thread worked, however busy the machine is
	return f.get_line().get_slice(" ", 0).to_float() / 1e6 if f != null else Time.get_ticks_usec() / 1000.0


func _falls() -> void:
	var s := BngStorm.on(world)
	check(BngStorm.on(world) == s, "one storm for a world")
	s.bounced.connect(func(what: String, place: Vector2, speed: float) -> void: landed.append([what, place, speed]))
	s.casing(Vector2(200, 150), Vector2(-1.4, -2.6))                          # 0: on the floor
	s.casing(Vector2(70, 100), Vector2(0.0, -2.0))                            # 1: on the shelf
	s.casing(Vector2(280, 150), Vector2(3.0, -2.0))                           # 2: against the wall
	s.bit("plate", Vector2(200, 199), Vector2(0.5, 14.0))                     # 3: into the floor at once
	var top := 999.0
	var deepest := 0.0
	var across := 0.0
	for i in 150:
		await frames(1)
		top = minf(top, s.place_of(0).y)
		for k in [0, 2, 3]:
			deepest = maxf(deepest, s.place_of(k).y)
		across = maxf(across, s.place_of(2).x)
	check(top < 135.0 and s.place_of(0).x < 180.0, "a shell flies up out of the gun and away: %.0f, %.0f" % [top, s.place_of(0).x])
	check(deepest <= 201.0 and across < 301.0, "nothing goes through the floor or the wall: %.1f, %.1f" % [deepest, across])
	check(landed.filter(func(l: Array) -> bool: return l[0] == "casing").size() >= 5, "they bounce more than once (%d)" % landed.size())
	check([0, 2, 3].all(func(k: int) -> bool: return s._flies[k] == 0 and absf(s.place_of(k).y - 199.0) < 1.1), "and come to rest on the floor")
	check(s._flies[1] == 0 and absf(s.place_of(1).y - 119.0) < 1.1, "one lies on the shelf that lets through from below")


func _time() -> void:
	var s := BngStorm.on(world)
	var step := s.now
	ActStep.freeze(5)
	await frames(4)
	check(s.now <= step + 1, "they hang in the air while a hit holds the time")
	await frames(10)
	s.spark(Vector2(200, 20), Vector2(1, 0))
	var i := (s._next - 1) % BngStorm.MOST
	await frames(45)
	check(s._dies[i] <= s.now and s._flies[i] == 0, "a spark is out after %d steps" % (s._dies[i] - s._born[i]))
	await frames(420)
	check(s.alive() == 0, "after 500 steps nothing is left on the floor")


func _many() -> void:
	var s := BngStorm.on(world)
	for i in 900:
		s.bit("shard", Vector2(20 + i % 260, 20 + i % 90), Vector2(sin(i) * 2.0, -4.0 - cos(i * 7.0)))
	check(s.alive() == BngStorm.MOST and s.multimesh.instance_count == 600, "never more than %d" % s.alive())
	var took: Array[int] = []
	s.set_physics_process(false)
	for i in 240:
		var start := Time.get_ticks_usec()
		s._physics_process(0.0)
		took.append(Time.get_ticks_usec() - start)
	var flying := took.slice(0, 100)
	flying.sort()
	check(flying[50] < 1000, "while all 600 fly and bounce, a step takes %d us (the middle of 100), %d at most" % [flying[50], flying[-1]])
	check(s._flies.count(1) < 60, "after four seconds they lie still, %d still fly" % s._flies.count(1))
