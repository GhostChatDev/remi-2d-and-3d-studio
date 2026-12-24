extends SceneTree
## Rules of the people, without a screen:  godot --headless -s test_walkers.gd [-- minutes [people]]     (inside a game that has the light people)
## They live in our street with its cars and lights, and a player walks among them: nobody goes at red, nobody stands in another one,
## in a post, in a car or in the player, nobody is run over, nobody slides sideways, all get on.
const Traffic := preload("../city_traffic.gd")
const Signals := preload("../city_signals.gd")
const Plan := preload("../street/plan.gd")
const Walkers := preload("../city_walkers.gd")
const DT: float = 1.0 / 30.0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var minutes := float(a[0]) if a.size() > 0 else 10.0
	var count := int(a[1]) if a.size() > 1 else 40
	var bad: PackedStringArray = []
	if not Walkers.many_code().contains("float(both / 64)") or Walkers.many_code().contains("instance uniform vec4 soft_light"):
		bad.append("the shader of the crowd was changed: CityWalkers.many_code() has to follow")
	var facts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://made/street.json"))
	var s: Node3D = Signals.new()
	Plan.lights(s)
	var t: Node3D = Traffic.new()
	Plan.lanes(t)
	var w: Node3D = Walkers.new()
	Plan.ways(w, facts)
	Plan.standing(w)
	w.fill(count, 5)
	w.signals = s
	w.cars = t
	t.signals = s
	t.people = w.on_road
	t.fill(16, 5)
	var hero := Node3D.new()
	w.watch_out_for = hero
	t.player = hero
	var tour: Array[Vector3] = [Vector3(8.4, 0, -30), Vector3(8.4, 0, -11.4), Vector3(30, 0, -10.8), Vector3(8.4, 0, -11.4)]
	var goal := 0
	hero.position = tour[3]
	var red := 0
	var close := 0
	var post := 0
	var car := 0
	var over := 0
	var in_hero := 0
	var slide := 0.0
	var moved := 0.0
	var jump := 0.0
	var crossed := 0
	var longest := 0.0
	var longest_at := Vector3.ZERO
	var spent := 0
	var most_red := 0
	var least := INF
	var was: Array[Vector3] = []
	var was_on: Array[bool] = []
	for k in w.walkers:
		was.append(k.at)
		was_on.append(false)
	var steps := int(minutes * 1800.0)
	for i in steps:
		s.run(DT)
		t.run(DT)
		var step := hero.position.move_toward(tour[goal], 1.3 * DT)
		if w.walkers.all(func(k: Object) -> bool: return Vector2(k.at.x - step.x, k.at.z - step.z).length() > 0.5):
			hero.position = step
		if hero.position.distance_to(tour[goal]) < 0.1:
			goal = (goal + 1) % 4
		var t0 := Time.get_ticks_usec()
		w.run(DT)
		spent += Time.get_ticks_usec() - t0
		var waiting := 0
		for n in w.walkers.size():
			var k: Object = w.walkers[n]
			var go: Vector3 = k.at - was[n]
			go.y = 0.0
			jump = maxf(jump, go.length() / DT)
			moved += go.length()
			slide = maxf(slide, absf(go.dot(Vector3(cos(k.facing), 0, -sin(k.facing)))) / DT)
			was[n] = k.at
			if k.fixed:
				continue
			waiting += 1 if k.red else 0
			var on: bool = k.way.crossing and not k.red
			if on:
				var there: Vector3 = k.way.place(k.s)
				if s.state("walk") == s.STOP and (k.at.z > -8.7 and k.at.z < 2.7 or k.at.x > -6.7 and k.at.x < 6.2):       # more than 0.3 m from the kerb
					red += 1
					if red < 3:
						bad.append("somebody is on the road at red at %.1f s, %s" % [i * DT, there])
			elif was_on[n]:
				crossed += 1
			was_on[n] = on
			if k.waits > longest:
				longest = k.waits
				longest_at = k.at
			if i % 3 == 0:
				for m in range(n + 1, w.walkers.size()):
					var d := Vector2(k.at.x - w.walkers[m].at.x, k.at.z - w.walkers[m].at.z).length()
					least = minf(least, d)
					if d < 0.40:
						close += 1
				for q: Vector3 in k.way.posts:
					if Vector2(k.at.x - q.x, k.at.z - q.y).length() < q.z + 0.15:
						post += 1
				if Vector2(k.at.x - hero.position.x, k.at.z - hero.position.z).length() < 0.42:
					in_hero += 1
			if on and t.hits(k.at, 0.12):
				car += 1
				if t.cars.any(func(c: Object) -> bool: return c.away < 0.0 and c.v > 0.1 and absf((k.at - c.pose.origin).dot(c.pose.basis.x)) < c.wide / 2.0 + 0.1 and absf((k.at - c.pose.origin).dot(c.pose.basis.z)) < c.long / 2.0 + 0.1):
					over += 1
		most_red = maxi(most_red, waiting)
	var n: int = w.walkers.size()
	print("PEOPLE %.0f minutes, %d people: crossed %d times, at red %d, most waiting at once %d; nearest two %.2f m, too near %d, in a post %d, in a car %d, run over %d, in the player %d" % [minutes, n, crossed, red, most_red, least, close, post, car, over, in_hero])
	print("       mean speed %.2f m/s, fastest %.2f, fastest sideways %.3f m/s, longest without getting on %.0f s at %s, %.3f ms a step" % [moved / (minutes * 60.0) / count, jump, slide, longest, longest_at, spent / 1000.0 / steps])
	if close + post + car + over + in_hero > 0:
		bad.append("somebody stands in something")
	if slide > 0.02:
		bad.append("feet slide sideways")
	if jump > 2.0:
		bad.append("somebody jumped")
	if crossed < minutes * count * 0.25:
		bad.append("hardly anybody crosses the road")
	if longest > 25.0:
		bad.append("somebody is stuck")
	if moved / (minutes * 60.0) / count < 0.5:
		bad.append("they hardly walk")
	print("GOOD" if bad.is_empty() else "BAD: " + ", ".join(bad.slice(0, 6)))
	hero.free()
	w.free()
	t.free()
	s.free()
	quit(0 if bad.is_empty() else 1)
