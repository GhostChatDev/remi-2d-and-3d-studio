class_name ArnRoom
extends RefCounted
## Two bodies need room. The rules know circles on the floor; bent backs, heads and knees are bigger than that. This moves only
## the picture: it holds the two bodies apart where they would meet, shortens a blow that is thrown too near, and leads a blow that lands to the skin it hits.

## Joint -> radius in metres of the ball around it. Thin parts may cross a little, trunks and heads may not.
const BALLS: Dictionary = {"head": 0.135, "chest": 0.165, "hips": 0.165, "knee_l": 0.075, "knee_r": 0.075, "shin_l": 0.07, "shin_r": 0.07, "foot_l": 0.045, "foot_r": 0.045}
const MOST: float = 0.46              ## metres the picture may differ from the rules, both together
const MOST_AIR: float = 0.75          ## the same while a body flies on after a contact: its legs swing wide
const HEADS: float = 0.03             ## how little it helps two heads to pass beside each other
const COME: float = 0.75              ## part of the missing room made in a step
const GO: float = 0.10                ## and given back,
const GO_AIR: float = 0.22            ## faster while a body flies, when nobody sees feet slide
const LIMB: float = 0.035             ## a fist, shin or elbow sinks in a little
const RISING: Array[String] = ["uppercut", "crouch_upper"]
const THROUGH: float = 0.08           ## a rising blow goes on up while both stand still
const NEAR_MISS: int = 330            ## mm beyond its box from where a blow is still led to the body
const THICK: Dictionary = {"shoulder": 0.20, "elbow": 0.06}      ## what hits is thicker here than its joint
const LET_GO: float = 0.16            ## after the hit pause a blow goes its own way again in about 6 steps
const PARTS: Array[Array] = [["head", "head", 0.115], ["chest", "hips", 0.15], ["hips", "knee_l", 0.08], ["hips", "knee_r", 0.08], ["knee_l", "foot_l", 0.055], ["knee_r", "foot_r", 0.055]]
const ARMS: Array[Array] = [["elbow_l", "hand_l", 0.05], ["elbow_r", "hand_r", 0.05]]
const SKIN: float = 0.13              ## a fist stops this far before the middle of what it hits

var _on: Array[int] = [-1, -1]        ## the part of the other one a blow has met; it stays there while both stand still
var _hold: Array[float] = [0.0, 0.0]  ## how much of the lead is left after the contact
var _leg_room: Array[float] = [0.0, 0.0]  ## metres a kick would go too far: whoever kicks from very near is seen to take half a step back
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
			if i == "head" and j == "head":                # faces next to each other look like one from the side
				var aside: float = d.dot(line.cross(Vector3.UP))
				beside -= aside * aside * (1.0 - HEADS)
			if beside < r * r:
				out = maxf(out, sqrt(r * r - beside) - along)
	return out


## The balls of a body. The limb that strikes is left out: it is meant to touch.
static func balls(a: ArnActor, b: FightBody) -> Dictionary:
	var out: Dictionary = {}
	var limb: String = a.striker() if b.state == FightBody.State.ATTACK else ""
	for id: String in BALLS:
		if id.begins_with("shin"):
			continue
		if limb != "" and id.right(2) == limb.right(2) and (limb.begins_with("foot") or limb.begins_with("knee")):
			continue
		out[id] = a.body.joint(id)
	if b.state == FightBody.State.LAUNCHED:            # legs that swing up may not go through a face
		for side: String in ["_l", "_r"]:
			out["shin" + side] = (a.body.joint("knee" + side) + a.body.joint("foot" + side)) * 0.5
	return out


## Holds the two apart. Called once per step, after the bodies are posed; it shows with the next picture.
func hold(sim: FightSim, actors: Array[ArnActor], amount: float) -> void:
	var a: FightBody = sim.fighters[0]
	var b: FightBody = sim.fighters[1]
	var line := Vector3(b.x - a.x, 0, b.z - a.z)
	line = line.normalized() if line.length() > 1.0 else Vector3(sim.right_x, 0, sim.right_z).normalized()
	var free: bool = _counts(a) and _counts(b) and sim.gap < 1700
	var flies: bool = a.state == FightBody.State.LAUNCHED or b.state == FightBody.State.LAUNCHED
	var want: float = 0.0
	if free:
		want = clampf(gap + maxf(missing(balls(actors[0], a), balls(actors[1], b), line), maxf(_leg_room[0], _leg_room[1])), 0.0, MOST_AIR if flies and a.pause == 0 and b.pause == 0 else maxf(MOST, gap))
	var struck: bool = a.pause > 0 or b.pause > 0 or flies  # in the shock of a contact and in the air bodies part at once
	if want > gap:
		gap += (want - gap) * (1.0 if struck else COME)
	else:
		gap += (want - gap) * (GO_AIR if flies else GO) * amount
	# who stands at the wall stays there, the other one makes the room
	var part: float = 0.5
	var edge := Vector2(sim.rules.half_x - 200, sim.rules.half_z - 200)
	if absi(b.x) > edge.x or absi(b.z) > edge.y:
		part = 1.0
	elif absi(a.x) > edge.x or absi(a.z) > edge.y:
		part = 0.0
	for i in 2:
		var to: Vector3 = -line * gap * part if i == 0 else line * gap * (1.0 - part)
		var by: Vector3 = (to - actors[i].shift) * (1.0 if struck else 0.7)
		actors[i].shift += by
		if struck and actors[i].grip.is_empty():
			actors[i].body.position += by
		actors[i].reach = _reach(actors[i], sim.fighters[i], actors[1 - i], sim.fighters[1 - i])
		_lead(i, actors[i], sim.fighters[i], actors[1 - i], sim.fighters[1 - i])


## Fists and feet fly a drawn path, bodies differ in size and stand where they like: this leads the last part of the path to the
## nearest skin, so that what the rules call a hit is seen to touch. A blow that cannot reach is left as it is drawn.
func _lead(i: int, me: ArnActor, b: FightBody, other: ArnActor, o: FightBody) -> void:
	var m: FightMove = b.move()
	me.lead = 0.0
	_leg_room[i] = 0.0
	if b.state != FightBody.State.ATTACK or m == null or m.level == FightMove.Level.THROW or m.shot_speed > 0 or RigClips.striker(m.clip) == "" or not _counts(o):
		_on[i] = -1
		return
	if b.t < m.startup:
		_on[i] = -1
		_hold[i] = 1.0
	elif b.pause > 0 and m.clip in RISING and b.y == 0:
		_hold[i] = maxf(0.0, _hold[i] - THROUGH)
	elif b.pause == 0 and (_on[i] >= 0 or b.t > m.startup + m.active):
		_hold[i] = maxf(0.0, _hold[i] - LET_GO)
	var at: Vector3 = me.strike_place()
	var ahead := Vector3(b.face_x, 0, b.face_z) / 1000.0
	var way: Vector3 = other.body.position - me.body.position
	if absf(way.dot(ahead.cross(Vector3.UP))) > 0.45 or not _in_reach(b, o, m) or _hold[i] <= 0.0:
		return
	var parts: Array = PARTS + ARMS if o.state == FightBody.State.BLOCK else PARTS
	var thick: float = THICK.get(RigClips.striker(m.clip).get_slice("_", 0), LIMB)
	var best: float = INF
	var part: int = -1
	var spot := Vector3.ZERO
	for n in parts.size():
		if _on[i] >= 0 and n != _on[i]:
			continue
		var p: Vector3 = Geometry3D.get_closest_point_to_segment(at, other.body.joint(parts[n][0]), other.body.joint(parts[n][1]))
		# from below under the chin, else from where the blow comes
		var from: Vector3 = (at - p).normalized() * 0.6 - ahead + (Vector3.DOWN * 0.8 if m.clip in RISING else Vector3.ZERO)
		p += from.normalized() * (parts[n][2] + thick)
		if at.distance_to(p) < best:
			best = at.distance_to(p)
			spot = p
			part = n
	if b.pause > 0:
		_on[i] = part
	me.goal = spot
	me.lead = _hold[i] * smoothstep(0.45, 1.0, float(b.t + 1) / m.startup)
	if RigClips.striker(m.clip).begins_with("foot"):
		_leg_room[i] = maxf(0.0, (at - spot).dot(ahead)) * me.lead


## As the rules see it, without the room that only the picture makes.
static func _in_reach(b: FightBody, o: FightBody, m: FightMove) -> bool:
	return ((o.x - b.x) * b.face_x + (o.z - b.z) * b.face_z) / 1000 < m.far + NEAR_MISS and absi(o.y - b.y) < 1200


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
