class_name CityTraffic
extends Node3D
## Cars that drive by themselves: they keep their distance, stop at red and for people, turn in clean arcs, come and go.
##   var t := CityTraffic.new(); add_child(t)
##   var a := t.add_lane([Vector3(3, 0, 60), Vector3(3, 0, 3.6)], "main")       # ends at the stop line of the light "main"
##   var b := t.add_lane([Vector3(3, 0, -10), Vector3(3, 0, -70)])              # begins behind the crossing
##   t.join(a, b)                                                                # the arc between them is made by itself, also round a corner
##   t.add_kind("sedan", "res://made/car_sedan.glb"); t.fill(8)                  # without a kind there are plain cars made here
## t.signals = a CitySignals; t.player = the hero; t.people = func() -> PackedVector3Array: ...    (all may be left out)
## Lanes that begin or end nowhere are where cars come from and go to: let that be round a corner, where nobody looks.

const STEP: float = 0.5                ## metres between two points of a lane
const GAP: float = 1.7                 ## metres between two cars that stand
const TIME_GAP: float = 1.25           ## seconds between two cars that drive
const PULL: float = 1.9                ## metres a second faster in every second
const BRAKE: float = 2.3               ## the same when braking as people like it
const HARD: float = 8.0                ## the hardest a car can brake
const SIDE_PULL: float = 2.8           ## the same to the side in a bend: says how fast a bend is driven
const LOOK: float = 55.0               ## metres a driver looks ahead
const TOO_NEAR: float = 2.65           ## metres between the middles of two lanes, below which two cars would touch
const LINE: float = 0.35               ## metres kept before the stop line
const PERSON: float = 1.5              ## metres kept before a person
const BESIDE: float = 0.75             ## metres kept beside a person
const PATIENCE: float = 8.0            ## seconds of waiting after which nobody else may cut in on a crossing
const ROOM_AT_START: float = 9.0       ## metres that must be free before a new car comes in
const PAINTS: Array[Color] = [Color("1f3f74"), Color("1b1d20"), Color("8c8a82"), Color("6e1c18"), Color("dcd8cc"), Color("3c4a5c"), Color("b8a47c"), Color("2f5a50"), Color("a8aaa8"), Color("34463c"), Color("4a1c1c"), Color("6c7a80"), Color("7c2a22"), Color("2a4a44"), Color("7a3a24"), Color("d9a528")]
## Metres up to which the fine and the middle body of a car are shown; behind that the plain one of about 1,400 triangles.
const REACH: Dictionary = {"light": [0.0, 8.0], "middle": [2.5, 17.0], "high": [13.0, 32.0]}

var signals: Object                    ## anything with state(group) -> 0 stop, 1 yellow, 2 go, 3 hurry
var people: Callable                   ## func() -> PackedVector3Array: everybody who is on the road
var player: Node3D                     ## cars brake for this one too
var soft_light: Callable               ## func(place: Vector3) -> Color: the light from all sides there, for streets with baked light
var ambient := Color(0.40, 0.44, 0.50) ## the same without that
var night: float = 0.0                 ## 1 = lamps on
var wet: float = 0.0                   ## 1 = after the rain
var machine: String = "middle"         ## "light", "middle", "high": which bodies are shown how far
var shadow_reach: float = 45.0         ## metres from the eye up to which cars throw a shadow; 0 = none
var layers: int = 1                    ## picture layers of the cars
var mirror_layers: int = 0             ## layers that only a mirror sees, so take them out of your camera's cull_mask (a wet road, water): there every car is shown with its plain body; 0 = none
var mirror_reach: float = 45.0         ## metres from the eye up to which cars are mirrored
var ground_layers: int = 1             ## picture layers of the dark and the light below them
var busy: float = 1.0                  ## 1 = as many cars as were made; less = some stay away (see CityBudget)
var solid: int = 6                     ## so many cars next to the player can be bumped into
var clock: float = 0.0

var cars: Array[Car] = []              ## all that drive
var parked: Array[Car] = []
var lanes: Array[Lane] = []

var _kinds: Dictionary = {}
var _batches: Dictionary = {}          ## kind/size -> the MultiMeshes
var _ground: MultiMeshInstance3D
var _beams: MultiMeshInstance3D
var _shine: MultiMeshInstance3D
var _bodies: Array[AnimatableBody3D] = []
var _dice := RandomNumberGenerator.new()
var _ready_to_go: bool = false
var _owed: float = 0.0
var _them: PackedVector3Array = []     ## people now
var _player_was := Vector3.INF
var _player_goes := Vector3.ZERO


class Lane:
	var id: int
	var at: PackedVector3Array = []
	var long: float = 0.0
	var group: String = ""             ## the light at its end
	var next: PackedInt32Array = []
	var often: PackedFloat32Array = []
	var from: PackedInt32Array = []
	var bend: int = 0                  ## -1 turns left, 1 right
	var pace: float = 11.0             ## metres a second
	var bends: Array[Vector3] = []     ## from, to, metres a second there
	var joint: bool = false            ## made by join()
	var on: Array[Car] = []            ## everybody who touches it
	var clashes: Array[Dictionary] = []  ## other lane, and the stretch of both in which cars would touch
	var asks: bool = false             ## one may leave it only after looking

	func place(s: float) -> Vector3:
		if s <= 0.0:
			return at[0] + (at[0] - at[1]).normalized() * -s
		if s >= long:
			return at[-1] + (at[-1] - at[-2]).normalized() * (s - long)
		var k := s / long * (at.size() - 1)
		var i := mini(int(k), at.size() - 2)
		return at[i].lerp(at[i + 1], k - i)


class Car:
	var kind: String
	var paint: int
	var plate: int
	var number: int
	var long: float
	var wide: float
	var lane: Lane
	var s: float = 0.0                 ## metres from the start of the lane to the front bumper
	var v: float = 0.0
	var a: float = 0.0
	var wish: float = 1.0              ## how fast this one likes to drive
	var plan: Array[Lane] = []         ## the next lanes
	var passed: Array[Lane] = []       ## lanes the tail is still on, the last one first
	var let_in: Lane                   ## the way over the crossing that is kept free for this one
	var waits: float = 0.0             ## seconds of standing
	var why: String = ""               ## what it waits for: "car", "red", "person", "crossing"
	var away: float = -1.0             ## seconds until it comes back; below 0 it is here
	var pose := Transform3D.IDENTITY
	var roll: float = 0.0
	var steer: float = 0.0
	var dive: float = 0.0              ## the nose goes down when braking, radians
	var dive_speed: float = 0.0
	var tilt: float = 0.0
	var brakes: bool = false
	var blinks: int = 0                ## -1 left, 1 right
	var soft := Color(0.4, 0.44, 0.5)
	var soft_due: float = 0.0
	var size: int = -1
	var parks: bool = false

	## Where the front is, measured on a lane which the car still touches.
	func on_lane(l: Lane) -> float:
		if l == lane:
			return s
		var d := s
		for p in passed:
			d += p.long
			if p == l:
				return d
		return -INF

	func along(d: float) -> Vector3:
		if d >= 0.0 or passed.is_empty():
			if d > lane.long and not plan.is_empty():
				return plan[0].place(d - lane.long)
			return lane.place(d)
		var back := d
		for p in passed:
			back += p.long
			if back >= 0.0:
				return p.place(back)
		return passed[-1].place(back)


# --- lanes -----------------------------------------------------------------------------------------------------------

## points: in the way one drives, on the ground; corners become round. Also a Curve3D. light: the group of the traffic light at the end.
func add_lane(points: Variant, light: String = "", pace: float = 11.0, round_corner: float = 6.0) -> int:
	var l := Lane.new()
	l.id = lanes.size()
	l.group = light
	l.pace = pace
	var p: PackedVector3Array = (points as Curve3D).get_baked_points() if points is Curve3D else _round_off(PackedVector3Array(points), round_corner)
	_measure(l, p)
	lanes.append(l)
	_ready_to_go = false
	return l.id


## From the end of one lane to the start of another: straight on, or a line and a clean arc. often: how many choose it, against the others.
func join(from: int, to: int, often: float = 1.0) -> int:
	var a := lanes[from]
	var b := lanes[to]
	var l := Lane.new()
	l.id = lanes.size()
	l.joint = true
	var p := a.at[-1]
	var q := b.at[0]
	var u := (p - a.at[-2]).normalized()
	var v := (b.at[1] - q).normalized()
	var turn := u.signed_angle_to(v, Vector3.UP)
	if p.distance_to(q) < STEP * 1.5:
		_measure(l, PackedVector3Array([p, q if p.distance_to(q) > 0.05 else p + u * 0.05]))
	elif absf(turn) < 0.2:
		var c := Curve3D.new()
		var d := p.distance_to(q) * 0.4
		c.add_point(p, Vector3.ZERO, u * d)
		c.add_point(q, -v * d)
		c.bake_interval = 0.25
		_measure(l, c.get_baked_points())
	else:
		_measure(l, _corner(p, u, q, v))
		l.bend = -1 if turn > 0.0 else 1
	l.pace = minf(a.pace, b.pace)
	l.next.append(to)
	l.often.append(1.0)
	l.from.append(from)
	b.from.append(l.id)
	a.next.append(l.id)
	a.often.append(often)
	lanes.append(l)
	_ready_to_go = false
	return l.id


## Line, arc, line: the widest arc that touches both ways.
static func _corner(p: Vector3, u: Vector3, q: Vector3, v: Vector3) -> PackedVector3Array:
	var cross := u.x * v.z - u.z * v.x
	var to := q - p
	var k := (to.x * v.z - to.z * v.x) / cross             # p + u k is where the two lines meet
	var m := (to.x * u.z - to.z * u.x) / cross             # q + v m the same, seen from the other side
	if k <= 0.2 or m >= -0.2:                               # they never meet: a soft curve
		var c := Curve3D.new()
		var d := p.distance_to(q) * 0.45
		c.add_point(p, Vector3.ZERO, u * d)
		c.add_point(q, -v * d)
		c.bake_interval = 0.2
		return c.get_baked_points()
	var t := minf(k, -m)
	var half := absf(u.signed_angle_to(v, Vector3.UP)) / 2.0
	var r := t / tan(half)
	var out := PackedVector3Array([p])
	var start := p + u * (k - t)
	var side := (v - u * u.dot(v)).normalized()
	var mid := start + side * r
	var n := maxi(4, ceili(r * half * 2.0 / 0.25))
	for i in n + 1:
		var w := half * 2.0 * i / n
		var at := mid + (u * sin(w) - side * cos(w)) * r
		if at.distance_to(out[-1]) > 0.02:
			out.append(at)
	if q.distance_to(out[-1]) > 0.02:
		out.append(q)
	return out


static func _round_off(p: PackedVector3Array, r: float) -> PackedVector3Array:
	if p.size() < 3:
		return p
	var out := PackedVector3Array([p[0]])
	for i in range(1, p.size() - 1):
		var u := (p[i] - p[i - 1]).normalized()
		var v := (p[i + 1] - p[i]).normalized()
		var half := u.angle_to(v) / 2.0
		if half < 0.05:
			out.append(p[i])
			continue
		var t := minf(r * tan(half), minf(p[i].distance_to(p[i - 1]), p[i].distance_to(p[i + 1])) * 0.48)
		for q in _corner(p[i] - u * t, u, p[i] + v * t, v):
			out.append(q)
	out.append(p[-1])
	return out


static func _measure(l: Lane, p: PackedVector3Array) -> void:
	var c: PackedFloat32Array = [0.0]
	for i in range(1, p.size()):
		c.append(c[-1] + p[i].distance_to(p[i - 1]))
	l.long = c[-1]
	var n := maxi(1, ceili(l.long / STEP))
	var k := 0
	for i in n + 1:
		var s := l.long * i / n
		while k < p.size() - 2 and c[k + 1] < s:
			k += 1
		l.at.append(p[k].lerp(p[k + 1], clampf((s - c[k]) / maxf(c[k + 1] - c[k], 0.0001), 0.0, 1.0)))


## Where the lane bends, and how fast that may be driven.
static func _find_bends(l: Lane) -> void:
	l.bends.clear()
	var from := -1.0
	var tight := INF
	for i in range(1, l.at.size()):
		var r := INF
		if i < l.at.size() - 1:
			var w := (l.at[i] - l.at[i - 1]).angle_to(l.at[i + 1] - l.at[i])
			r = l.at[i].distance_to(l.at[i - 1]) / maxf(w, 0.0001)
		if r < 60.0:
			if from < 0.0:
				from = l.long * (i - 1) / (l.at.size() - 1)
			tight = minf(tight, r)
		elif from >= 0.0:
			l.bends.append(Vector3(from, l.long * i / (l.at.size() - 1), sqrt(SIDE_PULL * tight)))
			from = -1.0
			tight = INF


## Finds where two ways over a crossing touch. Done by itself before the first step.
func prepare() -> void:
	_ready_to_go = true
	for l in lanes:
		l.clashes.clear()
	for i in lanes.size():
		for j in range(i + 1, lanes.size()):
			var a := lanes[i]
			var b := lanes[j]
			if a.joint and b.joint:
				_clash(a, b)
	for l in lanes:
		_find_bends(l)
		l.asks = l.group != ""
		for n in l.next:
			for c in lanes[n].clashes:
				if not c["same"]:
					l.asks = true


func _clash(a: Lane, b: Lane) -> void:
	var fa := INF
	var ta := -INF
	var fb := INF
	var tb := -INF
	for i in a.at.size():
		for j in b.at.size():
			if a.at[i].distance_squared_to(b.at[j]) < TOO_NEAR * TOO_NEAR:
				fa = minf(fa, i)
				ta = maxf(ta, i)
				fb = minf(fb, j)
				tb = maxf(tb, j)
	if fa == INF:
		return
	var ka := a.long / (a.at.size() - 1)
	var kb := b.long / (b.at.size() - 1)
	var same := a.from[0] == b.from[0]
	# lanes from one start: the stretch where they run together ends at the first place where they are apart
	a.clashes.append({"lane": b, "from": fa * ka, "to": ta * ka, "their_from": fb * kb, "their_to": tb * kb, "same": same})
	b.clashes.append({"lane": a, "from": fb * kb, "to": tb * kb, "their_from": fa * ka, "their_to": ta * ka, "same": same})


# --- cars ------------------------------------------------------------------------------------------------------------

## A kind of car: a .glb made by look/make/car.py with the meshes "near", "away" and "far". wheels: see WHEELS for our own four.
func add_kind(kind: String, file: String = "", share: float = 1.0, paint: int = -1, wheels: Dictionary = {}) -> void:
	var home := (get_script() as Script).resource_path.get_base_dir()
	_kinds[kind] = (load(home + "/car_body.gd") as Script).new(kind, file, wheels)
	_kinds[kind].share = share
	_kinds[kind].paint = paint


## Puts so many cars on the lanes, spread out, each at a place where it hurts nobody.
func fill(count: int, seed_: int = 1) -> void:
	if not _ready_to_go:
		prepare()
	if _kinds.is_empty():
		add_kind("plain")
	_dice.seed = seed_
	var open: Array[Lane] = []
	var total := 0.0
	for l in lanes:
		if not l.joint:
			open.append(l)
			total += l.long
	for i in count:
		var c := _new_car(i)
		cars.append(c)
		var done := c.number >= roundi(count * busy)
		if done:
			c.away = 0.5
			continue
		for t in 60:
			var x := _dice.randf() * total
			var l := open[0]
			for o in open:
				l = o
				if x < o.long:
					break
				x -= o.long
			var s := _dice.randf_range(c.long + 1.0, l.long - 3.0) if l.long > c.long + 5.0 else -1.0
			if s < 0.0:
				continue
			var free := true
			for o in l.on:
				if s - c.long < o.s + 6.0 and s + 6.0 > o.s - o.long:
					free = false
			if free:
				_enter(c, l, s)
				c.v = minf(l.pace * 0.6, sqrt(2.0 * 1.5 * maxf(0.0, l.long - s - 1.0)) * 0.8)
				done = true
				break
		if not done:
			c.away = _dice.randf_range(2.0, 20.0)
	_draw_all(0.0)


## A car that stands at the kerb and never moves. turn: radians, 0 = looks towards -Z. paint: a number of PAINTS, or -1 for any.
func park(kind: String, at: Vector3, turn: float, paint: int = -1) -> void:
	var c := _new_car(parked.size() + 100, kind)
	c.parks = true
	if paint >= 0:
		c.paint = paint
	c.pose = Transform3D(Basis(Vector3.UP, turn), at)
	parked.append(c)


## The number in PAINTS that is nearest to a colour.
static func paint_like(want: Color) -> int:
	var best := 0
	for i in PAINTS.size():
		if _apart(PAINTS[i], want) < _apart(PAINTS[best], want):
			best = i
	return best


static func _apart(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)


func _new_car(number: int, kind: String = "") -> Car:
	var c := Car.new()
	if kind == "":
		var sum := 0.0
		for k: String in _kinds:
			sum += _kinds[k].share
		var x := _dice.randf() * sum
		for k: String in _kinds:
			kind = k
			x -= _kinds[k].share
			if x < 0.0:
				break
	c.kind = kind
	c.number = number
	c.long = _kinds[kind].half_long * 2.0
	c.wide = _kinds[kind].half_wide * 2.0
	c.paint = _kinds[kind].paint if _kinds[kind].paint >= 0 else _dice.randi() % (PAINTS.size() - 1)      # the last one is for cabs
	c.plate = _dice.randi() % 3
	c.wish = _dice.randf_range(0.86, 1.10)
	c.roll = _dice.randf() * TAU
	return c


func _enter(c: Car, l: Lane, s: float) -> void:
	c.lane = l
	c.s = s
	c.passed.clear()
	c.plan.clear()
	c.let_in = null
	c.away = -1.0
	c.a = 0.0
	c.waits = 0.0
	c.soft_due = 0.0
	l.on.append(c)
	_think(c)
	_pose(c, 0.0)


## Chooses the next lanes, two ahead.
func _think(c: Car) -> void:
	while c.plan.size() < 2:
		var l := c.plan[-1] if not c.plan.is_empty() else c.lane
		if l.next.is_empty():
			return
		var sum := 0.0
		for o in l.often:
			sum += o
		var x := _dice.randf() * sum
		var k := 0
		while k < l.next.size() - 1 and x >= l.often[k]:
			x -= l.often[k]
			k += 1
		c.plan.append(lanes[l.next[k]])


## Cars know lanes and lanes know cars; let go of both, or they stay in the memory for ever.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for l in lanes:
			l.on.clear()
			l.clashes.clear()
		for c in cars:
			c.lane = null
			c.let_in = null
			c.plan.clear()
			c.passed.clear()


func _process(dt: float) -> void:
	# short steps, whatever the pictures do; after a long pause it does not try to catch up
	_owed = minf(_owed + dt, 0.25)
	while _owed > 0.0001:
		var part := minf(_owed, 1.0 / 30.0)
		run(part)
		_owed -= part
	_draw_all(dt)


## One moment of all cars, without drawing. Can be called by hand, for tests.
func run(dt: float) -> void:
	if not _ready_to_go:
		prepare()
	clock += dt
	_them = people.call() if people.is_valid() else PackedVector3Array()
	if player != null:
		var now := player.global_position if player.is_inside_tree() else player.position
		if _player_was != Vector3.INF and dt > 0.0:
			_player_goes = _player_goes.lerp((now - _player_was) / dt, 0.3)
		_player_was = now
		_them.append(now)
		_them.append(now + _player_goes.limit_length(4.0) * 0.7)       # where he will be
	_let_in()
	for c in cars:
		if c.away < 0.0:
			_choose_pull(c, dt)
	for c in cars:
		if c.away >= 0.0:
			_come_back(c, dt)
		else:
			_drive(c, dt)


## How hard to pull or brake before something gap metres ahead that moves with speed.
static func _follow(v: float, want: float, gap: float, speed: float, least: float) -> float:
	var free := 1.0 - pow(v / maxf(want, 0.1), 4.0)
	if gap >= 200.0:
		return PULL * maxf(free, -2.0)
	var wish := least + maxf(0.0, v * TIME_GAP * (1.0 if speed > 0.5 else 0.35) + v * (v - speed) / (2.0 * sqrt(PULL * BRAKE)))
	var a := PULL * (maxf(free, -2.0) - pow(wish / maxf(gap, 0.05), 2.0))
	var must := maxf(0.0, v * v - speed * speed) / (2.0 * maxf(gap - least * 0.6, 0.3))
	return maxf(a, -(must * 1.3 + 0.5))                    # never harder than there is need for


func _choose_pull(c: Car, dt: float) -> void:
	var row: Array[Lane] = [c.lane]
	row.append_array(c.plan)
	var want := c.lane.pace * c.wish
	var ahead := -c.s
	for l in row:                                          # slower before a bend, and until the tail is round it
		for b in l.bends:
			var to := ahead + b.x
			if to > 40.0:
				break
			if ahead + b.y + c.long * 0.6 > 0.0:
				want = minf(want, sqrt(b.z * b.z + 2.0 * BRAKE * 0.7 * maxf(0.0, to)))
		ahead += l.long
	var gap := INF
	var speed := 0.0
	var a := _follow(c.v, want, INF, 0.0, GAP)
	var why := ""
	var hold := INF                                        # metres the front may still move
	# cars ahead, on this lane and the next ones
	var base := -c.s
	for k in row.size():
		var l := row[k]
		if base > LOOK:
			break
		for o in l.on:
			if o == c:
				continue
			var front := o.on_lane(l)
			if k == 0 and front <= c.s:
				continue
			var g := base + front - o.long
			if k == 0 and g < -c.long:
				continue
			if g < gap:
				gap = g
				speed = o.v
		if l.joint and k > 0:                              # somebody who took the other way from the same line is still before us
			for q in l.clashes:
				if q["same"]:
					for o: Car in (q["lane"] as Lane).on:
						if o != c:
							var tail := o.on_lane(q["lane"]) - o.long
							if tail < float(q["their_to"]) and base + tail < gap:
								gap = base + tail
								speed = o.v
		base += l.long
	if gap < LOOK:
		a = minf(a, _follow(c.v, want, gap, speed, GAP))
		hold = gap - 0.4
		if gap < GAP + 2.0:
			why = "car"
	# the line
	if c.lane.asks and c.let_in == null:
		var line := c.lane.long - c.s
		if line < LOOK:
			var b := _follow(c.v, want, line, 0.0, LINE)
			if b < a:
				a = b
				why = "crossing" if signals == null or c.lane.group == "" or int(signals.call("state", c.lane.group)) == 2 else "red"
			hold = minf(hold, line - 0.02)
	# people
	if not _them.is_empty():
		var g := _person_ahead(c)
		if g < INF:
			var b := _follow(c.v, want, maxf(g, 0.05), 0.0, PERSON)
			if b < a:
				a = b
				why = "person"
			if g < 0.3:
				a = -HARD if c.v > 0.1 else minf(a, 0.0)
			hold = minf(hold, maxf(0.0, g - 0.2))
	a = clampf(a, -HARD, PULL)
	if c.v < 0.05 and a < 0.05:
		a = 0.0
	# the foot does not jump on the pedal, only in need
	var need := c.v * c.v / (2.0 * maxf(hold, 0.05)) if hold < INF else 0.0
	if need < 3.5:
		a = move_toward(c.a, a, dt * (9.0 if a < c.a else 4.0))
	else:
		a = minf(a, -minf(need, HARD))
	c.a = a
	c.why = why if c.v < 0.3 else ""
	c.set_meta("hold", hold)


## Metres to the first person who stands in the way of this car, or will.
func _person_ahead(c: Car) -> float:
	var far := minf(c.v * c.v / (2.0 * BRAKE) + 7.0, 40.0)
	var best := INF
	var here := c.pose.origin
	var nose := -c.pose.basis.z
	for p in _them:
		var to := p - here
		if absf(to.y) > 2.5:
			continue
		to.y = 0.0
		if to.length_squared() > (far + c.long) * (far + c.long) or to.dot(nose) < -c.long * 0.5 - 0.5:
			continue
		var d := 0.0
		var side := c.wide / 2.0 + BESIDE
		while d < minf(far, best):
			var q := c.along(c.s + d) - p
			q.y = 0.0
			var l := q.length()
			if l < side:
				best = minf(best, maxf(0.0, d - sqrt(maxf(0.0, side * side - l * l)) * 0.5))
				break
			d += maxf(0.5, l - side)
	return best


# --- who may cross ---------------------------------------------------------------------------------------------------

## Who waits longest is asked first. A car gets its whole way over the crossing at once or not at all, and only if there is
## room for it on the other side. So nobody ever stands in the middle waiting for somebody who waits for him.
func _let_in() -> void:
	var asking: Array[Car] = []
	for c in cars:
		if c.away >= 0.0 or not c.lane.asks or c.plan.is_empty():
			continue
		var line := c.lane.long - c.s
		var s := _light(c.lane.group)
		if c.let_in != null:
			if s != 2 and (c.v * c.v / (2.0 * BRAKE) < line - LINE or c.v < 0.5 or line / c.v > _seconds_left(c.lane.group) - 0.2):
				c.let_in = null                            # yellow or red: it can still stop as people like it, or would come too late
			continue
		if line < maxf(8.0, c.v * c.v / (2.0 * BRAKE * 0.7) + 5.0) and _first(c):
			if (s == 2 and _in_time(c)) or (s == 1 and c.v * c.v / (2.0 * BRAKE) >= line - LINE):
				asking.append(c)
	asking.sort_custom(func(a: Car, b: Car) -> bool: return a.waits - a.plan[0].bend * a.plan[0].bend * 0.5 > b.waits - b.plan[0].bend * b.plan[0].bend * 0.5)
	var kept: Array[Lane] = []                             # ways of those who have waited too long: nobody else gets before them now
	for c in asking:
		var way := c.plan[0]
		if way.clashes.any(func(q: Dictionary) -> bool: return kept.has(q["lane"]) and not q["same"]):
			continue
		if not _way_free(c):
			if c.waits > PATIENCE:
				kept.append(way)
		elif _room_behind(c):
			c.let_in = way


## Does the green last until this car is over the crossing? Else it would stand in the way of those who go next.
func _in_time(c: Car) -> bool:
	var way := c.lane.long - c.s + c.plan[0].long + c.long + 5.0
	var top := c.plan[0].pace
	for b in c.plan[0].bends:
		top = minf(top, b.z)
	var pull := maxf(0.0, top - c.v) / (PULL * 0.8)
	var need := pull + maxf(0.0, way - (c.v + top) * 0.5 * pull) / top
	return need < _seconds_left(c.lane.group) + 2.0


func _seconds_left(group: String) -> float:
	return float(signals.call("seconds_left", group)) if signals != null and group != "" and signals.has_method("seconds_left") else INF


func _light(group: String) -> int:
	return 2 if group == "" or signals == null else int(signals.call("state", group))


func _first(c: Car) -> bool:
	for o in c.lane.on:
		if o != c and o.lane == c.lane and o.s > c.s and o.let_in == null:
			return false
	return true


## Is nobody on any way that touches this one's?
func _way_free(c: Car) -> bool:
	var way := c.plan[0]
	for q in way.clashes:
		if q["same"]:
			continue
		var other: Lane = q["lane"]
		for o in other.on:
			if o != c and o.on_lane(other) - o.long < float(q["their_to"]) + 0.3:
				return false
		for o in cars:
			if o != c and o.let_in == other and o.lane != other:
				return false
	return true


## Is there room for the whole car on the other side?
func _room_behind(c: Car) -> bool:
	var way := c.plan[0]
	var out := lanes[way.next[0]]
	var room := INF
	var last: Car
	for o in out.on:
		var tail := o.on_lane(out) - o.long
		if tail < room:
			room = tail
			last = o
	for o in cars:                                         # and those who are on their way there
		if o != c and o.away < 0.0 and o.lane != out and (o.let_in != null and o.let_in.next[0] == out.id or o.lane.joint and o.lane.next[0] == out.id):
			room = minf(room, out.long) - o.long - GAP
			if last == null:
				last = o
	return last == null or room > c.long + GAP + 0.6 or (last.v > 3.0 and room > 0.0 and last.lane == out)


# --- moving ----------------------------------------------------------------------------------------------------------

func _drive(c: Car, dt: float) -> void:
	var before := c.v
	c.v = maxf(0.0, c.v + c.a * dt)
	var go := (before + c.v) * 0.5 * dt
	var hold: float = c.get_meta("hold", INF)
	if go > hold:                                          # never into anything, whatever the sums say
		go = maxf(0.0, hold)
		c.v = minf(c.v, go / maxf(dt, 0.0001))
	c.s += go
	c.waits = c.waits + dt if c.v < 0.2 else 0.0
	c.roll = fposmod(c.roll + go / float(_kinds[c.kind].wheel_high), TAU)
	while c.s > c.lane.long and not c.plan.is_empty():
		c.s -= c.lane.long
		c.passed.push_front(c.lane)
		if c.let_in == c.plan[0]:
			c.let_in = null
		c.lane = c.plan.pop_front()
		c.lane.on.append(c)
		_think(c)
	var tail := c.s - c.long
	for i in c.passed.size():
		if tail > 0.0:                                     # the tail has left all lanes from here on
			for p: Lane in c.passed.slice(i):
				p.on.erase(c)
			c.passed.resize(i)
			break
		tail += c.passed[i].long
	if c.plan.is_empty() and c.s - c.long > c.lane.long:
		c.lane.on.erase(c)
		for p in c.passed:
			p.on.erase(c)
		c.away = _dice.randf_range(0.5, 6.0)
		return
	_pose(c, dt)


func _come_back(c: Car, dt: float) -> void:
	c.away -= dt
	if c.away > 0.0:
		return
	c.away = 0.5
	if c.number >= roundi(cars.size() * busy):
		return
	var open: Array[Lane] = []                             # where the fewest are waiting
	for l in lanes:
		if l.from.is_empty() and not l.joint and (open.is_empty() or l.on.size() <= open[0].on.size()):
			var room := l.long
			for o in l.on:
				room = minf(room, o.on_lane(l) - o.long)
			if room > c.long + ROOM_AT_START:
				if not open.is_empty() and l.on.size() < open[0].on.size():
					open.clear()
				open.append(l)
	if open.is_empty():
		return
	var l := open[_dice.randi() % open.size()]
	_enter(c, l, c.long)
	c.v = l.pace * 0.7


## The front axle runs on the lane, the back one is pulled after it: so a bend is driven as true cars do it.
func _pose(c: Car, dt: float) -> void:
	var k: Object = _kinds[c.kind]
	var base: float = k.front_axle + k.back_axle
	var front := c.along(c.s - (c.long / 2.0 - k.front_axle))
	var back := c.along(c.s - (c.long / 2.0 + k.back_axle)) if dt <= 0.0 else c.pose * Vector3(0, 0, k.back_axle)
	var nose := (front - back).normalized() if front.distance_squared_to(back) > 0.01 else -c.pose.basis.z
	var ahead := (c.along(c.s - (c.long / 2.0 - k.front_axle) + 0.4) - front).normalized()
	var steer := clampf(nose.signed_angle_to(ahead, Vector3.UP), -0.62, 0.62)
	if dt > 0.0:
		c.steer = lerpf(c.steer, steer, 1.0 - exp(-dt * 9.0))
		# springs: the nose dips when braking, the body leans out of a bend
		c.dive_speed += ((-c.a * 0.0105 - c.dive) * 60.0 - c.dive_speed * 9.0) * dt
		c.dive += c.dive_speed * dt
		var bend: float = tan(c.steer) / base
		c.tilt = lerpf(c.tilt, clampf(c.v * c.v * bend * 0.011, -0.05, 0.05), 1.0 - exp(-dt * 5.0))
		if c.a < -0.7 or c.v < 0.25:
			c.brakes = true
		elif c.a > -0.25:
			c.brakes = false
	else:
		c.steer = steer
	c.blinks = 0
	if c.lane.bend != 0:
		c.blinks = c.lane.bend
	elif not c.plan.is_empty() and c.plan[0].bend != 0 and c.lane.long - c.s < 32.0:
		c.blinks = c.plan[0].bend
	c.pose = Transform3D(Basis.looking_at(nose, Vector3.UP), front - nose * k.front_axle)


# --- what others may ask ---------------------------------------------------------------------------------------------

## Is a round thing at this place inside a car, or nearer to it than extra?
func hits(at: Vector3, thick: float) -> bool:
	for list: Array[Car] in [cars, parked]:
		for c in list:
			if c.away >= 0.0:
				continue
			var to := at - c.pose.origin
			if absf(to.x) + absf(to.z) > 8.0:
				continue
			if absf(to.dot(c.pose.basis.x)) < c.wide / 2.0 + thick and absf(to.dot(c.pose.basis.z)) < c.long / 2.0 + thick:
				return true
	return false


## Seconds until a car reaches this place (INF = none comes). For people who cross where there is no light.
func comes_in(at: Vector3, thick: float = 1.2) -> float:
	var best := INF
	for c in cars:
		if c.away >= 0.0 or c.v < 0.3:
			continue
		var d := 0.0
		while d < 60.0:
			var q := c.along(c.s + d) - at
			q.y = 0.0
			var l := q.length()
			if l < c.wide / 2.0 + thick:
				best = minf(best, d / c.v)
				break
			d += maxf(1.0, l - c.wide)
	return best


func here() -> int:
	var n := 0
	for c in cars:
		n += 1 if c.away < 0.0 else 0
	return n


# --- drawing ---------------------------------------------------------------------------------------------------------

func _draw_all(dt: float) -> void:
	if not is_inside_tree() or _kinds.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _ground == null:
		_make_ground()
	var eye := cam.global_position
	var zoom := tan(deg_to_rad(cam.fov) / 2.0) / 0.57735
	var reach: Array = REACH.get(machine, REACH["middle"])
	var planes := cam.get_frustum()
	var many := {}
	var under := 0
	var beam := 0
	var shine := 0
	var blink := fposmod(clock * 1.45, 1.0) < 0.52
	for list: Array[Car] in [cars, parked]:
		for c in list:
			if c.away >= 0.0:
				continue
			var mid := c.pose.origin + Vector3.UP * 0.7
			var seen := true
			var close := true                              # may its shadow reach the picture?
			for p in planes:
				var d := p.distance_to(mid)
				if d > 3.2:
					seen = false
				if d > 11.0:
					close = false
			if not close:
				continue
			var far := eye.distance_to(mid)
			c.soft_due -= dt
			if c.soft_due <= 0.0:
				c.soft_due = 0.2 if not c.parks else 1e9
				var want: Color = soft_light.call(c.pose.origin) if soft_light.is_valid() else ambient
				c.soft = want if dt == 0.0 or c.parks else c.soft.lerp(want, 0.6)
			var lamps := night if not c.parks else 0.0
			var code := (1 if lamps > 0.5 else 0) + (2 if c.brakes and not c.parks else 0) + (4 if c.blinks < 0 and blink else 0) + (8 if c.blinks > 0 and blink else 0)
			var tint := Color(c.soft.r, c.soft.g, c.soft.b, c.paint + 16 * c.plate + 64 * (c.number % 8))
			var data := Color(c.roll, c.steer, code + 16.0 * clampf(roundf(c.tilt * 500.0) + 31.0, 0.0, 62.0), c.dive)
			if seen:
				var d := far * zoom
				var size := 0 if d < reach[0] * (1.08 if c.size == 0 else 0.92) else (1 if d < reach[1] * (1.08 if c.size == 1 else 0.92) else 2)
				c.size = size
				_put(many, c.kind + ["/near", "/away", "/far"][size], c.pose, tint, data)
				if size < 2:
					_put(many, c.kind + ["/near glass", "/away glass"][size], c.pose, tint, data)
				if mirror_layers != 0 and far < mirror_reach:
					_put(many, c.kind + "/mirror", c.pose, tint, data)
				if far < 90.0:
					_ground.multimesh.set_instance_transform(under, c.pose * Transform3D(Basis.from_scale(Vector3(c.wide + 0.32, 1, c.long + 0.35)), Vector3(0, 0.012, 0)))
					_ground.multimesh.set_instance_color(under, Color(0, 0, 0, 0.8 if night > 0.5 else 0.5))
					under += 1
				if lamps > 0.5:
					if far < 70.0:
						_beams.multimesh.set_instance_transform(beam, c.pose * Transform3D(Basis.from_scale(Vector3(5.4, 1, 11.0)), Vector3(0, 0.02, -c.long / 2.0 - 5.3)))
						_beams.multimesh.set_instance_color(beam, Color(1.0, 0.90, 0.70, 0.30))
						beam += 1
					var k: Object = _kinds[c.kind]
					for e: float in [-0.68, 0.68]:
						_glow(shine, c.pose * Vector3(e * k.half_wide, k.lamp_high, -c.long / 2.0 + 0.02), 1.3, Color(1.0, 0.90, 0.72) * 0.8, -c.pose.basis.z)
						_glow(shine + 1, c.pose * Vector3(e * k.half_wide * 1.1, k.tail_high, c.long / 2.0 + 0.02), 1.15 if c.brakes else 0.8, Color(1.0, 0.06, 0.02) * (0.85 if c.brakes else 0.4), c.pose.basis.z)
						shine += 2
			if shadow_reach > 0.0 and far < shadow_reach and night < 0.5:
				_put(many, c.kind + "/shadow", c.pose, tint, data)
	for key: String in _batches:
		if not many.has(key):
			_batches[key].visible = false
	for key: String in many:
		_flush(key, many[key])
	_ground.multimesh.visible_instance_count = under
	_ground.visible = under > 0
	_beams.multimesh.visible_instance_count = beam
	_beams.visible = beam > 0
	_shine.multimesh.visible_instance_count = shine
	_shine.visible = shine > 0
	_move_bodies()


func _put(many: Dictionary, key: String, at: Transform3D, tint: Color, data: Color) -> void:
	if not many.has(key):
		many[key] = PackedFloat32Array()
	var b := at.basis
	var o := at.origin
	many[key].append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z, tint.r, tint.g, tint.b, tint.a, data.r, data.g, data.b, data.a]))


func _flush(key: String, data: PackedFloat32Array) -> void:
	var o: MultiMeshInstance3D = _batches.get(key)
	var n := data.size() / 20
	if o == null:
		var k: Object = _kinds[key.get_slice("/", 0)]
		var what := key.get_slice("/", 1)
		o = MultiMeshInstance3D.new()
		o.multimesh = MultiMesh.new()
		o.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		o.multimesh.use_colors = true
		o.multimesh.use_custom_data = true
		o.multimesh.mesh = k.mesh("far" if what == "mirror" else what)
		o.multimesh.instance_count = 4
		o.material_override = k.paint_for(what)
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if what == "shadow" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.custom_aabb = AABB(Vector3(-500, -20, -500), Vector3(1000, 60, 1000))      # what is not in sight was left out already
		add_child(o)
		_batches[key] = o
	var m := o.material_override as ShaderMaterial
	if m != null and not key.ends_with("glass"):
		m.set_shader_parameter("wet", wet)
	o.layers = 1 if key.ends_with("shadow") else (mirror_layers if key.ends_with("mirror") else layers)
	var room := o.multimesh.instance_count
	if n > room:
		o.multimesh.instance_count = n + 3
		room = n + 3
	data.resize(room * 20)
	o.multimesh.buffer = data
	o.multimesh.visible_instance_count = n
	o.visible = true


func _glow(i: int, at: Vector3, size: float, tint: Color, way: Vector3) -> void:
	_shine.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), at))
	_shine.multimesh.set_instance_color(i, tint * night)
	_shine.multimesh.set_instance_custom_data(i, Color(way.x, way.y, way.z, 0))


func _make_ground() -> void:
	var n := cars.size() + parked.size() + 4
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE
	_ground = _cards(flat, "under.gdshader", n, false)
	_beams = _cards(flat, "beam.gdshader", n, false)
	_shine = _cards(QuadMesh.new(), "shine.gdshader", n * 4, true)


func _cards(m: Mesh, shader: String, n: int, custom: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = custom
	mm.mesh = m
	mm.instance_count = n
	mm.visible_instance_count = 0
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	var p := ShaderMaterial.new()
	p.shader = load((get_script() as Script).resource_path.get_base_dir() + "/" + shader)
	o.material_override = p
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.layers = ground_layers if not custom else layers
	o.custom_aabb = AABB(Vector3(-500, -20, -500), Vector3(1000, 60, 1000))
	add_child(o)
	return o


## True walls for the hero: the cars next to him get one each.
func _move_bodies() -> void:
	if player == null or solid <= 0:
		return
	while _bodies.size() < solid:
		var b := AnimatableBody3D.new()
		b.sync_to_physics = false
		b.set_meta("car", true)
		var s := CollisionShape3D.new()
		s.shape = BoxShape3D.new()
		b.add_child(s)
		add_child(b)
		_bodies.append(b)
	var near: Array = []
	for list: Array[Car] in [cars, parked]:
		for c in list:
			if c.away < 0.0:
				var d := c.pose.origin.distance_squared_to(_player_was if _player_was != Vector3.INF else player.global_position)
				if d < 900.0:
					near.append([d, c])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in _bodies.size():
		var b := _bodies[i]
		if i < near.size():
			var c: Car = near[i][1]
			(b.get_child(0) as CollisionShape3D).shape.size = Vector3(c.wide, 1.5, c.long)
			b.transform = c.pose.translated(Vector3.UP * 0.75)
		else:
			b.position = Vector3(0, -200, 0)
