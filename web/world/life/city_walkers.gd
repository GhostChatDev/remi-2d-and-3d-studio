class_name CityWalkers
extends CityCrowd
## A crowd that lives in a street: walks on the pavements, waits at red, crosses at green, walks round posts, cars, each other and the hero.
##   var w := CityWalkers.new(); add_child(w)
##   w.add_way([Vector3(8, 0.15, -50), Vector3(8, 0.15, -11)], 2.4)                         # a pavement: the middle of it, and how wide
##   w.add_crossing([Vector3(8, 0.15, -9), Vector3(8, 0, -8), Vector3(8, 0, 3)], 2.0, "walk")   # over the road, at the light "walk" ("" = no light)
##   w.signals = signals; w.cars = traffic; w.watch_out_for = hero; w.add_post(Vector3(7, 0, -20), 0.2)
##   w.fill(30); w.stand(Vector3(11, 0.15, -8), 0.5, "talk")
## Ways whose ends lie within JOIN metres of each other hang together. The people are those of ../people/light (see its README);
## here all who have the same body and size are drawn in one call, and the places of the feet are worked out from the true way: nobody slides.

const JOIN: float = 1.6                ## metres between two ends that belong together
const BODY: float = 0.23               ## metres from the middle of a person to the outside
const AHEAD: float = 1.5               ## metres they look ahead on their way
const SEES: float = 3.2                ## metres at which others are taken notice of
const THINKS: float = 0.13             ## seconds between two looks round
const TURNS: float = 3.4               ## radians a second they can turn while walking
const SPEEDS_UP: float = 2.2           ## metres a second faster in every second
const HURRIES: float = 1.3             ## times as fast when the light for people blinks
const CROSSES: float = 1.6             ## how much rather they go over the road than along it
const QUEUE: int = 4                   ## so many wait at one kerb; whoever comes then walks on
const SIDEWAYS: Array[float] = [0.0, 0.32, -0.32, 0.68, -0.68, 1.15, -1.15, 1.7, -1.7]
const BACKWARDS: Array[float] = [2.3, -2.3, 3.1]
const PATIENCE: float = 1.2            ## seconds of standing before each other, then they squeeze past or step back
const LEVELS: float = 16.0             ## steps of light between dark and 1

var signals: Object                    ## anything with state(group) and seconds_left(group), such as CitySignals
var cars: Object                       ## anything with hits(place, thick) and comes_in(place), such as CityTraffic
var tone := Color(1, 1, 1)             ## the colour of the light from all sides; soft_light says how much of it there is at a place
var shadow_reach: float = 40.0         ## metres from the eye up to which people throw a shadow; 0 = none
var shadow_size: int = 2               ## which body throws it: 1 low, 2 far
var ground_layers: int = 1
var far_layers: int = -1               ## picture layers of those shown in the far size; -1 = as layers
var mirror_layers: int = 0             ## layers that only a mirror sees, so take them out of your camera's cull_mask: there everybody is shown with the far body; 0 = none
var dark: float = 0.38                 ## how dark the ground under the shoes is; 0 = off
var busy: float = 1.0                  ## 1 = everybody; less = some go away as soon as nobody looks (see CityBudget)
var walkers: Array[Walker] = []

var _ways: Array[Way] = []
var _posts: PackedVector3Array = []    ## x, z, thickness
var _batches: Dictionary = {}
var _ground: MultiMeshInstance3D
var _count: int = 0
var _planes: Array[Plane] = []


class Way:
	var at: PackedVector3Array = []
	var far: PackedFloat32Array = []
	var long: float = 0.0
	var wide: float = 2.0
	var crossing: bool = false
	var group: String = ""
	var ends: Array = [[], []]           ## for the start and the end: [way, forward] that go on there
	var posts: PackedVector3Array = []

	func place(s: float) -> Vector3:
		s = clampf(s, 0.0, long)
		var i := 0
		while i < at.size() - 2 and far[i + 1] < s:
			i += 1
		return at[i].lerp(at[i + 1], (s - far[i]) / maxf(far[i + 1] - far[i], 0.001))

	func dir(s: float) -> Vector3:
		s = clampf(s, 0.0, long)
		var i := 0
		while i < at.size() - 2 and far[i + 1] < s:
			i += 1
		var d := at[i + 1] - at[i]
		d.y = 0.0
		return d.normalized()

	## Metres along the way of the point next to p, looked for around s.
	func nearest(p: Vector3, s: float) -> float:
		var best := s
		var least := INF
		for i in at.size() - 1:
			if far[i + 1] < s - 3.0 or far[i] > s + 3.0:
				continue
			var a := at[i]
			var d := at[i + 1] - a
			var t := clampf((p - a).dot(d) / maxf(d.length_squared(), 0.0001), 0.0, 1.0)
			var q := (a + d * t).distance_squared_to(p)
			if q < least:
				least = q
				best = far[i] + d.length() * t
		return best


class Walker:
	var p: Person
	var at := Vector3.ZERO
	var facing: float = 0.0                ## radians, 0 = towards +Z as the bodies do
	var want: float = 0.0
	var speed: float = 0.0
	var pace: float = 1.2                  ## the speed this one likes
	var brisk: float = 1.0                 ## a share of it, for now
	var way: Way
	var forward: bool = true
	var s: float = 0.0
	var side: float = 0.0                  ## metres to the right of the middle
	var next: Array = []
	var phase: float = 0.0
	var stands: float = 0.0
	var waits: float = 0.0                 ## seconds of standing against one's will
	var red: bool = false                  ## waits at the kerb
	var delay: float = 0.0
	var due: float = 0.0
	var light: float = 0.4
	var light_due: float = 0.0
	var aside: float = 0.0                 ## seconds left of a step aside for somebody who wants to get past
	var aside_to := Vector3.ZERO
	var fixed: bool = false                ## one who stays where he is
	var hidden: bool = false
	var number: int = 0


# --- the streets of the people ---------------------------------------------------------------------------------------

func add_way(points: Variant, width: float = 2.0) -> void:
	_add(points, width, false, "")


## The first and the last point are the kerbs where one waits.
func add_crossing(points: Variant, width: float = 2.0, light: String = "") -> void:
	_add(points, width, true, light)


func _add(points: Variant, width: float, crossing: bool, light: String) -> void:
	var w := Way.new()
	w.at = (points as Curve3D).get_baked_points() if points is Curve3D else PackedVector3Array(points)
	for i in w.at.size():
		w.far.append(w.long)
		if i < w.at.size() - 1:
			w.long += w.at[i].distance_to(w.at[i + 1])
	w.wide = width
	w.crossing = crossing
	w.group = light
	for o in _ways:
		for a in 2:
			for b in 2:
				if _flat(w.at[0 if a == 0 else -1] - o.at[0 if b == 0 else -1]).length() < JOIN:
					w.ends[a].append([o, b == 0])
					o.ends[b].append([w, a == 0])
	_ways.append(w)


## Something round one cannot walk through: a lamp post, a tree, a bin.
func add_post(at: Vector3, thick: float) -> void:
	_posts.append(Vector3(at.x, at.z, thick))


func fill(count: int, seed_: int = 1) -> void:
	_dice.seed = seed_
	var open: Array[Way] = []
	var total := 0.0
	for w in _ways:
		w.posts.clear()
		for q in _posts:
			var s := 0.0
			while s <= w.long:
				if Vector2(q.x, q.y).distance_to(Vector2(w.place(s).x, w.place(s).z)) < w.wide / 2.0 + q.z + 0.6:
					w.posts.append(q)
					break
				s += 0.5
		if not w.crossing:
			open.append(w)
			total += w.long
	var who := _who()
	if who.is_empty() or open.is_empty():
		push_error("The walkers have no light people or no ways")
		return
	for i in count:
		var k := Walker.new()
		var x := fposmod((i + _dice.randf() * 0.6) * total / count, total)
		for w in open:
			k.way = w
			if x < w.long:
				break
			x -= w.long
		k.s = x
		k.p = _new(who, people.slice(-6))
		k.number = i
		k.forward = _dice.randf() < 0.5
		k.pace = k.p.pace
		k.side = _pick_side(k.way)
		_settle(k)
		k.speed = k.pace
		k.phase = _dice.randf()
		walkers.append(k)
	for k in walkers:
		k.hidden = not k.fixed and k.number >= _stay()


## So many of those who walk are there; the ones who stand always are.
func _stay() -> int:
	return maxi(0, roundi(walkers.size() * busy) - walkers.filter(func(k: Walker) -> bool: return k.fixed).size())


## One who stays: "idle", "talk" or "listen". turn: radians, 0 = looks towards -Z.
func stand(at: Vector3, turn: float, what: String = "idle") -> void:
	var k := Walker.new()
	k.p = _new(_who(), people.slice(-4))
	k.p.code = maxi(STAND.find(what), 0) + k.p.code / 4 * 4
	k.fixed = true
	k.stands = 1.0
	k.at = at
	k.facing = turn + PI
	k.phase = _dice.randf()
	k.number = 0
	walkers.append(k)


func _pick_side(w: Way) -> float:
	return _dice.randf_range(0.05 if w.crossing else -0.12, 0.45) * maxf(0.2, w.wide - BODY * 2.0)      # to the right, as most people do


func _settle(k: Walker) -> void:
	var f := k.way.dir(k.s) * (1.0 if k.forward else -1.0)
	for t in 24:                                             # not in a post and not in somebody
		k.at = k.way.place(k.s) + f.cross(Vector3.UP) * k.side
		if _room(k.at, k) > 0.05:
			break
		k.s = _dice.randf() * k.way.long
		k.side = _pick_side(k.way)
	f = k.way.dir(k.s) * (1.0 if k.forward else -1.0)
	k.facing = atan2(f.x, f.z)
	k.want = k.facing
	k.speed = 0.0
	k.next = []
	k.red = false


## Metres of air round a place; below 0 somebody or something is there.
func _room(at: Vector3, but: Walker) -> float:
	var r := 99.0
	if but.way != null:
		for q in but.way.posts:
			r = minf(r, Vector2(at.x - q.x, at.z - q.y).length() - q.z - BODY)
	for o in walkers:
		if o != but and not o.hidden:
			r = minf(r, _flat(at - o.at).length() - BODY * 2.0)
	return r


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


## Where everybody is who walks on the road now. CityTraffic.people wants this.
func on_road() -> PackedVector3Array:
	var out := PackedVector3Array()
	for k in walkers:
		if not k.fixed and not k.hidden and k.way.crossing and not k.red:
			out.append(k.at)
	return out


## Everybody within so many metres. CityWalk asks this, so that the hero walks through nobody.
func nearby(at: Vector3, far: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k in walkers:
		if not k.hidden and absf(k.at.x - at.x) < far and absf(k.at.z - at.z) < far:
			out.append(k.at)
	return out


# --- one moment ------------------------------------------------------------------------------------------------------

func step(dt: float, cam: Camera3D) -> void:
	run(minf(dt, 0.1))
	_draw_all(dt, cam)


## Without drawing. Can be called by hand, for tests.
func run(dt: float) -> void:
	_clock += dt
	var hero := Vector3(INF, 0, 0)
	if watch_out_for != null:
		hero = watch_out_for.global_position if watch_out_for.is_inside_tree() else watch_out_for.position
	for k in walkers:
		if not k.fixed and not k.hidden:
			_walk(k, dt, hero)


func _walk(k: Walker, dt: float, hero: Vector3) -> void:
	k.s = k.way.nearest(k.at, k.s)
	var left := k.way.long - k.s if k.forward else k.s
	if k.next.is_empty() and left < 6.0:
		k.next = _choose(k)
	if left < 0.35 and not k.red:
		_next_way(k)
		left = k.way.long - k.s if k.forward else k.s
	if k.red:
		if k.delay > 0.0:
			k.delay -= dt if _may_cross(k) else 0.0
		elif _may_cross(k):
			k.red = false
			k.waits = 0.0
	elif k.way.crossing and k.way.group != "" and not _may_cross(k) and _at_kerb(k):
		k.red = true                                         # still at the kerb, and it is too late now
		k.delay = _dice.randf_range(0.0, 1.0)
	k.due -= dt
	if k.due <= 0.0:
		k.due = THINKS * _dice.randf_range(0.8, 1.2)
		if k.aside <= 0.0:
			_look_round(k, hero, left)
	var turn := wrapf(k.want - k.facing, -PI, PI)
	k.facing = wrapf(k.facing + clampf(turn, -TURNS * dt, TURNS * dt), -PI, PI)
	var goal := 0.0 if k.red else k.pace * k.brisk * clampf(1.25 - absf(turn) * 0.7, 0.15, 1.0)
	if k.way.crossing and not k.red and goal > 0.0 and k.way.group != "" and signals != null and int(signals.call("state", k.way.group)) != 2:
		goal *= HURRIES                                      # the light blinks: a little faster now
	if k.aside > 0.0:
		k.aside -= dt
		var to := _flat(k.aside_to - k.at)
		if to.length() < 0.08:
			k.aside = 0.0
		else:
			k.want = atan2(to.x, to.z)
			goal = 0.6 if absf(wrapf(k.want - k.facing, -PI, PI)) < 0.5 else 0.0
	k.speed = move_toward(k.speed, goal, dt * (SPEEDS_UP if goal > k.speed else SPEEDS_UP * 2.0))
	var go := Vector3(sin(k.facing), 0, cos(k.facing)) * k.speed * dt
	if k.speed > 0.0 and not _open(k, k.at + go, hero):
		k.speed = 0.0
		go = Vector3.ZERO
		k.due = minf(k.due, 0.05)
	k.at += go
	k.at.y = lerpf(k.at.y, k.way.place(k.s).y, 1.0 - exp(-dt * 12.0))
	if k.speed < 0.15 and not k.red:
		k.waits += dt
	elif k.speed > 0.4:
		k.waits = 0.0
	if k.waits > 7.0 and not k.way.crossing:                 # no way through here: turn back
		k.waits = 0.0
		k.forward = not k.forward
		k.next = []
		k.side = _pick_side(k.way)
	var want_stand := 1.0 if k.speed < 0.12 and k.aside <= 0.0 and (k.red or k.waits > 0.25) else 0.0
	k.stands = move_toward(k.stands, want_stand, dt * 3.5)
	k.phase = fposmod(k.phase + k.speed * dt / k.p.stride, 1.0)


## May this body stand here, or at least does the step lead out of a tight place?
func _open(k: Walker, to: Vector3, hero: Vector3) -> bool:
	for q in k.way.posts:
		var d := Vector2(to.x - q.x, to.z - q.y).length()
		if d < q.z + BODY and d < Vector2(k.at.x - q.x, k.at.z - q.y).length():
			return false
	for o in walkers:
		if o == k or o.hidden or absf(o.at.x - to.x) > 0.5 or absf(o.at.z - to.z) > 0.5:
			continue
		var d := _flat(to - o.at).length()
		if d < BODY * 2.0 and d < _flat(k.at - o.at).length():
			if o.red or (o.waits > 1.0 and o.number > k.number):
				_step_aside(o, k)
			return false
	var h := _flat(to - hero).length()
	if h < BODY + 0.32 and h < _flat(k.at - hero).length():
		return false
	if k.way.crossing and cars != null and cars.call("hits", to, BODY + 0.1) and not cars.call("hits", k.at, BODY + 0.1):
		return false
	return true


## o waits in the way of k: a step to the side with the most air, but never down into the road.
func _step_aside(o: Walker, k: Walker) -> void:
	if o.aside > 0.0 or k.red or o.fixed:
		return
	var across := Vector3(cos(k.facing), 0, -sin(k.facing))
	var best := 0.12
	for d: Vector3 in [across * 0.6, across * -0.6, across * 0.45 + Vector3(sin(k.facing), 0, cos(k.facing)) * 0.45, across * -0.45 + Vector3(sin(k.facing), 0, cos(k.facing)) * 0.45]:
		var room := _room(o.at + d, o)
		if room > best and _pavement(o, o.at + d):
			best = room
			o.aside_to = o.at + d
			o.aside = 1.8


func _pavement(o: Walker, at: Vector3) -> bool:
	if not o.way.crossing:
		return _off_way(o, at) < 0.0
	for e: Array in o.way.ends[0 if o.s < o.way.long / 2.0 else 1]:
		var w: Way = e[0]
		if not w.crossing and _flat(at - w.place(w.nearest(at, 0.0 if e[1] else w.long))).length() < w.wide / 2.0:
			return true
	return false


## Which way to walk now: straight at the goal, or a little to the side of whoever comes.
func _look_round(k: Walker, hero: Vector3, left: float) -> void:
	var sign_ := 1.0 if k.forward else -1.0
	var f := k.way.dir(k.s + sign_ * AHEAD * 0.7) * sign_
	var goal: Vector3
	if left > AHEAD or k.next.is_empty():
		goal = k.way.place(k.s + sign_ * AHEAD) + f.cross(Vector3.UP) * k.side
	else:                                                    # round the corner into the next way
		var w: Way = k.next[0]
		var on := AHEAD - left
		var way := w.dir(on if k.next[1] else w.long - on) * (1.0 if k.next[1] else -1.0)
		goal = w.place(on if k.next[1] else w.long - on) + way.cross(Vector3.UP) * clampf(k.side, -w.wide / 2.0 + BODY, w.wide / 2.0 - BODY)
	var to := _flat(goal - k.at)
	if k.red:
		to = f
	var straight := atan2(to.x, to.z)
	if k.red:
		k.want = straight
		return
	var near: Array[Vector4] = []                            # x, z, thickness, and how much it moves (unused for posts)
	var moves: Array[Vector2] = []
	for o in walkers:
		if o != k and not o.hidden and absf(o.at.x - k.at.x) < SEES and absf(o.at.z - k.at.z) < SEES:
			near.append(Vector4(o.at.x, o.at.z, BODY * 2.0 + 0.06, 0))
			moves.append(Vector2(sin(o.facing), cos(o.facing)) * o.speed)
	if absf(hero.x - k.at.x) < SEES and absf(hero.z - k.at.z) < SEES:
		near.append(Vector4(hero.x, hero.z, BODY + 0.42, 0))
		moves.append(Vector2.ZERO)
	for q in k.way.posts:
		if absf(q.x - k.at.x) < SEES and absf(q.y - k.at.z) < SEES:
			near.append(Vector4(q.x, q.y, q.z + BODY + 0.06, 0))
			moves.append(Vector2.ZERO)
	var best := -INF
	var free := 9.0
	var ways := SIDEWAYS
	var strict := 5.0
	if k.waits > PATIENCE + (k.number % 7) * 0.4:            # not all at the same moment, or they would step the same way again and again
		ways = SIDEWAYS + BACKWARDS
		strict = 1.0
	for a: float in ways:
		var w := straight + a
		var d := Vector2(sin(w), cos(w)) * k.pace
		var hit := 9.0                                       # seconds until something is touched
		for i in near.size():
			hit = minf(hit, _meet(Vector2(near[i].x - k.at.x, near[i].y - k.at.z), moves[i] - d, near[i].z))
		var there := k.at + Vector3(d.x, 0, d.y) * 0.8
		var off := _off_way(k, there)
		if k.way.crossing and cars != null and cars.call("hits", k.at + Vector3(d.x, 0, d.y) * 0.5, BODY + 0.25):
			hit = minf(hit, 0.4)
		var good := minf(hit, 2.6) * 1.0 - absf(a) * 0.62 - maxf(0.0, off) * strict - absf(wrapf(w - k.facing, -PI, PI)) * 0.12
		if good > best:
			best = good
			k.want = w
			free = hit
	if free < 0.6 and k.waits > 0.3:                         # ask those who stand in the way for a little room
		for o in walkers:
			if o != k and not o.hidden and (o.red or o.waits > 1.0) and _flat(o.at - k.at).length() < 0.95 and absf(wrapf(atan2(o.at.x - k.at.x, o.at.z - k.at.z) - straight, -PI, PI)) < 1.0:
				_step_aside(o, k)
	k.brisk = clampf((free - 0.25) / 0.9, 0.0, 1.0)


## Metres outside the pavement.
func _off_way(k: Walker, at: Vector3) -> float:
	var s := k.way.nearest(at, k.s)
	var out := _flat(at - k.way.place(s)).length() - k.way.wide / 2.0 + BODY
	if out > 0.0 and not k.next.is_empty():
		var w: Way = k.next[0]
		out = minf(out, _flat(at - w.place(w.nearest(at, 0.0 if k.next[1] else w.long))).length() - w.wide / 2.0 + BODY)
	return out


## Seconds until two round things touch. to: from me to the other, v: how it moves seen from me.
static func _meet(to: Vector2, v: Vector2, thick: float) -> float:
	var c := to.length_squared() - thick * thick
	var b := to.dot(v)
	if c <= 0.0:
		return 0.0 if b < 0.0 else 9.0
	var a := v.length_squared()
	var d := b * b - a * c
	if b >= 0.0 or d < 0.0 or a < 0.0001:
		return 9.0
	return (-b - sqrt(d)) / a


func _choose(k: Walker) -> Array:
	var open: Array = k.way.ends[1 if k.forward else 0]
	var sum := 0.0
	var much := PackedFloat32Array()
	for o: Array in open:
		var m := 1.0
		if (o[0] as Way).crossing:                           # not where a crowd is waiting already
			m = CROSSES if walkers.reduce(func(n: int, w: Walker) -> int: return n + int(w.red and w.way == o[0] and w.forward == o[1]), 0) < QUEUE else 0.02
		much.append(m)
		sum += m
	var x := _dice.randf() * sum
	for i in open.size():
		x -= much[i]
		if x <= 0.0:
			return open[i]
	return []


func _next_way(k: Walker) -> void:
	if k.next.is_empty():                                    # the end of the world: back again
		k.forward = not k.forward
		k.side = _pick_side(k.way)
		return
	k.way = k.next[0]
	k.forward = k.next[1]
	k.next = []
	k.s = 0.0 if k.forward else k.way.long
	k.side = _pick_side(k.way)
	if k.way.crossing:
		k.red = not _may_cross(k)
		k.delay = _dice.randf_range(0.0, 1.3)


## Just started, and not down on the road yet.
func _at_kerb(k: Walker) -> bool:
	var gone := k.s if k.forward else k.way.long - k.s
	return gone < 0.8 or (gone < 4.0 and k.at.y > k.way.place(k.way.long / 2.0).y + 0.08)


## Is it green, long enough for the whole way? Without a light: is no car near enough to matter?
func _may_cross(k: Walker) -> bool:
	var need := k.way.long / (k.pace * 0.92) + 0.5
	if k.way.group != "" and signals != null:
		if int(signals.call("state", k.way.group)) != 2 or float(signals.call("seconds_left", k.way.group)) < need:
			return false
		return true
	if cars == null:
		return true
	var s := 0.0
	while s <= k.way.long:
		if float(cars.call("comes_in", k.way.place(s))) < s / k.pace + 2.5:
			return false
		s += 1.5
	return true


## Knows of no one any more: ways hold each other, and would stay in the memory for ever.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for w in _ways:
			w.ends.clear()
		for k in walkers:
			k.next = []
			k.way = null


# --- drawing ---------------------------------------------------------------------------------------------------------

func _draw_all(dt: float, cam: Camera3D) -> void:
	if cam == null or walkers.is_empty():
		return
	var eye := cam.global_position
	var zoom := tan(deg_to_rad(cam.fov) / 2.0) / 0.57735
	var reach: Dictionary = CityLight.REACH[machine if machine != "" else CityLight.machine]
	var ends: Array[float] = [reach["middle"], reach["low"], reach["far"]]
	_planes = cam.get_frustum()
	if _ground == null:
		_ground = _make_ground()
	var many := {}
	var under := 0
	var stay := _stay()
	for k in walkers:
		var mid := k.at + Vector3.UP * 0.9
		var seen := true
		var close := true
		for p in _planes:
			var d := p.distance_to(mid)
			seen = seen and d < 1.1
			close = close and d < 6.0
		if not seen and not k.fixed and (k.number >= stay) != k.hidden:      # comes and goes only when nobody looks
			k.hidden = not k.hidden
			if not k.hidden:
				_settle(k)
		if k.hidden or not close:
			continue
		var away := eye.distance_to(k.at)
		k.p.size = CityLight.pick(k.p.size, away * zoom, ends)
		k.light_due -= dt
		if k.light_due <= 0.0:
			k.light_due = 0.25 if not k.fixed else 1e9
			if soft_light.is_valid():
				var c: Color = soft_light.call(k.at)
				var lum := (c.r + c.g + c.b) / 3.0 / maxf(0.01, (tone.r + tone.g + tone.b) / 3.0)
				k.light = lum if dt == 0.0 or k.light_due > 1.0 else lerpf(k.light, lum, 0.6)
		var turn := Transform3D(Basis(Vector3.UP, k.facing).scaled(Vector3.ONE * k.p.tall), k.at)
		var dye := k.p.node.multimesh.get_instance_color(0) if not k.p.has_meta("dye") else k.p.get_meta("dye") as Color
		var data := Color(k.phase, 0.0, k.stands, k.p.code % 64 + 64.0 * clampf(roundf(k.light * LEVELS), 0.0, 31.0))
		if seen and k.p.size < 3:
			_put(many, "%s/%d" % [k.p.id, k.p.size], turn, dye, data)
			if mirror_layers != 0 and away < 30.0:
				_put(many, "%s/mirror" % k.p.id, turn, dye, data)
			if dark > 0.0 and away < 45.0:
				_ground.multimesh.set_instance_transform(under, Transform3D(Basis(Vector3.UP, k.facing).scaled(Vector3(0.72, 1, 0.9)), k.at + Vector3.UP * 0.014))
				_ground.multimesh.set_instance_color(under, Color(0, 0, 0, dark))
				under += 1
		if shadow_reach > 0.0 and away < shadow_reach and shadows:
			_put(many, "%s/shadow" % k.p.id, turn, dye, data)
	for key: String in _batches:
		if not many.has(key):
			_batches[key].visible = false
	for key: String in many:
		_flush(key, many[key])
	_ground.multimesh.visible_instance_count = under
	_ground.visible = under > 0


func _new(who: PackedStringArray, before: Array) -> Person:
	var p := super._new(who, before)
	p.set_meta("dye", p.node.multimesh.get_instance_color(0))
	return p


func _put(many: Dictionary, key: String, at: Transform3D, tint: Color, data: Color) -> void:
	if not many.has(key):
		many[key] = PackedFloat32Array()
	var b := at.basis
	var o := at.origin
	many[key].append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z, tint.r, tint.g, tint.b, tint.a, data.r, data.g, data.b, data.a]))


func _flush(key: String, data: PackedFloat32Array) -> void:
	var o: MultiMeshInstance3D = _batches.get(key)
	var id := key.get_slice("/", 0)
	var shade := key.ends_with("shadow")
	var mirror := key.ends_with("mirror")
	var size := shadow_size if shade else (2 if mirror else int(key.get_slice("/", 1)))
	if o == null:
		o = MultiMeshInstance3D.new()
		o.multimesh = MultiMesh.new()
		o.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		o.multimesh.use_colors = true
		o.multimesh.use_custom_data = true
		o.multimesh.instance_count = 4
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.custom_aabb = AABB(Vector3(-500, -20, -500), Vector3(1000, 60, 1000))      # what is not in sight was left out already
		add_child(o)
		_batches[key] = o
	var body := _mesh(id, CityLight.SIZES[size], CityLight.parts(id))
	if o.multimesh.mesh != body:
		o.multimesh.mesh = body
		o.material_override = _many_paint(body.surface_get_material(0))
	var m := o.material_override as ShaderMaterial
	m.set_shader_parameter("clock", fposmod(_clock, 3600.0))
	m.set_shader_parameter("soft_tone", Vector3(tone.r, tone.g, tone.b))
	o.layers = 1 if shade else mirror_layers if mirror else (far_layers if size == 2 and far_layers >= 0 else layers)
	var n := data.size() / 20
	var room := o.multimesh.instance_count
	if n > room:
		room = n + 3
		o.multimesh.instance_count = room
	data.resize(room * 20)
	o.multimesh.buffer = data
	o.multimesh.visible_instance_count = n
	o.visible = true


## The shader of the crowd, changed in one thing: everybody in a call has a light of his own, packed into the fourth number.
static func _many_paint(old: ShaderMaterial) -> ShaderMaterial:
	if not CityLight._kept.has("walkers shader"):
		var s := Shader.new()
		s.code = many_code()
		CityLight._kept["walkers shader"] = s
	var m := old.duplicate() as ShaderMaterial
	m.shader = CityLight._kept["walkers shader"]
	return m


static func many_code() -> String:
	var home := (CityLight as Script).resource_path.get_base_dir()
	var look := (load(home + "/light_look.gdshaderinc") as ShaderInclude).code
	var line := look.find("instance uniform vec4 soft_light")
	look = look.erase(line, look.find("\n", line) - line).insert(line, "varying flat vec4 soft_light;\nuniform vec3 soft_tone = vec3(1.0);")
	var code := (load(home + "/crowd.gdshader") as Shader).code
	code = code.replace("#include \"light_look.gdshaderinc\"", look)
	return code.replace("int code = int(INSTANCE_CUSTOM.w + 0.5);", "int both = int(INSTANCE_CUSTOM.w + 0.5);\n\tint code = both % 64;\n\tsoft_light = vec4(soft_tone * float(both / 64) / 16.0, 1.0);")


func _make_ground() -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE
	mm.mesh = flat
	mm.instance_count = walkers.size() + 8
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	var p := ShaderMaterial.new()
	p.shader = load((get_script() as Script).resource_path.get_base_dir() + "/under.gdshader")
	o.material_override = p
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.layers = ground_layers
	o.custom_aabb = AABB(Vector3(-500, -20, -500), Vector3(1000, 60, 1000))
	add_child(o)
	return o
