class_name StgHang
extends Node2D
## Things that hang in a room and swing: they follow FxWind, and every StgRoom.answer() throws them. In the data of a place:
##   {"name": "lamps", "depth": 0.85, "hang": [{"kind": "lamp", "at": [92, 0], "long": 74}, ...]}
## at: where it is fixed, px of its layer; long: px down to its end. Whatever stands in KINDS may be named again to change it, so a new thing is only
## words: "links": more are softer; "wide": half widths from top to end, 0 is a thin chain; "tones": across, from the left; "end": shapes round the end of it,
## [points, tone] or [points, tone when the light is left, tone when it is right].

const KINDS: Dictionary = {
	"chain": {"links": 3, "wide": [0], "tones": [2], "end": []},
	"lamp": {"links": 2, "wide": [0], "tones": [2], "end": [
		[[[-4, 0], [5, 0], [3, 3], [4, 9], [0.5, 12], [-3, 9], [-2, 3]], 2], [[[-4, -1], [5, -1], [5, 0], [-4, 0]], 5],
		[[[-2, 3], [-1, 3], [-2, 9], [-3, 9]], 6, 3], [[[2, 3], [3, 3], [4, 9], [3, 9]], 3, 6]]},
	"bell": {"links": 2, "wide": [0], "tones": [3], "end": [
		[[[-3, 0], [4, 0], [6, 4], [7, 11], [10, 15], [-9, 15], [-6, 11], [-5, 4]], 2], [[[-9, 14], [10, 14], [10, 16], [-9, 16]], 4],
		[[[-4, 3], [-2, 2], [-4, 11], [-6, 13]], 6, 3], [[[3, 2], [5, 3], [7, 13], [5, 11]], 3, 6], [[[-1, 16], [2, 16], [2, 19], [-1, 19]], 3]]},
	"cloth": {"links": 6, "wide": [9, 10, 10, 9.5, 9, 7], "tones": [2, 3, 4, 3, 2], "end": []},
	"vine": {"links": 5, "wide": [1.2, 1.0, 0.8, 0.6], "tones": [2, 4], "end": [[[[-3, -2], [0, -4], [1, 1], [-2, 4]], 5], [[[0, 0], [4, 1], [2, 5], [0, 4]], 3]]},
}
const PULL: float = 0.09               # px a step and step, turned into degrees by the length of a link
const FOLLOW: float = 0.05             # how much a link wants to hang as the one above it
const DAMP: float = 0.975
const REACH: float = 280.0             # px a blow is felt
const SWAY: float = 0.00004            # what always moves a little

var room: StgRoom
var layer: Dictionary
var things: Array[Dictionary] = []
var _ink := FxInk.new()


static func make(room_: StgRoom, about: Dictionary) -> StgHang:
	var h := StgHang.new()
	h.room = room_
	h.layer = about
	for t: Dictionary in about.hang:
		if not KINDS.has(t.get("kind", "chain")):
			room_.problems.append("nothing that hangs is called '%s', only %s" % [t.kind, ", ".join(KINDS.keys())])
			continue
		var one: Dictionary = KINDS[t.get("kind", "chain")].merged(t, true)
		one.turn = PackedFloat32Array()
		one.turn.resize(int(one.links))
		one.speed = one.turn.duplicate()
		one.x = Vector2(one.at[0], one.at[1])
		h.things.append(one)
	return h


## Its place in the world as it is seen now.
func world_of(t: Dictionary) -> Vector2:
	return t.x - Vector2(layer.shift) + Vector2(room.view.position)


func blow(at: Vector2, strength: float) -> void:
	for t in things:
		var w := world_of(t) + Vector2(0, float(t.long) * 0.6)
		var k := 1.0 - w.distance_to(at) / REACH
		if k > 0.0:
			var side := signf(w.x - at.x) if absf(w.x - at.x) > 1.0 else 1.0
			for i in t.speed.size():
				t.speed[i] += side * k * strength * 0.22 / sqrt(float(t.long)) * (0.5 + 0.5 * (i + 1.0) / t.speed.size())


func step() -> void:
	if not ActStep.running():
		return
	var clock := Engine.get_physics_frames()
	for t in things:
		var x := world_of(t).x
		if x < room.view.position.x - 300 or x > room.view.end.x + 300:
			continue
		var link := float(t.long) / int(t.links)
		var air := FxWind.at(x) * 0.0011 + sin(clock * 0.021 + t.x.x * 1.7) * SWAY
		var above := 0.0
		for i in t.turn.size():
			t.speed[i] = (t.speed[i] - sin(t.turn[i]) * PULL / (link * t.turn.size() * 0.6) + (above - t.turn[i]) * (FOLLOW if i > 0 else 0.0) * 0.2 + air) * DAMP
			t.turn[i] = clampf(t.turn[i] + t.speed[i], -1.2, 1.2)
			above = t.turn[i]
	queue_redraw()


func _draw() -> void:
	for t in things:
		var at: Vector2 = t.x - Vector2(layer.shift)
		if at.x < -40 or at.x > room.view.size.x + 40:
			continue
		var add := room.light.steps_at(world_of(t) + Vector2(0, float(t.long)))
		var from_left: bool = room.light.on_layer(layer.depth).x < t.x.x
		var line := PackedVector2Array([at])
		for a in t.turn:
			line.append(line[-1] + Vector2(sin(a), cos(a)) * float(t.long) / t.turn.size())
		if t.wide[0] == 0:
			_chain(line, _tone(t.tones[0], add))
		else:
			_band(line, t, add, from_left)
		var end: float = t.turn[-1]
		for shape: Array in t.end:
			var p := PackedVector2Array()
			for q: Array in shape[0]:
				p.append((line[-1] + Vector2(q[0], q[1]).rotated(-end)))
			_ink.fan(p, _tone(shape[1] if shape.size() < 3 or from_left else shape[2], add))
	_ink.flush(self)


func _tone(tone: float, add: int) -> Color:
	return room.colour(clampi(int(tone) + (add if tone > 1 else mini(add, 0)), 0, maxi(int(layer.top), int(tone))))


## Two px, one px of air: hard and calm however it hangs.
func _chain(line: PackedVector2Array, colour: Color) -> void:
	var k := 0
	for i in line.size() - 1:
		var n := int(line[i].distance_to(line[i + 1]))
		for q in n:
			if k % 3 < 2:
				draw_rect(Rect2(line[i].lerp(line[i + 1], float(q) / n).floor(), Vector2.ONE), colour)
			k += 1


func _band(line: PackedVector2Array, t: Dictionary, add: int, from_left: bool) -> void:
	var soft := FxInk.smooth(line, 3)
	var n: int = t.tones.size()
	var sides: Array[PackedVector2Array] = []
	for i in n + 1:
		var edge := PackedVector2Array()
		for k in soft.size():
			var along := (soft[mini(k + 1, soft.size() - 1)] - soft[maxi(k - 1, 0)]).normalized()
			var w: float = float(k) / (soft.size() - 1) * (t.wide.size() - 1)
			var half: float = lerpf(t.wide[int(w)], t.wide[mini(int(w) + 1, t.wide.size() - 1)], w - int(w))
			edge.append(soft[k] + along.orthogonal() * half * (float(i) / n * 2.0 - 1.0))
		sides.append(edge)
	for i in n:
		_ink.band(sides[i], sides[i + 1], _tone(t.tones[i if from_left else n - 1 - i], add))
