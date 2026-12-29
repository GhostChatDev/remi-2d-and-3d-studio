class_name PntFrogGuard
extends PntFrogAnswers
## Remi in the duel: he guards, blocks, repels, sits down, stands on a weapon, kicks off a head, and ends it with one stroke. The rules are CmbGuard (kit combo); it says in state()
## clip, step, side, chain, last, at, push, weight, contact. Here it becomes a picture. PntFrogMoves owns one:  guard.has(clip),  guard.step(moves, clip)
## Where wood meets blade is a place in the world. The pose says how the shaft lies there and how far from his near hand; the solver brings that point of the shaft exactly there (brings).
## Each side has two pictures that take turns: the pencil goes round in his fingers from one to the next, so a chain is a dance.

const CLIPS: Array[String] = ["guard", "repel", "guard_hit", "guard_break", "final_stroke", "stand_on", "head_kick", "fallen"]
## picture -> aim (degrees), deep (degrees towards us), body heights along the shaft from his near hand to the contact, which part of the shaft that hand holds, and by how many degrees the
## pencil springs on after the contact.
const MEETS: Dictionary = {
	"high_1": [118.0, 4.0, 0.30, 0.46, 26.0], "high_2": [-20.0, 4.0, 0.27, 0.57, -30.0],
	"middle_1": [97.0, 4.0, 0.22, 0.46, -34.0], "middle_2": [-79.0, 5.0, 0.25, 0.64, 48.0],
	"low_1": [-26.0, 4.0, 0.25, 0.62, 12.0], "low_2": [153.0, 4.0, -0.17, 0.66, 16.0],
	"back_1": [-98.0, 4.0, 0.25, 0.64, 60.0], "back_2": [76.0, 4.0, 0.24, 0.46, -26.0],
	"air_1": [112.0, 4.0, 0.22, 0.52, -50.0], "air_2": [-10.0, 6.0, 0.24, 0.59, 60.0],
}
const WIDE: Dictionary = {"wide_1": [24.0, 16.0], "wide_2": [66.0, -8.0]}          # the last of a row: aim, deep where his arm stops
const NOMINAL: Dictionary = {"high": 0.36, "middle": 0.47, "low": 0.45, "back": 0.46, "air": 0.45}       # there a contact lies as the poses are drawn, body heights before him: nearer, and he leans away
const LETS_GO: Vector2i = Vector2i(2, 5)       # steps the shaft stays at the contact, and until it is back in the guard's own way
const COMES_BACK: Vector2 = Vector2(5.0, 13.0)       # steps after a repel in which he flows into his guard again
const WIDE_AT: Vector3 = Vector3(6.0, 13.0, 23.0)      # steps: his arm is wide, stays so, and he has his guard again
const RAISES: float = 2.0                  # steps until the pencil is between him and the foe
const UNDER: Vector2 = Vector2(0.06, 0.10)      # body heights ahead and down: half way into the guard the shaft passes under his mouth
const PLANTS: float = 5.0                  # and until his feet stand wide
const SHUFFLE: float = 0.30                # body heights of one round of his feet when he walks in his guard
const PACE: float = 66.0                   # steps of a breath in his guard
const BESIDE: Array[float] = [0.0, -0.05, 0.05, -0.10, 0.10, -0.16]          # body heights lower or higher on the way round his face
const FITS: Array[float] = [0.0, 5.0, -5.0, 10.0, -10.0, 16.0, -16.0, 23.0, -23.0, 31.0, -31.0, 40.0, -40.0, 52.0, -52.0]      # degrees round the contact in which the shaft looks for a way beside his face

var on: String = ""                        # what he does now
var draws: bool = false                    # its line is drawn
var picture: String = ""
var _k: int = 0
var _chain: int = -1
var _turns: int = 0
var _side_was: String = ""
var _walked: float = 0.0
var _long: int = 14


## A frog without these poses is shown the old way.
static func has(m: PntMoves, clip: String) -> bool:
	return clip in CLIPS and m.has("ward")


## The pose of this step. m.said is the state of the hero.
func step(m: PntFrogMoves, clip: String, fresh: bool) -> PackedFloat32Array:
	var k := int(m.said.get("step", m._in))
	var chain := int(m.said.get("chain", 0))
	if fresh or clip != on or k < _k or clip == "repel" and chain != _chain:
		_begins(m, clip)
	on = clip
	_k = k
	_chain = chain
	strikes = false
	cuts = false
	flows = 1.0
	draws = false
	m.behind = false
	var p: PackedFloat32Array
	match clip:
		"repel": p = _repels(m, k)
		"guard_hit": p = _braces(m, k)
		"guard_break": p = _sits(m, k)
		"stand_on": p = _stands_on(m, k)
		"head_kick": p = _kicks(m, k)
		"final_stroke": p = _ends(m, k)
		_: p = _guards(m, k)
	return p


## He does something else now.
func leaves() -> void:
	on = ""
	strikes = false
	cuts = false
	flows = 1.0
	draws = false
	_chain = -1


func _begins(m: PntFrogMoves, clip: String) -> void:
	_a = m.now.duplicate()
	_way = m.solve.weapon_way if m.solve != null and m.solve.weapon_way != Vector3.ZERO else PntPose.way(_a[PntPose.AIM], _a[PntPose.DEEP])
	for i: int in [PntPose.TUMBLE, PntPose.ROUND, PntPose.REST, PntPose.DROP]:            # out of a roll he is on his feet at once
		_a[i] = 0.0
	if clip in ["repel", "guard_hit"]:
		_turns += 1
		var side: String = m.said.get("side", "middle")
		picture = "%s_%d" % [side if MEETS.has(side + "_1") else "middle", 1 + _turns % 2]
		m.wary = PntFrogMoves.HIS_WARY


## The guard itself: feet wide, his eyes over the pencil on the foe. It breathes, and it walks with small steps, never crossing his feet.
func _ward(m: PntFrogMoves) -> PackedFloat32Array:
	m.face = "ready"
	var breath := 0.5 - 0.5 * cos(TAU * m.life / PACE)
	var p := PntPose.mix(m.get_pose("ward"), m.get_pose("ward_b"), breath)
	p[PntPose.CRUNCH] -= 4.0 * breath
	p[PntPose.AIM] += 2.0 * sin(TAU * m.life / PACE - 0.9)
	var by := m.went if not is_nan(m.went) else 0.0
	if m._runs:
		_walked = _walked + by if absf(by) > 0.0008 else 0.0
	if _walked != 0.0:
		var at := fposmod(_walked / SHUFFLE, 1.0)
		for one: Array in [[PntPose.FOOT_L, 0.0], [PntPose.FOOT_R, 0.5]]:             # one foot stands and stays behind while the other goes on
			var u := fposmod(at + float(one[1]), 1.0)
			var ahead := lerpf(0.5, -0.5, u / 0.62) if u < 0.62 else lerpf(-0.5, 0.5, _ease((u - 0.62) / 0.38))
			p[one[0]] += ahead * SHUFFLE * 0.62
			p[int(one[0]) + 1] += 0.045 * sin(PI * clampf((u - 0.62) / 0.38, 0.0, 1.0))
		p[PntPose.HIPS + 1] += 0.010 * sin(TAU * 2.0 * at)
	return p


func _guards(m: PntFrogMoves, k: int) -> PackedFloat32Array:
	var p := _ward(m)
	if _a.is_empty() or m._in > PLANTS + 6.0:
		return p
	var t := float(m._in) + 1.0
	strikes = t <= RAISES + 1.0
	flows = 0.0 if strikes else 1.0
	var far := 1.0 if t >= RAISES else 0.75
	var to := PntPose.way(p[PntPose.AIM], p[PntPose.DEEP])
	p = _over(_a, p, far, _ease(t / 4.0), _ease(t / 4.0), _ease(t / PLANTS))
	_lifts_feet(p, t / PLANTS)
	_points(p, turned(_way, to, far))
	if far < 1.0:                              # half way there his hand is lower and further from him: the shaft passes under his mouth
		p[PntPose.HAND_R] += UNDER.x
		p[PntPose.HAND_R + 1] -= UNDER.y
	p[PntPose.PRESS] = 0.0
	return p


## The contact is counted from his feet. Nearer than the pose thinks, and all of him over his feet leans back so far.
func _at(m: PntFrogMoves, p: PackedFloat32Array) -> Vector2:
	var side: String = picture.get_slice("_", 0)
	var here := place if place != Vector2.INF else Vector2(NOMINAL[side], {"high": 1.02, "low": 0.24, "back": 0.62, "air": 0.50}.get(side, 0.60))
	var off := clampf(here.x - float(NOMINAL[side]), -0.17, 0.14)
	p[PntPose.HIPS] += off
	p[PntPose.LEAN] += off * 30.0
	return here


## Lets the shaft lie as the picture wants it and tells the solver which point of it has to be where.
func _meets(m: PntFrogMoves, p: PackedFloat32Array, here: Vector2, holds: float) -> Vector3:
	var how: Array = MEETS[picture]
	var way := PntPose.way(how[0], how[1])
	p[PntPose.SLIDE] = how[3]
	p[PntPose.PRESS] = 0.0
	_points(p, way)
	if m.solve != null and holds > 0.0:
		m.solve.meets = Vector3(here.x, here.y, how[2])
		var hand := PntFrogSolve.in_space(here, 0.13) - way * float(how[2]) - m.solve.middle_at
		PntPose.put(p, PntPose.HAND_R, hand)
	return way


func _repels(m: PntFrogMoves, k: int) -> PackedFloat32Array:
	m.face = "effort"
	var last: bool = m.said.get("last", false)
	var hit := m.get_pose("repel." + picture)
	var here := _at(m, hit)
	var way := _meets(m, hit, here, 1.0 if k < LETS_GO.x else 0.0)
	strikes = true
	flows = 0.0
	if k < LETS_GO.x:
		return _over(_a, hit, 1.0, 0.86 + 0.14 * k, 0.55 + 0.2 * k, 0.45 + 0.3 * k)
	var held := hit.duplicate()                       # where his hands were in the contact
	PntPose.put(held, PntPose.HAND_R, _hand_then(m, here, way))
	var spring := deg_to_rad(float(MEETS[picture][4]))
	var on_ := Basis(Vector3.BACK, spring) * way
	if last:
		m.face = "glad"
		var name := "wide_%d" % (1 + _turns % 2)
		var wide := m.get_pose(name)
		var to := PntPose.way(WIDE[name][0], WIDE[name][1])
		var u := 1.0 - pow(1.0 - clampf((k - LETS_GO.x + 1.0) / (WIDE_AT.x - LETS_GO.x + 1.0), 0.0, 1.0), 2.0)
		var p := _over(held, wide, u, u, u, _ease(u))
		if k > WIDE_AT.x:                             # it stays, and still goes on a little
			p[PntPose.HAND_R + 1] += 0.02 * _ease((k - WIDE_AT.x) / 7.0)
			p[PntPose.LEAN] -= 2.0 * _ease((k - WIDE_AT.x) / 7.0)
		_points(p, turned(way, to, u))
		p[PntPose.SLIDE] = lerpf(hit[PntPose.SLIDE], wide[PntPose.SLIDE], minf(u * 1.6, 1.0))
		if k > WIDE_AT.y:
			p = _home(m, p, (k - WIDE_AT.y) / (WIDE_AT.z - WIDE_AT.y))
		if k <= LETS_GO.x + WHEELS.y:
			_wheels(m, p, k - LETS_GO.x + 1.0, WHEELS.y, 2.0, wide, to)
		return p
	var u := clampf((k - LETS_GO.x + 1.0) / 4.0, 0.0, 1.0)
	var p := held
	var gives := sin(PI * 0.5 * u)                    # the blow goes through him: his arms spring, his hips take it
	p[PntPose.HAND_R] -= 0.05 * gives
	p[PntPose.HIPS] -= 0.055 * gives
	p[PntPose.HIPS + 1] -= 0.03 * gives
	p[PntPose.TWIST] += 7.0 * gives * signf(spring)
	_points(p, turned(way, on_, gives))
	p[PntPose.SLIDE] = lerpf(p[PntPose.SLIDE], PntFrogGrip.HOME.x, _ease((k - 2.0) / 5.0))            # the shaft runs through his fingers back to its middle
	if k > COMES_BACK.x:
		p = _home(m, p, (k - COMES_BACK.x) / (COMES_BACK.y - COMES_BACK.x))
	if k <= LETS_GO.x + WHEELS.x and not m._air:
		var ward := _ward(m)
		_wheels(m, p, k - LETS_GO.x + 1.0, WHEELS.x, 1.0, ward, PntPose.way(ward[PntPose.AIM], ward[PntPose.DEEP]))
	return p


const WHEELS: Vector2 = Vector2(11.0, 15.0)      # steps in which the pencil wheels on after a repel, and after the last of a row
const WHEEL_HUB: Vector3 = Vector3(0.53, 0.48, 0.25)      # there his fist is meanwhile, body heights ahead of his head, over the ground, towards us
const WHEEL_DEEP: float = 0.95             # how much of the wheel stands towards us in its middle
const LOW_FIRST: Vector3 = Vector3(0.12, 0.10, -0.11)     # part of the time, body heights ahead and up
const REACHES: Vector3 = Vector3(18.0, -18.0, 4.0)        # yaw, twist, lean of his body as it wheels
const LOW_LEANS: float = 14.0
var _set_off: Array = [Vector3.RIGHT, Vector3.ZERO, 0.5]      # where it pointed, where his hand was and which place of the wood it held as it began


## The blow has sprung off, and what it gave the pencil is not lost: it wheels on through the fingers of one hand and lies where the pose `to` holds it when it stops. Always over
## the top and down before him: the other way round it would end across his face.
func _wheels(m: PntFrogMoves, p: PackedFloat32Array, t: float, long: float, turns: float, to: PackedFloat32Array, way: Vector3) -> void:
	if m.solve == null:
		return
	if t <= 1.5:
		var along := (m.solve._palm("r") - m.solve.place("weapon")).dot(m.solve.weapon_way)          # where his hand really is on the wood: it may have slid
		_set_off = [m.solve.weapon_way, m.solve.place("weapon") + m.solve.weapon_way * along, PntFrogGrip.place_of(m.fig.weapon_ends(), along)]
	strikes = false
	var from: Vector3 = _set_off[0]
	var u := clampf(t / long, 0.0, 1.0)
	var a0 := rad_to_deg(atan2(from.y, from.x))
	var by := fposmod(a0 - rad_to_deg(atan2(way.y, way.x)), 360.0)
	if by < 150.0:
		by += 360.0
	by += 360.0 * (turns - 1.0)
	var low := picture.begins_with("low")          # from down there its other end stands up beside his face: it turns towards us at once, away from him first, and begins slowly
	var a := deg_to_rad(a0 - by * lerpf(u, u * u * (3.0 - 2.0 * u), 1.0 if low else 0.5))
	var goes := smoothstep(0.0, 0.35, u)
	var comes := smoothstep(0.70, 1.0, u)
	var deep := lerpf(lerpf(from.z, WHEEL_DEEP, smoothstep(0.0, LOW_FIRST.x, u) if low else goes), way.z, comes)
	m.solve.spins = Vector3(cos(a) * sqrt(1.0 - deep * deep), sin(a), cos(a) * deep if absf(deep) > 0.5 else deep).normalized()
	var hub := WHEEL_HUB + Vector3(m.solve.place("head").x, 0.0, 0.0)
	m.solve.hub = (_set_off[1] as Vector3).lerp(hub, goes).lerp(m.solve.middle_at + PntPose.vec(to, PntPose.HAND_R), comes)
	if low:
		m.solve.hub += Vector3(LOW_FIRST.y, LOW_FIRST.z, 0.0) * sin(PI * sqrt(clampf(u * 1.6, 0.0, 1.0)))
	m.solve.parries = true
	m.solve.spins_from = Vector2(1.0 - goes, _set_off[2]) if comes <= 0.0 else Vector2(comes, to[PntPose.SLIDE])
	var ends := m.fig.weapon_ends()
	var slides := lerpf((ends.x + ends.y) * 0.5, PntFrogGrip.along(ends, m.solve.spins_from.y), m.solve.spins_from.x)
	for e: float in [ends.x, ends.y]:             # and no end of it goes through the grass
		m.solve.hub.y = lerpf(m.solve.hub.y, maxf(m.solve.hub.y, 0.02 - m.solve.spins.y * (e - slides)), smoothstep(0.0, 0.30, u))
	p[PntPose.BOTH] = 0.0
	var on_ := smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.72, 1.0, u))           # his shoulder goes along, or his arm would be too short
	p[PntPose.YAW] = lerpf(p[PntPose.YAW], REACHES.x, on_)
	p[PntPose.TWIST] = lerpf(p[PntPose.TWIST], REACHES.y, on_)
	p[PntPose.LEAN] = lerpf(p[PntPose.LEAN], REACHES.z, on_)
	if low:                                       # and his face goes out of its way
		p[PntPose.LEAN] -= LOW_LEANS * (1.0 - smoothstep(0.15, 0.6, u))


## Back into his guard, or into whatever he stands in, from this pose.
func _home(m: PntFrogMoves, p: PackedFloat32Array, t: float) -> PackedFloat32Array:
	var u := _ease(t)
	var to := _ward(m) if not m._air else m.get_pose("repel.air_2")
	if m._air:
		PntPose.put(to, PntPose.HAND_R, Vector3(0.28, -0.14, 0.18))
		to[PntPose.AIM] = 50.0
	var way := turned(PntPose.way(p[PntPose.AIM], p[PntPose.DEEP]), PntPose.way(to[PntPose.AIM], to[PntPose.DEEP]), u)
	var out := _over(p, to, u, u, u, _ease(t * 1.15))
	_points(out, way)
	out[PntPose.HAND_R] += maxf(p[PntPose.HAND_R + 1] - to[PntPose.HAND_R + 1] - 0.1, 0.0) * 0.55 * sin(PI * u)         # down before him, not over his eyes
	if p[PntPose.AIM] > 90.0 or p[PntPose.AIM] < -18.0:       # and the shaft comes round ahead of his face
		out[PntPose.HAND_R] += (0.16 if p[PntPose.AIM] > 90.0 else 0.24) * sin(PI * clampf(u, 0.0, 1.0))
	for f: int in [PntPose.FOOT_R, PntPose.FOOT_L]:
		out[f + 1] += minf(absf(p[f] - to[f]) * 0.4, 0.05) * sin(PI * clampf(t * 1.15, 0.0, 1.0))
	return out


func _hand_then(m: PntFrogMoves, here: Vector2, way: Vector3) -> Vector3:
	return PntFrogSolve.in_space(here, 0.13) - way * float(MEETS[picture][2]) - (m.solve.middle_at if m.solve != null else Vector3(0, 0.55, 0))


## A block: the same place, but the blow goes into him. He is pushed back on his heels, shivers, and comes up again.
func _braces(m: PntFrogMoves, k: int) -> PackedFloat32Array:
	m.face = "squeezed" if k < 9 else "ready"
	var weight := float(m.said.get("weight", 2))
	var p := m.get_pose("repel." + picture)
	var body := m.get_pose("braced")
	for i in PntPose.size:
		if PntFrogBlow.part_of(i) in [0, 1, 2, 4] and not m._air:
			p[i] = lerpf(p[i], body[i], 0.62 if picture.begins_with("back") else 0.85)
	var here := _at(m, p)
	var way := _meets(m, p, here, 1.0 if k < LETS_GO.x else 0.0)
	strikes = true
	flows = 0.0
	if k < LETS_GO.x:
		return _over(_a, p, 1.0, 0.8 + 0.2 * k, 0.6, 0.6)
	PntPose.put(p, PntPose.HAND_R, _hand_then(m, here, way))
	var gives := sin(PI * minf((k - LETS_GO.x + 1.0) / 9.0, 1.0)) * (0.5 + 0.17 * weight)
	p[PntPose.SLIDE] = lerpf(p[PntPose.SLIDE], PntFrogGrip.HOME.x, _ease((k - 3.0) / 6.0))
	p[PntPose.HAND_R] -= 0.06 * gives
	p[PntPose.HIPS] -= 0.03 * gives
	p[PntPose.LEAN] -= 5.0 * gives
	var shivers := 2.6 * weight * 0.5 * sin(k * 2.3) * exp(-k * 0.30)
	_points(p, Basis(Vector3.BACK, deg_to_rad(shivers + 5.0 * gives)) * way)
	return _home(m, p, (k - 7.0) / 7.0) if k > 7 else p


## The solver has laid the shaft and freed him from it. Now the point of it `s.meets.z` from his near hand comes exactly to the contact in the picture; where it would cross his face
## there it turns round that point. Returns [near hand, way].
static func brings(s: PntFrogSolve, from: Vector3, way: Vector3, ends: Vector2, long: float) -> Array:
	var z := from.z + way.z * s.meets.z
	var at := PntFrogSolve.in_space(Vector2(s.meets.x, s.meets.y), clampf(z, 0.04, 0.30))
	var best := [from, way]
	s.meets.z = clampf(s.meets.z, ends.x + 0.03 - s._slides * long, ends.y - 0.05 - s._slides * long)          # it is on the wood, wherever his hand holds
	for by: float in FITS:
		var w := Basis(Vector3.BACK, deg_to_rad(by)) * way
		var hand := at - w * s.meets.z
		if by == 0.0:
			best = [hand, w]
		if not s._hides(hand, w, ends, long):
			return [hand, w]
	return best


## Out of his face to the front only, so it is never on one side in this picture and on the other in the next. Nor does it cross his face on the way from the last picture to this one.
static func ahead(s: PntFrogSolve, from: Vector3, way: Vector3, ends: Vector2, long: float) -> Vector3:
	var looks := PntFrogHold.face(s)
	var best := from
	var least := INF
	for i in 24:
		for up: float in BESIDE if s.rule.hand != Vector3.INF else [0.0]:
			var at := from + Vector3(0.02 * i, up, 0.0)
			if s._hides(at, way, ends, long):
				continue
			var deep := s.rule.crosses(s, at, way, ends * long, looks) if s.rule.hand != Vector3.INF else 0.0
			var costs := deep * 40.0 + at.distance_to(from)
			if costs < least - 0.0005:
				least = costs
				best = at
	return best
