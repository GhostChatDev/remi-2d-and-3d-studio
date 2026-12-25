extends TestKit
## The places of the thumbs: big enough, apart, on the screen, for every kind of screen and every layout.

const FULL: Array = [["A", "A"], ["B", "B"], ["X", "X"], ["Y", "Y"], ["LB", ""], ["RB", ""], ["RT", ""], ["L3", ""], ["R3", ""], ["BACK", "MAP"]]
const SCREENS: Dictionary = {"phone": Vector2(844, 390), "small phone": Vector2(667, 375), "phone upright": Vector2(390, 844), "tablet": Vector2(1024, 768), "desk": Vector2(1920, 1080)}   # in points


func run() -> void:
	for shape: String in TchLayout.SHAPES:
		for screen: String in SCREENS:
			_look(shape, screen, SCREENS[screen])
	check(TchLayout.problems({"beside": 75, "buttons": FULL}).size() == 1, "too many for one column is named")
	check(TchLayout.problems({"buttons": FULL}).is_empty(), "a full layout has no problems")
	check(TchLayout.problems({"buttons": [["Q", "NO"]]}).size() == 1 and TchLayout.problems({"buttons": [["A", ""], ["A", ""]]}).size() == 1 and TchLayout.problems({"move": "wheel"}).size() == 1 and TchLayout.problems({"move": "cross", "buttons": [["UP", "DRINK"]]}).size() == 1, "wrong ones are named")
	var r := 100.0
	var eight: Array = []
	for i in 8:
		eight.append("+".join(TchLayout.ways(Vector2.from_angle(TAU * i / 8.0) * 60, r, false)))
	check(eight == ["right", "right+down", "down", "left+down", "left", "left+up", "up", "right+up"], "eight ways: %s" % str(eight))
	check(TchLayout.ways(Vector2(60, 55), r, true) == ["right"] and TchLayout.ways(Vector2(-20, -70), r, true) == ["up"], "four ways: never two at once")
	check(TchLayout.ways(Vector2(10, 12), r, false).is_empty(), "a resting thumb means nothing")
	check(TchLayout.ways(Vector2(80, 40), r, false, 0.5) == ["right"] and TchLayout.ways(Vector2(70, 60), r, false, 0.5) == ["right", "down"], "a stick has to point further down before he ducks")
	_wished()


func _wished() -> void:
	var view := Vector2(844, 390)
	var layout := {"move": "joy", "buttons": [["A", "UP"], ["X", "CUT"]], "spots": {"X": [62, 64, 39], "MOVE": [88, 86, 56]}}
	check(TchLayout.problems(layout).is_empty(), "own places are allowed: %s" % [TchLayout.problems(layout)])
	check(TchLayout.problems({"buttons": [["A", ""]], "spots": {"B": [1, 2, 3]}}).size() == 1, "a place for a button that is not there is named")
	var cut := func(wish: Dictionary) -> Dictionary: return TchLayout.wished(TchLayout.place(layout, view, 1.0), wish, view).buttons.filter(func(b: Dictionary) -> bool: return b.name == "X")[0]
	check(cut.call({}).at == Vector2(782, 326) and is_equal_approx(cut.call({}).r, 39.0), "they lie there: %s" % cut.call({}))
	check(is_equal_approx(cut.call({"size": 1.3}).r, 50.7) and cut.call({"size": 1.3}).at.x < 782.0, "larger ones grow away from the corner")
	var moved: Dictionary = cut.call({"moved": {"X": [0.5, 0.5, 1.5]}})
	check(moved.at == view * 0.5 and is_equal_approx(moved.r, 58.5), "one that was moved lies where he put it")
	var out: Dictionary = cut.call({"size": 1.5, "moved": {"X": [3.0, -1.0, 9.0]}})
	check(Rect2(Vector2.ZERO, view).encloses(Rect2(out.at - Vector2.ONE * out.r, Vector2.ONE * 2.0 * out.r)), "nothing gets lost outside: %s" % out)


func _look(shape: String, screen: String, points: Vector2) -> void:
	for units: float in [1.0, 1.846]:                       # units of the picture in one point
		var view := points * units
		var p := TchLayout.place({"move": "cross", "shape": shape, "buttons": FULL}, view, units)
		var all: Array = p.buttons + [p.pad]
		var apart := INF
		var inside := true
		var small := INF
		for i in all.size():
			inside = inside and Rect2(Vector2.ZERO, view).encloses(Rect2(all[i].at - Vector2.ONE * all[i].r, Vector2.ONE * 2 * all[i].r))
			small = minf(small, all[i].r * 2 / units)
			for k in i:
				apart = minf(apart, (all[i].at.distance_to(all[k].at) - all[i].r - all[k].r) / units)
		check(all.size() == 12 and inside and apart >= 2.0 and small >= 44.0, "%s, %s: 12 things on the screen, %.0f points apart, the smallest %.0f points wide" % [shape, screen, apart, small])
