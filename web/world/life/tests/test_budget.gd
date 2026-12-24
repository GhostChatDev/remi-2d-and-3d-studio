extends SceneTree
## Rules of the watcher, on made up times of a picture:  godot --headless -s test_budget.gd
const Budget := preload("../city_budget.gd")
var bad: PackedStringArray = []


## Feeds seconds of pictures; cost says how long one takes at each step. Returns the steps it went through: [second, step].
func feed(b: Node, seconds: float, cost: Callable) -> Array:
	var out := []
	var t := 0.0
	while t < seconds:
		var ms: float = cost.call(b.step, t)
		if b.tell(ms):
			out.append([snappedf(t, 0.1), b.step])
		t += ms / 1000.0
	return out


func ok(what: String, yes: bool, more: Variant = "") -> void:
	print(("ok   " if yes else "BAD  ") + what + "  " + str(more))
	if not yes:
		bad.append(what)


func _initialize() -> void:
	var b: Node = Budget.new()
	b.use("middle")
	ok("60 pictures a second for ten minutes: nothing changes", feed(b, 600, func(_s: int, _t: float) -> float: return 16.7).is_empty())
	b.use("middle")
	ok("one long picture now and then changes nothing", feed(b, 300, func(_s: int, t: float) -> float: return 120.0 if fmod(t, 2.0) < 0.02 else 16.7).is_empty())
	b.use("middle")
	ok("two slow seconds and then good ones change nothing", feed(b, 200, func(_s: int, t: float) -> float: return 40.0 if fmod(t, 20.0) < 2.0 else 16.7).is_empty())
	b.use("middle")
	ok("loading for a second is not judged", feed(b, 60, func(_s: int, t: float) -> float: return 900.0 if t < 8.0 else 16.7).is_empty())
	b.use("middle")
	var r := feed(b, 40, func(s: int, _t: float) -> float: return [30.0, 25.0, 18.0, 15.0, 12.0, 10.0][s])
	ok("too slow: goes down step by step and stops where it fits", r.size() == 2 and b.step == 2 and r[0][0] >= 4.0 and r[1][0] - r[0][0] >= 4.0, r)
	b.use("middle")
	r = feed(b, 100, func(_s: int, _t: float) -> float: return 60.0)
	ok("never below the last step", b.step == b.STEPS.size() - 1 and r.size() == b.STEPS.size() - 1, r)
	b.use("middle")
	# the picture that pumps: step 0 is too slow, step 1 fits perfectly, for one hour
	r = feed(b, 3600, func(s: int, _t: float) -> float: return 24.0 if s == 0 else 16.7)
	var first_ten := r.filter(func(q: Array) -> bool: return q[0] < 600.0).size()
	var last_half := r.filter(func(q: Array) -> bool: return q[0] > 1800.0).size()
	ok("no pumping: tries less and less often", first_ten <= 9 and last_half <= 5, "%d changes in ten minutes, %d in the last half hour" % [first_ten, last_half])
	b.use("middle")
	# heavy for a minute (a fight, another program), then light again
	r = feed(b, 400, func(_s: int, t: float) -> float: return 30.0 if t < 30.0 else 16.7)
	var ups := r.filter(func(q: Array) -> bool: return q[0] > 32.0)
	var apart := INF
	for i in range(1, ups.size()):
		apart = minf(apart, ups[i][0] - ups[i - 1][0])
	ok("comes back up, but slowly", b.step == 0 and apart > 20.0, "%s, ups at least %.0f s apart" % [r, apart])
	b.use("light")
	ok("light is content with 30 pictures a second", feed(b, 120, func(_s: int, _t: float) -> float: return 33.3).is_empty())
	var order: Array = b.SETTINGS.keys()
	for k: String in ["people", "cars", "shadow_m", "shadow_dots", "mirror_dots", "smooth", "scale", "small"]:
		ok("%s: light <= middle <= high" % k, b.SETTINGS[order[0]][k] <= b.SETTINGS[order[1]][k] and b.SETTINGS[order[1]][k] <= b.SETTINGS[order[2]][k])
	for k: String in b.STEPS[0]:
		for i in range(1, b.STEPS.size()):
			if b.STEPS[i][k] > b.STEPS[i - 1][k]:
				ok("a lower step never asks for more " + k, false)
	var told := {}
	b.changed.connect(func(n: Dictionary) -> void: told.merge(n, true))
	b.use("high")
	b._go(2)
	ok("tells what it changed", told["step"] == 2 and is_equal_approx(told["shadow_m"], 37.5) and is_equal_approx(told["scale"], 0.88), told)
	ok("guesses one of the three", b.SETTINGS.has(b.guess()), b.guess())
	print("GOOD" if bad.is_empty() else "BAD: " + ", ".join(bad))
	b.free()
	quit(0 if bad.is_empty() else 1)
