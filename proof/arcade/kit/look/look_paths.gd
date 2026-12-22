class_name LookPaths
extends RefCounted
## What LookMeasure reads from places over time: the arc of the blade tip, hair and cloth that move on.

## The way of the tip from the wind-up to the end of the strike.
static func tip(m: LookMeasure) -> Dictionary:
	if m.strike < 0 or not m.shots[m.strike].points.has("tip"):
		if m.strike >= 0:
			m.unknown.append("tip path: the actor gives no tip")
		return {}
	var last := m.strike
	while last + 1 < m.shots.size() and m.shots[last + 1].phase == "active":
		last += 1
	var way: Array[Vector2] = []
	var steps: Array[int] = []
	var longest := 0.0
	var long := 0.0
	for i in range(maxi(m.first - 1, 0), last + 1):
		if not m.shots[i].points.has("tip"):
			continue
		var p: Vector2 = m.shots[i].points.tip - m.shots[i].root        # seen from the body, so a run adds no bend
		if way.is_empty() or p.distance_to(way[-1]) > m.high * 0.05:
			if not way.is_empty():
				longest = maxf(longest, p.distance_to(way[-1]))
				long += p.distance_to(way[-1])
			way.append(p)
			steps.append(m.n(i))
	var kinks: Array[int] = []
	var turns := 0
	for k in range(1, way.size() - 1):
		var bend := absf(rad_to_deg((way[k] - way[k - 1]).angle_to(way[k + 1] - way[k])))
		if bend > float(LookMeasure.LIMITS.kink):
			turns += 1
			if turns > 1 or bend < 100.0 or steps[k] > m.n(m.strike):      # one way back, at the top of the wind-up, is right
				kinks.append(steps[k])
	return {"places": way.size(), "length_px": snappedf(long, 0.1), "longest_step_px": snappedf(longest, 0.1), "kinks": kinks}


## Hair, cloth, tails: do they move on while the body holds its picture? The points loose_... say it for each one.
static func loose(m: LookMeasure) -> Dictionary:
	var names: Array = m.shots[m.first].points.keys().filter(func(k: String) -> bool: return k.begins_with("loose_"))
	var held := 0
	var moved := 0
	var often := {}                              # name -> held steps in which it moved
	for i in range(m.first, m.shots.size()):
		var a := m.shots[i - 1]
		var b := m.shots[i]
		var still := b.frame == a.frame if b.frame != "" else b.frozen
		if not still:
			continue
		held += 1
		var any := m.change[i] > 0.0
		for id: String in names:
			if (b.points[id] - b.root).distance_to(a.points[id] - a.root) > 0.3:
				often[id] = often.get(id, 0) + 1
				any = true
		moved += int(any)
	if held == 0:
		m.unknown.append("loose parts: the body never holds a picture, or nobody says when")
		return {"held_steps": 0, "moved_steps": null, "parts": names.size(), "moving": 0}
	return {"held_steps": held, "moved_steps": moved, "part": snappedf(float(moved) / held, 0.01), "parts": names.size(),
		"moving": often.values().filter(func(n: int) -> bool: return n >= held * 0.5).size()}
