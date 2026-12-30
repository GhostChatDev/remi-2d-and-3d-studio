class_name PntFrogSolve
extends PntSolve
## The bones of the body "frog" out of a pose. The words of a pose are those of everybody (PntPose), the joints are his own: knees that go out and up, a long foot
## between ankle and toes, three toes that spread, four padded fingers that close round a shaft, arms that stretch a little like rubber.
##   "open" in a pose: how far his toes are spread, 0 to 1.
##   "press": how much the pencil lies on his near shoulder, 0 to 1. Then the shaft goes from his near hand over that shoulder, whatever "aim" says.
## The pencil is laid first, out of everything it may not go through (PntFrogHold), and then both hands take hold of it: where and how is the one rule of PntFrogGrip.
## More that he alone has, set by PntFrogMoves: squash, throat, plant, bar, lives.

const HIS_TOE_FAN: float = 17.0                # degrees the outer toes go apart at "open 1"
const HIS_CLEAR: float = 0.004                 # the pencil stays so far over the floor; and as it is thick, a lying one is held as much higher
const HIS_HOLD: float = 0.22                   # and his near hand so far from the end of the eraser
const HIS_TOES_UNDER: float = 0.004            # his toes may be so much lower than the floor under his foot
const HIS_LONGER: float = 1.15                 # a leg may be drawn so much longer before its foot leaves its place
const HIS_TRIES: int = 4                       # the palm shall lie on the shaft, and how it lies depends on where the arm comes from
const HIS_SHOULDER: Vector3 = Vector3(-0.140, 0.594, 0.004)           # the middle of the shaft where it lies on his near shoulder, beside the wool of his scarf
const HIS_GIVES: float = 0.10                  # so far his head makes room for a shaft on his shoulder, at most
const HIS_ASIDE: Vector3 = Vector3(0.090, 0.035, 0.0)      # and so far in any case
const HIS_WHIPS: Vector3 = Vector3(0, 0, -3.2)           # the crash: its point whips down so many degrees a joint
const HIS_YIELDS: float = 0.045                # so far a step the pencil goes aside for his body
const HIS_BRUSH: float = 0.007                 # so deep the shaft may brush his head on its way from one step to the next: 2 px
const HIS_DUCKS: float = 0.075                 # so far his head ducks away from it, and so far the shaft leaves its way for it
const HIS_WAY_ROUND: float = 0.16
const HIS_ROUNDS: int = 10
const HIS_SPARES: float = 0.004                # so much air is seen between shaft and eye
const HIS_AROUND: float = 0.24                 # so far the shaft leaves its way for his face
const HIS_BAR: Vector4 = Vector4(0.62, 0.125, 0.15, -0.14)          # in his roll: how far it leans in the picture, how far it is before his shins, his near hand from their middle, and its place on the shaft
const HIS_SHOWN: float = 0.12
const HIS_STEEP: Vector2 = Vector2(0.45, 0.80)           # as steep as this it begins to stand on its point, and does
const HIS_GRASPS: float = 0.21                 # so far his free hand goes in a step of a blow to take hold of the shaft
const HIS_AIR: float = 0.028                   # his free hand stays so far from his cheek: 6 px are seen between them
const HIS_SLUNG: Vector4 = Vector4(-0.20, 0.02, -0.17, 0.04)      # the pencil on his back: from his chest, and how far it leans away from the wall
const HIS_CLINGS: float = 1.66                # an arm on which all of him hangs is drawn so much longer
const HIS_REACH: Vector2 = Vector2(1.05, 1.24)  # an arm may be drawn so much longer before a hand slides along the shaft: usually, and in a blow
const HIS_BOWS: Vector3 = Vector3(0.0, -0.060, 0.020)      # his head goes down so much under his hands
const HIS_UP: float = 0.34                     # an arm that reaches up over his big head is drawn that much longer
const HIS_HANGS: float = 0.44                  # and that much more when all of him hangs on them
const HIS_FLEX: Vector4 = Vector4(0.42, 0.30, 0.80, 2.4)          # how the pencil bends: what a degree of its swing does, how it comes back, what is left of it, degrees a joint at most: 6 parts of 100 of its length
const HIS_STIFF: float = 0.12                  # and so much of it when he does not strike: it is wood
const HIS_CARRIES: Vector3 = Vector3(0.0, 0.06, 0.0)       # from the chest bone: the middle from which the hands are counted

var squash: float = 1.0                    # his head: above 1 long and thin, below 1 flat and broad
var stretch: float = 1.0                   # his trunk: above 1 long and thin
var head_off: Vector3 = Vector3.ZERO       # his head is heavy and comes later than his body
var hop: float = 0.0                       # so high the pencil bounces over his shoulder
var throat: float = 0.0                    # 0 thin, 1 a great bubble
var plant: Vector3 = Vector3.INF           # the pencil stands upright with its point here, and both hands hold it at these heights
var holds_at: Vector2 = Vector2(0.94, 0.72)
var spins: Vector3 = Vector3.ZERO          # his pencil is a rotor over his head and points there; both fists hold it in its middle, at `hub`
var hub: Vector3 = Vector3.INF
var lets_go: bool = false                   # no blow: when his far arm has no way to the wood, it waits
var pace: float = 1.0                      # steps of time that go by from one pose() to the next
const NEARLY: float = 0.12                 # body heights: a free hand this close to where it belongs goes straight there
const HUB_GOES: float = 0.085              # body heights a wheeling pencil's middle goes in a step against his hips
var _hub_was: Vector3 = Vector3.INF
var parries: bool = false                  # the wheel of a repel: it goes as fast as it has to
var wheels_by: float = 1.0                 # how much his hand goes with a wheel, 0: it lies as it holds any shaft, for its beginning and its end
var spins_from: Vector2 = Vector2.ZERO      # it wheels in one hand: how much his hand holds it as at the beginning or the end of that, 0 to 1, and at which place of the wood
var bar: float = 0.0                       # 0 to 1: in his roll he holds it before his shins, across, and it turns with him
var shown: float = 0.0                     # 0 to 1: and as he comes round we see its whole length
var rises: float = 0.0                     # how much the ground goes up ahead of him, for each step ahead
const HIS_LETS_GO: float = 0.26             # so far ahead of his seat the pencil lies on the ground: not over his face, and he rolls up over his seat to it
var slung_stands: float = 0.0              # so much more upright than his back it stands
var slung: float = 0.0                     # 0 to 1: the pencil is stuck in his scarf, along his back: he needs both hands
var slung_at: float = 0.0                  # the place of the shaft at his chest then
var pins: Dictionary = {}                  # "r", "l" -> [where the palm lies, where the fingers point, where the palm looks]: on a wall, on an edge
var loose: Vector3 = Vector3.INF           # where his near hand is when the pencil lies on the ground, counted as in a pose
var above: float = 1.0                     # so high he is over the ground he left, while he is in the air
var lifted: float = 0.0                    # so much "rest" has laid him higher than his pose says
var held: Vector3 = Vector3.ZERO           # where his near hand holds it
var lives: bool = false                    # one step of time goes by: the pencil bends and springs back
var flex: Vector3 = Vector3.ZERO           # axis times degrees, a joint
var _flexes: Vector3 = Vector3.ZERO
var _was_way: Vector3 = Vector3.ZERO
var _moves_on: bool = false                # the arms too look at the way from the last step to this one
var _free: bool = false                    # his far hand holds nothing
var grip := PntFrogGrip.new()              # where on the wood his hands hold, and how
var goes_on_: bool = false
var _gap: Dictionary = {"r": 0.0, "l": 0.0}        # from each palm to the wood
var _hand_was: Dictionary = {}             # and where they were a step ago, from his hips
var _hips_was: Vector3 = Vector3.ZERO
var _was: Dictionary = {}                  # where shaft, head and chest were in the step before (PntFrogHold.now)
var gust: Vector3 = Vector3.ZERO           # what a blow does to his scarf: ahead, up, near, body heights a step in each step
var flings: float = 0.0                    # 0 to 1: how much flying round his pencil flings his scarf out
var middle_at: Vector3 = Vector3.ZERO      # from here the hands of a pose are counted, in this step
var trunk: Basis = Basis.IDENTITY          # the head without its squash
var _grip: Dictionary = {}                 # side -> how the hand lies at rest: Basis(fingers, across, out of the palm)
var _palms: Dictionary = {}
var _toes: PackedInt32Array = []
var _closed: Dictionary = {}               # side -> eight turns: from open to round the shaft
var _side: Dictionary = {"l": 1.0, "r": -1.0}
const HIS_BODY: Dictionary = {"hips": 0.085, "belly": 0.11, "chest": 0.08, "head": 0.19, "upper_l": 0.034, "upper_r": 0.034, "lower_l": 0.030, "lower_r": 0.030, "hand_l": 0.030, "hand_r": 0.030,
	"thigh_l": 0.070, "thigh_r": 0.070, "shin_l": 0.045, "shin_r": 0.045, "foot_l": 0.026, "foot_r": 0.026, "toes_l": 0.022, "toes_r": 0.022}


func _init(of: PntFigure) -> void:
	super(of)
	PntFrogHold.R = float(of.marks.get("half", PntFrogHold.R))
	for s: String in ["l", "r"]:
		for pair: Array in [["upper_", "lower_"], ["lower_", "hand_"], ["thigh_", "shin_"], ["shin_", "foot_"]]:
			_len[pair[0] + s] = of.at[_i[pair[0] + s]].distance_to(of.at[_i[pair[1] + s]])
		_ball[s] = of.at[_i["foot_" + s]] - (of.at[_i["toes_" + s]] * Vector3(1, 0, 1))
		var g: Dictionary = of.marks.grip[s]
		_grip[s] = Basis(_vec(g.f), _vec(g.a), _vec(g.n))
		_palms[s] = _vec(g.palm)
		var turns: Array[Quaternion] = []
		for k in 8:
			var b: int = _i["f%d%s_%s" % [k / 2, "ab"[k % 2], s]]
			turns.append(Quaternion((of.tip[b] - of.at[b]).normalized(), _vec(g.ways[k]).normalized()))
		_closed[s] = turns
		for n in 3:
			_toes.append(_i["toe%d_%s" % [n, s]])


static func _vec(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _first_loose() -> int:
	return _i.weapon


const HIS_FACE_BONES: Array[String] = ["throat", "eye_l", "glint_l", "lid_l", "low_l", "eye_r", "glint_r", "lid_r", "low_r"]


## How his chest is turned in a pose, without his rolling over.
static func chest_of(p: PackedFloat32Array) -> Basis:
	return Basis(Vector3.BACK, deg_to_rad(-p[PntPose.LEAN] - p[PntPose.BEND])) * heading(p[PntPose.YAW] + p[PntPose.TWIST]) * Basis(Vector3.RIGHT, deg_to_rad(p[PntPose.BOW] + p[PntPose.CRUNCH])) * Basis(Vector3.BACK, deg_to_rad(-p[PntPose.TIP]))


func pose(p: PackedFloat32Array) -> void:
	var tumble := Basis(Vector3.BACK, deg_to_rad(-p[PntPose.TUMBLE])) * Basis(Vector3.UP, deg_to_rad(-p[PntPose.ROUND]))
	var hips_at := PntPose.vec(p, PntPose.HIPS)
	var hips := tumble * Basis(Vector3.BACK, deg_to_rad(-p[PntPose.LEAN])) * heading(p[PntPose.YAW]) * Basis(Vector3.RIGHT, deg_to_rad(p[PntPose.BOW])) * Basis(Vector3.BACK, deg_to_rad(-p[PntPose.SIDE]))
	var chest := tumble * Basis(Vector3.BACK, deg_to_rad(-p[PntPose.LEAN] - p[PntPose.BEND])) * heading(p[PntPose.YAW] + p[PntPose.TWIST]) * Basis(Vector3.RIGHT, deg_to_rad(p[PntPose.BOW] + p[PntPose.CRUNCH])) * Basis(Vector3.BACK, deg_to_rad(-p[PntPose.TIP]))
	if tumble != Basis.IDENTITY:
		var mid := Vector3(hips_at.x, hips_at.y + 0.10, hips_at.z)
		hips_at = mid + tumble * (hips_at - mid)
	_lay(_i.hips, hips, hips_at)
	var qh := hips.get_rotation_quaternion()
	var qc := chest.get_rotation_quaternion()
	var longer := Basis.from_scale(Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch)))
	_follow(_i.belly, Basis(_way(qh, qc, 0.5, p[PntPose.TWIST])) * longer)
	_follow(_i.chest, Basis(qc) * longer)
	var head := tumble * heading(p[PntPose.LOOK]) * Basis(Vector3.RIGHT, deg_to_rad(p[PntPose.NOD])) * Basis(Vector3.BACK, deg_to_rad(-p[PntPose.TILT]))
	_follow(_i.neck, Basis(qc.slerp(head.get_rotation_quaternion(), 0.45)))
	trunk = head
	var thin := 1.0 / sqrt(squash)
	_follow(_i.head, head * Basis.from_scale(Vector3(thin, squash, thin)))
	spot[_i.head] += head_off
	if spins == Vector3.ZERO and plant == Vector3.INF:        # his hands go over his head: it goes down between his shoulders
		spot[_i.head] += qc * HIS_BOWS * smoothstep(0.24, 0.44, p[PntPose.HAND_R + 1])
	for b in HIS_FACE_BONES:
		_follow(_i[b])
	var middle := spot[_i.chest] + qc * HIS_CARRIES
	_legs(p, tumble, hips_at)
	var rests := Vector3.ZERO
	if p[PntPose.REST] > 0.0:
		rests = Vector3(0, -lowest() * minf(p[PntPose.REST], 1.0), 0)
		for b in _first_loose():
			spot[b] += rests
	lifted = rests.y
	rule.rests = spot[_i.head]
	middle_at = middle + rests
	var goes_on := lives
	_lay_pencil(p, middle + rests, tumble)
	_moves_on = goes_on and not _was.is_empty()
	_rules = ruled and _moves_on
	goes_on_ = goes_on
	_arms(p, middle + rests, tumble)
	if goes_on:
		_hips_was = spot[_i.hips]
		rule.lies(self)
		_was = PntFrogHold.now(self)
		_was.free = _free
	for b in range(_first_loose() + 1, fig.names.size()):
		if not fig.names[b].begins_with("bend"):
			_follow(b)


## Along its own bone a limb is drawn longer: it keeps its thickness.
func _long(b: int, way: Vector3, by: float) -> void:
	if absf(by - 1.0) > 0.001:
		var d := way.normalized()
		turn[b] = turn[b] * Basis(Vector3(1, 0, 0) + d * d.x * (by - 1.0), Vector3(0, 1, 0) + d * d.y * (by - 1.0), Vector3(0, 0, 1) + d * d.z * (by - 1.0))


## The height of the ground at a place, as we see it, on a slope too.
func ground_at(v: Vector3) -> float:
	return floor_at(v.z) + (rises * v.x if ground else 0.0)


func _legs(p: PackedFloat32Array, tumble: Basis, hips_at: Vector3) -> void:
	for s: String in ["l", "r"]:
		var k: int = PntPose.FOOT_L if s == "l" else PntPose.FOOT_R
		var ball := PntPose.vec(p, k)
		var foot := heading(p[k + 4])
		var heel := foot * Basis(Vector3.RIGHT, deg_to_rad(p[k + 3]))
		if tumble != Basis.IDENTITY:
			var mid := Vector3(hips_at.x, PntPose.vec(p, PntPose.HIPS).y + 0.10, hips_at.z)
			ball = mid + tumble * (ball - mid)
			foot = tumble * foot
			heel = tumble * heel
		elif ground:                                # his feet stand on the ground as it rises
			ball.y += rises * ball.x
		for turn_ in 10:
			var high := Vector3(0, fig.at[_i["toes_" + s]].y, 0)          # the heel turns round the joint of his toes, so his toes lie still while it comes up
			var ankle: Vector3 = ball + foot * high + heel * ((_ball[s] as Vector3) - high)
			_follow(_i["thigh_" + s])
			var h := turn[_i.hips]
			var pole: Vector3 = (foot.z + h.z * 0.7 + h.x * _side[s] * 0.75).normalized() + tumble * Vector3(0, 0.35, 0)
			var from := spot[_i["thigh_" + s]]
			var a: float = _len["thigh_" + s]
			var b: float = _len["shin_" + s]
			var by := clampf(from.distance_to(ankle) / ((a + b) * REACH), 1.0, HIS_LONGER)
			var got := _two(from, ankle, a * by, b * by, pole)
			_limb("thigh_" + s, "shin_" + s, got[0], got[1], got[2], _bend_leg(s))
			_long(_i["thigh_" + s], fig.at[_i["shin_" + s]] - fig.at[_i["thigh_" + s]], by)
			_long(_i["shin_" + s], fig.at[_i["foot_" + s]] - fig.at[_i["shin_" + s]], by)
			var f: int = _i["foot_" + s]
			turn[f] = heel
			spot[f] = got[1]
			var t: int = _i["toes_" + s]
			spot[t] = spot[f] + turn[f] * (fig.at[t] - fig.at[f])
			# on the floor his toes lie flat, whatever the heel does; in the air they hang and open
			var flat_toes: float = 1.0 - smoothstep(0.0, 0.07, ball.y - ground_at(ball)) if ground and tumble == Basis.IDENTITY else 0.0
			var hang := heel * Basis(Vector3.RIGHT, deg_to_rad(12.0))
			turn[t] = Basis(hang.get_rotation_quaternion().slerp(foot.get_rotation_quaternion(), flat_toes))
			for n in 3:
				var out := (n - 1.0) * HIS_TOE_FAN * (p[PntPose.OPEN] + 0.25 * flat_toes)
				_follow(_i["toe%d_%s" % [n, s]], turn[t] * Basis(Vector3.UP, deg_to_rad(out)) * Basis(Vector3.RIGHT, deg_to_rad((1.0 - flat_toes) * (8.0 if n == 1 else -4.0) * p[PntPose.OPEN])))

			if not ground or tumble.y.y < 0.6:
				break
			var under := 0.0                            # as we see it none of his toes goes through the edge of the floor: his foot turns round their tips
			for n in 3:
				var b_: int = _i["toe%d_%s" % [n, s]]
				under = maxf(under, ground_at(ball) - (spot[b_] + turn[b_] * (fig.tip[b_] - fig.at[b_])).y + fig.tip[b_].y)
			if under <= HIS_TOES_UNDER:
				break
			ball.y += under - HIS_TOES_UNDER * 0.7

func _bend_leg(s: String) -> Vector3:
	var knee := fig.at[_i["shin_" + s]]
	return (knee - fig.at[_i["thigh_" + s]]).normalized() - (fig.at[_i["foot_" + s]] - knee).normalized()


## Both arms to their places on the shaft, or the far one to where it is free.
func _arms(p: PackedFloat32Array, middle: Vector3, tumble: Basis) -> void:
	var w: int = _i.weapon
	var long := size[w]
	var both := 1.0 if plant != Vector3.INF else p[PntPose.BOTH]
	var usual := HIS_REACH.y if throws or not spares else HIS_REACH.x
	var most_ := usual + (HIS_HANGS if spins != Vector3.ZERO else 0.0)
	var ends := fig.weapon_ends()
	var far_ := PntFrogGrip.beside(PntFrogGrip.place_of(ends, _slides), grip.at.l, p[PntPose.GRIP])
	var on := {"r": _slides, "l": PntFrogGrip.along(ends, far_)}
	if plant != Vector3.INF:
		on = {"r": fig.weapon_ends().y - holds_at.x, "l": fig.weapon_ends().y - holds_at.y}
	for s: String in ["r", "l"]:
		var up: int = _i["upper_" + s]
		_follow(up, Basis.IDENTITY)
		var holds := 1.0 if s == "r" else both
		var a: float = _len["upper_" + s]
		var b: float = _len["lower_" + s]
		var pole: Vector3 = tumble * PntPose.vec(p, PntPose.ELBOW_R if s == "r" else PntPose.ELBOW_L)
		var home := spot[up]
		if spins == Vector3.ZERO:
			most_ = usual + HIS_UP * smoothstep(0.24, 0.42, p[PntPose.HAND_R + 1])
		var free := middle + tumble * PntPose.vec(p, PntPose.HAND_L)
		if s == "l":                                  # from the wood to its own side it goes round his chest, not through it
			free += HIS_ROUND_CHEST * sin(PI * both)
		if ground and p[PntPose.REST] < 0.5:
			free.y = maxf(free.y, 0.05 + ground_at(free))
		if holds > 0.0 and plant == Vector3.INF and spins == Vector3.ZERO:      # too far away: his hand slides along the shaft to where he reaches it
			var slides := grip.near_enough(on[s], home - spot[w], weapon_way, (a + b) * (most_ - 0.02), long, ends) - (on[s] as float)
			if _moves_on and spares and _slid.has(s):         # it does not jump along it
				slides = move_toward(_slid[s], slides, HIS_SLIDES * pace)
			on[s] += slides
			_slid[s] = slides
			if s == "l":                                # and never into the other one
				on.l = PntFrogGrip.along(ends, PntFrogGrip.beside(PntFrogGrip.place_of(ends, on.r), PntFrogGrip.place_of(ends, on.l), p[PntPose.GRIP]))
		var there: Vector3 = spot[w] + weapon_way * (on[s] * long)
		var along := weapon_way
		if pins.has(s):
			there = pins[s][0]
			holds = 1.0
			most_ = HIS_CLINGS
		elif s == "r" and (slung > 0.0 or loose != Vector3.INF):
			free = middle + tumble * (loose if loose != Vector3.INF else PntPose.vec(p, PntPose.HAND_L) + Vector3(0, 0, 0.3))
			if ground:
				free.y = maxf(free.y, 0.05 + ground_at(free))
			holds = 0.0
		if s == "r" and rule.reaches != Vector3.INF:        # it is not in his hand yet: he reaches for it
			free = rule.reaches
			holds = 0.0
		if spins != Vector3.ZERO:                     # his fists stay before him while it turns over them
			along = Vector3.RIGHT
			there = hub + Vector3(-0.050 if s == "r" else 0.050, -PntFrogHold.R * 1.4, 0.0) * (1.0 - spins_from.x) * (0.4 if spins_from.y > 0.0 else 1.0)       # in one hand it runs between his fingers
			if s == "r" and p[PntPose.BOTH] <= 0.0:       # one hand wheels it: his fist lies round the wood and turns with it as far as a wrist goes; then it opens, the wood rolls on over his palm, and he has it again
				there = hub
				var rolls := _rolls_with(weapon_way)
				var by_ := maxf(wheels_by, 1.0 - smoothstep(0.0, 0.6, weapon_way.y))      # while its head points down his hand stays the way it is: else it would turn over in the last round
				_open *= by_
				along = weapon_way.slerp(rolls, by_).normalized() if by_ < 1.0 else rolls
		if s == "l" and holds > 0.5 and _moves_on and not pins.has(s):     # it comes to the shaft round his chest, it is not there at once
			var here_: Vector3 = (_was.l as Vector3) + (spot[_i.hips] - _hips_was)
			var gap := _round_him(here_, there) - here_
			var goes_ := HIS_GRASPS * pace if throws else PntFrogGrip.HAND_GOES * 0.9 * pace
			if gap.length() > goes_ and _was.free:
				free = here_ + gap.limit_length(goes_)
				holds = 0.0
		if s == "l" and holds > 0.0 and _moves_on and lets_go and not throws and not pins.has(s) and plant == Vector3.INF and _in_the_way(home, there, (a + b) * REACH):      # there is no way for his arm yet: he takes hold when there is
			free = _round_him((_was.l as Vector3) + (spot[_i.hips] - _hips_was), there)
			holds = 0.0
		if _rules and not pins.has(s) and spins == Vector3.ZERO and plant == Vector3.INF:
			if holds > 0.0 and holds < 1.0:             # half on it is on its way to it
				free = free.lerp(there, holds)
				holds = 0.0
			if holds > 0.0:
				var side_ := signf(p[PntPose.GRIP]) if p[PntPose.GRIP] != 0.0 else -1.0
				var got_ := rule.holds(self, s, on[s], long, ends.x if s == "r" or side_ < 0.0 else on.r + 0.10, ends.y if s == "r" or side_ > 0.0 else on.r - 0.10)
				if is_nan(got_):
					free = there
					holds = 0.0
				else:
					on[s] = got_
					there = spot[w] + weapon_way * (got_ * long)
			if holds <= 0.0:
				free = rule.goes(self, s, free)
		if s == "l":
			_free = holds < 0.6
		var gap_was: float = _gap[s]
		_gap[s] = INF if pins.has(s) else free.distance_to(there) * (1.0 - holds)
		if spins != Vector3.ZERO and _moves_on:       # his hand opens in some pictures, not in one
			_gap[s] = minf(_gap[s], gap_was + (0.025 * pace if goes_on_ else 0.0))
		if holds > 0.0 and grip.off[s] > 0.0 and not pins.has(s) and spins == Vector3.ZERO:      # it lets go, goes along the wood in a bow and takes hold again
			var out_ := home + Vector3(0, 0, 0.12 * _side[s] * -1.0) - there
			out_ -= weapon_way * out_.dot(weapon_way)
			there += out_.normalized() * (float(grip.off[s]) * PntFrogGrip.BOW)
			_gap[s] = maxf(_gap[s], float(grip.off[s]) * PntFrogGrip.BOW)
		if holds < 0.999 and _moves_on and not throws and not pins.has(s) and _hand_was.has(s):       # a free hand never jumps
			var here_: Vector3 = _hand_was[s] + spot[_i.hips]
			free = here_ + (_round_him(here_, free) - here_).limit_length(pace * PntFrogGrip.HAND_GOES * (0.8 if spins != Vector3.ZERO else 1.0))
		var to := there
		var got: Array = []
		var by := 1.0
		for turn_ in (HIS_TRIES if holds > 0.0 else 1):
			if turn_ > 0:
				to = there - turn[_i["hand_" + s]] * (_palms[s] as Vector3)
			to = free.lerp(to, holds)
			var pull := (to - home).limit_length(0.3) * 0.12 + Vector3(0, maxf(to.y - home.y, 0.0) * 0.10, 0)      # his shoulder goes along
			spot[up] = home + pull
			by = clampf(spot[up].distance_to(to) / ((a + b) * REACH), 1.0, most_)
			if turn_ == 0 and not pins.has(s):
				pole = _elbow_out(s, spot[up], to, a * by, b * by, pole)
			got = _two(spot[up], to, a * by, b * by, pole)
			_limb("upper_" + s, "lower_" + s, got[0], got[1], got[2], _bend_of(s))
			_hand(s, got[1], p, along, holds > 0.0)
		if holds < 0.6:                               # nothing in it: it keeps clear of his face, also on its way there
			var from_ := to
			for turn_ in HIS_ROUNDS:
				var off := _clear_of(_palm(s))
				if off == Vector3.ZERO:
					break
				to = from_ + (to + off - from_).limit_length(HIS_ROUND_HIM)
				by = clampf(spot[up].distance_to(to) / ((a + b) * REACH), 1.0, most_)
				got = _two(spot[up], to, a * by, b * by, pole)
				_limb("upper_" + s, "lower_" + s, got[0], got[1], got[2], _bend_of(s))
				_hand(s, got[1], p, along, holds > 0.0)
		if holds <= 0.0 and _rules and not pins.has(s) and spins == Vector3.ZERO and plant == Vector3.INF:        # however the wrist turns, his palm keeps to the rule
			for turn_ in 3:
				var off := rule.back(self, s)
				if off.length() < 0.001:
					break
				to += off
				by = clampf(spot[up].distance_to(to) / ((a + b) * REACH), 1.0, most_)
				got = _two(spot[up], to, a * by, b * by, pole)
				_limb("upper_" + s, "lower_" + s, got[0], got[1], got[2], _bend_of(s))
				_hand(s, got[1], p, along, false)
		if holds >= 0.999:                            # and now, as the hand lies, its palm exactly onto the shaft
			var hand: int = _i["hand_" + s]
			var off := there - _palm(s)
			if off.length() > 0.002:
				by = clampf(spot[up].distance_to(spot[hand] + off) / ((a + b) * REACH), 1.0, most_)
				got = _two(spot[up], spot[hand] + off, a * by, b * by, pole)
				_limb("upper_" + s, "lower_" + s, got[0], got[1], got[2], _bend_of(s))
				off = got[1] - spot[hand]
				spot[hand] += off
				for k in 4:
					spot[_i["f%da_%s" % [k, s]]] += off
					spot[_i["f%db_%s" % [k, s]]] += off
		if goes_on_:
			_hand_was[s] = spot[_i["hand_" + s]] - spot[_i.hips]
		_long(up, fig.at[_i["lower_" + s]] - fig.at[up], by)
		_long(_i["lower_" + s], fig.at[_i["hand_" + s]] - fig.at[_i["lower_" + s]], by)


const WRIST: float = 32.0                  # degrees his wrist goes along with a wheeling pencil, to each side of upright
const ROLLS: Vector2 = Vector2(46.0, 80.0) # degrees from upright: from here his fingers open, there they are open
const ROLL_OPEN: float = 0.42              # so far they stay closed then: the wood lies in them, it does not fly
var _open: float = 0.0                     # 0 closed round the wood, 1 as open as it gets while it rolls


## How his palm lies on a pencil that wheels in it. A pencil looks the same from both ends, so after half a turn his hand takes hold where it held before.
func _rolls_with(way: Vector3) -> Vector3:
	var up := way if way.y >= 0.0 else -way
	var far := rad_to_deg(Vector3.UP.angle_to(up))
	_open = smoothstep(ROLLS.x, ROLLS.y, far)
	var goes := far if far <= WRIST else WRIST * (90.0 - far) / (90.0 - WRIST)
	var axis := Vector3.UP.cross(up)
	return Vector3.UP.rotated(axis.normalized(), deg_to_rad(goes)) if axis.length() > 0.001 else Vector3.UP


const TRUNK_: Array[String] = ["belly", "chest", "hips"]
const HIS_ARM: float = 0.024               # half the thickness of his forearm
const ELBOWS: Vector3 = Vector3(20.0, 180.0, 70.0)      # degrees from one place of his elbow that is tried to the next, at most, and how far it goes round in a step
const ROUND_BELLY: Vector2 = Vector2(0.20, 0.30)        # so far before his belly a hand is when it has come round, and so far ahead it aims
var _elbow_new: Dictionary = {}
var _elbow: Dictionary = {"r": 0.0, "l": 0.0}           # degrees his elbow is turned out of the way the pose wants it


## How deep his arm is in his own body, from a good way behind the shoulder to the wrist. His cheeks hang over his shoulders, so an arm that is raised always begins under them (UNDER_CHEEK).
func arm_in(from: Vector3, elbow: Vector3, wrist: Vector3) -> float:
	var deep := 0.0
	for bone: String in ["belly", "chest", "hips", "head"]:
		var b: int = _i[bone]
		var less := UNDER_CHEEK if bone == "head" else 0.0
		deep = maxf(deep, PntFrogHold.in_balls(bone, fig.at[b], spot[b], turn[b], from.lerp(elbow, 0.75), elbow, HIS_ARM)[0] - less * 2.0)
		deep = maxf(deep, PntFrogHold.in_balls(bone, fig.at[b], spot[b], turn[b], elbow, elbow.lerp(wrist, 0.92), HIS_ARM)[0] - less)
	for bone: String in ["thigh_l", "thigh_r"]:
		for one: Array in [[from.lerp(elbow, 0.6), elbow], [elbow, wrist]]:
			deep = maxf(deep, (PntFrogHold.against(self, bone, one[0], ((one[1] as Vector3) - one[0]).normalized(), 0.0, (one[0] as Vector3).distance_to(one[1]))[0] as float) - 0.004)
	return deep


## An arm that reaches across him bends before his belly, whatever the pose says: there is no other room for it.
func _before_belly(s: String, from: Vector3, to: Vector3, pole: Vector3) -> Vector3:
	var chest := turn[_i.chest].get_rotation_quaternion()
	var across := chest * (fig.at[_i["upper_" + ("r" if s == "l" else "l")]] - fig.at[_i["upper_" + s]])
	var much := smoothstep(ACROSS.x, ACROSS.y, (to - from).dot(across) / across.length_squared()) * (1.0 - smoothstep(0.04, 0.16, to.y - from.y))         # over his shoulders there is room enough
	return pole.normalized().lerp((chest * Vector3(0, -0.45, 1.0)).normalized(), much) if much > 0.0 else pole


const UNDER_CHEEK: float = 0.06
const ACROSS: Vector2 = Vector2(0.15, 0.55)              # parts of the way from one shoulder to the other


## His elbow goes round the line from shoulder to hand until his arm is not in his own body. It stays where it is as long as that will do, and never jumps.
func _elbow_out(s: String, from: Vector3, to: Vector3, a: float, b: float, pole: Vector3) -> Vector3:
	var axis := (to - from).normalized()
	if axis == Vector3.ZERO:
		return pole
	pole = _before_belly(s, from, to, pole)
	var was: float = _elbow[s]
	var at_ := _two(from, to, a, b, pole)
	if was == 0.0 and arm_in(from, at_[0], at_[1]) <= 0.004:
		return pole
	var best := INF
	var goal := was
	var n := int(ELBOWS.y / ELBOWS.x)
	var there := _two(from, to, a, b, pole.rotated(axis, deg_to_rad(was)))
	var free := was != 0.0 and arm_in(from, there[0], there[1]) <= 0.008      # it is out of the way there already: only its neighbours are looked at
	for k in range(-n + 1, n + 1):
		var by := k * ELBOWS.x
		if free and k != 0 and absf(wrapf(by - was, -180.0, 180.0)) > ELBOWS.x * 1.5:
			continue
		var one := _two(from, to, a, b, pole.rotated(axis, deg_to_rad(by)))
		var costs := maxf(arm_in(from, one[0], one[1]) - 0.004, 0.0) * 30.0 + absf(by) / 500.0 + absf(wrapf(by - was, -180.0, 180.0)) / 700.0
		if costs < best:
			best = costs
			goal = by
	if _moves_on and not _elbow_new.get(s, false):
		goal = wrapf(was + clampf(wrapf(goal - was, -180.0, 180.0), -ELBOWS.z * pace, ELBOWS.z * pace), -180.0, 180.0)
	if goes_on_ or not _moves_on:
		_elbow[s] = goal
		_elbow_new[s] = false
	return pole.rotated(axis, deg_to_rad(goal))


## An arm that is nearly stretched cannot bend round him: does the straight way go through him?
func _in_the_way(from: Vector3, to: Vector3, long: float) -> bool:
	if from.distance_to(to) < long * 0.86:
		return false
	for bone in TRUNK_:
		var b: int = _i[bone]
		if PntFrogHold.in_balls(bone, fig.at[b], spot[b], turn[b], from.lerp(to, 0.35), to, HIS_ARM)[0] > 0.045:
			return true
	return false


## A hand on its way to the other side of him goes round before his belly, never through it.
func _round_him(here: Vector3, there: Vector3) -> Vector3:
	if here.distance_to(there) < NEARLY:       # it is all but there: a way round would send it off and back again, picture after picture
		return there
	var deep := 0.0
	for bone in TRUNK_:
		var b: int = _i[bone]
		deep = maxf(deep, PntFrogHold.in_balls(bone, fig.at[b], spot[b], turn[b], here, there, PntFrogHold.HAND)[0])
	var way := (there - here).normalized()
	for bone: String in ["thigh_l", "thigh_r"]:
		deep = maxf(deep, PntFrogHold.against(self, bone, here, way, 0.0, here.distance_to(there))[0])
	if deep <= 0.012:
		return there
	var mid := spot[_i.belly].lerp(spot[_i.chest], 0.5)
	var front := (turn[_i.belly].get_rotation_quaternion() * Vector3.BACK).normalized()
	if (here - mid).dot(front) >= ROUND_BELLY.x:          # he is round: past him to the side where it belongs, still before him, and only then to it
		var beside := (there - mid) - front * (there - mid).dot(front)
		var here_ := (here - mid) - front * (here - mid).dot(front)
		return there if here_.distance_to(beside) < 0.10 else mid + front * (ROUND_BELLY.x + 0.06) + beside
	return mid + front * ROUND_BELLY.y + Vector3(0, 0.10, 0)                       # over his knee


## How far a free hand must go aside so that it is not in his head or chest, and has not come through them either.
func _clear_of(palm: Vector3) -> Vector3:
	var deep := 0.0
	var by := Vector3.ZERO
	for bone: String in ["head", "chest"]:
		var one := PntFrogHold.in_balls(bone, fig.at[_i[bone]], spot[_i[bone]], turn[_i[bone]], palm, palm, PntFrogHold.HAND + (HIS_AIR if bone == "head" else 0.0))
		if one[0] > maxf(deep, 0.002):
			deep = one[0]
			by = one[1] * deep
	if deep <= 0.0 and _moves_on:
		var here := {"l": palm}
		for bone: String in ["head", "chest"]:
			here[bone] = [spot[_i[bone]], turn[_i[bone]], fig.at[_i[bone]]]
		var got := PntFrogHold.between(_was, here, HIS_BRUSH, 8, ["head", "chest"], ["l"])
		for word: String in got:
			if got[word][0] > deep:
				deep = got[word][0]
				by = (got[word][2] as Vector3) * minf(deep / maxf(got[word][1], 0.3), 0.12)
	if deep <= 0.0:                               # and an empty hand is not before his eyes
		by = (rule._beside_eyes(self, palm) - palm).limit_length(0.12)
	return by


## Where an arm begins, as his chest is turned now.
func _shoulder(s: String) -> Vector3:
	return carried("chest", fig.at[_i["upper_" + s]])


func _palm(s: String) -> Vector3:
	return spot[_i["hand_" + s]] + turn[_i["hand_" + s]] * (_palms[s] as Vector3)


func _hand(s: String, at_: Vector3, p: PackedFloat32Array, way: Vector3, holds: bool) -> void:
	var h: int = _i["hand_" + s]
	var low: int = _i["lower_" + s]
	var free := turn[low]
	var rest: Basis = _grip[s]
	var basis := free
	var much := 1.0 - smoothstep(0.05, 0.15, float(_gap[s])) if plant == Vector3.INF else 1.0      # on its way to the wood it already lies as the wood lies
	way *= float(grip.thumb[s])
	if pins.has(s):                               # flat, its fingers spread
		var f: Vector3 = (pins[s][1] as Vector3).normalized()
		var n: Vector3 = (pins[s][2] as Vector3).normalized()
		var across := f.cross(n) * signf(rest.z.dot(rest.y.cross(rest.x)))
		basis = Basis(f, across, n) * rest.inverse()
	elif holds or much > 0.0:                       # the shaft runs across his palm, the thumb is nearer to the point, or to the eraser if the grip is turned
		var fore := (free * rest.x).normalized()
		var f := fore - way * fore.dot(way)
		if f.length() < 0.35:                       # his arm runs along the shaft: the wrist bends
			f += (Vector3(0, 0, -0.5) - way * way.z * -0.5) * (0.35 - f.length()) * 2.0
		f = f.normalized()
		var n := way.cross(f) * signf(rest.z.dot(rest.y.cross(rest.x)))
		var lies := Basis(f, way, n) * rest.inverse()
		basis = Basis(free.get_rotation_quaternion().slerp(lies.get_rotation_quaternion(), much))
	_lay(h, basis, at_, 1.0)
	var fist: float = p[PntPose.FIST_R if s == "r" else PntPose.FIST_L]
	var curl := 0.0 if pins.has(s) else lerpf(fist * 0.62, grip.closed(p, s, _gap[s]), much)
	if s == "r" and spins != Vector3.ZERO and p[PntPose.BOTH] <= 0.0:
		curl *= lerpf(1.0, ROLL_OPEN, _open)
	for k in 4:
		var a: int = _i["f%da_%s" % [k, s]]
		var b: int = _i["f%db_%s" % [k, s]]
		var late := clampf(curl + (0.05 * (k - 1.0) if curl < 0.9 else 0.0), 0.0, 1.0)
		_follow(a, basis * Basis(Quaternion.IDENTITY.slerp(_closed[s][k * 2], late)))
		_follow(b, basis * Basis(Quaternion.IDENTITY.slerp(_closed[s][k * 2 + 1], late)))


func lowest(as_seen: bool = true) -> float:
	var least := INF
	for b: String in HIS_BODY:
		var i: int = _i[b]
		var c := spot[i]
		if b == "head":
			c += turn[i] * Vector3(0, 0.13, 0.01)
		least = minf(least, c.y - minf(float(HIS_BODY[b]), fig.at[i].y) - (floor_at(c.z) if as_seen else 0.0))
	for i: int in _toes:                         # and the tips of his long toes
		var c := spot[i] + turn[i] * (fig.tip[i] - fig.at[i])
		least = minf(least, c.y - fig.tip[i].y - (floor_at(c.z) if as_seen else 0.0))
	return least


## Which way it lies on his shoulder when his near hand is where this pose wants it, as his chest is now.
func rests(p: PackedFloat32Array) -> Vector3:
	var c: int = _i.chest
	var out := turn[c] * (HIS_SHOULDER - fig.at[c]) + Vector3(0, hop, 0) - turn[c].get_rotation_quaternion() * HIS_CARRIES - PntPose.vec(p, PntPose.HAND_R)
	return out.normalized() if out.length() > 0.01 else Vector3(-0.8, 0.6, 0.0)


## Lays the pencil. It is longer than he is high: before its eraser would go through the floor, his hands slip along the shaft towards it, as they do on a pole; only then it is held flatter.
func _lay_pencil(p: PackedFloat32Array, middle: Vector3, tumble: Basis) -> void:
	if spins == Vector3.ZERO:
		_hub_was = Vector3.INF
	if lives and plant == Vector3.INF and spins == Vector3.ZERO:
		if rule_on:
			rule.takes(self, p, middle, tumble)
		else:
			rule.reaches = Vector3.INF
	if lives and _held_was != Vector3.INF:
		grip.moves(p, throws)
	elif lives or not grip.begun:
		grip.lies(p)
	_slides = PntFrogGrip.along(fig.weapon_ends(), grip.at.r)
	if plant != Vector3.INF:
		weapon_way = Vector3.DOWN
		held = plant + Vector3(0, holds_at.x, 0)
		if lives:
			rule.keeps(self, held, weapon_way, fig.weapon_ends().y - holds_at.x)
		_put_weapon(Basis(Vector3.RIGHT, Vector3.DOWN, Vector3.FORWARD), plant + Vector3(0, fig.weapon_ends().y, 0), 1.0)
		return
	if spins != Vector3.ZERO:
		weapon_way = spins.normalized()
		var top := Vector3.UP - weapon_way * weapon_way.y
		top = top.normalized() if top.length() > 0.05 else Vector3.BACK
		_slides = lerpf((fig.weapon_ends().x + fig.weapon_ends().y) * 0.5, PntFrogGrip.along(fig.weapon_ends(), spins_from.y), spins_from.x)
		if spares:
			hub = _frees_face(hub, weapon_way, fig.weapon_ends(), 1.0)
			if p[PntPose.BOTH] <= 0.0 and _moves_on and _hub_was != Vector3.INF and not parries:       # out of the way of his face in two pictures, not with a jerk in one
				hub = _hub_was + spot[_i.hips] + (hub - spot[_i.hips] - _hub_was).limit_length(HUB_GOES * pace)
		_hub_was = hub - spot[_i.hips]
		held = hub
		if lives:
			rule.keeps(self, held, weapon_way, _slides)
			if spins_from != Vector2.ZERO:        # what comes next begins where his hand holds it now
				grip.at.r = PntFrogGrip.place_of(fig.weapon_ends(), _slides)
				_held_was = hub - spot[_i.hips]
				_seat_was = spot[_i.hips]
				_swung_from = weapon_way
		_put_weapon(Basis(weapon_way.cross(top), weapon_way, top), hub - weapon_way * _slides, 1.0)
		return
	var long := 1.0 + p[PntPose.LONG]
	var from := middle + tumble * PntPose.vec(p, PntPose.HAND_R)
	if ground and p[PntPose.REST] < 0.5:
		from.y = maxf(from.y, 0.05 + ground_at(from))
	var arm_ := Vector3.INF if throws or not spares or bar > 0.0 or slung > 0.0 or p[PntPose.DROP] > 0.0 or p[PntPose.REST] > 0.0 else _shoulder("r")
	from = grip.reached(from, arm_, _len.upper_r + _len.lower_r)
	dbg_ = from
	var way := tumble * PntPose.way(p[PntPose.AIM], p[PntPose.DEEP])
	dbg2 = way
	var lies := clampf(p[PntPose.PRESS], 0.0, 1.0)
	if lies > 0.0:
		var c: int = _i.chest
		var to := (spot[c] + turn[c] * (HIS_SHOULDER - fig.at[c]) + Vector3(0, hop, 0) - from).normalized()
		way = (to if lies >= 0.999 or way.dot(to) < -0.98 else way.slerp(to, lies)).normalized()
	var ends := fig.weapon_ends() * long
	if bar > 0.0:
		var shins := (spot[_i.shin_l] + spot[_i.shin_r] + spot[_i.foot_l] + spot[_i.foot_r]) * 0.25
		var out := (shins - spot[_i.belly]) * Vector3(1, 1, 0)
		out = out.normalized() if out.length() > 0.02 else Vector3.RIGHT
		var across := (out * -(HIS_BAR.x + HIS_SHOWN * shown) + Vector3.BACK).normalized()
		from = from.lerp(shins + out * HIS_BAR.y + across * HIS_BAR.z, bar)
		way = (across if bar >= 0.999 or way.dot(across) < -0.98 else way.slerp(across, bar)).normalized()
		_slides = lerpf(_slides, HIS_BAR.w, bar)
	if slung > 0.0:
		var up := turn[_i.chest].get_rotation_quaternion() * Vector3.UP
		up = (up + Vector3(slung_stands - HIS_SLUNG.w, 0, 0)).normalized()
		from = from.lerp(spot[_i.chest] + Vector3(HIS_SLUNG.x, HIS_SLUNG.y, HIS_SLUNG.z), slung)
		way = (up if slung >= 0.999 or way.dot(up) < -0.98 else way.slerp(up, slung)).normalized()
		_slides = lerpf(_slides, slung_at, slung)
	if lives:
		_dropped = _dropped and p[PntPose.DROP] > 0.0
		_lifts = 6 if p[PntPose.DROP] > 0.0 and (loose != Vector3.INF or _lifts > 0) else maxi(_lifts - 1, 0)
	if _lifts > 0 and loose == Vector3.INF:         # up from the grass before him, not through his face
		way = way.slerp(Vector3(0.998, 0.0, 0.06), _lifts / 6.0).normalized()
	if ground:
		if p[PntPose.DROP] > 0.0:
			if not _dropped:
				_falls_to = 1.0 if loose != Vector3.INF or _swung_from.x > -0.05 else -1.0        # to the side it points at already
				_dropped = p[PntPose.DROP] > 0.3
			var out_ := spot[0].x + HIS_LETS_GO * _falls_to
			from.x = lerpf(from.x, out_ if loose == Vector3.INF else maxf(from.x, out_), minf(p[PntPose.DROP] * 6.0, 1.0))         # out from before his face first
			from = from.lerp(Vector3(spot[0].x + HIS_LETS_GO * _falls_to, 0.04 + ground_at(Vector3(spot[0].x + HIS_LETS_GO * _falls_to, 0, 0.30)), 0.30), p[PntPose.DROP])
			way = way.slerp(Vector3(0.998 * _falls_to, 0.0, 0.06), p[PntPose.DROP] * float(way.x * _falls_to > -0.98)).normalized()
		if way.y < -HIS_STEEP.y:
			from.y = maxf(from.y, 0.33 + ground_at(from))
		way = _over_floor(from, way, ends, long)
	if p[PntPose.DROP] <= 0.0 and slung < 0.5 and (p[PntPose.REST] < 0.5 or bar > 0.0 or tumble.y.y > 0.6):
		var want := from
		_makes_room(from - way * (_slides * long), way, ends, maxf(smoothstep(0.5, 0.9, lies), room))
		for turn_ in 8:
			var deep := 0.0
			for bone: String in ["shin_l", "shin_r", "thigh_l", "thigh_r", "head", "chest", "belly", "hips"]:
				var one := PntFrogHold.against(self, bone, from - way * (_slides * long), way, ends.x, ends.y - PntFrogHold.DULL)
				var deep_ := (one[0] as float) - (0.002 if lies < 0.5 or bone == "head" else 0.008)          # on his shoulder it touches him
				if deep_ > 0.0:
					var out: Vector3 = one[1] - way * (one[1] as Vector3).dot(way)
					from += (out.normalized() if out.length() > 0.05 else Vector3.BACK) * minf(deep_ / maxf(out.length(), 0.35), 0.16)
					deep = maxf(deep, deep_)
			if deep <= 0.0:
				break
			if ground:                                # out of his thigh is not into the floor
				way = _over_floor(from, way, ends, long)
		if ground:
			way = _over_floor(from, way, ends, long)
		if lives and not _was.is_empty():
			from = _goes_round(from, way, ends, long)
		for bone: String in ["shin_l", "shin_r", "thigh_l", "thigh_r"]:        # nor into a leg instead
			var one := PntFrogHold.against(self, bone, from - way * (_slides * long), way, ends.x, ends.y - PntFrogHold.DULL)
			if one[0] > 0.004:
				var out: Vector3 = one[1] - way * (one[1] as Vector3).dot(way)
				if out.length() > 0.05:
					from += out.normalized() * minf(((one[0] as float) - 0.004) / maxf(out.length(), 0.35), 0.05)
		var under := 0.0                              # and whatever it had to go round, not into the floor
		for e: float in [ends.x, ends.y]:
			var end := from + way * (e - _slides * long)
			under = maxf(under, HIS_CLEAR + ground_at(end) - end.y - (0.0 if ground else above))
		from.y += minf(under, HIS_WAY_ROUND)
		from = _softly(from, want)
		if quiet and lives:                           # what it did not go aside in time, his head does
			for turn_ in 3:
				var one := PntFrogHold.against(self, "head", from - way * (_slides * long), way, ends.x, ends.y - PntFrogHold.DULL)
				if one[0] <= 0.002:
					break
				var by := (_gave - (one[1] as Vector3) * (one[0] as float)).limit_length(HIS_GIVES * 1.6) - _gave
				_gave += by
				for b: String in ["head"] + HIS_FACE_BONES:
					spot[_i[b]] += by
		if spares:
			from = _frees_face(from, way, ends, long)
	if lives:
		_threw = 0 if throws else mini(_threw + 1, 99)
	if lives and not throws and _swung_from != Vector3.ZERO:      # a long pencil does not turn round in one picture
		var by := rad_to_deg(_swung_from.angle_to(way))
		var most := (HIS_JERKS if quiet else HIS_JERKS * 2.4) + (_swings if _swung_from.cross(way).dot(_swung_by) > 0.0 else 0.0)       # and back the other way it starts slowly
		if _threw > 0:                            # the blow is over: it runs out
			most = minf(most, HIS_CALMS if quiet else maxf(runs_out, 58.0 - 18.0 * _threw) if ground else 13.0)
		if _swung_from.dot(way) <= -0.99:            # right round: over the top
			way = (_swung_from + Vector3(0, 0.4, 0)).normalized()
			by = rad_to_deg(_swung_from.angle_to(way))
		if by > most:
			way = _swung_from.slerp(way, most / by).normalized()
			if p[PntPose.DROP] <= 0.0 and slung < 0.5:      # where it is now he may be in its way
				from = _out_of_him(from, way, ends, long, HIS_SOLID)
			if spares:
				from = _frees_face(from, way, ends, long)
	var seat := spot[_i.hips]
	if solid and p[PntPose.DROP] <= 0.0 and slung < 0.5 and p[PntPose.REST] < 0.5:        # whatever it went round for his face, not into him: nearer to us or farther, so his face stays free
		if _threw > 1 and hastes and lives and _held_was != Vector3.INF and spares:                          # and his hands never jump if they need not
			var was := _seat_was + _held_was
			var far := maxf(HIS_HASTE * 1.25, _held_by * 0.54)
			var step := (from - was).limit_length(far)
			if was + step != from:
				var best := INF
				for part: float in [1.0, 0.6, 0.2]:       # round his face it may become longer than wanted: then he goes less far at first
					var near := _frees_face(was + step * part, way, ends, long)
					if near.distance_to(was) < best - 0.004:
						best = near.distance_to(was)
						from = near
					if best <= far * 1.1:
						break
		for turn_ in 6:
			var deep := 0.0
			for bone in (HIS_SOLID if lies < 0.5 else HIS_SOLID.slice(0, 1)):
				var one := PntFrogHold.against(self, bone, from - way * (_slides * long), way, ends.x, ends.y - PntFrogHold.DULL)
				if one[0] > 0.004:
					if bone == "head":
						from.z += (signf((one[1] as Vector3).z) if absf((one[1] as Vector3).z) > 0.1 else 1.0) * minf((one[0] as float) * 1.3, 0.08)
					else:
						var out: Vector3 = one[1] - way * (one[1] as Vector3).dot(way)
						from += (out.normalized() if out.length() > 0.05 else Vector3.BACK) * minf(one[0] / maxf(out.length(), 0.35), 0.12)
					deep = one[0]
			if deep == 0.0:
				break
		if lives and not _was.is_empty():
			from = _goes_round(from, way, ends, long)
		if spares and _hides(from, way, ends, long):
			from = _frees_face(from, way, ends, long)
	if ground and p[PntPose.DROP] <= 0.0 and (loose == Vector3.INF or slung_at < 0.0):
		var up := _over_floor(from, way, ends, long)
		if up.angle_to(way) > 0.12 and lives and not throws:         # not a jerk of the shaft: he lifts it
			for e: float in [ends.x, ends.y]:
				var end := from + way * (e - _slides * long)
				from.y += clampf(HIS_CLEAR + ground_at(end) - end.y, 0.0, 2.0 * HIS_WAY_ROUND)
		else:
			way = up
	elif not ground and spares and p[PntPose.DROP] <= 0.0:
		for e: float in [ends.x, ends.y]:             # nor into the floor he is falling to
			var end := from + way * (e - _slides * long)
			var lift := clampf(HIS_CLEAR + ground_at(end) - above - end.y, 0.0, 2.0 * HIS_WAY_ROUND)
			from.y += lift
	if spares and p[PntPose.DROP] <= 0.0 and _hides(from, way, ends, long):
		from = _frees_face(from, way, ends, long)
	if meets != Vector3.INF:                      # wood meets blade, here and nowhere else
		var met := PntFrogGuard.brings(self, from, way, ends, long)
		from = met[0]
		way = met[1]
	elif before:
		from = PntFrogGuard.ahead(self, from, way, ends, long)
	if ruled and lives and rule.reaches == Vector3.INF and p[PntPose.DROP] <= 0.0 and slung < 0.5:      # and all that only as far as the one rule lets it go in this step
		rule.ducks(self)
		var got := rule.lets(self, from, way, ends * long)
		from = got[0]
		way = got[1]
	elif lives:
		rule.late = 0.0
	if meets == Vector3.INF:
		from = grip.reached(from, arm_, _len.upper_r + _len.lower_r, 0.0)
		if lives and _threw > 0 and arm_ != Vector3.INF and _held_was != Vector3.INF and not ruled:       # his hands never jump, out of a blow neither
			var goal_ := from + HIS_OVER * _over
			var step_ := goal_ - _held_was - seat
			step_ = step_.limit_length((PntFrogGrip.HAND_GOES if ground or _threw > 5 else HIS_OUT * 1.4) if step_.dot(_stepped) >= 0.0 else HIS_OUT)      # and never forth and at once back
			from = seat + _held_was + step_
			var out_ := _out_of_him(from, way, ends, long, HIS_SOLID) - from
			_outs = out_ if out_.length() > _outs.length() else _outs.move_toward(out_, HIS_OUT)
			from = _out_of_him(from + _outs, way, ends, long, HIS_SOLID)
			_stepped = from - _held_was - seat
			if ground:
				for e: float in [ends.x, ends.y]:
					var end := from + way * (e - _slides * long)
					from.y += clampf(HIS_CLEAR + ground_at(end) - end.y, 0.0, HIS_WAY_ROUND)
			var left_ := from.distance_to(goal_)
			_stalls = _stalls + 1 if left_ > 0.05 and left_ > _left - 0.004 else 0
			_over = move_toward(_over, 1.0 if _stalls >= HIS_STALLS else 0.0, 0.2 if _stalls >= HIS_STALLS else 0.07)
			_left = left_
		if spares and not ruled and p[PntPose.DROP] <= 0.0 and slung < 0.5 and _hides(from, way, ends, long):      # whatever held his hand back: his face stays free, and what frees it goes neither through him nor into the floor
			for turn_ in 3:
				var free := _frees_face(from, way, ends, long) + Vector3(0, 0, 0.03 if turn_ == 0 and not ground else 0.0)      # and a little nearer to us: his hands go before his cheek, not along it
				var beside := _out_of_him(free, way, ends, long, HIS_SOLID)
				if ground:
					for e: float in [ends.x, ends.y]:
						beside.y += maxf(HIS_CLEAR + ground_at(beside + way * (e - _slides * long)) - (beside + way * (e - _slides * long)).y, 0.0)
				from = beside
				if not _hides(from, way, ends, long):
					break
	if ground and meets == Vector3.INF and p[PntPose.DROP] <= 0.0 and slung < 0.5 and plant == Vector3.INF:       # and last of all: no end of it is in the ground, on a slope neither
		for e: float in [ends.x, ends.y]:
			var end := from + way * (e - _slides * long)
			from.y += clampf(ground_at(end) + (floor_at(end.z) if rises > 0.05 else PntFrogHold.R) - end.y, 0.0, HIS_WAY_ROUND)         # what is near to us on a slope is seen lower than it is
	if lives:
		rule.keeps(self, from, way, _slides * long)
		_held_by = from.distance_to(_seat_was + _held_was) if _held_was != Vector3.INF else 0.0
		_held_was = from - seat
		_seat_was = seat
	weapon_way = way
	held = from
	if lives and OS.has_environment('DBG'): print('DBG want ', ((dbg_ - seat)*240).round(), ' got ', ((from-seat)*240).round(), ' way ', way, ' m ', dbg2, middle*240)
	var broad := Vector3.BACK - way * way.z
	broad = broad.normalized() if broad.length_squared() > 0.02 else Vector3.UP
	var z := Basis(way, deg_to_rad(p[PntPose.FLAT])) * broad
	_put_weapon(Basis(way.cross(z), way, z), from - way * (_slides * long), long)


func _hides(from: Vector3, way: Vector3, ends: Vector2, long: float) -> bool:
	var at := from - way * (_slides * long)
	return not PntFrogHold.hides(PntFrogHold.face(self), at + way * ends.x, at + way * ends.y).is_empty()


var meets: Vector3 = Vector3.INF            # a contact: ahead and up in the picture, and how far along the shaft from his near hand (PntFrogGuard)
var before: bool = false                   # the pencil stays between his face and the foe, never behind it
var rule := PntFrogRule.new()
var _rules: bool = false
var rule_on: bool = false                  # in a guard and on the way home from it
var ruled: bool = true                     # false in a blow, in a roll and where he is thrown
const HIS_HASTE: float = 0.064             # body heights his hands go in a step at most on the way home
const HIS_SLIDES: float = 0.035            # of the pencil a hand slides along it in a step
var _slid: Dictionary = {}
var _held_was: Vector3 = Vector3.INF
var _seat_was: Vector3 = Vector3.ZERO
const HIS_STALLS: int = 3                  # steps his knee may hold the wood back on its way to where it belongs; then he lifts it over
const HIS_OVER: Vector3 = Vector3(0.06, 0.12, 0.08)
var _over: float = 0.0
const HIS_ROUND_CHEST: Vector3 = Vector3(0.14, -0.14, 0.0)
const HIS_ROUND_HIM: float = 0.25          # body heights a free hand goes aside for his head and chest at most: the rest it does in the next step
const HIS_OUT: float = 0.03               # body heights a step the wood comes back from where it gave way for his body
var _outs: Vector3 = Vector3.ZERO
var _stepped: Vector3 = Vector3.ZERO
var _stalls: int = 0
var _left: float = 0.0
var runs_out: float = 30.0                 # and so many right after a blow
var _threw: int = 99                       # steps since a blow threw it
var _held_by: float = 0.0
var hastes: bool = true
var solid: bool = true                     # nothing of him is in the way of the pencil (while a blow strikes it goes where the blow says)
const HIS_SOLID: Array[String] = ["head", "chest", "belly", "hips", "shin_l", "shin_r", "thigh_l", "thigh_r"]


## The shaft beside his body and not in it, by the shortest way.
func _out_of_him(from: Vector3, way: Vector3, ends: Vector2, long: float, bones: Array[String]) -> Vector3:
	for turn_ in 6:
		var deep := 0.0
		for bone in bones:
			var one := PntFrogHold.against(self, bone, from - way * (_slides * long), way, ends.x, ends.y - PntFrogHold.DULL)
			if one[0] > 0.004:
				var out: Vector3 = one[1] - way * (one[1] as Vector3).dot(way)
				from += (out.normalized() if out.length() > 0.05 else Vector3.BACK) * minf(one[0] / maxf(out.length(), 0.35), 0.12)
				deep = one[0]
		if deep == 0.0:
			break
	return from


## In the picture it hides neither an eye nor his mouth: it goes aside by the shortest way that frees all of them at once, or on along itself, and his head goes the other way.
func _frees_face(from: Vector3, way: Vector3, ends: Vector2, long: float) -> Vector3:
	var goes := Vector2.ZERO
	var ducks := Vector2.ZERO
	for turn_ in 5:
		var butt := from + Vector3(goes.x, goes.y, 0) - way * (_slides * long)
		var a := butt + way * ends.x
		var b := butt + way * ends.y
		var pa := seen(a) * Vector2(1, -1)
		var pb := seen(b) * Vector2(1, -1)
		var long_ := pa.distance_to(pb)
		if long_ < 0.02:
			break
		var u := (pb - pa) / long_
		var n := u.orthogonal()
		var discs: Array[Vector3] = []             # along the shaft, beside it, how far it has to be
		var touched := false
		for one: Array in PntFrogHold.face(self):
			var c: Vector2 = (one[1] as Vector2) - pa
			var at := Vector3(c.dot(u), c.dot(n), PntFrogHold.R + float(one[2]) + HIS_SPARES)
			if lerpf(a.z, b.z, clampf(at.x / long_, 0.0, 1.0)) + PntFrogHold.R < one[3]:
				continue
			discs.append(at)
			var over := at.x - clampf(at.x, 0.0, long_)
			touched = touched or Vector2(over, at.y).length() < at.z - 0.002
		if not touched:
			break
		var best := INF
		var by := Vector2.ZERO
		var tries: Array[Vector2] = []
		for one in discs:
			tries.append_array([n * (one.y + one.z), n * (one.y - one.z), u * (one.x + one.z)])
		for go in tries:
			var free := true
			for one in discs:
				var x := one.x - go.dot(u)
				if Vector2(x - clampf(x, 0.0, long_), one.y - go.dot(n)).length() < one.z - 0.001:
					free = false
					break
			var costs := go.length() + 0.5 * (goes + go - _spared).length()
			if free and costs < best:
				best = costs
				by = go
		if best == INF:
			break
		var duck := (ducks - by * 0.6).limit_length(HIS_DUCKS) - ducks
		ducks += duck
		for b_: String in ["head"] + HIS_FACE_BONES:
			spot[_i[b_]] += Vector3(duck.x, duck.y, 0)
		goes = (goes + by + duck).limit_length(HIS_AROUND)
	var soft := _spared.move_toward(goes, HIS_YIELDS * 0.5)             # back again it goes softly, as long as his face stays free
	if quiet and goes.distance_to(_spared) > HIS_YIELDS * 0.5 and soft.length() > goes.length():
		var at := from + Vector3(soft.x, soft.y, 0) - way * (_slides * long)
		if PntFrogHold.hides(PntFrogHold.face(self), at + way * ends.x, at + way * ends.y).is_empty():
			goes = soft
	if lives:
		_spared = goes
	return from + Vector3(goes.x, goes.y, 0)


var _spared: Vector2 = Vector2.ZERO        # so far it went aside for his face a step ago
const HIS_CALMS: float = 15.0              # degrees a step the wood turns at most in his hands, outside of a blow
const HIS_JERKS: float = 9.0               # degrees a step more than in the step before
var throws: bool = false                   # a blow: it is as quick as he can throw it
var _falls_to: float = 1.0
var _dropped: bool = false
var _lifts: int = 0
var _swung_from: Vector3 = Vector3.ZERO
var _swings: float = 0.0
var _swung_by: Vector3 = Vector3.ZERO
var straight: bool = false                 # nothing strikes in this step: the pencil is wood and does not bend
var spares: bool = true                    # his face is to be seen: not in the contact of a blow
var _slides: float = 0.0                   # where on the shaft his near hand is now
var quiet: bool = false                    # no blow, or one that is over
var _aside: Vector3 = Vector3.ZERO         # so far the pencil goes aside for his body now
var room: float = 0.0                      # 0 to 1: the pencil is on its way to his shoulder, so his head already goes aside for it
var strikes: float = 0.0                   # 0 to 1: this is the crash, the point of the pencil comes down onto the floor, bent as it is
var _gave: Vector3 = Vector3.ZERO          # how far his head is aside now


## What the pencil has to go aside for his body it goes softly, unless it strikes: nothing jumps in his hands.
func _softly(from: Vector3, want: Vector3) -> Vector3:
	var out := from - want
	_aside = _aside.move_toward(out, HIS_YIELDS) if quiet and lives and not _was.is_empty() else (out if lives or _was.is_empty() else _aside)
	return want + _aside


func _over_floor(from: Vector3, way: Vector3, ends: Vector2, long: float) -> Vector3:
	var low := maxf(from.y, 0.04 + ground_at(from))
	var clear := HIS_CLEAR + PntFrogHold.R * sqrt(1.0 - way.y * way.y)
	if way.y > 0.02:
		_slides = minf(_slides, -maxf(-_slides, minf((-ends.x + 0.012 * smoothstep(0.8, 0.95, way.y) - (low - clear - ground_at(from)) / way.y) / long, (-ends.x - HIS_HOLD) / long)))
	if way.y < -HIS_STEEP.x:                     # its point stands on the floor: his hands slip down the shaft towards it
		_slides = lerpf(_slides, maxf(_slides, minf((ends.y - (low - clear - ground_at(from)) / -way.y) / long, ends.y - 0.14)), smoothstep(HIS_STEEP.x, HIS_STEEP.y, -way.y))
	var butt := -ends.x + _slides * long
	var tip := ends.y - _slides * long
	for turn_ in 3:                              # where the ends come nearer the floor is higher
		var least := maxf((clear + ground_at(from + way * tip) - low) / maxf(tip, 0.01), -1.0)
		var most := minf((low - clear - ground_at(from - way * butt)) / maxf(butt, 0.01), 1.0)
		var up := clampf(way.y, least, maxf(most, least))
		if absf(up - way.y) < 0.0001:
			break
		var flat := Vector3(way.x, 0, way.z + 0.25 * signf(way.z + 0.001) * float(absf(way.x) < 0.2) * float(way.y < 0.9)) if way.y > -HIS_STEEP.y else Vector3(maxf(way.x, 0.05), 0, way.z * 0.3)          # out of the ground it tips ahead of him, not towards us
		way = Vector3(0, up, 0) + flat.normalized() * sqrt(1.0 - up * up)
	return way


## The shaft lies on his shoulder, so his head goes aside for it: softly, and already while the shaft is on its way there.
func _makes_room(at_: Vector3, way: Vector3, ends: Vector2, much: float) -> void:
	var goal := HIS_ASIDE * much
	if much > 0.0:
		var from := spot[_i.head]
		spot[_i.head] += goal
		for turn_ in 3:
			var one := PntFrogHold.against(self, "head", at_, way, ends.x, ends.y - PntFrogHold.DULL)
			if one[0] <= 0.0:
				break
			var by := (goal - (one[1] as Vector3) * (one[0] as float)).limit_length(HIS_GIVES) - goal
			goal += by
			spot[_i.head] += by
		spot[_i.head] = from
	if _was.is_empty():
		_gave = goal
	elif lives:
		_gave = _gave.move_toward(goal, HIS_GIVES * 0.22)
	for b: String in ["head"] + HIS_FACE_BONES:
		spot[_i[b]] += _gave


## On its way from where it was to here the shaft may not have been in his head: it goes round it, and his head ducks a little.
func _goes_round(from: Vector3, way: Vector3, ends: Vector2, long: float) -> Vector3:
	var ducks := Vector3.ZERO
	var goes := Vector3.ZERO
	var steps := 8
	if not _was.is_empty():                      # what hardly moved cannot have gone through anything between two steps
		var at_ := from - way * (_slides * long)
		var most := maxf((_was.a as Vector3).distance_to(at_ + way * ends.x), (_was.b as Vector3).distance_to(at_ + way * (ends.y - PntFrogHold.DULL)))
		steps = clampi(ceili(most / 0.02), 2, 8)
	for turn_ in HIS_ROUNDS:
		var butt := from + goes - way * (_slides * long)
		var here := {"a": butt + way * ends.x, "b": butt + way * (ends.y - PntFrogHold.DULL), "r": from + goes}
		for bone: String in ["head", "chest"]:
			here[bone] = [spot[_i[bone]], turn[_i[bone]], fig.at[_i[bone]]]
		var deep := 0.0
		var by := Vector3.ZERO
		var bone_ := ""
		var got := PntFrogHold.between(_was, here, HIS_BRUSH, steps, ["head", "chest"], ["shaft"])
		for word: String in got:
			if got[word][0] > deep:
				deep = got[word][0]
				by = (got[word][2] as Vector3) * (deep - HIS_BRUSH * 0.5) / maxf(got[word][1], 0.25)
				bone_ = word.get_slice(" ", 1)
		if deep <= 0.0:
			break
		if bone_ == "head":
			var duck := (ducks - by * 0.4).limit_length(HIS_DUCKS) - ducks
			ducks += duck
			for b: String in ["head"] + HIS_FACE_BONES:
				spot[_i[b]] += duck
			by += duck
		goes = (goes + by).limit_length(HIS_WAY_ROUND)
	return from + goes


func _put_weapon(basis: Basis, at_: Vector3, long: float) -> void:
	_lay(_i.weapon, basis, at_, long)
	if lives:
		_swung_by = _swung_from.cross(weapon_way)
		_swings = rad_to_deg(_swung_from.angle_to(weapon_way)) if _swung_from != Vector3.ZERO else 0.0
		_swung_from = weapon_way
	if lives:                                    # its point stays behind when it is swung, and swings over when it stops
		lives = false
		var now := weapon_way
		if _was_way != Vector3.ZERO and _was_way.dot(now) > -0.3:
			var by := _was_way.cross(now)
			var speed := by.normalized() * rad_to_deg(asin(minf(by.length(), 1.0))) if by.length() > 0.0001 else Vector3.ZERO
			_flexes = (_flexes + (-speed * HIS_FLEX.x - flex) * HIS_FLEX.y) * HIS_FLEX.z
			flex = (flex + _flexes).limit_length(HIS_FLEX.w * (HIS_STIFF if quiet or straight else 1.0))
			if plant != Vector3.INF or bar > 0.0 or spins != Vector3.ZERO:      # its point stands in the ground, or he has curled round it
				flex *= 0.35
				_flexes = Vector3.ZERO
		_was_way = now
	var f := flex
	if strikes > 0.0 and ground:                 # the point is on the floor now, however it whips
		var most := f
		var least := HIS_WHIPS
		for turn_ in 6:
			f = (most + least) * 0.5
			_bends(f, long)
			var tip := point()
			if tip.y > ground_at(tip) + HIS_CLEAR * 2.0:
				most = f
			else:
				least = f
		f = flex.lerp(f, strikes)
	for turn_ in 4:                              # it does not bend into the floor
		_bends(f, long)
		var tip := point()
		if not ground or tip.y > ground_at(tip) + HIS_CLEAR or f.length() < 0.05:
			break
		f *= 0.4 if turn_ < 2 else 0.0


func _bends(f: Vector3, long: float) -> void:
	for i in 3:
		var b: int = _i["bend%d" % i]
		_follow(b)
		if f.length() > 0.05:
			turn[b] = Basis(f.normalized(), deg_to_rad(f.length())) * turn[b]
		size[b] = long


## He looks the other way since this step: what it still does in the picture goes on as it was.
func mirror() -> void:
	_elbow = {"r": 0.0, "l": 0.0}
	_elbow_new = {"r": true, "l": true}           # the picture turns over, so his elbow is anywhere anew
	for k: String in _hand_was:
		_hand_was[k].x = -_hand_was[k].x
	_hips_was.x = -_hips_was.x
	rule.mirror()
	_was_way.x = -_was_way.x
	_swung_from.x = -_swung_from.x
	_swung_by = Vector3.ZERO
	if _held_was != Vector3.INF:                  # INF: he has had no picture yet; minus INF would be a place, and everything after it none
		_held_was.x = -_held_was.x
	if not _was.is_empty():
		_was = PntFrogHold.mirrored(_was)
	_gave.x = -_gave.x
	_spared.x = -_spared.x
	flex = Vector3(flex.x, -flex.y, -flex.z)
	_flexes = Vector3(_flexes.x, -_flexes.y, -_flexes.z)


## Where the point of the pencil is, bent as it is.
func point() -> Vector3:
	var b: int = _i.bend2
	return spot[b] + turn[b] * Vector3(0, (fig.weapon_ends().y - fig.at[b].y) * size[b], 0)


## The place in the pose that is seen at this spot of the picture (x ahead, y up, body heights), if it lies so near to us.
static func in_space(at_: Vector2, z: float) -> Vector3:
	var k := NEAR / (NEAR - z)
	return Vector3(at_.x / k, EYE + (at_.y - EYE) / k, z)

var dbg_ := Vector3.ZERO
var dbg2 := Vector3.ZERO
