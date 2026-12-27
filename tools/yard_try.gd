extends SceneTree
func _init() -> void:
	var c: Variant = load("res://tests/starters_checks.gd").new()
	var all := []
	for i in 6:
		all.append(snappedf(c._yard(), 0.001))
	print("YARDS ", all)
	quit()
