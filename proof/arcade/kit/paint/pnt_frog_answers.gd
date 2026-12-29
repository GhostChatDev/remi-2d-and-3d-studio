class_name PntFrogAnswers
extends RefCounted
## What is left when a duel is decided: he sits on his behind, stands on the weapon of a thrust, kicks off a head, and the final stroke. PntFrogGuard is built on this;
## what these pictures share with its own is here too.

const FAR_SIDE: Vector2 = Vector2(0.30, 40.0)   # body heights, degrees away from us
const RAISING: float = 3.2                 # so much quicker than the usual rule his hands may go then
const ROUND_US: Vector3 = Vector3(-0.06, 0.06, 0.996)
const SITS: Vector2 = Vector2(58.0, 42.0)   # how steep the pencil is while he falls on his behind, and when he sits: ahead of him over his legs, never upright before his eye
const BREATHES_IN: float = 5.0             # steps into the held breath before the final stroke
## The one cut: steps from the contact, where the shaft points. Level round him, past us, and up along the line of his body.
const CUT: Array = [[-4.0, Vector3(-0.95, -0.17, 0.24)], [-3.0, Vector3(-0.72, -0.20, 0.66)], [-2.0, Vector3(-0.10, -0.18, 0.98)], [-1.0, Vector3(0.70, -0.24, 0.67)], [0.0, Vector3(0.97, 0.20, 0.10)], [2.0, Vector3(0.90, 0.40, -0.04)], [5.0, Vector3(0.92, 0.38, 0.0)]]
var place: Vector2 = Vector2.INF           # the contact, body heights from his feet, y up; PntFrogSkin counts it
var strikes: bool = false                  # the pencil goes where the blow says, as in any stroke
var flows: float = 1.0                     # how much quicker than PntFrogRule has it the pencil may go; 0: straight there
var cuts: bool = false                     # the final stroke is on its way
var _a: PackedFloat32Array = []            # out of this pose
var _way: Vector3 = Vector3.RIGHT          # and so the pencil lay


static func _ease(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## From one way of the shaft to another; right round it goes over the top, never through his face.
static func turned(a: Vector3, b: Vector3, u: float) -> Vector3:
	if a.dot(b) < -0.96:
		a = (a + Vector3(0.0, 0.35, 0.1)).normalized()
	if a.x < -0.5 and a.y < 0.6 and b.x > 0.3:     # from low behind him the point comes round past us, under his chin: over the top his face would be in its way
		return a.slerp(ROUND_US, u * 2.0).normalized() if u < 0.5 else ROUND_US.slerp(b, clampf(u * 2.0 - 1.0, 0.0, 1.0)).normalized()
	if b.x < -0.5 and b.y < 0.6 and a.x > 0.3:     # and the same way back
		return a.slerp(ROUND_US, u * 2.0).normalized() if u < 0.5 else ROUND_US.slerp(b, clampf(u * 2.0 - 1.0, 0.0, 1.0)).normalized()
	return a.slerp(b, clampf(u, 0.0, 1.0)).normalized()


static func _points(p: PackedFloat32Array, way: Vector3) -> void:
	var a := PntPose.aim_of(way)
	p[PntPose.AIM] = a.x
	p[PntPose.DEEP] = a.y


## Body by body: the shaft and his arms are there first, then the trunk, the head, and last his feet.
static func _over(a: PackedFloat32Array, b: PackedFloat32Array, arms: float, trunk: float, head: float, feet: float) -> PackedFloat32Array:
	var p := b.duplicate()
	for i in PntPose.size:
		p[i] = lerpf(a[i], b[i], [feet, trunk, trunk, arms, head, arms][PntFrogBlow.part_of(i)])
	return p


## His feet go to another place, they do not slide there.
func _lifts_feet(p: PackedFloat32Array, u: float) -> void:
	for f: int in [PntPose.FOOT_R, PntPose.FOOT_L]:
		var way := absf(p[f] - _a[f])
		p[f + 1] += minf(way * 0.5, 0.06) * sin(PI * clampf(u, 0.0, 1.0))


## Too many blows: his legs go, he sits down hard, and the world goes round.
func _sits(m: PntFrogMoves, k: int) -> PackedFloat32Array:
	m.face = "whoops"
	m.giddy = PntFrogMoves.HIS_GIDDY - mini(k, 34)
	var up := m.get_pose("sat_up")
	var sat := m.get_pose("sat")
	strikes = k < 3
	flows = RAISING if strikes else 1.0
	var t := float(k)
	var p := _over(_a, up, _ease((t + 1.0) / 4.0), _ease((t + 1.0) / 4.0), _ease((t + 1.0) / 5.0), _ease((t + 1.0) / 5.0))
	var way := turned(_way, PntPose.way(SITS.x, 8.0), (t + 1.0) / 4.0)
	if t > 3.0:
		var u := clampf((t - 3.0) / 4.0, 0.0, 1.0)
		p = PntPose.mix(up, sat, u * u)
		way = turned(PntPose.way(SITS.x, 8.0), PntPose.way(SITS.y, 4.0), u)
	if t >= 7.0:                                  # he bounces once, and once more a little
		var b := t - 7.0
		p = sat.duplicate()
		p[PntPose.HIPS + 1] += 0.055 * absf(sin(PI * b / 7.0)) * exp(-b * 0.20)
		p[PntPose.LEAN] += 7.0 * sin(TAU * b / 26.0)
		p[PntPose.SIDE] += 6.0 * cos(TAU * b / 26.0)
		p[PntPose.FOOT_L + 1] += 0.05 * exp(-b * 0.3) * absf(sin(b * 0.6))
		way = PntPose.way(SITS.y + 5.0 * sin(TAU * b / 26.0 - 0.6), 4.0)
	p[PntPose.SLIDE] = lerpf(_a[PntPose.SLIDE], 0.58, _ease((t + 1.0) / 6.0))
	p[PntPose.PRESS] = 0.0
	_points(p, way)
	return p


## Down onto the shaft of the thrust with both feet. He gives in, stands up on it, and shows who is on top.
func _stands_on(m: PntFrogMoves, k: int) -> PackedFloat32Array:
	m.face = "effort" if k < 3 else "glad"
	var low := m.get_pose("upon_in")
	var on_ := m.get_pose("upon")
	strikes = k < 3
	flows = 0.0 if strikes else 1.0
	var u := _ease((k - 3.0) / 7.0)
	var p := PntPose.mix(low, on_, u)
	var here := place if place != Vector2.INF else Vector2(0.2, 0.06)
	for f: int in [PntPose.FOOT_R, PntPose.FOOT_L]:
		p[f] += here.x - 0.2
		p[f + 1] = maxf(here.y, 0.03)
	p[PntPose.HIPS] += here.x - 0.2
	p[PntPose.HIPS + 1] += 0.012 * sin(k * 0.8) * exp(-k * 0.12)            # the shaft under him swings
	p[PntPose.SIDE] += 4.0 * sin(k * 0.5) * exp(-k * 0.08)
	var far := _ease((k + 1.0) / 3.0)
	var there := _ease((k + 1.0) / 5.0)              # the pencil comes later than his feet, round his face
	if there < 1.0:
		p = _over(_a, p, there, _ease((k + 1.0) / 5.0), _ease((k + 1.0) / 5.0), 1.0)
	_points(p, turned(_way, PntPose.way(lerpf(28.0, 58.0, u), 10.0), there))
	p[PntPose.SLIDE] = lerpf(_a[PntPose.SLIDE], 0.50, there)
	if there < 1.0:
		p[PntPose.HAND_R + 2] -= FAR_SIDE.x         # off his shoulder it passes behind his head, not over his face
		p[PntPose.DEEP] -= FAR_SIDE.y
	p[PntPose.PRESS] = 0.0
	return p


## One sole on a head, a push, and up.
func _kicks(m: PntFrogMoves, k: int) -> PackedFloat32Array:
	m.face = "glad"
	strikes = k < 3
	flows = RAISING if strikes else 1.0
	var p := PntPose.mix(m.get_pose("offhead"), m.get_pose("offhead_up"), _ease((k - 1.0) / 5.0))
	if k > 8:
		p = PntPose.mix(p, m.get_pose("apex"), 0.5 * _ease((k - 8.0) / 6.0))
	var far := _ease((k + 1.0) / 3.0)
	if k < 3:
		p = _over(_a, p, far, far, far, 1.0)
	_points(p, turned(_way, PntPose.way(38.0 + 1.5 * k, 12.0), far))
	p[PntPose.SLIDE] = lerpf(_a[PntPose.SLIDE], 0.50, far)
	p[PntPose.PRESS] = 0.0
	return p


## Breath in, and held; one cut; and nothing moves any more but his scarf.
func _ends(m: PntFrogMoves, k: int) -> PackedFloat32Array:
	var contact := int(m.said.get("contact", 14))
	var at := float(k - contact)
	var breath := m.get_pose("final.breath")
	m.face = "ready" if at < -1.0 else ("effort" if at < 4.0 else "sleep")
	strikes = k < 3 or at >= -4.0 and at < 6.0
	flows = 0.0 if at > -4.0 and strikes else RAISING if strikes else 1.0
	cuts = at > -4.0 and strikes
	var p: PackedFloat32Array
	if at < -4.0:
		var u := _ease((k + 1.0) / BREATHES_IN)
		p = _over(_a, breath, u, u, u, _ease((k + 1.0) / 6.0))
		p[PntPose.CRUNCH] -= 7.0 * _ease((k + 1.0) / 6.0)           # his chest fills and stays full
		p[PntPose.HIPS + 1] -= 0.008 * _ease((k + 1.0) / 6.0)
		_lifts_feet(p, (k + 1.0) / 6.0)
		_points(p, turned(_way, CUT[0][1], u))
		p[PntPose.PRESS] = 0.0
		return p
	var cut := m.get_pose("final.cut")
	var still := m.get_pose("final.still")
	if at <= 0.0:
		var u := (at + 4.0) / 4.0
		breath[PntPose.CRUNCH] -= 7.0
		p = _over(breath, cut, u * u, 1.0 - pow(1.0 - u, 1.7), u, 1.0 - pow(1.0 - u, 2.2))
		p[PntPose.HAND_R + 2] += 0.16 * sin(PI * u)                  # round before him, not through him
		p[PntPose.HAND_R + 1] -= 0.11 * sin(PI * u)
	else:
		p = PntPose.mix(cut, still, 1.0 - pow(1.0 - clampf(at / 6.0, 0.0, 1.0), 2.4))
	var i := 0
	while i < CUT.size() - 2 and at > float(CUT[i + 1][0]):
		i += 1
	_points(p, turned(CUT[i][1], CUT[i + 1][1], inverse_lerp(CUT[i][0], CUT[i + 1][0], at)))
	p[PntPose.PRESS] = 0.0
	var long := int(roundf(k / maxf(float(m.said.get("t", 0.0)), 0.001))) if float(m.said.get("t", 0.0)) > 0.0 else 44
	if k > long - 5:
		m.face = "calm"
	return p
