class_name PntFrogSolve
extends PntSolve
## The bones of the body "frog" out of a pose. The words of a pose are those of everybody (PntPose), the joints are his own: knees that go out and up, a long foot
## between ankle and toes, three toes that spread, four padded fingers that close round a shaft, arms that stretch a little like rubber.
##   "open" in a pose: how far his toes are spread, 0 to 1.
##   "press": how much the pencil lies on his near shoulder, 0 to 1. Then the shaft goes from his near hand over that shoulder, whatever "aim" says.
## The pencil is laid first, out of everything it may not go through (PntFrogHold), and then both hands take hold of it: "slide" and "slide" + "grip" are their places on it.
## More that he alone has, set by PntFrogMoves: squash, throat, plant, lives.

const HIS_TOE_FAN: float = 17.0                # degrees the outer toes go apart at "open 1"
const HIS_CLEAR: float = 0.004                 # the pencil stays so far over the floor; and as it is thick, a lying one is held as much higher
const HIS_HOLD: float = 0.20                   # and his near hand so far from the end of the eraser
const HIS_LONGER: float = 1.15                 # a leg may be drawn so much longer before its foot leaves its place
const HIS_TRIES: int = 4                       # the palm shall lie on the shaft, and how it lies depends on where the arm comes from
const HIS_SHOULDER: Vector3 = Vector3(-0.140, 0.594, 0.004)           # the middle of the shaft where it lies on his near shoulder, beside the wool of his scarf
const HIS_GIVES: float = 0.10                  # so far his head makes room for a shaft on his shoulder, at most
const HIS_REACH: float = 1.26                  # an arm may be drawn so much longer before a hand slides along the shaft
const HIS_APART: float = 0.085                 # his hands on the shaft
const HIS_FLEX: Vector4 = Vector4(0.42, 0.30, 0.80, 7.0)          # how the pencil bends: what a degree of its swing does, how it comes back, what is left of it, degrees a joint at most
const HIS_CARRIES: Vector3 = Vector3(0.0, 0.06, 0.0)       # from the chest bone: the middle from which the hands are counted

var squash: float = 1.0                    # his head: above 1 long and thin, below 1 flat and broad
var stretch: float = 1.0                   # his trunk: above 1 long and thin
var head_off: Vector3 = Vector3.ZERO       # his head is heavy and comes later than his body
var hop: float = 0.0                       # so high the pencil bounces over his shoulder
var throat: float = 0.0                    # 0 thin, 1 a great bubble
var plant: Vector3 = Vector3.INF           # the pencil stands upright with its point here, and both hands hold it at these heights
var holds_at: Vector2 = Vector2(1.04, 0.88)
var lives: bool = false                    # one step of time goes by: the pencil bends and springs back
var flex: Vector3 = Vector3.ZERO           # axis times degrees, a joint
var _flexes: Vector3 = Vector3.ZERO
var _was_way: Vector3 = Vector3.ZERO
var trunk: Basis = Basis.IDENTITY          # the head without its squash
var _grip: Dictionary = {}                 # side -> how the hand lies at rest: Basis(fingers, across, out of the palm)
var _palms: Dictionary = {}
var _closed: Dictionary = {}               # side -> eight turns: from open to round the shaft
var _side: Dictionary = {"l": 1.0, "r": -1.0}
const HIS_BODY: Dictionary = {"hips": 0.085, "belly": 0.11, "chest": 0.08, "head": 0.19, "upper_l": 0.034, "upper_r": 0.034, "lower_l": 0.030, "lower_r": 0.030, "hand_l": 0.030, "hand_r": 0.030,
	"thigh_l": 0.070, "thigh_r": 0.070, "shin_l": 0.045, "shin_r": 0.045, "foot_l": 0.026, "foot_r": 0.026, "toes_l": 0.022, "toes_r": 0.022}


func _init(of: PntFigure) -> void:
	super(of)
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


static func _vec(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _first_loose() -> int:
	return _i.weapon


const HIS_FACE_BONES: Array[String] = ["throat", "eye_l", "glint_l", "lid_l", "low_l", "eye_r", "glint_r", "lid_r", "low_r"]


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
	for b in HIS_FACE_BONES:
		_follow(_i[b])
	var middle := spot[_i.chest] + qc * HIS_CARRIES
	_legs(p, tumble, hips_at)
	var rests := Vector3.ZERO
	if p[PntPose.REST] > 0.0:
		rests = Vector3(0, -lowest() * minf(p[PntPose.REST], 1.0), 0)
		for b in _first_loose():
			spot[b] += rests
	_lay_pencil(p, middle + rests, tumble)
	_arms(p, middle + rests, tumble)
	for b in range(_first_loose() + 1, fig.names.size()):
		if not fig.names[b].begins_with("bend"):
			_follow(b)


## Along its own bone a limb is drawn longer: it keeps its thickness.
func _long(b: int, way: Vector3, by: float) -> void:
	if absf(by - 1.0) > 0.001:
		var d := way.normalized()
		turn[b] = turn[b] * Basis(Vector3(1, 0, 0) + d * d.x * (by - 1.0), Vector3(0, 1, 0) + d * d.y * (by - 1.0), Vector3(0, 0, 1) + d * d.z * (by - 1.0))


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
		var flat_toes: float = 1.0 - smoothstep(0.0, 0.07, ball.y - floor_at(ball.z)) if ground and tumble == Basis.IDENTITY else 0.0
		var hang := heel * Basis(Vector3.RIGHT, deg_to_rad(12.0))
		turn[t] = Basis(hang.get_rotation_quaternion().slerp(foot.get_rotation_quaternion(), flat_toes))
		for n in 3:
			var out := (n - 1.0) * HIS_TOE_FAN * (p[PntPose.OPEN] + 0.25 * flat_toes)
			_follow(_i["toe%d_%s" % [n, s]], turn[t] * Basis(Vector3.UP, deg_to_rad(out)) * Basis(Vector3.RIGHT, deg_to_rad((1.0 - flat_toes) * (8.0 if n == 1 else -4.0) * p[PntPose.OPEN])))


func _bend_leg(s: String) -> Vector3:
	var knee := fig.at[_i["shin_" + s]]
	return (knee - fig.at[_i["thigh_" + s]]).normalized() - (fig.at[_i["foot_" + s]] - knee).normalized()


## Both arms to their places on the shaft, or the far one to where it is free.
func _arms(p: PackedFloat32Array, middle: Vector3, tumble: Basis) -> void:
	var w: int = _i.weapon
	var long := size[w]
	var both := 1.0 if plant != Vector3.INF else p[PntPose.BOTH]
	var on := {"r": _slides, "l": _slides + p[PntPose.GRIP]}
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
		var free := middle + tumble * PntPose.vec(p, PntPose.HAND_L)
		if ground and p[PntPose.REST] < 0.5:
			free.y = maxf(free.y, 0.05 + floor_at(free.z))
		if holds > 0.0 and plant == Vector3.INF:      # too far away: his hand slides along the shaft to where he reaches it
			on[s] = _near_enough(on[s], home, (a + b) * HIS_REACH, long)
			if s == "l":                                # and never into the other one
				var side := signf(p[PntPose.GRIP]) if p[PntPose.GRIP] != 0.0 else -1.0
				if (on.l - on.r) * side < HIS_APART:
					on.l = on.r + side * HIS_APART
		var there: Vector3 = spot[w] + weapon_way * (on[s] * long)
		var to := there
		var got: Array = []
		var by := 1.0
		for turn_ in (HIS_TRIES if holds > 0.0 else 1):
			if turn_ > 0:
				to = there - turn[_i["hand_" + s]] * (_palms[s] as Vector3)
			to = free.lerp(to, holds)
			var pull := (to - home).limit_length(0.3) * 0.12 + Vector3(0, maxf(to.y - home.y, 0.0) * 0.10, 0)      # his shoulder goes along
			spot[up] = home + pull
			by = clampf(spot[up].distance_to(to) / ((a + b) * REACH), 1.0, HIS_REACH + 0.14)
			got = _two(spot[up], to, a * by, b * by, pole)
			_limb("upper_" + s, "lower_" + s, got[0], got[1], got[2], _bend_of(s))
			_hand(s, got[1], p, weapon_way, holds > 0.0)
		if holds >= 0.999:                            # and now, as the hand lies, its palm exactly onto the shaft
			var hand: int = _i["hand_" + s]
			var off := there - _palm(s)
			if off.length() > 0.002:
				by = clampf(spot[up].distance_to(spot[hand] + off) / ((a + b) * REACH), 1.0, HIS_REACH + 0.14)
				got = _two(spot[up], spot[hand] + off, a * by, b * by, pole)
				_limb("upper_" + s, "lower_" + s, got[0], got[1], got[2], _bend_of(s))
				off = got[1] - spot[hand]
				spot[hand] += off
				for k in 4:
					spot[_i["f%da_%s" % [k, s]]] += off
					spot[_i["f%db_%s" % [k, s]]] += off
		_long(up, fig.at[_i["lower_" + s]] - fig.at[up], by)
		_long(_i["lower_" + s], fig.at[_i["hand_" + s]] - fig.at[_i["lower_" + s]], by)


## The place on the shaft nearest to `want` that is not further than `far` from his shoulder.
func _near_enough(want: float, home: Vector3, far: float, long: float) -> float:
	var d := home - spot[_i.weapon]
	var mid := d.dot(weapon_way)
	var off := d.length_squared() - mid * mid
	if off >= far * far:
		return clampf(mid / long, fig.weapon_ends().x + 0.03, 0.6)
	var half := sqrt(far * far - off)
	return clampf(want, (mid - half) / long, (mid + half) / long)


func _palm(s: String) -> Vector3:
	return spot[_i["hand_" + s]] + turn[_i["hand_" + s]] * (_palms[s] as Vector3)


func _hand(s: String, at_: Vector3, p: PackedFloat32Array, way: Vector3, holds: bool) -> void:
	var h: int = _i["hand_" + s]
	var low: int = _i["lower_" + s]
	var free := turn[low]
	var rest: Basis = _grip[s]
	var basis := free
	var much := 1.0 if s == "r" else (1.0 if plant != Vector3.INF else p[PntPose.BOTH])
	if holds:                                     # the shaft runs across his palm, the thumb is nearer to the point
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
	var curl := lerpf(fist * 0.62, 1.0, much) if holds else fist * 0.62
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
	return least


## Lays the pencil. It is longer than he is high: before its eraser would go through the floor, his hands slip along the shaft towards it, as they do on a pole; only then it is held flatter.
func _lay_pencil(p: PackedFloat32Array, middle: Vector3, tumble: Basis) -> void:
	_slides = p[PntPose.SLIDE]
	if plant != Vector3.INF:
		weapon_way = Vector3.DOWN
		_put_weapon(Basis(Vector3.RIGHT, Vector3.DOWN, Vector3.FORWARD), plant + Vector3(0, fig.weapon_ends().y, 0), 1.0)
		return
	var long := 1.0 + p[PntPose.LONG]
	var from := middle + tumble * PntPose.vec(p, PntPose.HAND_R)
	if ground and p[PntPose.REST] < 0.5:
		from.y = maxf(from.y, 0.05 + floor_at(from.z))
	var way := tumble * PntPose.way(p[PntPose.AIM], p[PntPose.DEEP])
	var lies := clampf(p[PntPose.PRESS], 0.0, 1.0)
	if lies > 0.0:
		var c: int = _i.chest
		var to := (spot[c] + turn[c] * (HIS_SHOULDER - fig.at[c]) + Vector3(0, hop, 0) - from).normalized()
		way = (to if lies >= 0.999 or way.dot(to) < -0.98 else way.slerp(to, lies)).normalized()
	var ends := fig.weapon_ends() * long
	if ground:
		if p[PntPose.DROP] > 0.0:
			from = from.lerp(Vector3(spot[0].x - 0.10, 0.04 + floor_at(0.30), 0.30), p[PntPose.DROP])
			way = way.lerp(Vector3(way.x, 0.0, way.z * 0.2).normalized(), p[PntPose.DROP]).normalized()
		way = _over_floor(from, way, ends, long)
	if p[PntPose.DROP] <= 0.0 and p[PntPose.REST] <= 0.0:
		if lies > 0.5:
			_makes_room(from - way * (_slides * long), way, ends)
		for turn_ in 6:
			var deep := 0.0
			for bone: String in ["thigh_l", "thigh_r", "head", "chest", "belly", "hips"]:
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
	weapon_way = way
	var broad := Vector3.BACK - way * way.z
	broad = broad.normalized() if broad.length_squared() > 0.02 else Vector3.UP
	var z := Basis(way, deg_to_rad(p[PntPose.FLAT])) * broad
	_put_weapon(Basis(way.cross(z), way, z), from - way * (_slides * long), long)


var _slides: float = 0.0                   # where on the shaft his near hand is now


func _over_floor(from: Vector3, way: Vector3, ends: Vector2, long: float) -> Vector3:
	var low := maxf(from.y, 0.04 + floor_at(from.z))
	var clear := HIS_CLEAR + PntFrogHold.R * sqrt(1.0 - way.y * way.y)
	if way.y > 0.02:
		_slides = minf(_slides, -maxf(-_slides, minf((-ends.x - (low - clear - floor_at(from.z)) / way.y) / long, (-ends.x - HIS_HOLD) / long)))
	var butt := -ends.x + _slides * long
	var tip := ends.y - _slides * long
	for turn_ in 3:                              # where the ends come nearer the floor is higher
		var least := maxf((clear + floor_at(from.z + way.z * tip) - low) / maxf(tip, 0.01), -1.0)
		var most := minf((low - clear - floor_at(from.z - way.z * butt)) / maxf(butt, 0.01), 1.0)
		var up := clampf(way.y, least, maxf(most, least))
		if absf(up - way.y) < 0.0001:
			break
		var flat := Vector3(way.x, 0, way.z + 0.25 * signf(way.z + 0.001) * float(absf(way.x) < 0.2))
		way = Vector3(0, up, 0) + flat.normalized() * sqrt(1.0 - up * up)
	return way


## The shaft lies on his shoulder, so his head goes aside for it.
func _makes_room(at_: Vector3, way: Vector3, ends: Vector2) -> void:
	var gone := Vector3.ZERO
	for turn_ in 3:
		var one := PntFrogHold.against(self, "head", at_, way, ends.x, ends.y - PntFrogHold.DULL)
		if one[0] <= 0.0:
			return
		var by: Vector3 = -(one[1] as Vector3) * (one[0] as float)
		by = (gone + by).limit_length(HIS_GIVES) - gone
		gone += by
		for b: String in ["head"] + HIS_FACE_BONES:
			spot[_i[b]] += by


func _put_weapon(basis: Basis, at_: Vector3, long: float) -> void:
	_lay(_i.weapon, basis, at_, long)
	if lives:                                    # its point stays behind when it is swung, and swings over when it stops
		lives = false
		var now := weapon_way
		if _was_way != Vector3.ZERO and _was_way.dot(now) > -0.3:
			var by := _was_way.cross(now)
			var speed := by.normalized() * rad_to_deg(asin(minf(by.length(), 1.0))) if by.length() > 0.0001 else Vector3.ZERO
			_flexes = (_flexes + (-speed * HIS_FLEX.x - flex) * HIS_FLEX.y) * HIS_FLEX.z
			flex = (flex + _flexes).limit_length(HIS_FLEX.w)
		_was_way = now
	var f := flex
	for i in 3:
		var b: int = _i["bend%d" % i]
		_follow(b)
		if f.length() > 0.05:
			turn[b] = Basis(f.normalized(), deg_to_rad(f.length())) * turn[b]
		size[b] = long


## Where the point of the pencil is, bent as it is.
func point() -> Vector3:
	var b: int = _i.bend2
	return spot[b] + turn[b] * Vector3(0, (fig.weapon_ends().y - fig.at[b].y) * size[b], 0)
