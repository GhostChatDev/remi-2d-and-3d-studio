extends SceneTree
## Rules of the cars, without a screen:  godot --headless -s test_traffic.gd  [-- minutes [cars [seeds]]]
## Ten minutes in our street: never two cars in each other, none through red, nobody run over, nobody stuck, all braking soft.
const Traffic := preload("../city_traffic.gd")
const Signals := preload("../city_signals.gd")
const Plan := preload("../street/plan.gd")
const DT: float = 1.0 / 30.0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var minutes := float(a[0]) if a.size() > 0 else 10.0
	var count := int(a[1]) if a.size() > 1 else 16
	var seeds := int(a[2]) if a.size() > 2 else 1
	var bad: PackedStringArray = []
	for k in seeds:
		bad.append_array(street(minutes, count, 3 + k))
	bad.append_array(no_lights())
	bad.append_array(shapes())
	bad.append_array(wheels())
	print("GOOD" if bad.is_empty() else "BAD: " + ", ".join(bad.slice(0, 6)))
	quit(0 if bad.is_empty() else 1)


## Do two cars overlap? Two turned boxes, asked along their four sides.
static func touch(a: Object, b: Object, less: float = 0.0) -> bool:
	var to: Vector3 = b.pose.origin - a.pose.origin
	for axis: Vector3 in [a.pose.basis.x, a.pose.basis.z, b.pose.basis.x, b.pose.basis.z]:
		var reach := 0.0
		for c: Object in [a, b]:
			reach += absf(axis.dot(c.pose.basis.x)) * (c.wide / 2.0 - less) + absf(axis.dot(c.pose.basis.z)) * (c.long / 2.0 - less)
		if absf(axis.dot(to)) > reach:
			return false
	return true


func street(minutes: float, count: int, seed_: int) -> PackedStringArray:
	var bad: PackedStringArray = []
	var s: Node3D = Signals.new()
	Plan.lights(s)
	var t: Node3D = Traffic.new()
	Plan.lanes(t)
	t.signals = s
	t.fill(count, seed_)
	# people on two crossings while they may; and a careless player who walks over the road where he likes, and sometimes stays there
	var walkers: Array[Vector3] = []
	for i in 6:
		walkers.append(Vector3(8, 0, -6.8 + i * 0.3) if i < 3 else Vector3(8.6 - i * 0.3, 0, 4))
	var side: Array[float] = [-1, -1, -1, -1, -1, -1]
	t.people = func() -> PackedVector3Array: return PackedVector3Array(walkers)
	var hero := Node3D.new()
	t.player = hero
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_
	hero.position = Vector3(8.5, 0, -30)
	var hero_goal := Vector3.INF
	var hero_rests := 5.0
	var touches := 0
	var red := 0
	var over := 0
	var worst := 0.0
	var longest := 0.0
	var arrived := 0
	var was_lane := {}
	var was_away := {}
	var spent := 0
	var steps := int(minutes * 1800.0)
	var turned := 0
	var most_turn := 0.0
	var was_nose := {}
	var jump := 0.0
	var was_at := {}
	var stood := 0.0
	var hard := 0
	for i in steps:
		s.run(DT)
		# people: start at green, walk over, wait
		for k in walkers.size():
			var axis := 0 if k < 3 else 2
			var from: float = [7.4, -7.9, 3.8, -9.8][0 if k < 3 else 2]
			var to: float = [7.4, -7.9, 3.8, -9.8][1 if k < 3 else 3]
			var p := walkers[k]
			if side[k] < 0.0:
				if s.state("walk") == s.GO and k % 3 == i % 3:
					side[k] = 0.0
			else:
				side[k] = minf(1.0, side[k] + 1.25 * DT / absf(from - to))
				if side[k] >= 1.0 and s.state("walk") == s.STOP:
					side[k] = -1.0
			var goes := p
			goes[axis] = lerpf(from, to, maxf(0.0, side[k]))
			if t.hits(goes, 0.35) and side[k] >= 0.0:
				side[k] -= 1.25 * DT / absf(from - to)       # nobody walks into the side of a car
			else:
				walkers[k] = goes
		# the player: over Lantern Av or Harbor St anywhere, as soon as no car is nearer than it can brake
		if t.hits(hero.position + (hero_goal - hero.position).limit_length(0.1) if hero_goal != Vector3.INF else hero.position, 0.3):
			pass                                             # he cannot walk into the side of a car that goes past
		elif hero_goal != Vector3.INF:
			hero.position = hero.position.move_toward(hero_goal, 1.6 * DT)
			if hero_rests > 0.0 and absf(hero.position.x if absf(hero_goal.x) > 7.0 else hero.position.z + 3.0) < 2.5:
				hero.position -= (hero_goal - hero.position).limit_length(1.6 * DT)        # stands in the middle for a while
				hero_rests -= DT
				stood += DT
			elif hero.position == hero_goal:
				hero_goal = Vector3.INF
				hero_rests = dice.randf_range(3.0, 14.0)
		else:
			hero_rests -= DT
			if hero_rests <= 0.0:
				var over_main := absf(hero.position.x) > 7.0 and absf(hero.position.z + 3.0) > 12.0
				var goal := Vector3(-hero.position.x, 0, hero.position.z) if over_main else Vector3(8.5, 0, -30)
				var free := true
				var c := hero.position
				while c.distance_to(goal) > 0.5:
					c = c.move_toward(goal, 1.0)
					if t.comes_in(c, 1.6) < 4.5 or t.hits(c, 1.2):
						free = false
				if free:
					hero_goal = goal
					hero_rests = 6.0 if dice.randf() < 0.3 else 0.0
		var t0 := Time.get_ticks_usec()
		t.run(DT)
		spent += Time.get_ticks_usec() - t0
		for k in t.cars.size():
			var c: Object = t.cars[k]
			if c.away >= 0.0:
				was_away[k] = true
				was_at.erase(k)
				was_nose.erase(k)
				if was_lane.has(k):
					arrived += 1
				was_lane.erase(k)
				continue
			if was_lane.has(k) and was_lane[k] != c.lane:
				if was_lane[k].group != "" and s.state(was_lane[k].group) == s.STOP:
					red += 1
					bad.append("a car went at red at %.1f s" % (i * DT))
				turned += 1 if c.lane.bend != 0 else 0
			was_lane[k] = c.lane
			hard += 1 if -c.a > 5.0 else 0
			worst = maxf(worst, -c.a)
			longest = maxf(longest, c.waits)
			if was_at.has(k):
				jump = maxf(jump, (was_at[k] as Vector3).distance_to(c.pose.origin) / DT)
				most_turn = maxf(most_turn, (was_nose[k] as Vector3).angle_to(c.pose.basis.z) / DT)
			was_at[k] = c.pose.origin
			was_nose[k] = c.pose.basis.z
			for m in range(k + 1, t.cars.size()):
				var o: Object = t.cars[m]
				if o.away < 0.0 and c.pose.origin.distance_squared_to(o.pose.origin) < 36.0 and touch(c, o):
					touches += 1
					if touches < 3:
						bad.append("cars %d and %d touch at %.1f s, at %s" % [k, m, i * DT, c.pose.origin])
			for p: Vector3 in walkers + [hero.position]:
				var to := p - (c.pose.origin as Vector3)
				if absf(to.dot(c.pose.basis.x)) < c.wide / 2.0 + 0.2 and absf(to.dot(c.pose.basis.z)) < c.long / 2.0 + 0.2 and c.v > 0.05:
					over += 1
					if over < 3:
						bad.append("somebody is run over at %.1f s at %s, speed %.1f" % [i * DT, p, c.v])
	print("TRAFFIC %.0f minutes, %d cars, seed %d: overlaps %d, through red %d, run over %d, hardest braking %.1f m/s2, longest wait %.0f s, arrived %d, turned a corner %d times, fastest %.1f m/s, fastest turning %.0f degrees/s, %.3f ms a step" % [minutes, count, seed_, touches, red, over, worst, longest, arrived, turned, jump, rad_to_deg(most_turn), spent / 1000.0 / steps])
	print("        the player stood in the road for %.0f s; braked harder than 5 m/s2 for %.1f s in all" % [stood, hard * DT])
	if longest > 110.0:
		bad.append("somebody waited %.0f s" % longest)
	if arrived < minutes * count * 0.35:
		bad.append("only %d cars arrived" % arrived)
	if turned < minutes * 2.0:
		bad.append("hardly anybody turns")
	if worst > 8.01 or hard * DT > minutes * 0.5:
		bad.append("braked too hard: %.1f m/s2, %.1f s" % [worst, hard * DT])
	if jump > 14.0:
		bad.append("a car jumped")
	if most_turn > deg_to_rad(75.0):
		bad.append("a car spun round with %.0f degrees a second" % rad_to_deg(most_turn))
	hero.free()
	s.free()
	t.free()
	return bad


## A crossing without any light, cars from four sides: who comes first goes first, nobody touches, all get through.
func no_lights() -> PackedStringArray:
	var bad: PackedStringArray = []
	var t: Node3D = Traffic.new()
	var ins: Array[int] = []
	var outs: Array[int] = []
	for k in 4:
		var b := Basis(Vector3.UP, k * PI / 2.0)
		ins.append(t.add_lane([b * Vector3(2, 0, 50), b * Vector3(2, 0, 8)]))
		outs.append(t.add_lane([b * Vector3(2, 0, -8), b * Vector3(2, 0, -50)]))
	for k in 4:
		for o in 4:
			if (o + 2) % 4 != k:
				t.join(ins[k], outs[o])
	t.fill(14, 9)
	var touches := 0
	var longest := 0.0
	var gone := 0
	var was := {}
	for i in 5400:
		t.run(DT)
		for k in t.cars.size():
			var c: Object = t.cars[k]
			if c.away >= 0.0:
				gone += 1 if was.get(k, false) else 0
				was[k] = false
				continue
			was[k] = true
			longest = maxf(longest, c.waits)
			for m in range(k + 1, t.cars.size()):
				if t.cars[m].away < 0.0 and touch(c, t.cars[m]):
					touches += 1
	print("NO LIGHTS three minutes, 14 cars: overlaps %d, longest wait %.0f s, arrived %d" % [touches, longest, gone])
	if touches > 0:
		bad.append("%d overlaps on a crossing without lights" % touches)
	if longest > 45.0 or gone < 60:
		bad.append("stuck on a crossing without lights")
	t.free()
	return bad


## The arcs are clean: no corner in them, and the lamps tell the truth.
func shapes() -> PackedStringArray:
	var bad: PackedStringArray = []
	var t: Node3D = Traffic.new()
	var a: int = t.add_lane([Vector3(0, 0, 40), Vector3(0, 0, 6)])
	var b: int = t.add_lane([Vector3(6, 0, 0), Vector3(40, 0, 0)])
	var j: int = t.join(a, b)
	var l: Object = t.lanes[j]
	var bend := 0.0
	for i in range(1, l.at.size() - 1):
		bend = maxf(bend, rad_to_deg((l.at[i] - l.at[i - 1]).angle_to(l.at[i + 1] - l.at[i])))
	if l.bend != 1 or absf(l.long - 6.0 * PI / 2.0) > 0.1 or bend > 6.0:
		bad.append("the arc is not clean: %.2f m long, %.1f degrees at one point" % [l.long, bend])
	t.add_kind("plain")
	t.fill(0)
	var c: Object = t._new_car(0)
	t.cars.append(c)
	t._enter(c, t.lanes[a], 6.0)
	var brake := false
	var right := false
	var steer := 0.0
	var off_line := 0.0
	for i in 400:
		t.run(DT)
		if c.away >= 0.0:
			break
		brake = brake or c.brakes
		right = right or (c.blinks == 1 and c.lane.id == a)
		steer = minf(steer, c.steer)
		if c.lane.id == j:
			off_line = maxf(off_line, absf((c.pose.origin - Vector3(6, 0, 6)).length() - 6.0) if c.pose.origin.x > 1.0 and c.pose.origin.z < 5.0 and c.pose.origin.x < 5.0 else 0.0)
	print("BEND brakes before it %s, blinks right before it %s, wheels turned by %.0f degrees, middle of the car at most %.2f m beside the arc" % [brake, right, rad_to_deg(steer), off_line])
	# the back wheels cut the corner, as they do on a true car: with this bend and these axles by half a metre
	if not brake or not right or steer > deg_to_rad(-15.0) or steer < deg_to_rad(-40.0) or off_line > 0.6:
		bad.append("the bend is not driven well")
	t.free()
	return bad


## The wheels made by code show their outside: a triangle that looks inward would be a hole.
func wheels() -> PackedStringArray:
	var bad: PackedStringArray = []
	var home: String = (get_script() as Script).resource_path.get_base_dir().get_base_dir()
	for row: Array in [["plain", ""], ["sedan", "res://made/car_sedan.glb"], ["van", "res://made/car_van.glb"]]:
		var k: Object = (load(home + "/car_body.gd") as Script).new(row[0], row[1], {})
		var a: Array = k.mesh("far").surface_get_arrays(0)
		var walls := [0, 0, 0, 0]
		var holes := 0
		for i in range(0, a[Mesh.ARRAY_INDEX].size(), 3):
			var v: Array = [0, 1, 2].map(func(q: int) -> int: return a[Mesh.ARRAY_INDEX][i + q])
			var wheel := int(a[Mesh.ARRAY_CUSTOM0][v[0] * 4 + 3] + 0.25) / 2
			if wheel == 0:
				continue
			var p: Array = v.map(func(q: int) -> Vector3: return a[Mesh.ARRAY_VERTEX][q])
			var side := -1.0 if wheel % 2 == 1 else 1.0
			var mid := Vector3(side * (k.half_wide - k.wheel_wide / 2.0), k.wheel_high, -k.front_axle if wheel < 3 else k.back_axle)
			var out: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])      # Godot shows the side from which the corners go round with the clock
			if out.dot((p[0] + p[1] + p[2]) / 3.0 - mid) < -1e-6:
				holes += 1
			if out.normalized().x * side > 0.99:
				walls[wheel - 1] += 1
		print("WHEELS %s: %d triangles look inward, outer sides %s" % [row[0], holes, walls])
		if holes > 0 or walls.min() < 20:
			bad.append("the wheels of %s have holes" % row[0])
	return bad
