class_name LookPaths
extends RefCounted
## What LookMeasure reads from places over time: the arc of the blade tip, feet that slide, hair and cloth that move on.

const SWING: float = 0.07              # body heights a step: a foot that moves faster than this is being put down, not standing

const WINDOW: int = 4                  # steps that say whether a foot stands or swings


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


## Pieces of floor under the feet in one step: [left, right] in world px, from the lowest rows of the picture.
static func soles(m: LookMeasure, i: int) -> Array[Vector2]:
	var s := m.shots[i]
	var rows := maxi(roundi(m.high * m.zoom * 0.035), 2)
	var wide := s.body.get_width()
	var strip := s.body.get_region(Rect2i(0, clampi(int(m.origin.y) - rows, 0, s.body.get_height() - 1), wide, rows))
	var d := strip.get_data()
	var out: Array[Vector2] = []
	var from := -1
	var empty := 0
	for x in wide + 1:
		var there := false
		for y in (strip.get_height() if x < wide else 0):
			there = there or d[(y * wide + x) * 4 + 3] > 120
		if there:
			if from < 0:
				from = x
			empty = 0
		elif from >= 0:
			empty += 1
			if empty > 1 or x == wide:
				out.append((Vector2(from, x - empty + 1) - Vector2.ONE * m.origin.x) / m.zoom + Vector2.ONE * s.root.x)
				from = -1
	return out


## A foot that stands must stay where it is in the world. The longest way a foot moves in one stand, px, and between which steps.
static func feet(m: LookMeasure) -> Dictionary:
	var floor_y := -INF
	for s in m.shots:
		floor_y = maxf(floor_y, s.root.y)
	var out := {"slide_px": 0.0, "from": -1, "to": -1, "steps_on_floor": 0}
	var stands: Array[Dictionary] = []          # {sole, low, high, slid (the last sums), start (the sum when it came down), from, drift}
	for i in range(m.first - 1, m.shots.size()):
		var next: Array[Dictionary] = []
		if absf(m.shots[i].root.y - floor_y) < 0.6:
			out.steps_on_floor += 1
			for sole in soles(m, i):
				next.append(_stand(stands, sole, m.high, i))
		var calm := INF
		for one in next:
			calm = minf(calm, one.drift)
		var still := {}                             # of two feet that stand, the stillest one counts
		for one in next:
			if one.drift < INF and one.drift > calm * 3.0 + 0.4:      # the other foot stands: this one swings low over the floor
				one.merge({"start": one.slid[-1], "low": one.sole, "high": one.sole, "from": i}, true)
			var span: Vector2 = one.high - one.low
			var way := minf(absf(one.slid[-1] - one.start), minf(span.x, span.y))      # the rolling of a toe fools the sum, two feet that pass each other the span
			if one.from < i and (still.is_empty() or way < still.way):
				still = {"way": way, "from": one.from}
		if not still.is_empty() and still.way > out.slide_px:
			out.merge({"slide_px": snappedf(still.way, 0.1), "from": m.n(still.from), "to": m.n(i)}, true)
		stands = next
	return out


## The stand that this sole goes on with, or a new one: a foot that came down. A step counts as far as both edges moved:
## a heel that lifts, or a foot that passes the other one, moves only one of them.
static func _stand(before: Array[Dictionary], sole: Vector2, tall: float, i: int) -> Dictionary:
	var out := {"sole": sole, "low": sole, "high": sole, "slid": [0.0], "start": 0.0, "from": i, "drift": INF}
	var near := maxf(tall * SWING, 1.6)
	for s in before:
		var d: Vector2 = sole - s.sole
		var least := d.x if absf(d.x) < absf(d.y) else d.y
		if signf(d.x) != signf(d.y):
			least = 0.0
		if minf(absf(d.x), absf(d.y)) <= near and absf(d.x + d.y) * 0.5 <= tall * 0.25:
			near = minf(absf(d.x), absf(d.y))
			var slid: Array = s.slid.slice(-WINDOW) + [s.slid[-1] + least]
			out = {"sole": sole, "low": sole.min(s.low), "high": sole.max(s.high), "slid": slid, "start": s.start, "from": s.from,
				"drift": absf(slid[-1] - slid[0]) / (slid.size() - 1) if slid.size() > 2 else INF}
	return out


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
