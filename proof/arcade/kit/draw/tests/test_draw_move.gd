extends TestKit
## The in-between engine: arcs instead of lines, late heads, hips that sink, feet that stand.


func run() -> void:
	_ways()


func _ways() -> void:
	var poses := {"a": {"hip": [0, -0.9], "hand_n": [-0.5, -0.7], "blade": -170, "neck": 0, "foot_n": [0.4, 0, 0], "foot_f": [-0.2, 0, 0]},
		"b": {"hip": [0.6, -0.9], "hand_n": [0.9, 0.1], "blade": 10, "neck": 30, "foot_n": [0.4, 0, 0], "foot_f": [0.5, 0, 0]}}
	var move := DrwMove.make({"phases": {"startup": 10, "active": 4, "recovery": 8}, "keys": [[-1, "a"], [3, "a"], [10, "b", {"ease": "both", "hold": 4}], [21, "a"]]}, poses)
	var middle := move.pose(6.5)
	check(middle.hand_n.length() > 0.8 and middle.hand_n.y < -0.6, "the hand goes round the shoulder, not straight through: %s" % middle.hand_n)
	check(middle.hip.y > -0.87 and is_equal_approx(move.pose(10).hip.y, -0.9), "the hips sink on the way and come up again: %.3f" % middle.hip.y)
	check(middle.neck < 13.0 and is_equal_approx(move.pose(10).neck, 30.0), "the head comes later, but at the contact it is there: %.1f" % middle.neck)
	check(move.pose(12).blade > 10.5 and move.pose(12).blade < 25.0, "a hold drifts on: %.1f" % move.pose(12).blade)
	check(range(3, 22).all(func(i: int) -> bool: return move.pose(i).foot_n == Vector3(0.4, 0, 0)), "a foot that stands is not moved")
	check(move.pose(6.5).foot_f.y < -0.05 and move.pose(12).foot_f == Vector3(0.5, 0, 0), "a foot that steps is lifted, and put down")
	check(move.place(0) == ["startup", 0.05] and move.place(10) == ["active", 0.0] and move.place(13) == ["active", 1.0] and move.place(21) == ["recovery", 1.0], "places as the rules count them")
	var round_ := DrwMove.make({"phases": {"loop": 20}, "keys": [[0, "a"], [8, "b"]]}, poses)
	for channel: String in ["hip", "hand_n", "foot_n", "blade"]:
		check(round_.pose(0.0)[channel].is_equal_approx(round_.pose(round_.length)[channel]) if not round_.pose(0.0)[channel] is float else is_equal_approx(round_.pose(0.0)[channel], round_.pose(round_.length)[channel]), "the run goes round: %s" % channel)
	for how: String in ["both", "in", "out", "slow", "snap", "over", "linear", "flow"]:
		if absf(DrwMove.eased(how, 0.0)) > 0.0001 or absf(DrwMove.eased(how, 1.0) - 1.0) > 0.0001:
			check(false, "ease %s begins at 0 and ends at 1" % how)
