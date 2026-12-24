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
		await _strikes(side)
		await _leaps(side)
		await _whirls(side)
		scene.world.free()


func _stage(side: int) -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	var lines: Array = range(16).map(func(_i: int) -> String: return ".".repeat(300))
	scene = CmbScene.make(stage, ActMap.make(lines + ["#".repeat(300)], 64), {"feel": false, "camera": false, "list": CmbList.open(home + "/data/hero.json")})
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
		"way": solve.weapon_way, "st": hero.st, "phase": str(hero.state().get("phase", "")), "t": hero.t, "bend": solve.flex.length(), "on": hero.on_floor, "brake": moves.run.brake, "ring": moves.ring}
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
	one.low = low
	one.scarf = _scarf()
	one.out = (skin.body as PntFrogBody).covers().size
	log_.append(one)


static func _heading(b: Basis) -> float:
	return rad_to_deg(atan2(b.z.x, b.z.z))


func _to_shaft(q: Vector3) -> float:
	var d := q - solve.spot[fig.id.weapon]
	return (d - solve.weapon_way * d.dot(solve.weapon_way)).length()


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
		under = minf(under, log_[i].low if log_[i].ring < 0.0 else 0.0)
		over = maxi(over, log_[i].scarf)
	check(worst.is_empty(), "%s: the pencil goes through no part of him: %s %s" % [what, worst, when])
	check(under > -0.006, "%s: and not through the floor: %.3f" % [what, under])
	var big := Vector2.ZERO
	for o in log_:
		big = big.max(o.out)
	check(big.x <= PntFrogBody.WINDOW.x and big.y <= PntFrogBody.WINDOW.y, "%s: nothing of him is cut off: %s" % [what, big])
	check(over == 0, "%s: the scarf never lies over his face: %d" % [what, over])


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
	var lies := full.all(func(o: Dictionary) -> bool: return o.press > 0.99 and o.palm_r < HOLDS)
	check(lies, name + ": the pencil lies on his shoulder and one hand holds it")
	var off := log_.slice(100).filter(func(o: Dictionary) -> bool: return o.brake >= 0)
	check(off.size() >= 25, name + ": he brakes in a move of his own, %d pictures" % off.size())
	check(log_[-1].clip == "idle" and log_[-1].face == "calm", name + ": and smiles again when he stands: " + log_[-1].face)
	_jumps(name)


## The shaft never jumps from one place to another: no more than so many degrees a step outside of a blow.
func _jumps(what: String, most: float = 32.0) -> void:
	var worst := 0.0
	var at := 0
	for i in range(1, log_.size()):
		if log_[i].facing != log_[i - 1].facing:
			continue
		var by := rad_to_deg(acos(clampf((log_[i].way as Vector3).dot(log_[i - 1].way), -1.0, 1.0)))
		if by > worst:
			worst = by
			at = i
	check(worst < most, "%s: the pencil turns by %.0f degrees a step at most (step %d, %s)" % [what, worst, at, log_[at].clip])


func _turns(side: int) -> void:
	var ahead := R if side > 0 else L
	var back := L if side > 0 else R
	await _go(40, 0)
	log_.clear()
	await _go(40, ahead)
	await _go(60, back)
	await _go(40, 0)
	_clean("turn")
	_jumps("turn")
	var up := 0.0
	for i in range(41, 41 + PntFrogRun.TURN):
		up = maxf(up, (log_[i].way as Vector3).y)
	check(up > 0.9, "turn: the pencil goes over his head: %.2f" % up)
	hero.facing = side


func _strikes(side: int) -> void:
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
	var seen: Array = []
	for o in log_:
		if o.blow != "" and not o.blow in seen:
			seen.append(o.blow)
	check(seen == ["reed_1", "reed_2", "reed_3", "ferry"], "strokes: all four come: %s" % [seen])
	var loose := 0.0
	var where := ""
	for o in log_:
		if o.blow == "":
			continue
		for s: String in ["l", "r"]:
			if o["palm_" + s] > loose:
				loose = o["palm_" + s]
				where = "%s %s %s %d" % [s, o.blow, o.phase, o.t]
	check(loose < HOLDS, "strokes: both hands stay on the pencil in every picture: %.3f %s" % [loose, where])
	for name: String in seen:
		_chain(name)
	var air := log_.filter(func(o: Dictionary) -> bool: return o.blow == "ferry" and minf(o.foot_l.y, o.foot_r.y) > 0.12)
	check(air.size() >= 5, "ferry: he leaps, %d pictures with both feet off the ground" % air.size())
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
	if name != "ferry":                       # there he goes down with his whole weight, his hips don't turn first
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
