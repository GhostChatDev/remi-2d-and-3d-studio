class_name NhBot
extends RefCounted
## A helper who carries the other end: walks to a free handle, takes it, and brings its end to where the load should be next.
## Gives the same three things a person gives: a direction, run, and presses of the grab key.

const AHEAD: float = 0.9             # m along the way
const PACE: float = 1.5              # m a second two people make with the load, with some to spare
var careless: bool = false           # tests: goes on through wind and lightning
var presses: int = 0
var _wait: int = 0


## Nearest place on the way and the way's length up to there.
static func along(at: Vector3) -> float:
	var best: float = INF
	var out: float = 0.0
	var gone: float = 0.0
	for i in NhPlace.WAY.size() - 1:
		var a := NhPlace.WAY[i]
		var b := NhPlace.WAY[i + 1]
		var p := Geometry3D.get_closest_point_to_segment(at, a, b)
		var d := p.distance_to(at)
		if d < best - 0.01:
			best = d
			out = gone + a.distance_to(p)
		gone += a.distance_to(b)
	return out


static func point(far: float) -> Vector3:
	for i in NhPlace.WAY.size() - 1:
		var part := NhPlace.WAY[i].distance_to(NhPlace.WAY[i + 1])
		if far <= part or i == NhPlace.WAY.size() - 2:
			return NhPlace.WAY[i].lerp(NhPlace.WAY[i + 1], clampf(far / part, 0.0, 1.0))
		far -= part
	return NhPlace.WAY[-1]


## Fills the input of a walker. `others` are the handles held by others. It does not go on a bridge unless the wind
## leaves it the time, and keeps the load out of the ring where lightning will strike (`bolt`, INF = none).
func think(w: NhWalker, others: Array[int], clock: int, bolt: Vector3 = Vector3.INF) -> void:
	_wait = maxi(_wait - 1, 0)
	w.runs = false
	w.move = Vector2.ZERO
	var c := w.coil
	if w.hold < 0:
		var best: int = -1
		var near: float = INF
		for i in 4:
			if others.has(i):
				continue
			var there: bool = others.any(func(o: int) -> bool: return (o < 2) == (i < 2))   # better the end where nobody is
			var d := c.handle(i).distance_to(w.global_position) + (6.0 if there else 0.0)
			if d < near:
				near = d
				best = i
		if best < 0:
			return
		var out := c.global_basis.z * signf(NhLoad.HANDLES[best].z)
		var to := c.handle(best) + out * 0.45 - w.global_position
		var past := (w.global_position - c.global_position).dot(out)
		if past < 1.2 and to.length() > 1.4:   # round the load, not through it
			var side := c.global_basis.x * signf((w.global_position - c.global_position).dot(c.global_basis.x) + 0.01)
			to = c.global_position + side * 1.2 + out * 1.7 - w.global_position
		w.move = Vector2(to.x, to.z).limit_length(1.0) if to.length() > 0.2 else Vector2.ZERO
		w.runs = to.length() > 4.0
		if w.nearest_handle(others) == best and _wait == 0:
			presses += 1
			w.grabs = presses
			_wait = 20
		return
	if others.is_empty():
		return                       # holds its end up and waits for the other one
	if others.all(func(o: int) -> bool: return (o < 2) == (w.hold < 2)):   # all at one end: the last one goes round to the other
		if _wait == 0 and w.hold > others.max():
			presses += 1
			w.grabs = presses
			_wait = 30
		return
	var far := along(c.global_position)
	var goal := point(far + AHEAD)
	if not careless:
		var next := NhPlace.bridge(point(far + 1.9) + Vector3(0, 0.5, 0))
		if next >= 0 and NhPlace.bridge(c.global_position + Vector3(0, 0.2, 0), -0.4) != next:
			var long: float = maxf(NhPlace.BRIDGES[next].size.x, NhPlace.BRIDGES[next].size.z) + 1.6
			if NhPlace.calm_left(clock) < long / PACE * 60.0:
				goal = point(far)    # waits here until the wind is over
		if bolt.is_finite():
			var there := along(bolt)
			if far < there - 0.2 and Vector2(c.global_position.x - bolt.x, c.global_position.z - bolt.z).length() < NhPlace.RING_M + 1.0:
				goal = point(maxf(far - 1.2, 0.0)) if far > there - NhPlace.RING_M - 0.5 else point(far)
	var way := point(far + 1.6) - point(far - 0.4)
	way = Vector3(way.x, 0, way.z).normalized()
	var axis := Vector3(c.global_basis.z.x, 0, c.global_basis.z.z).normalized()
	if axis.dot(way) < 0.0:
		way = -way
	var end := signf(NhLoad.HANDLES[w.hold].z)
	var want := goal + way * end * 1.38
	var step := want - c.handle(w.hold)
	w.move = (Vector2(step.x, step.z) * 1.6).limit_length(1.0)
	if c.global_position.distance_to(NhPlace.SOCKET) < 0.8:
		w.move = Vector2.ZERO
