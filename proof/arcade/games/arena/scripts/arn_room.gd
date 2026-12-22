class_name ArnRoom
extends RefCounted
## Two bodies need room. The rules know circles on the floor; bent backs, heads and knees are bigger than that. This moves only
## the picture: it holds the two bodies apart where they would meet, and shortens a blow that is thrown too near.

## Joint -> radius in metres of the ball around it. Thin parts may cross a little, trunks and heads may not.
const BALLS: Dictionary = {"head": 0.115, "chest": 0.165, "hips": 0.165, "knee_l": 0.075, "knee_r": 0.075, "foot_l": 0.045, "foot_r": 0.045}
const MOST: float = 0.46              ## metres the picture may differ from the rules, both together
const COME: float = 0.75              ## part of the missing room made in a step
const GO: float = 0.10                ## and given back,
const GO_AIR: float = 0.22            ## faster while a body flies, when nobody sees feet slide
const SKIN: float = 0.13              ## a fist stops this far before the middle of what it hits

var gap: float = 0.0                  ## metres the two are held apart now


## After both bodies have been posed: how much farther apart they should be along `line` (from a to b, on the floor).
static func missing(a: Dictionary, b: Dictionary, line: Vector3) -> float:
	var out: float = 0.0
	for i: String in a:
		for j: String in b:
			var r: float = BALLS[i] + BALLS[j]
			var d: Vector3 = b[j] - a[i]
			var along: float = d.dot(line)
			var beside: float = d.length_squared() - along * along
			if beside < r * r:
				out = maxf(out, sqrt(r * r - beside) - along)
	return out


## The balls of a body. The limb that strikes is left out: it is meant to touch.
static func balls(a: ArnActor, b: FightBody) -> Dictionary:
	var out: Dictionary = {}
	var limb: String = a.striker() if b.state == FightBody.State.ATTACK else ""
	for id: String in BALLS:
		if limb != "" and id.right(2) == limb.right(2) and (limb.begins_with("foot") or limb.begins_with("knee")):
			continue
		out[id] = a.body.joint(id)
	return out


## Holds the two apart. Called once per step, after the bodies are posed; it shows with the next picture.
func hold(sim: FightSim, actors: Array[ArnActor], amount: float) -> void:
	var a: FightBody = sim.fighters[0]
	var b: FightBody = sim.fighters[1]
	var line := Vector3(b.x - a.x, 0, b.z - a.z)
	line = line.normalized() if line.length() > 1.0 else Vector3(sim.right_x, 0, sim.right_z).normalized()
	var free: bool = _counts(a) and _counts(b) and sim.gap < 1700
	var want: float = 0.0
	if free:
		want = clampf(gap + missing(balls(actors[0], a), balls(actors[1], b), line), 0.0, MOST)
	if want > gap:
		gap += (want - gap) * COME
	else:
		gap += (want - gap) * (GO_AIR if a.state == FightBody.State.LAUNCHED or b.state == FightBody.State.LAUNCHED else GO) * amount
	# who stands at the wall stays there, the other one makes the room
	var part: float = 0.5
	var edge := Vector2(sim.rules.half_x - 200, sim.rules.half_z - 200)
	if absi(b.x) > edge.x or absi(b.z) > edge.y:
		part = 1.0
	elif absi(a.x) > edge.x or absi(a.z) > edge.y:
		part = 0.0
	actors[0].shift = actors[0].shift.lerp(-line * gap * part, 0.7)
	actors[1].shift = actors[1].shift.lerp(line * gap * (1.0 - part), 0.7)
	for i in 2:
		actors[i].reach = _reach(actors[i], sim.fighters[i], actors[1 - i], sim.fighters[1 - i])


static func _counts(b: FightBody) -> bool:
	return b.state != FightBody.State.HOLD and b.state != FightBody.State.HELD and b.state != FightBody.State.DOWN


## How far ahead a blow may go before it comes out at the back of the other one.
static func _reach(me: ArnActor, b: FightBody, other: ArnActor, o: FightBody) -> float:
	var m: FightMove = b.move()
	if b.state != FightBody.State.ATTACK or m == null or not _counts(o):
		return 9.0
	var ahead := Vector3(b.face_x, 0, b.face_z) / 1000.0
	var at: Vector3 = me.body.position
	var side: float = (other.body.position - at).dot(ahead.cross(Vector3.UP))
	if absf(side) > 0.40:
		return 9.0
	var high: float = me.strike_height()
	var out: float = 9.0
	for id: String in ["head", "chest", "hips", "knee_l", "knee_r"]:
		var j: Vector3 = other.body.joint(id)
		if absf(j.y - high) < 0.24:
			out = minf(out, (j - at).dot(ahead) - (SKIN if id != "knee_l" and id != "knee_r" else 0.06))
	return maxf(out, 0.42)
