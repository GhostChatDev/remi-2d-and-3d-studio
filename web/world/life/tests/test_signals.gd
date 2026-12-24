extends SceneTree
## Rules of the traffic lights, without a screen:  godot --headless -s test_signals.gd
## Never may cars and people go at once, never two streets that cross; yellow before red; people get enough time.
const Signals := preload("../city_signals.gd")


func _initialize() -> void:
	var bad: PackedStringArray = []
	var s: Node3D = Signals.new()
	s.add_phase(["main"], 14.0)
	s.add_phase(["side", "side_left"], 10.0)
	s.add_walk_phase(["walk"], 17.0, 11.0)
	var may := {"main": 0.0, "side": 0.0, "walk": 0.0}
	var was := {}
	var free_since := {"main": 0.0, "side": 0.0, "walk": 0.0}
	var least_apart := INF
	var orders := 0
	for i in 60000:                                    # 10 minutes, 100 looks a second
		s.clock = i * 0.01
		var on := PackedStringArray()
		for g: String in may:
			var now: int = s.state(g)
			if now != s.STOP:
				on.append(g)
				may[g] += 0.01
				for o: String in may:
					if o != g and was.get(g, s.STOP) == s.STOP and i > 0:
						least_apart = minf(least_apart, i * 0.01 - float(free_since[o]))
				free_since[g] = i * 0.01
			if was.has(g) and was[g] != now:           # what may follow what
				orders += 1
				var good: Array = {s.STOP: [s.GO], s.GO: [s.READY, s.HURRY], s.READY: [s.STOP], s.HURRY: [s.STOP]}[was[g]]
				if not good.has(now) or (now == s.READY and g == "walk") or (now == s.HURRY and g != "walk"):
					bad.append("%s went from %d to %d" % [g, was[g], now])
			was[g] = now
		if on.size() > 1:
			bad.append("at %.2f s go at once: %s" % [i * 0.01, ", ".join(on)])
			break
		if s.state("side") != s.state("side_left"):
			bad.append("one phase, two answers")
			break
	if least_apart < s.ALL_STOP - 0.05:
		bad.append("only %.2f s between two phases" % least_apart)
	for g: String in may:
		if may[g] < 60.0:
			bad.append(g + " hardly ever goes")
	# a group in two phases one after the other keeps its green
	var k: Node3D = Signals.new()
	k.add_phase(["a", "b"], 5.0)
	k.add_phase(["b"], 5.0)
	k.add_phase(["c"], 5.0)
	for i in 100:
		if k.state_at("b", i * 0.12) != k.GO and i * 0.12 < 5.0 + 5.0:
			bad.append("b lost its green between two phases")
			break
	# time left tells the truth, unknown groups stop nobody
	s.go_to("walk", 2.0)
	if absf(s.seconds_left("walk") - 15.0) > 0.4:
		bad.append("seconds left for people: %.2f" % s.seconds_left("walk"))
	if s.state("nobody") != s.GO:
		bad.append("an unknown group stops cars")
	print("SIGNALS one round %.1f s, share of the time: main %.0f%%, side %.0f%%, people %.0f%%; at least %.2f s between two phases; %d changes, all in order" % [s.round_seconds(), may["main"] / 6.0, may["side"] / 6.0, may["walk"] / 6.0, least_apart, orders])
	print("GOOD" if bad.is_empty() else "BAD: " + ", ".join(bad.slice(0, 5)))
	s.free()
	k.free()
	quit(0 if bad.is_empty() else 1)
