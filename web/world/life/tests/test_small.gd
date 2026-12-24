extends SceneTree
## Rules of train, ferry and birds, without a screen:  godot --headless -s test_small.gd
const Ride := preload("../city_ride.gd")
const Birds := preload("../city_birds.gd")
const DT: float = 1.0 / 30.0
var bad: PackedStringArray = []


func ok(what: String, yes: bool, more: Variant = "") -> void:
	print(("ok   " if yes else "BAD  ") + what + "  " + str(more))
	if not yes:
		bad.append(what)


func _initialize() -> void:
	var train: Node3D = Ride.new()
	train.speed = 14.0
	train.rest = Vector2(10, 20)
	var rides := 0
	var pauses := []
	var gap := 0.0
	var jump := 0.0
	var was_riding := false
	var was := Vector3.ZERO
	for i in 18000:
		train.run(DT)
		if train.riding:
			if not was_riding:
				rides += 1
				pauses.append(gap)
				gap = 0.0
			else:
				jump = maxf(jump, train.position.distance_to(was) / DT)
			was = train.position
		else:
			gap += DT
		was_riding = train.riding
	ok("the train passes again and again", rides > 15 and rides < 40, "%d times in ten minutes" % rides)
	ok("it rests between the rides", pauses.slice(1).min() > 9.0 and pauses.max() < 21.0, "%.0f to %.0f s" % [pauses.slice(1).min(), pauses.max()])
	ok("it never jumps in sight", jump < 14.3, "%.1f m/s" % jump)
	train.free()

	var ferry: Node3D = Ride.new()
	ferry.from = Vector3(0, 0, -120)
	ferry.to = Vector3(0, 0, 120)
	ferry.speed = 5.0
	ferry.halt = 0.5
	ferry.halt_s = 10.0
	ferry.go()
	var stands := 0.0
	var stop := Vector3.ZERO
	var pull := 0.0
	var v := 5.0
	for i in 6000:
		ferry.run(DT)
		if not ferry.riding:
			break
		pull = maxf(pull, absf(ferry.now_speed - v) / DT)
		v = ferry.now_speed
		if v < 0.01:
			stands += DT
			stop = ferry.position
	ok("the ferry stops at its pier and goes on", absf(stands - 10.0) < 0.5 and absf(stop.z) < 0.2 and not ferry.riding, "%.1f s at %s" % [stands, stop])
	ok("it brakes softly", pull < 2.0, "%.2f m/s2" % pull)
	ferry.free()

	var b: Node3D = Birds.new()
	b.add_ring(Vector3(0, 20, 0), 12.0, 9)
	b.add_ground(Vector3(0, 0.15, 0), 2.0, 8)
	b.add_ground(Vector3(25, 0.15, 4), 2.0, 0)
	b.add_ground(Vector3(-22, 0.15, 9), 2.0, 0)
	var hero := Node3D.new()
	hero.position = Vector3(30, 0, 30)
	b.shy_of = [hero]
	var fast := 0.0
	var under := 0
	var near := 0
	var flew := 0
	var last := {}
	for i in 9000:
		if i > 600:                                          # the hero walks through them
			hero.position = Vector3(cos(i * 0.0015) * 24.0, 0, sin(i * 0.0021) * 8.0)
		b.run(DT)
		for k in b.birds.size():
			var q: Object = b.birds[k]
			if last.has(k):
				fast = maxf(fast, (last[k] as Vector3).distance_to(q.at) / DT)
			last[k] = q.at
			if q.home >= 0:
				under += 1 if q.at.y < 0.14 else 0
				if q.fly < 0.0 and Vector2(q.at.x - hero.position.x, q.at.z - hero.position.z).length() < 1.6:
					near += 1
				if q.fly >= 0.0 and q.fly < 0.02:
					flew += 1
	ok("birds never jump", fast < 16.0, "fastest %.1f m/s" % fast)
	ok("no bird in the ground", under == 0)
	ok("they do not let the hero step on them", near == 0, near)
	ok("they do fly up", flew > 8, flew)
	hero.free()
	b.free()
	print("GOOD" if bad.is_empty() else "BAD: " + ", ".join(bad))
	quit(0 if bad.is_empty() else 1)
