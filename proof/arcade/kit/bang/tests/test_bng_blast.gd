extends TestKit
## The blast in a world: it comes with all it needs, waits while the world stands still, spares the eyes, hurts whom it should, and goes.

var world: Node2D


func run() -> void:
	BngBlast.warm(["water"])
	check(BngSheet._of(BngSheet.HOME).filter(func(s: BngSheet) -> bool: return s.texture != null).map(func(s: BngSheet) -> String: return s.kind + " " + s.look) == ["water pixel"], "warm() loads the pictures of a kind before the first blast, and only those")
	world = Node2D.new()
	root.add_child(world)
	world.add_child(ActJuice.new())
	world.add_child(ActSolid.make(Rect2i(0, 100, 400, 40)))
	SndBox.forget_counts()
	await frames(1)
	await _all_of_it()
	await _waits()
	await _chain()
	await _eyes()
	await _hurts()
	await _words()
	await _sizes()
	await _wide()


func _blasts() -> Array:
	return world.get_children().filter(func(n: Node) -> bool: return n is BngBlast and not n.is_queued_for_deletion())


func _all_of_it() -> void:
	var b := BngBlast.at(world, Vector2(200, 100), {"kind": "fuel"})
	var marks := world.get_children().filter(func(n: Node) -> bool: return n is BngMark)
	check(b.sheet.look == "pixel" and b.bright and marks.size() == 1 and marks[0].position.y == 100, "a fuel blast lights up and burns a mark into the floor")
	check(ActJuice.current.trauma > 0.5 and ActJuice.current.veil > 0.0 and FxWind.at(230) > 1.0 and SndBox.count("blast_fuel") == 1, "it shakes, flashes, blows and asks for its sound")
	check(BngStorm.on(world).alive() > 20, "and throws %d bits" % BngStorm.on(world).alive())
	var n := 0
	while is_instance_valid(b) and n < 200:
		await frames(1)
		n += 1
	check(absi(n - 93) <= 1, "it is gone after %d steps" % n)
	var high := BngBlast.at(world, Vector2(200, 20), {"kind": "ground"})
	check(world.get_children().filter(func(m: Node) -> bool: return m is BngMark).size() == 1, "in the air it leaves no mark")
	high.free()
	var gap := BngMark.on_floor(world, Vector2(395, 100), 20.0)
	check(gap.bars.all(func(v: Vector3) -> bool: return v.x + 395 < 400), "a mark ends where the floor ends")
	var quiet := SndBox.count("blast_small")
	BngBlast.at(world, Vector2(50, 50), {"quiet": true}).free()
	check(SndBox.count("blast_small") == quiet, "quiet: only the picture")


func _waits() -> void:
	var b := BngBlast.at(world, Vector2(100, 50), {"kind": "small"})
	await frames(3)
	var at_ := b.step
	ActStep.freeze(6)
	await frames(5)
	check(b.step <= at_ + 1, "while a hit holds the time it holds too")
	await frames(6)
	check(b.step >= at_ + 4, "and then goes on")
	var fire := BngBlast.at(world, Vector2(100, 100), {"kind": "burn"})
	await frames(120)
	check(is_instance_valid(fire), "a flame burns on")
	fire.stop(10)
	await frames(12)
	check(not is_instance_valid(fire), "until somebody puts it out")
	FxWind.base = 1.5
	var smoke := BngBlast.at(world, Vector2(100, 100), {"kind": "plume"})
	await frames(300)
	var top := smoke.stands() * Vector2(0, -100)
	check(smoke.stands().origin == Vector2.ZERO and top.x > 20.0 and top.x < 65.0, "smoke leans with the wind, 100 px up it is %.0f px aside, and it stays where it burns" % top.x)
	FxWind.base = 0.0
	for i in 60:
		smoke.position.x += 1.5
		await frames(1)
	check((smoke.stands() * Vector2(0, -100)).x < -10.0, "and stays behind when it is carried")
	smoke.free()


func _chain() -> void:
	var before := _blasts().size()
	var away := Rect2(1100, 340, 90, 60)
	var far := BngBlast.chain(world, away, 9, 10) as BngBlast.Chain
	check(far.later.all(func(l: Dictionary) -> bool: return away.has_point(l.at) or l.at.y == away.end.y), "every small one goes off on it, also far from the corner of the world")
	far.free()
	BngBlast.chain(world, Rect2(100, 40, 90, 60), 7, 40)
	var came: Array[int] = []
	var seen := {}
	for i in 45:
		await frames(1)
		for b: BngBlast in _blasts():
			if not seen.has(b.get_instance_id()):
				seen[b.get_instance_id()] = b
				came.append(i)
	check(before == 0 and came.size() == 8 and came[7] >= 39 and came[7] <= 42, "a chain: seven small ones over 40 steps, then the big one: %s" % [came])
	check(came[1] - came[0] > came[6] - came[5], "faster and faster")
	var last: BngBlast = seen.values()[-1]
	check(last.kind == "fuel" and last.position == Vector2(145, 100), "the last one stands on the lower edge of the place")
	await frames(100)


func _eyes() -> void:
	await frames(60)
	var bright := 0
	for i in 8:
		bright += int(BngBlast.at(world, Vector2(200, 50), {"kind": "air"}).bright)
		await frames(4)
	check(bright == 3, "of eight big ones within a second %d flash" % bright)
	await frames(70)
	ActJuice.calm = true
	var b := BngBlast.at(world, Vector2(200, 50), {"kind": "air"})
	check(not b.bright and ActJuice.current.trauma == 0.0 and BngBlast.seen(b.sheet, 0) >= 4, "with calm: no light, no shake, and it begins after the flash")
	ActJuice.calm = false
	await frames(80)


class Taker extends RefCounted:
	var got: Array[Dictionary]
	func take(hit: Dictionary) -> String:
		got.append(hit)
		return "hit"


func _hurts() -> void:
	var who: Array[Taker] = [Taker.new(), Taker.new(), Taker.new()]
	for i in 3:
		var body := ActBody.new()
		body.position = Vector2([170, 225, 300][i], 100)
		world.add_child(body)
		body.add_child(ActBox.make(body, ActBox.FOE, who[i].take))
	await frames(1)
	BngBlast.at(world, Vector2(200, 80), {"kind": "ground", "team": ActBox.HERO, "damage": 4, "reach": 40})
	check(who[0].got.size() == 1 and who[1].got.size() == 1 and who[2].got.is_empty(), "it hurts who is within reach, once")
	check(who[0].got.size() == 1 and who[0].got[0].dir == -1 and who[1].got[0].dir == 1 and who[0].got[0].damage == 4, "and throws them away from it, to both sides")
	await frames(80)


## A picture of pixels is never stretched. It comes in the nearest size there is, light, bits and reach with it, and one warning says how to get another.
func _sizes() -> void:
	var drawn := func(kind: String, size: int) -> BngBlast: return BngBlast.at(world, Vector2(200, 40), {"kind": kind, "size": size, "look": "pixel"})
	for want: Array in [["fuel", 64, 64], ["fuel", 40, 40], ["fuel", 46, 40], ["small", 13, 16], ["small", 24, 24], ["small", 44, 40], ["fuel", 100, 64]]:
		Engine.print_error_messages = false
		var b: BngBlast = drawn.call(want[0], want[1])
		Engine.print_error_messages = true
		var glow: Array = b.get_children().filter(func(n: Node) -> bool: return n is BngBlast.Glow)
		var lit: float = BngKinds.ALL[want[0]].light * want[2] / float(BngKinds.ALL[want[0]].size)
		check(b.sheet.size == want[2] and b.big == 1.0 and (glow.is_empty() or is_equal_approx(glow[0].scale.x * 64.0, lit)), "%s asked with %d px is drawn with %d, its light too" % want)
		b.free()
		await frames(21)
	Engine.print_error_messages = false
	drawn.call("fuel", 100).free()
	Engine.print_error_messages = true
	check(BngBlast._told.keys() == ["fuel 100"], "only a size that nothing near was baked for is told, and once: %s" % [BngBlast._told.keys()])
	await frames(70)


## A 3D world: the same pictures on a board that turns to the camera.
func _words() -> void:
	var room := Node3D.new()
	root.add_child(room)
	await frames(70)
	var b := BngBoard.at(room, Vector3(0, 1, 0), {"kind": "air", "size": 2.0})
	check(b.lamp != null and (b.mesh as QuadMesh).size.y == 4.0, "in 3D it has a lamp and its size in metres")
	await frames(80)
	check(not is_instance_valid(b), "and goes too")
	var on := BngBoard.at(room, Vector3(0, 0, 0), {"kind": "fuel", "size": 2.0})
	var foot: float = on._paint.get_shader_parameter("foot") - on.sheet.middle.y / on.sheet.side
	check(foot >= 0.0 and foot < 0.04 and on._paint.get_shader_parameter("near") > 0.8, "its round foot ends at the floor and the floor does not cut through it")
	check(on.bits != null and on.bits.multimesh.instance_count == 28 and is_equal_approx(on.bits.material_override.get_shader_parameter("ground"), 0.0), "28 sparks and splinters fly out of it and come down on the floor")
	var marks: Array = room.get_children().filter(func(n: Node) -> bool: return n is BngBoard.Mark)
	check(marks.size() == 1 and absf((marks[0].mesh as PlaneMesh).size.x - 2.0 * 2.0 * 0.62 * 1.3) < 0.01, "and leaves a burnt mark on the floor, as wide as it was")
	await frames(110)
	check(not is_instance_valid(on) and is_instance_valid(marks[0]), "the mark stays")
	for i in BngBoard.MARKS + 3:
		BngBoard.at(room, Vector3(i, 0, 0), {"kind": "ground"})
	await frames(2)
	check(room.get_children().filter(func(n: Node) -> bool: return n is BngBoard.Mark).size() == BngBoard.MARKS, "but no more than %d of them" % BngBoard.MARKS)
	check(BngBoard.at(room, Vector3.ZERO, {"kind": "ground", "quiet": true}).bits == null, "a quiet one is only the picture")
	room.free()


## What is 240 px wide goes up from one end to the other, not only in its middle.
func _wide() -> void:
	for want: Array in [[70, 1, 1], [240, 2, 4]]:
		var c := BngBlast.chain(world, Rect2(100, 0, want[0], 80), 0, 10, {"size": 64, "look": "painted"}) as BngBlast.Chain
		var big := c.later.filter(func(l: Dictionary) -> bool: return l.words.kind == "fuel")
		var covered := 0
		for x: int in want[0]:
			covered += int(big.any(func(l: Dictionary) -> bool: return absf(l.at.x - 100 - x) <= l.words.size * 0.75))
		check(big.size() >= want[1] and big.size() <= want[2] and covered >= want[0] * 0.9, "%d px wide: %d large ones and %d small ones, over %d px" % [want[0], big.size(), c.later.size() - big.size(), covered])
		c.free()
	var high := BngBlast.chain(world, Rect2(100, 0, 240, 200), 0, 10, {"size": 64, "look": "painted"}) as BngBlast.Chain
	var up := high.later.filter(func(l: Dictionary) -> bool: return l.words.kind == "air" and l.at.y > 20.0 and l.at.y < 110.0)
	check(up.size() >= 2 and high.later.all(func(l: Dictionary) -> bool: return l["in"] <= high.later[-1]["in"]), "what is 200 px high burns above too: %d in the air" % up.size())
	high.free()
	await frames(1)
