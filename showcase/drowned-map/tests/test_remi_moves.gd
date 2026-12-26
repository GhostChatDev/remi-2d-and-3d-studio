extends TestKit
## Remi on a real hero, step by step: how he runs, brakes and turns, what his pencil may never go through, both hands on it in a blow, and the chain in which his body throws it.
## Needs the kits action, combo, paint, feel. Lengths in body heights unless it says px.

const TALL: float = 240.0
const FLOOR: int = 1024
const R := ActInput.RIGHT
const L := ActInput.LEFT
const A := ActInput.ATTACK
const J := ActInput.JUMP
const SPIN := ActInput.SPECIAL
const DEEP: float = 0.012                  # a shaft that touches him is no hole in him: about 3 px
const SLIPS: float = 2.0                   # px a foot that carries may move
const FACE: float = 0.10                   # body heights round the middle of his face
const BRUSH: float = 4.0 / TALL            # so deep pencil or hands may brush his head or chest on the way from one step to the next
const SEEN: float = 0.6                    # part of the pencil's length that is seen, or it is too short, and for 2 pictures at most
const TOES: float = 4.0                    # px his toes may be under the floor
const HAND_MOST: float = 27.0              # px a hand goes in a picture at most while he takes the pencil home, seen from his hips
const HAND_BACK: float = 15.0              # px: more than this forth and at once back again is a jerk
const ARM: float = 0.060                    # body heights an arm (half of it is 0.024) may be in his own body, and for three pictures at most (out of a roll): it goes round him, not through him
const FIST: float = 0.075                  # body heights between the wheeling shaft and the palm that lets it go round
const HOLDS: float = 0.016                 # body heights between a palm and the middle of the shaft

var bits: int = 0
var scene: CmbScene
var hero: CmbHero
var skin: PntFrogSkin
var moves: PntFrogMoves
var solve: PntFrogSolve
var fig: PntFigure
var log_: Array[Dictionary] = []
var home: String


func run() -> void:
	home = (get_script() as Script).resource_path.get_base_dir().get_base_dir()
	for side: int in [1, -1]:
		_stage(side)
		await _runs(side)
		await _turns(side)
		await _alone(side)
		await _strikes(side)
		await _leaps(side)
		await _whirls(side)
		await _rolls(side)
		await _changes(side)
		await _quiet(side)
		await _stays(side)
		await _in_the_air(side)
		await _strolls(side)
		await _motions(side)
		await _rolled(side)
		scene.world.free()


func _stage(side: int) -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	var lines: Array = range(16).map(func(_i: int) -> String: return ".".repeat(300))
	scene = CmbScene.make(stage, ActMap.make(lines + ["#".repeat(300)], 64), {"feel": false, "camera": false, "hero": (load(home + "/scripts/remi_hero.gd") as GDScript).new(), "list": CmbList.open(home + "/data/hero.json")})
	hero = scene.hero
	hero.control = func() -> int: return bits
	hero.place(Vector2(9600, FLOOR))
	hero.facing = side
	skin = PntSkin.wear(hero, home + "/art/remi") as PntFrogSkin
	moves = skin.moves as PntFrogMoves
	solve = skin.body.solve as PntFrogSolve
	fig = skin.fig


## So many steps with these buttons; what is seen in each goes into log_.
func _go(n: int, buttons: int) -> void:
	for i in n:
		bits = buttons
		await physics_frame
		_note()


func _note() -> void:
	var w: int = fig.id.weapon
	var f := float(hero.facing)
	var one := {"clip": moves.clip, "blow": moves.blow, "x": hero.position.x, "face": moves.face, "facing": hero.facing, "pokes": PntFrogHold.pokes(solve, DEEP), "p": moves.now.duplicate(),
		"press": moves.now[PntPose.PRESS], "hips": solve.spot[fig.id.hips].y, "chest": solve.spot[fig.id.chest], "head": solve.spot[fig.id.head], "hip_way": _heading(solve.turn[fig.id.hips]), "chest_way": _heading(solve.turn[fig.id.chest]),
		"way": solve.weapon_way, "spins": solve.spins != Vector3.ZERO, "fist": solve._palm("r").distance_to(solve.held), "st": hero.st, "phase": str(hero.state().get("phase", "")), "t": hero.t, "bend": solve.flex.length(), "on": hero.on_floor, "brake": moves.run.brake, "ring": moves.ring, "hold_r": solve.grip.at.r, "hold_l": solve.grip.at.l, "point": solve.point(), "eye": solve.carried("head", Vector3(0, 0.84, 0)).y}
	for s: String in ["l", "r"]:
		var toes := solve.spot[fig.id["toes_" + s]]
		one["foot_" + s] = Vector2(hero.position.x + toes.x * f * TALL, toes.y)
		one["ahead_" + s] = toes.x
		one["on_" + s] = moves.run.carries(s) and moves.clip == "run"
		one["palm_" + s] = _to_shaft(solve._palm(s))
	var low := INF
	for e: float in [fig.weapon_ends().x, fig.weapon_ends().y]:
		var at := solve.spot[w] + solve.turn[w] * Vector3(0, e * solve.size[w], 0)
		low = minf(low, at.y - PntSolve.floor_at(at.z))
	one.low = low + (FLOOR - hero.position.y) / TALL           # over the real floor, also while he dives
	one.skids = moves.run.skids
	one.now = PntFrogHold.now(solve)
	var ends := fig.weapon_ends()
	var to := PntSolve.seen(solve.point()) - PntSolve.seen(solve.spot[w] + solve.turn[w] * Vector3(0, ends.x * solve.size[w], 0))
	one.long = to.length() / ((ends.y - ends.x) * solve.size[w])
	one.tip = (solve.point().y - PntSolve.floor_at(solve.point().z)) * TALL + FLOOR - hero.position.y
	one.top = PntSolve.seen(solve.point()) * TALL
	for s: String in ["l", "r"]:
		one["arm_" + s] = solve.arm_in(solve.place("upper_" + s), solve.place("lower_" + s), solve.place("hand_" + s))
		one["at_" + s] = (PntSolve.seen(solve._palm(s)) - PntSolve.seen(solve.spot[fig.id.hips])) * TALL
	one.toes = -INF
	for t in 6:
		var b: int = fig.id["toe%d_%s" % [t / 2, "lr"[t % 2]]]
		var ball := solve.spot[fig.id["toes_" + "lr"[t % 2]]]          # the floor under the ball of this foot
		one.toes = maxf(one.toes, (PntSolve.floor_at(ball.z) - (solve.spot[b] + solve.turn[b] * (fig.tip[b] - fig.at[b])).y + fig.tip[b].y) * TALL)
	one.crosses = _over_face()
	one.scarf = _scarf()
	one.out = (skin.body as PntFrogBody).covers().size
	one.cut = not (skin.body as PntFrogBody).room.grow(0.02).encloses((skin.body as PntFrogBody).covers())
	log_.append(one)


static func _heading(b: Basis) -> float:
	return rad_to_deg(atan2(b.z.x, b.z.z))


func _to_shaft(q: Vector3) -> float:
	var d := q - solve.spot[fig.id.weapon]
	return (d - solve.weapon_way * d.dot(solve.weapon_way)).length()


## True: in the picture the pencil lies over the circle of his face, on our side of it.
func _over_face() -> bool:
	var w: int = fig.id.weapon
	var h: Vector3 = solve.spot[fig.id.head] + solve.turn[fig.id.head] * PntFrogCloth.HIS_HEAD
	var a := solve.spot[w] + solve.weapon_way * fig.weapon_ends().x
	var b := solve.spot[w] + solve.weapon_way * fig.weapon_ends().y
	var near := Geometry2D.get_closest_point_to_segment(Vector2(h.x, h.y), Vector2(a.x, a.y), Vector2(b.x, b.y))
	var long := Vector2(b.x - a.x, b.y - a.y).length()
	var z := lerpf(a.z, b.z, near.distance_to(Vector2(a.x, a.y)) / long) if long > 0.01 else a.z
	return near.distance_to(Vector2(h.x, h.y)) < FACE and z > h.z


## How many joints of the scarf lie before his face, as we see it.
func _scarf() -> int:
	var n := 0
	var h: Vector3 = solve.spot[fig.id.head] + solve.turn[fig.id.head] * PntFrogCloth.HIS_HEAD
	var cloth := skin.body.cloth
	for ch in cloth.chains:
		for k in range(2, ch.p.size()):
			var d: Vector3 = Vector3((ch.p[k].x - cloth._feet.x) * hero.facing, ch.p[k].y + cloth._feet.y, ch.p[k].z) - h
			n += int(Vector2(d.x, d.y).length() < 0.15 and d.z > 0.0)
	return n


## Nothing goes through anything, in every step of this move.
func _clean(what: String) -> void:
	var worst := {}
	var when := {}
	var under := 0.0
	var over := 0
	for i in log_.size():
		for bone: String in log_[i].pokes:
			if log_[i].pokes[bone] > worst.get(bone, 0.0):
				worst[bone] = log_[i].pokes[bone]
				when[bone] = "%s %s %s %d" % [log_[i].clip, log_[i].blow, log_[i].phase, log_[i].t]
		under = minf(under, log_[i].low)
		over = maxi(over, log_[i].scarf)
	check(worst.is_empty(), "%s: the pencil goes through no part of him: %s %s" % [what, worst, when])
	check(under > -0.006, "%s: and not through the floor: %.3f" % [what, under])
	var big := Vector2.ZERO
	for o in log_:
		big = big.max(o.out)
	var most := PntFrogBody.WINDOW * PntFrogBody.WIDEST          # so far his window opens; it costs no more memory
	var cuts := log_.filter(func(o: Dictionary) -> bool: return o.cut).size()
	check(cuts == 0 and big.x <= most.x and big.y <= most.y, "%s: nothing of him is cut off: %s, %d pictures" % [what, big, cuts])
	check(over == 0, "%s: the scarf never lies over his face: %d" % [what, over])
	for s: String in ["l", "r"]:
		var in_him := log_.filter(func(o: Dictionary) -> bool: return o["arm_" + s] > ARM and o.on and o.ring < 0.0)       # flying round his pencil he is a stretched line, and his arm begins under his cheek
		check(in_him.size() <= 3, "%s: his %s arm goes round him, not through him: %s" % [what, "far" if s == "l" else "near", in_him.map(func(o: Dictionary) -> String: return "%s %s %d %.2f" % [o.clip, o.blow, o.t, o["arm_" + s]]).slice(0, 5)])
	_between(what)


## Between two steps nothing goes through his head or chest either: not the shaft, not a hand. Looked at in 8 places between. And he does not stand in the floor.
func _between(what: String) -> void:
	var worst := {}
	var toes := 0.0
	var where := ""
	for i in range(1, log_.size()):
		var was: Dictionary = log_[i - 1].now
		if log_[i].facing != log_[i - 1].facing:
			was = PntFrogHold.mirrored(was)
		var got := PntFrogHold.between(was, log_[i].now, BRUSH)
		for word: String in got:
			if got[word][0] > (worst[word][0] if worst.has(word) else 0.0):
				worst[word] = [got[word][0], "%s %s %s %d" % [log_[i].clip, log_[i].blow, log_[i].phase, log_[i].t]]
		if log_[i].on and log_[i].toes > toes:
			toes = log_[i].toes
			where = "%s %s %d" % [log_[i].clip, log_[i].blow, log_[i].t]
	check(worst.is_empty(), "%s: nor from one step to the next: %s" % [what, worst])
	check(toes <= TOES, "%s: his toes are not under the floor: %.1f px %s" % [what, toes, where])


## He never holds it so that it nearly vanishes for longer than a blink.
func _long(what: String) -> void:
	var n := 0
	var most := 0
	var where := ""
	for o in log_:
		n = n + 1 if o.long < SEEN else 0
		if n > most:
			most = n
			where = "%s %s %s %d" % [o.clip, o.blow, o.phase, o.t]
	check(most <= 2, "%s: the pencil is seen: shorter than %.0f percent for %d pictures %s" % [what, SEEN * 100.0, most, where])


func _runs(side: int) -> void:
	log_.clear()
	await _go(40, 0)
	log_.clear()
	await _go(100, R if side > 0 else L)
	await _go(80, 0)
	var name := "run %s" % ("right" if side > 0 else "left")
	_clean(name)
	var full := log_.slice(30, 98)
	check(full.all(func(o: Dictionary) -> bool: return o.clip == "run" and o.face == "keen"), name + ": his bright face while he runs")
	var low := INF
	var high := -INF
	for o in full:
		low = minf(low, o.hips)
		high = maxf(high, o.hips)
	check(high - low >= 0.10 and high - low <= 0.17, name + ": his hips rise and fall by %.3f" % (high - low))
	# flights: pictures in which no foot carries
	var flights: Array[int] = []
	var n := 0
	for o in full:
		if o.on_l or o.on_r:
			if n > 0:
				flights.append(n)
			n = 0
		else:
			n += 1
	flights = flights.slice(1)
	check(not flights.is_empty() and flights.min() >= 6 and flights.max() <= 9, name + ": both feet off the ground for %s pictures" % [flights])
	var slid := 0.0
	var lands := 0.0
	for s: String in ["l", "r"]:
		var from := NAN
		for i in log_.size():
			var o := log_[i]
			if not o["on_" + s]:
				from = NAN
				continue
			if is_nan(from):
				from = o["foot_" + s].x
				if i > 30:
					lands = maxf(lands, absf(o["ahead_" + s]))
			slid = maxf(slid, absf(o["foot_" + s].x - from))
	check(slid <= SLIPS, name + ": a foot that carries moves %.1f px over the ground" % slid)
	check(lands < 0.16, name + ": he comes down on toes under his hips, %.3f before them" % lands)
	var apart := 0
	for i in range(1, full.size()):
		if full[i].on_l and not full[i - 1].on_l:
			for k in 8:
				if i + k < full.size() and full[i + k].on_r and not full[i + k - 1].on_r:
					apart = k
	check(apart >= 2 and apart <= 5, name + ": the second foot comes %d pictures after the first" % apart)
	var carries := full.all(func(o: Dictionary) -> bool: return absf((o.way as Vector3).y) < 0.42 and o.point.y < o.eye and o.palm_r < HOLDS)
	check(carries, name + ": he carries the pencil level and low beside him, and one hand holds it")
	var off := log_.slice(100).filter(func(o: Dictionary) -> bool: return o.brake >= 0)
	check(off.size() >= 25, name + ": he brakes in a move of his own, %d pictures" % off.size())
	check(log_[-1].clip == "idle" and log_[-1].face == "calm", name + ": and smiles again when he stands: " + log_[-1].face)
	_jumps(name)
	_stands(name, 100)
	_faces(name)


## The shaft never jumps from one place to another: no more than so many degrees a step outside of a blow.
func _jumps(what: String, most: float = 32.0) -> void:
	var worst := 0.0
	var at := 0
	for i in range(1, log_.size()):
		var was: Vector3 = log_[i - 1].way
		if log_[i].facing != log_[i - 1].facing:           # as the world sees it
			was.x = -was.x
		var by := rad_to_deg((log_[i].way as Vector3).angle_to(was))
		if by > worst:
			worst = by
			at = i
	check(worst < most, "%s: the pencil turns by %.0f degrees a step at most (step %d, %s %s %d)" % [what, worst, at, log_[at].clip, log_[at].blow, log_[at].t])


func _turns(side: int) -> void:
	var ahead := R if side > 0 else L
	var back := L if side > 0 else R
	await _go(40, 0)
	log_.clear()
	await _go(40, ahead)
	for i in 14:                              # wherever his feet are when he turns
		await _go(30 + i, back)
		await _go(30, ahead)
	_jumps("many turns")
	await _go(100, 0)
	log_.clear()
	await _go(40, ahead)
	await _go(60, back)
	await _go(40, 0)
	_clean("turn")
	_jumps("turn")
	var up := 0.0
	for i in range(41, 41 + PntFrogRun.TURN):
		up = maxf(up, absf((log_[i].way as Vector3).y))
	check(up < 0.5, "turn: the pencil goes round with his hips, level, never up before his face: %.2f" % up)
	hero.facing = side


	check(log_.slice(40, 60).filter(func(o: Dictionary) -> bool: return o.crosses).size() <= 2, "turn: the pencil is not drawn over his face for more than 2 pictures")
	_stands("turn", 100)
	_faces("turn")
	var falls := 0.0
	for i in range(41, 60):
		falls = maxf(falls, log_[i - 1].hips - log_[i].hips)
	check(falls < 0.045, "turn: he sinks by %.3f in a step at most" % falls)


## A foot on the ground stays where it is, from this step on; but not while his heels skid.
func _stands(what: String, from: int) -> void:
	var worst := 0.0
	var where := ""
	for s: String in ["l", "r"]:
		for i in range(maxi(from, 1), log_.size()):
			var a: Vector2 = log_[i - 1]["foot_" + s]
			var b: Vector2 = log_[i]["foot_" + s]
			if not log_[i].on or log_[i].skids or log_[i - 1].skids or maxf(a.y, b.y) > 0.028 or log_[i].clip == "run" or log_[i - 1].clip == "run":
				continue
			if absf(b.x - a.x) > worst:
				worst = absf(b.x - a.x)
				where = "%s %s %s %s %d" % [s, log_[i].clip, log_[i].blow, log_[i].phase, log_[i].t]
	check(worst <= SLIPS, "%s: his feet stay where they stand: %.1f px a step %s" % [what, worst, where])


## No face is gone before it is seen.
func _faces(what: String) -> void:
	var from := 0
	var short := ""
	for i in range(1, log_.size()):
		if log_[i].face != log_[i - 1].face:
			if i - from < 4 and from > 0:
				short += " %s %d" % [log_[i - 1].face, i - from]
			from = i
	check(short == "", "%s: each of his faces stays for 4 pictures at least:%s" % [what, short])


## The four strokes of a leap, in one row and then in the other.
func _in_the_air(side: int) -> void:
	for row: Array in [["wing_gyre", "wing_mill", "wing_ball"], ["wing_1", "wing_2", "wing_3"]]:
		var name := "in the air, %s, %d" % [row[0], side]
		await _go(200, 0)
		hero.facing = side
		var foe: ActBody = scene.foe("dummy", Vector2(hero.position.x + side * 190, FLOOR - 330), {"patience": 999, "health": 9999})      # who hits is held up
		foe.set_physics_process(false)
		skin.moves.air_row = 1 if row[0] == "wing_gyre" else 0
		log_.clear()
		await _go(16, J)
		for k in 4:
			await _go(2, A)
			for i in 40:
				if k == 3 or hero.st == "attack" and hero.attack.allows("next", hero.t + 1, hero.connected):
					break
				await _go(1, 0)
		foe.queue_free()
		await _go(110, 0)
		var seen: Array[String] = []
		for o in log_:
			if o.blow != "" and (seen.is_empty() or seen[-1] != o.blow):
				seen.append(o.blow)
		check(seen == ["round"] + row, "%s: these four, one after the other: %s" % [name, seen])
		_clean(name)
		_between(name)


## He strolls: a foot that stands lies still, one of them always stands, his body springs and his free arm swings.
func _strolls(side: int) -> void:
	var name := "stroll %d" % side
	await _go(120, 0)
	hero.strolls = true
	hero.facing = side
	log_.clear()
	await _go(200, R if side > 0 else L)
	hero.strolls = false
	await _go(60, 0)
	_clean(name)
	_between(name)
	var full := log_.slice(20, 196)
	check(full.all(func(o: Dictionary) -> bool: return o.clip == "walk"), name + ": he walks")
	check(full.all(func(o: Dictionary) -> bool: return o.foot_l.y < 0.03 or o.foot_r.y < 0.045), name + ": one foot always stands")
	var slid := 0.0
	for i in range(1, full.size()):
		slid = maxf(slid, minf(absf(full[i].foot_l.x - full[i - 1].foot_l.x), absf(full[i].foot_r.x - full[i - 1].foot_r.x)))
	check(slid < 4.0, "%s: the foot that stands lies still, %.1f px a picture" % [name, slid])
	var ahead := full.map(func(o: Dictionary) -> float: return o.at_l.x)
	check(ahead.max() - ahead.min() > 60.0, "%s: his free arm swings by %.0f px" % [name, ahead.max() - ahead.min()])
	var hips := full.map(func(o: Dictionary) -> float: return o.hips)
	check(hips.max() - hips.min() >= 0.04 and hips.max() - hips.min() <= 0.10, "%s: he springs by %.3f" % [name, hips.max() - hips.min()])


## The moves that begin with two ways: what is pressed makes the right one, it is drawn, and nothing goes through him.
func _motions(side: int) -> void:
	var f := R if side > 0 else L
	var b := L if side > 0 else R
	for one: Array in [["lunge", [f, f]], ["wheel_over", [ActInput.DOWN, f]], ["fount", [ActInput.DOWN, ActInput.UP]], ["twister", [b, f]], ["wing_dart", [J, f, f]]]:
		var name := "%s, %d" % [one[0], side]
		hero.place(Vector2(9600, FLOOR))      # free ground on both sides
		await _go(160, 0)
		hero.facing = side
		var from := hero.position.x
		log_.clear()
		for way: int in one[1]:
			await _go(14 if way == J else 3, way)
			await _go(2, 0)
		await _go(2, A)
		await _go(100, 0)
		var drawn := log_.filter(func(o: Dictionary) -> bool: return o.blow == one[0])
		check(drawn.size() > 20 and log_.all(func(o: Dictionary) -> bool: return o.blow in ["", one[0]]), "%s: this one and no other, %d pictures" % [name, drawn.size()])
		if one[0] in ["lunge", "wheel_over", "wing_dart"]:
			check((hero.position.x - from) * side > 0.8 * TALL, "%s: it carries him ahead by %.0f px" % [name, (hero.position.x - from) * side])
		_clean(name)
		_between(name)


## Out of the roll: low behind the point, both feet up, the crash. One after the other, and each alone.
func _rolled(side: int) -> void:
	for many: int in [1, 2, 3]:
		var name := "out of the roll, %d, %d" % [many, side]
		hero.place(Vector2(9600, FLOOR))
		await _go(200, 0)
		hero.facing = side
		await _go(3, ActInput.DASH)
		await _go(11, 0)
		log_.clear()                              # the roll itself is looked at in _rolls
		for k in many:
			await _go(2, A)
			for i in 60:
				if k == many - 1 or hero.st == "attack" and hero.attack.allows("next", hero.t + 1, hero.connected):
					break
				await _go(1, 0)
		await _go(110, 0)
		var drawn := {}
		for o in log_:
			drawn[o.blow] = true
		check(["spear", "kip", "vault"].slice(0, many).all(func(b: String) -> bool: return drawn.has(b)), "%s: %s" % [name, drawn.keys()])
		_clean(name)
		_between(name)


## Each stroke with nothing after it: the way of the pencil home is calm.
func _alone(side: int) -> void:
	var up := ActInput.UP | A
	var down := ActInput.DOWN | A
	for one: Array in [["one stroke", [A]], ["two strokes", [A, A]], ["three strokes", [A, A, A]], ["four strokes", [A, A, A, A]], ["upwards", [up]], ["low", [down]], ["in the air", [J, A]], ["twice in the air", [J, A, A]]]:
		await _go(200, 0)
		hero.facing = side
		log_.clear()
		await _go(4, 0)
		for k in (one[1] as Array).size():
			await _go(16 if one[1][k] == J else 2, one[1][k])
			for i in 60:
				if k == one[1].size() - 1 or one[1][k] == J or hero.st == "attack" and hero.attack.allows("next", hero.t + 1, hero.connected):
					break
				await _go(1, 0)
		await _go(110 if one[0] == "four strokes" else 70, 0)     # after the great one he lets it wheel in his hand first
		var after := 0
		for i in log_.size():
			if log_[i].phase in ["startup", "active"] and log_[i].blow != "":
				after = i
		var worst := 0.0
		var at := ""
		for i in range(after + 2, log_.size()):
			var by := rad_to_deg((log_[i].way as Vector3).angle_to(log_[i - 1].way))
			if by > worst:
				worst = by
				at = "%s %s %d" % [log_[i].clip, log_[i].phase, log_[i].t]
		check(worst < 34.0, "%s: then the pencil goes home by %.0f degrees a step at most: %s" % [one[0], worst, at])
		check(log_[-1].palm_r < HOLDS and log_[-1].palm_l < HOLDS and absf(log_[-1].hold_r - PntFrogGrip.HOME.x) < 0.06 and absf(log_[-1].hold_l - PntFrogGrip.HOME.y) < 0.06, "%s: and both hands hold it a third from its ends again: %.2f %.2f" % [one[0], log_[-1].hold_r, log_[-1].hold_l])
		_hands(one[0], after + 2)
		if one[0] == "four strokes":
			_crashes()
		_clean(one[0])
		_long(one[0])
		_stands(one[0], after + 1)
		_faces(one[0])


## His hands take it home on one way: they never jump, and never go forth and back.
func _hands(what: String, from: int) -> void:
	var most := 0.0
	var back := 0.0
	var where := ""
	var again := ""
	for s: String in ["l", "r"]:
		for i in range(maxi(from, 2), log_.size()):
			var b: Vector2 = log_[i]["at_" + s] - log_[i - 1]["at_" + s]
			var a: Vector2 = log_[i - 1]["at_" + s] - log_[i - 2]["at_" + s]
			if b.length() > most:
				most = b.length()
				where = "%s %s %s %d" % [s, log_[i].clip, log_[i].phase, log_[i].t]
			if a.dot(b) < 0.0:
				if minf(a.length(), b.length()) > back:
					back = minf(a.length(), b.length())
					again = "%s %s %s %d" % [s, log_[i].clip, log_[i].phase, log_[i].t]
	check(most <= HAND_MOST, "%s: his hands go home by %.2f px a picture at most: %s" % [what, most, where])
	check(back <= HAND_BACK, "%s: and not forth and back again: %.0f px %s" % [what, back, again])


## The great blow ends on the floor, not over it, and he bounces up from there.
func _crashes() -> void:
	var of := log_.filter(func(o: Dictionary) -> bool: return o.blow in PntFrogBlow.CRASHES and o.phase == "active")
	check(of.size() > 1 and of.slice(0, 2).all(func(o: Dictionary) -> bool: return o.tip < 6.0 and o.tip > -1.0), "the great blow: its point is on the floor when it strikes: %s px" % [of.map(func(o: Dictionary) -> int: return roundi(o.tip))])


## In peace the pencil stands as still as a staff.
func _stays(_side: int) -> void:
	moves.wary = 0
	moves.plays = false                       # he yawns and doodles another time
	await _go(230, 0)
	log_.clear()
	await _go(300, 0)
	var most := 0.0
	var at := ""
	for i in range(1, log_.size()):
		if (log_[i].top as Vector2).distance_to(log_[i - 1].top) > most:
			most = (log_[i].top as Vector2).distance_to(log_[i - 1].top)
			at = "%s %d" % [log_[i].clip, log_[i].t]
	check(most <= 2.0, "standing: the point of his pencil goes by %.1f px a picture at most: %s" % [most, at])
	moves.plays = true


const ROWS_: Array = [["reed_1", "gyre", "mill", "vault"], ["reed_2", "reed_3", "reed_1", "ferry"]]
var _nth: int = 0


## Both rows, one after the other: he does not fight the same way twice.
func _strikes(side: int) -> void:
	moves.row = 1
	for k in 2:
		_nth = k
		await _row(side)


func _row(side: int) -> void:
	await _go(60, 0)
	for i in 2:
		scene.foe("dummy", Vector2(hero.position.x + side * (215 + 115 * i), FLOOR), {"patience": 999})
	hero.facing = side
	log_.clear()
	await _go(20, 0)
	check(moves.hold() == "guard" and log_[-1].palm_l < HOLDS, "strokes: a foe is near, so he takes his guard with both hands")
	for stroke in 4:
		await _go(2, A)
		for i in 60:
			if stroke == 3 or hero.st == "attack" and hero.attack.allows("next", hero.t + 1, hero.connected):
				break
			await _go(1, 0)
	await _go(110, 0)
	_clean("strokes")
	_long("strokes")
	var seen: Array = []
	for o in log_:
		if o.blow != "" and not o.blow in seen:
			seen.append(o.blow)
	check(seen == ROWS_[_nth % 2], "strokes: all four come, and each row is the other one: %s after %s" % [seen, ROWS_[1 - _nth % 2]])
	var great: String = seen[-1]
	var loose := 0.0
	var where := ""
	for o in log_:
		if o.blow == "" or o.spins:               # the great swing runs out in one hand
			continue
		for s: String in ["l", "r"]:
			if o["palm_" + s] > loose:
				loose = o["palm_" + s]
				where = "%s %s %s %d" % [s, o.blow, o.phase, o.t]
	check(loose < HOLDS, "strokes: both hands stay on the pencil in every picture: %.3f %s" % [loose, where])
	var off := 0.0
	for o in log_:
		if o.spins:
			off = maxf(off, o.fist)
	check(off < FIST, "%s: and as it wheels on his fist is on the wood: %.3f" % [great, off])
	for name: String in seen:
		_chain(name)
	var air := log_.filter(func(o: Dictionary) -> bool: return o.blow == great and minf(o.foot_l.y, o.foot_r.y) > 0.12)
	check(air.size() >= 5, "%s: he leaps, %d pictures with both feet off the ground" % [great, air.size()])
	var bends := 0.0
	for o in log_:
		bends = maxf(bends, o.bend)
	check(bends > 2.0, "strokes: the pencil bends when he throws it: %.1f degrees a joint" % bends)
	for f in ActBox.all.duplicate():
		if f.body is CmbFoe and is_instance_valid(f.body):
			f.body.queue_free()
	await _go(200, 0)


## Feet, hips, chest, point: each is quickest in its turn, and he turns through.
func _chain(name: String) -> void:
	var of := log_.filter(func(o: Dictionary) -> bool: return o.blow == name)
	var least := INF
	var most := -INF
	for o in of:
		least = minf(least, o.hip_way)
		most = maxf(most, o.hip_way)
	check(most - least >= 60.0, "%s: his hips turn by %.0f degrees" % [name, most - least])
	# where the pencil begins to come: from there each part is half way through its turn in its own time
	var end := of.size() - 1
	for i in of.size():
		if of[i].phase == "active":
			end = i
			break
	var half := {}
	for word: String in ["hip_way", "chest_way"]:
		var a := 0
		for i in range(1, end):
			if absf(of[end][word] - of[i][word]) > absf(of[end][word] - of[a][word]):
				a = i
		var mid := lerpf(of[a][word], of[end][word], 0.5)
		for i in range(a + 1, end + 1):
			if (of[i][word] - mid) * (of[a][word] - mid) <= 0.0:
				half[word] = i - 1 + inverse_lerp(of[i - 1][word], of[i][word], mid)
				break
	if name == "vault":
		var over := 0.0
		for i in range(1, of.size()):
			over += wrapf(of[i].p[PntPose.TUMBLE] - of[i - 1].p[PntPose.TUMBLE], -180.0, 180.0)
		check(over > 350.0, "vault: he goes head over heels once: %.0f degrees" % over)
	elif name == "gyre":
		var round_ := 0.0
		for i in range(1, of.size()):
			round_ += wrapf(of[i].p[PntPose.ROUND] - of[i - 1].p[PntPose.ROUND], -180.0, 180.0)
		check(round_ < -300.0, "gyre: he goes round once with all of him: %.0f degrees" % round_)
	elif name != "ferry":                       # there he goes down with his whole weight, his hips don't turn first
		check(half.size() == 2 and half.hip_way <= half.chest_way + 0.05, "%s: his hips go before his chest: %s" % [name, half])


func _leaps(side: int) -> void:
	log_.clear()
	await _go(16, J)
	await _go(60, 0)
	_clean("jump")
	check(log_.any(func(o: Dictionary) -> bool: return o.face == "keen"), "jump: his bright face in the air")
	log_.clear()
	await _go(20, R if side > 0 else L)
	await _go(14, J | (R if side > 0 else L))
	await _go(50, R if side > 0 else L)
	await _go(60, 0)
	_clean("leap out of the run")
	_jumps("leap out of the run")


func _whirls(_side: int) -> void:
	await _go(60, 0)
	log_.clear()
	await _go(70, SPIN)
	await _go(60, 0)
	check(log_.any(func(o: Dictionary) -> bool: return o.ring > 360.0), "whirl: he flies all the way round")
	_clean("whirl")
	_jumps("whirl", 37.0)
	_faces("whirl")
	_long("whirl")


## The roll: the pencil turns with him like a bar, a head and more away from his face.
func _rolls(side: int) -> void:
	for ahead: int in [0, R if side > 0 else L]:
		await _go(60, 0)
		log_.clear()
		if ahead != 0:
			await _go(30, ahead)
		await _go(3, ActInput.DASH | (R if side > 0 else L))
		await _go(40, ahead)
		await _go(60, 0)
		var what := "roll out of the run" if ahead != 0 else "roll"
		check(log_.any(func(o: Dictionary) -> bool: return o.clip == "roll"), what + ": he rolls")
		var deep := 0.0
		for o in log_:
			deep = maxf(deep, PntFrogHold.between(o.now, o.now, 0.0, 1, ["head"], ["shaft"]).get("shaft head", [0.0])[0])
		check(deep < 0.010, "%s: the pencil stays out of his face: %.3f" % [what, deep])
		_clean(what)


## From every move into every other one that he can do there.
func _changes(side: int) -> void:
	var on := R if side > 0 else L
	var roll := ActInput.DASH | on
	for one: Array in [["roll, stroke", [[roll, 3], [0, 18], [A, 2]]], ["stroke, roll", [[A, 2], [0, 16], [roll, 3]]], ["stroke, jump", [[A, 2], [0, 16], [J, 14]]], ["stroke, run", [[A, 2], [0, 16], [on, 40]]],
			["run, stroke", [[on, 28], [on | A, 2]]], ["run, upwards", [[on, 28], [ActInput.UP | A, 2]]], ["run, whirl", [[on, 28], [SPIN, 60]]], ["stroke, whirl", [[A, 2], [0, 20], [SPIN, 60]]],
			["dive", [[J, 14], [ActInput.DOWN | A, 2]]], ["one step", [[on, 6]]]]:
		await _go(60, 0)
		hero.facing = side
		log_.clear()
		for part: Array in one[1]:
			await _go(part[1], part[0])
		await _go(70, 0)
		_clean(one[0])


## After a blow, between two foes that touch him, he stands as still as the ground: not a px, on whichever half of a px he came to rest.
func _quiet(side: int) -> void:
	await _go(100, 0)
	for blows: int in [1, 4]:
		var foes: Array[ActBody] = []
		for by: int in [-46, 46]:
			foes.append(scene.foe("dummy", Vector2(hero.position.x + by, FLOOR), {"patience": 999}))
		hero.facing = side
		for k in blows:
			await _go(2, A)
			for i in 60:
				if k == blows - 1 or hero.st == "attack" and hero.attack.allows("next", hero.t + 1, hero.connected):
					break
				await _go(1, 0)
		await _go(70, 0)
		for half: float in [0.5, -0.5, 0.0]:
			hero.rest.x = half
			for f in foes:
				if is_instance_valid(f):
					f.place(Vector2(hero.position.x + 46 * signf(f.position.x - hero.position.x), FLOOR))
			await _go(2, 0)
			var least := INF
			var most := -INF
			for i in 60:
				await _go(1, 0)
				least = minf(least, hero.position.x + skin.position.x)
				most = maxf(most, hero.position.x + skin.position.x)
			check(most - least == 0.0, "after stroke %d he stands still: %.2f px" % [blows, most - least])
		for f in foes:
			if is_instance_valid(f):
				f.queue_free()
		await _go(60, 0)
