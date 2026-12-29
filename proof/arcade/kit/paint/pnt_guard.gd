class_name PntGuard
extends RefCounted
## A painted person in a duel: guard, repel, a broken guard, standing on a weapon, the final stroke, and what the row of a duelist looks like. The rules are CmbGuard and CmbDuel
## (kit combo); they tell clip, step, side, chain, last, contact, blow, contact_in, springs in state(). The poses: poses/guard.txt. PntMoves owns one. A frog has his own.

const CLIPS: Array[String] = ["guard", "repel", "guard_hit", "guard_break", "stand_on", "head_kick", "fallen"]
const SOFT: Dictionary = {"guard": 4, "repel": 0, "guard_hit": 0, "guard_break": 4, "stand_on": 4, "fallen": 6}      # steps in which the pose before melts into it
const MEETS: float = 2.0                   # steps until the weapon is where the blow is. The press was before: it only looks late, it is not
const STAYS: float = 5.0                   # and until it leaves that place
const WIDE: Vector2 = Vector2(4.0, 13.0)   # the last of a row: his arm is thrown wide from here to there
const END_ACTIVE: int = 6                  # steps of the final stroke after its contact that belong to the cut
const PACE: float = 74.0                   # steps of a breath in the guard
const SHUFFLE: float = 0.30                # body heights of one round of his feet when he walks in his guard

var _step: int = -1
var _walked: float = 0.0


## Is this a move of the duel that he has a pose for?
func has(m: PntMoves, clip: String) -> bool:
	return clip in CLIPS and m.has("ward")


## The state as PntMoves knows it: the final stroke and the blows of a duelist are blows like all others. steps: how long this part of it is, 0: as before.
func told(m: PntMoves, state: Dictionary) -> Array:
	if state.clip == "final_stroke" and m.has("final.hit"):
		var at := int(state.get("step", 0))
		var contact := int(state.get("contact", 14))
		var long := roundi(at / maxf(float(state.t), 0.001)) if at > 0 else contact * 3
		if at < contact:
			return [state.merged({"attack": "final", "phase": "startup", "t": float(at) / contact}, true), contact]
		if at < contact + END_ACTIVE:
			return [state.merged({"attack": "final", "phase": "active", "t": float(at - contact) / (END_ACTIVE - 1)}, true), END_ACTIVE]
		return [state.merged({"attack": "final", "phase": "recovery", "t": clampf(float(at - contact - END_ACTIVE) / maxi(long - contact - END_ACTIVE, 1), 0.0, 1.0)}, true), long]
	var blow: String = state.get("blow", "")
	if blow != "" and m.has(blow + ".hit") and state.get("phase", "") in ["startup", "active", "recovery"]:
		var steps := 0
		if state.phase == "startup" and state.has("contact_in"):
			steps = roundi(float(state.contact_in) / maxf(1.0 - float(state.t), 0.01))
		return [state.merged({"attack": blow}, true), steps]
	return [state, 0]


## True: another blow met him while he still answered the one before, so it begins anew.
func again(state: Dictionary) -> bool:
	var at := int(state.get("step", 0))
	var new: bool = state.clip in ["repel", "guard_hit"] and at < _step
	_step = at if state.clip in CLIPS else -1
	return new


func pose(m: PntMoves, clip: String, t: float, state: Dictionary, from: PackedFloat32Array, went: float) -> PackedFloat32Array:
	var k := float(state.get("step", m._in))
	var side: String = state.get("side", "middle")
	m.behind = false
	m.face = "effort"
	match clip:
		"repel", "guard_hit":
			var met := m.get_pose("meets_" + side if m.has("meets_" + side) else "meets_middle")
			var a := from.duplicate()
			for i: int in [PntPose.TUMBLE, PntPose.ROUND, PntPose.REST, PntPose.DROP]:      # out of a roll he is on his feet at once
				a[i] = 0.0
			PntPose.unwind(a, met)
			var p := PntPose.mix(a, met, _ease(minf((k + 1.0) / MEETS, 1.0)))
			if clip == "guard_hit":                # it pushes him: the arms give, he leans away, and has himself again
				var gives := sin(PI * clampf(k / 14.0, 0.0, 1.0))
				p[PntPose.HAND_R] -= 0.11 * gives
				p[PntPose.LEAN] -= 12.0 * gives
				p[PntPose.HIPS] -= 0.05 * gives
				return PntPose.mix(p, _ward(m, went), _ease(clampf((k - 7.0) / 7.0, 0.0, 1.0)))
			if state.get("last", false) and side != "air":
				var wide := m.get_pose("meets_wide")
				PntPose.unwind(p, wide)
				p = PntPose.mix(p, wide, 1.0 - pow(1.0 - clampf((k - MEETS) / (WIDE.x - MEETS + 1.0), 0.0, 1.0), 2.0))
				p[PntPose.LONG] += 0.10 * sin(PI * clampf((k - MEETS) / 4.0, 0.0, 1.0))
				return PntPose.mix(p, _ward(m, went), _ease(clampf((k - WIDE.y) / 10.0, 0.0, 1.0)))
			var on := clampf((k - MEETS) / 3.0, 0.0, 1.0)
			p[PntPose.AIM] += 13.0 * on            # it springs on
			p[PntPose.HAND_R] += 0.03 * on
			return PntPose.mix(p, _ward(m, went), _ease(clampf((k - STAYS) / 9.0, 0.0, 1.0)))
		"guard_break":
			m.face = "worried"
			var p := PntPose.mix(m.get_pose("sprung"), m.get_pose("knees"), _ease(clampf((k - 5.0) / 7.0, 0.0, 1.0)))
			return PntPose.mix(p, _ward(m, went), _ease(clampf((t - 0.72) / 0.28, 0.0, 1.0)))
		"stand_on":                                # on the weapon of the thrust: low, one foot on the wood
			var p := m.get_pose("land")
			p[PntPose.FOOT_L + 1] += 0.07
			return PntPose.mix(p, _ward(m, went), _ease(clampf((t - 0.45) / 0.55, 0.0, 1.0)))
		"head_kick":
			var p := m.get_pose("jump")
			p[PntPose.FOOT_L] = 0.18
			p[PntPose.FOOT_L + 1] = 0.05 + 0.2 * t
			return PntPose.mix(p, m.get_pose("apex"), _ease(t))
		"fallen":
			m.face = "sleep" if t > 0.12 and t < 0.75 else "hurt"
			var p := PntPose.mix(m.get_pose("knees"), m.get_pose("lies"), _ease(clampf(t / 0.16, 0.0, 1.0)))
			p = PntPose.mix(p, m.get_pose("knees"), _ease(clampf((t - 0.68) / 0.18, 0.0, 1.0)))
			return PntPose.mix(p, _ward(m, went), _ease(clampf((t - 0.86) / 0.14, 0.0, 1.0)))
	return _ward(m, went)


## Laid over a foe whose blow sprang off: weapon and body fly back (springs 1 to 0), and stay open while the arm hangs wide (flung).
func thrown(m: PntMoves, p: PackedFloat32Array, state: Dictionary) -> PackedFloat32Array:
	var much := maxf(float(state.get("springs", 0.0)), 0.55 if state.get("flung", false) and state.get("phase", "") == "recovery" and float(state.t) < 0.6 else 0.0)
	if much <= 0.0 or not m.has("sprung"):
		return p
	var to := m.get_pose("sprung")
	PntPose.unwind(to, p)
	return PntPose.mix(p, to, minf(much * 1.15, 1.0))


## Feet wide, weapon before him, eyes over it on the foe. It breathes, and it walks in small steps without crossing the feet.
func _ward(m: PntMoves, went: float) -> PackedFloat32Array:
	var breath := 0.5 - 0.5 * cos(TAU * m.life / PACE)
	var p := PntPose.mix(m.get_pose("ward"), m.get_pose("ward_b"), breath)
	p[PntPose.AIM] += (0.8 if m.calm else 2.0) * sin(TAU * m.life / PACE - 0.9)
	_walked = _walked + went if absf(went) > 0.0008 else 0.0
	if _walked != 0.0:
		for one: Array in [[PntPose.FOOT_L, 0.0], [PntPose.FOOT_R, 0.5]]:               # one foot stands while the other goes on
			var u := fposmod(_walked / SHUFFLE + float(one[1]), 1.0)
			var ahead := lerpf(0.5, -0.5, u / 0.62) if u < 0.62 else lerpf(-0.5, 0.5, _ease((u - 0.62) / 0.38))
			p[one[0]] += ahead * SHUFFLE * 0.62
			p[int(one[0]) + 1] += 0.045 * sin(PI * clampf((u - 0.62) / 0.38, 0.0, 1.0))
	return p


static func _ease(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)
