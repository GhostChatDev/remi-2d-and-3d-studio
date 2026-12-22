extends TestKit
## The places of the thumbs: big enough, apart, on the screen, for every kind of screen and every layout.

const FULL: Array = [["A", "A"], ["B", "B"], ["X", "X"], ["Y", "Y"], ["LB", ""], ["RB", ""], ["RT", ""], ["L3", ""], ["R3", ""], ["BACK", "MAP"]]
const SCREENS: Dictionary = {"phone": Vector2(844, 390), "small phone": Vector2(667, 375), "phone upright": Vector2(390, 844), "tablet": Vector2(1024, 768), "desk": Vector2(1920, 1080)}   # in points


func run() -> void:
	for shape: String in TchLayout.SHAPES:
		for screen: String in SCREENS:
			_look(shape, screen, SCREENS[screen])
	for game: String in ["street", "blade", "castle", "rungun", "feel_room", "monsters"]:
		_beside(game)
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


## On a long phone (844 x 390 points) the picture of a pixel game leaves black edges: the thumbs stay on them.
func _beside(game: String) -> void:
	var touch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://games/%s/game.json" % game)).touch
	var view: Vector2 = SCREENS.phone
	for which: String in touch:
		if game == "street" and which == "play":          # the fighters keep their buttons in a square under the thumb
			continue
		var edge := 75.0 if game == "street" else 102.0
		var p := TchLayout.place(touch[which], view, 1.0)
		var all: Array = p.buttons + ([p.pad] if not p.pad.is_empty() else [])
		var free := all.all(func(b: Dictionary) -> bool: return b.at.x + b.r <= edge or b.at.x - b.r >= view.x - edge)
		var apart := true
		for i in all.size():
			for k in i:
				apart = apart and all[i].at.distance_to(all[k].at) >= all[i].r + all[k].r + 1.0
		check(free and apart and all.all(func(b: Dictionary) -> bool: return b.r >= 22.0 and Rect2(Vector2.ZERO, view).has_point(b.at - Vector2.ONE * b.r) and b.at.y + b.r <= view.y), "%s, %s: %d things, all beside the picture, none on another" % [game, which, all.size()])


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
