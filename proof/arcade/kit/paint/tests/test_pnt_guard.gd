extends TestKit
## A painted person in a duel (PntGuard): each side of a repel is a pose of its own, a chain begins anew, the final stroke is a blow like all others, no two wind-ups of a duelist look alike.

const WHO: String = "res://kit/paint/cast/%s"


func run() -> void:
	for who: String in ["kesra", "hulk", "lancer"]:
		_sides(who)
		_final(who)
		_apart(who)
	_chain()
	_sprung()
	_without()


func _said(clip: String, step: int, more: Dictionary = {}) -> Dictionary:
	return {"clip": clip, "phase": "active", "t": step / 14.0, "step": step, "facing": 1, "side": "middle", "chain": 1, "last": false}.merged(more, true)


func _moves(who: String) -> PntMoves:
	var m := PntMoves.new(PntFigure.open(WHO % who))
	for i in 20:
		m.step({"clip": "idle", "t": 0.0, "facing": 1})
	return m


## How far two poses are from each other where one sees it: hands, feet and hips in body heights, the weapon as a part of a half turn.
func _far(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var sum := 0.0
	for i: int in [PntPose.HIPS, PntPose.HAND_R, PntPose.HAND_L, PntPose.FOOT_R, PntPose.FOOT_L]:
		sum += Vector2(a[i] - b[i], a[i + 1] - b[i + 1]).length()
	return sum + PntPose.way(a[PntPose.AIM], a[PntPose.DEEP]).angle_to(PntPose.way(b[PntPose.AIM], b[PntPose.DEEP])) / PI


func _sides(who: String) -> void:
	var met: Array = []
	for side: String in ["high", "middle", "low", "back", "air"]:
		var m := _moves(who)
		m.step(_said("guard", 0))
		var p := PackedFloat32Array()
		for i in 3:
			p = m.step(_said("repel", i, {"side": side}))
		check(_far(p, m.get_pose("meets_" + side)) < 0.12, "%s, %s: in the third step the weapon is where the blow is" % [who, side])
		met.append(p)
		for i in range(3, 14):
			p = m.step(_said("repel", i, {"side": side}))
		check(_far(p, m.get_pose("ward")) < 0.35, "%s, %s: and then the guard again" % [who, side])
	for i in met.size():
		for j in i:
			check(_far(met[i], met[j]) > 0.12, "%s: side %d is not side %d" % [who, i, j])


func _chain() -> void:
	var m := _moves("kesra")
	for i in 8:
		m.step(_said("repel", i, {"side": "high"}))
	var p := PackedFloat32Array()
	for i in 3:
		p = m.step(_said("repel", i, {"side": "low", "chain": 2}))
	check(_far(p, m.get_pose("meets_low")) < 0.12, "the second of a chain begins anew")
	for i in 9:
		p = m.step(_said("repel", i, {"side": "high", "chain": 3, "last": true}))
	check(_far(p, m.get_pose("meets_wide")) < 0.2, "the last of a row throws the arm wide")


func _final(who: String) -> void:
	var m := _moves(who)
	var seen: Array[String] = []
	var most := 0.0
	var at_hit := 9.0
	for i in 44:
		var p := m.step({"clip": "final_stroke", "phase": "active", "t": i / 44.0, "step": i, "contact": 14, "facing": 1})
		if i == 14:
			at_hit = _far(p, m.get_pose("final.hit"))
		most = maxf(most, m.smear)
		if not m.blow in seen:
			seen.append(m.blow)
	check(seen == ["final"], "%s: the final stroke is one blow" % who)
	check(at_hit < 0.25 and most > 0.9, "%s: it lands in the step the rules say, with a brush stroke (%.2f)" % [who, at_hit])


## Who watches must know from the outline what comes: every wind-up of a duelist differs from every other.
func _apart(who: String) -> void:
	var m := _moves(who)
	var names := ["reed_1", "reed_3", "ferry", "undertow", "thrust", "grab"]
	for i in names.size():
		for j in i:
			var far := _far(m.get_pose(names[i] + ".wind"), m.get_pose(names[j] + ".wind"))
			check(far > 0.3, "%s: %s does not look like %s while it is wound up (%.2f)" % [who, names[i], names[j], far])


func _sprung() -> void:
	var m := _moves("hulk")
	var said := {"clip": "hook", "phase": "active", "t": 0.5, "facing": 1, "blow": "reed_1", "contact_in": 0}
	var plain := m.step(said)
	check(m.blow == "reed_1", "a duelist's blow is shown by its own name")
	var back := m.step(said.merged({"springs": 1.0}))
	check(_far(back, m.get_pose("sprung")) < 0.05 and _far(plain, back) > 0.3, "a blow that sprang off throws his arms back")


## Nobody without a weapon breaks by it.
func _without() -> void:
	var m := _moves("odo")
	var p := m.step(_said("guard", 0))
	check(p.size() == PntPose.size and not is_nan(p[0]), "one without a weapon stands there too")
