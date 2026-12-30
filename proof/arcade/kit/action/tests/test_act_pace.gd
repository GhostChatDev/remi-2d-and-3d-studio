extends TestKit
## Whoever is slow gets a smaller picture until it goes; a single stutter changes nothing; what the player has set stays.

var told: Array[int] = []


func looks(p: ActPace, ms: float, many: int = 1) -> void:
	for i in many * ActPace.LOOK:
		p.times(ms / 1000.0)


func run() -> void:
	ActPace.again()
	ActPace.level = 0
	var view := ActPixelView.new(Vector2i(1920, 1080))
	root.add_child(view)
	var p := ActPace.on(view, func(l: int) -> void: told.append(l))
	p.set_process(false)
	check(told == [0] and view.small.size == Vector2i(1920, 1080), "at once: everything")
	p._n = 0
	looks(p, 16.6, 5)
	looks(p, 21.0)
	looks(p, 16.6)
	check(ActPace.level == 0, "one bad look is bad luck")
	looks(p, 50.0)
	check(ActPace.level == 1 and told == [0, 1] and view.small.size == Vector2i(1498, 843), "three times too slow: smaller at once, %s" % view.small.size)
	check(view.size == Vector2i(1920, 1080) and view.small.size_2d_override == view.size, "and whoever stands in it measures as before")
	p._n = 0
	looks(p, 16.6, 30)
	check(ActPace.level == 1, "a level that was too much is not tried again")
	looks(p, 50.0)
	p._n = 0
	looks(p, 50.0)
	p._n = 0
	check(ActPace.level == 3 and ActPace.goal() == 60, "down to the least")
	looks(p, 30.0)
	check(ActPace.goal() == 30 and Engine.max_fps == 33, "still too slow: an even 30")
	p._n = 0
	looks(p, 33.3, 20)
	check(ActPace.level == 3, "that holds")
	ActPace.choice = "high"
	ActPace.again()
	p.use()
	check(ActPace.level == 0 and view.part == 1.0 and Engine.max_fps == 0, "HIGH is high, whatever it costs")
	ActPace.choice = "low"
	ActPace.most = 30
	p.use()
	check(ActPace.level == 3 and Engine.max_fps == 33, "LOW with 30")
	ActPace.choice = "auto"
	ActPace.most = 60
	ActPace.again()
	view.queue_free()
	await frames(2)
	check(Engine.max_fps == 0, "whoever goes leaves no brake behind")
