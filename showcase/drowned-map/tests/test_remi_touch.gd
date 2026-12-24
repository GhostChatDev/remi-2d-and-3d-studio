extends TestKit
## Where Remi and the world touch, they do touch: his palms on an edge, his belly at a wall and nothing of him in it, the point of his pencil at the foe when the full stop freezes and at
## the end of every line he draws, his tongue at the hook and out of his mouth, his pencil over a rising ground.
##   say=1 tells every picture;  only=ledge
## Needs the kits action, combo, paint, feel, world and the scripts of the game. No screen.

const TILE: int = 64
const R := ActInput.RIGHT
const L := ActInput.LEFT
const D := ActInput.DOWN
const A := ActInput.ATTACK
const J := ActInput.JUMP
const PALM: float = 5.0                    # px a palm may be from the edge that it holds; it is 10 px thick
const PAST: float = 6.0                    # px anything of him may be behind the plane of a wall
const LINE: float = 10.0                   # px from the end of a line to the point of the pencil
const STOP: float = 12.0                   # px from the point of the pencil to the foe in the first picture that stands
const ROOT: float = 6.0                    # px from his tongue's root to his mouth

var bits: int = 0
var scene: CmbScene
var hero: RemiHero
var skin: PntFrogSkin
var solve: PntFrogSolve
var moves: PntFrogMoves
var home: String
var words: Dictionary = {}


func run() -> void:
	for a in OS.get_cmdline_user_args():
		words[a.get_slice("=", 0)] = a.get_slice("=", 1)
	home = (get_script() as Script).resource_path.get_base_dir().get_base_dir()
	for one: Array in [["ledge", _ledge], ["wall", _wall], ["stop", _full_stop], ["lines", _lines], ["tongue", _tongue], ["whirligig", _whirligig], ["slope", _slope], ["beetle", _beetle], ["runout", _runs_out]]:
		if not words.has("only") or one[0] in String(words.only).split(","):
			await (one[1] as Callable).call()


func _world(rows: Array) -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	scene = CmbScene.make(stage, ActMap.make(rows, TILE), {"feel": false, "camera": false, "hero": RemiHero.new(), "list": CmbList.open(home + "/data/hero.json")})
	_wears()


func _wears() -> void:
	hero = scene.hero
	hero.control = func() -> int: return bits
	skin = PntSkin.wear(hero, home + "/art/remi") as PntFrogSkin
	solve = skin.body.solve as PntFrogSolve
	moves = skin.moves as PntFrogMoves


func _flat() -> Array:
	return (range(16).map(func(_i: int) -> String: return ".".repeat(120)) as Array) + ["#".repeat(120)]


func _ends() -> void:
	bits = 0
	scene.world.free()


## A place of his body, px of the world.
func _at(v: Vector3) -> Vector2:
	return hero.position + skin.position + PntSolve.seen(v) * Vector2(hero.facing, 1) * skin.tall


func _go(steps: int, b: int = 0, each: Callable = Callable()) -> void:
	for i in steps:
		bits = b
		await physics_frame
		if each.is_valid():
			each.call()


## How far anything of him is past a plane at x, px: joints with the flesh round them, and both ends of the pencil. under: only what is lower than this.
func _past(x: float, under: float = -INF) -> Array:
	var worst := [-INF, ""]
	var k := skin.tall
	for b: String in ["hips", "belly", "chest", "head", "upper_l", "upper_r", "lower_l", "lower_r", "hand_l", "hand_r", "thigh_l", "thigh_r", "shin_l", "shin_r", "foot_l", "foot_r", "toes_l", "toes_r"]:
		var flesh: float = {"hips": 0.07, "belly": 0.08, "chest": 0.07, "head": 0.15}.get(b, 0.0)
		var at := _at(solve.place(b))
		if at.y > under and (at.x - x) * hero.facing + flesh * k > worst[0]:
			worst = [(at.x - x) * hero.facing + flesh * k, b]
	var ends := skin.fig.weapon_ends()
	for e: float in [ends.x, ends.y]:
		var at := _at(solve.held + solve.weapon_way * (e - solve._slides))
		if at.y > under and (at.x - x) * hero.facing > worst[0]:
			worst = [(at.x - x) * hero.facing, "pencil"]
	return worst


func _ledge() -> void:
	var rows := _flat()
	for i in range(6, 17):
		rows[i] = "#".repeat(1) + ".".repeat(39) + "#".repeat(40) + ("#" if i == 16 else ".").repeat(40)
	rows[16] = "#".repeat(120)
	_world(rows)
	var edge := Vector2(40 * TILE, 6 * TILE)
	hero.place(Vector2(edge.x - 200, 16 * TILE))
	await _go(10)
	var far := [0.0, ""]
	var past := [-INF, ""]
	var held := [0]
	var looks := func() -> void:
		if hero.st != "ledge" and not (hero.st == "climb_up" and hero.t < 0.70 * hero.feel.ledge_steps):
			return
		if moves.clip != "climb" or moves._in < 3:            # so long his hands are on their way
			return
		held[0] += 1
		for s: String in ["l", "r"]:
			var palm := _at(solve._palm(s))
			var off := Vector2(maxf(edge.x - palm.x, 0.0), palm.y - edge.y).length()
			if off > far[0]:
				far[0] = off
				far[1] = "%s, picture %d of %s" % [s, moves._in, hero.st]
		var worst := _past(edge.x, edge.y + 4.0)
		if worst[0] > past[0]:
			past[0] = worst[0]
			past[1] = "%s, picture %d of %s" % [worst[1], hero.t, hero.st]
		if words.has("say"):
			print(hero.st, " ", hero.t, " ", worst, " ", far)
	hero.place(Vector2(edge.x - 150, 16 * TILE))
	hero.go("air")
	hero.vel = Vector2(8, -25)
	await _go(18, R | J, looks)
	while hero.st != "ledge" and hero.vel.y < 40.0:
		await _go(1, R, looks)
	await _go(30, 0, looks)
	await _go(40, ActInput.UP, looks)
	check(held[0] > 30, "he hangs on the edge and climbs it: %d pictures" % held[0])
	check(far[0] < PALM, "both his palms lie on the edge until his hips are over it: %.1f px, %s" % far)
	check(past[0] < PAST, "nothing of him or his pencil is in the wall: %.1f px, %s" % past)
	check(hero.on_floor and absf(hero.position.y - edge.y) < 2.0, "and he stands on it")
	_ends()


func _wall() -> void:
	var rows := _flat()
	for i in 16:
		rows[i] = ".".repeat(40) + "#".repeat(10) + ".".repeat(70)
	_world(rows)
	var x := 40.0 * TILE
	hero.place(Vector2(x - 200, 16 * TILE))
	await _go(10)
	var past := [-INF, ""]
	var off := [0.0, ""]
	var lets := [0, 0]
	var looks := func() -> void:
		if hero.st != "wall" or moves._in < 5:
			return
		var worst := _past(x)
		lets[0] += 1
		if worst[0] > past[0]:
			past.assign([worst[0], "%s, picture %d" % [worst[1], moves._in]])
		var free := 0
		for one: Array in [["foot", solve.place("toes_l")], ["foot", solve.place("toes_r")], ["hand", solve._palm("l")], ["hand", solve._palm("r")]]:
			var there := x - _at(one[1]).x
			if there > 14.0:
				free += 1
			if there > 26.0:
				off.assign([there, "%s, picture %d" % [one[0], moves._in]])
		if free > 1:
			off.assign([99.0, "%d of four are off at picture %d" % [free, moves._in]])
		lets[1] += int(free == 1)
		if words.has("say"):
			print(moves._in, " ", worst, " ", off, " free ", free)
	await _go(16, R | J, looks)
	await _go(80, R, looks)
	check(lets[0] > 60, "he clings: %d pictures" % lets[0])
	check(past[0] < PAST, "nothing of him or his pencil is past the wall: %.1f px, %s" % past)
	check(off[0] == 0.0, "three of his four always hold it: %.1f px, %s" % off)
	check(lets[1] > 0, "and now and then one lets go and takes hold again: %d pictures" % lets[1])
	_ends()


func _full_stop() -> void:
	_world(_flat())
	for high: float in [2.0, 1.55, 1.8, 2.3]:
		CmbFoe.all.map(func(f: CmbFoe) -> void: f.queue_free())
		await _go(2)
		var foe := scene.foe("grunt", Vector2(2400, 16 * TILE), {"patience": 999, "health": 999, "stands": true, "damage": 0})
		hero.place(Vector2(2400 - 0.2 * 240, 16 * TILE - high * 240))
		hero.go("air")
		hero.vel = Vector2.ZERO
		await _go(3)
		var got := [INF, ""]
		var looks := func() -> void:
			if hero.connected and got[1] == "":
				var tip := _at(solve.point())
				var box := Rect2(foe.box())
				got.assign([tip.distance_to(tip.clamp(box.position, box.end)), "point %s, foe %s, he %s" % [tip.round(), box, hero.position]])
		await _go(3, D | A, looks)
		await _go(50, 0, looks)
		check(got[0] < STOP, "full stop from %.2f heights: at the first picture that stands the point is at the foe: %.1f px, %s" % [high, got[0], got[1]])
	_ends()


## While a line is drawn it ends at the point of the pencil, and the X are two of them.
func _lines() -> void:
	_world(_flat())
	var rows := {"tip": [[A, 2], [0, 40]], "swing": [[A, 2], [0, -1], [A, 2], [0, 40]], "great swing": [[A, 2], [0, -1], [A, 2], [0, -1], [A, 2], [0, -1], [A, 2], [0, 60]], "X": [[A, 2], [0, -1], [A, 2], [0, -1], [0, 13], [A, 2], [0, 50]],
		"upstroke": [[ActInput.UP | A, 2], [0, 40]], "in the air": [[J, 14], [A, 2], [0, -1], [A, 2], [0, -1], [A, 2], [0, 40]]}
	for name: String in rows:
		hero.place(Vector2(2400, 16 * TILE))
		hero.facing = 1
		await _go(20)
		var far := 0.0
		var at := ""
		var n := 0
		var most := 0
		var drawn := {}
		for one: Array in rows[name]:
			var t := 0
			while t < int(one[1]) or int(one[1]) < 0 and not (hero.st == "attack" and hero.attack.allows("next", hero.t + 1, false)) and t < 60:
				t += 1
				await _go(1, one[0])
				var standing := 0
				for on: PntSmear in [skin.over, skin.under]:
					standing += on.strokes.size()
				if name == "X" and moves.blow == "cross":
					most = maxi(most, standing)
				if moves.smear <= 0.0 or skin._mine.is_empty() or not PntFrogBlow.has(moves.blow) or moves.blow in PntFrogBlow.ERASER + PntFrogSkin.HIS_LOW:
					continue
				var nearest := INF
				for on: PntSmear in skin._mine:
					var by: Vector2 = skin._mine[on].get("off", Vector2.ZERO)
					for quad: PackedVector2Array in skin._mine[on].poly:
						for q in quad:
							nearest = minf(nearest, (q + by).distance_to(PntSolve.seen(solve.point()) * Vector2(hero.facing, 1) * skin.tall))
				if nearest < INF:
					n += 1
					drawn[moves.blow] = true
					if nearest > far:
						far = nearest
						at = "%s step %d" % [moves.blow, hero.t]
		check(n > 2, "%s: its line was looked at in %d pictures" % [name, n])
		check(far <= LINE, "%s: the line ends at the point while it is drawn: %.1f px, %s" % [name, far, at])
		if name == "X":
			check(most >= 2, "the X stands there with both its lines: %d" % most)
	_ends()


func _tongue() -> void:
	_world(_flat())
	RemiTongue.hooks.assign([Vector2(2400 + 330, 16 * TILE - 620)])
	hero.place(Vector2(2400, 16 * TILE))
	await _go(10)
	var off := [0.0, ""]
	var eyes := [0, ""]
	var n := [0]
	var looks := func() -> void:
		if hero.st != "swing":
			return
		n[0] += 1
		var from: Vector2 = hero.tongue.mouth()
		var mouth := _at(solve.carried("head", Vector3(0, 0.690, 0.150)))
		if from.distance_to(mouth) > off[0]:
			off.assign([from.distance_to(mouth), "picture %d" % hero.t])
		var to: Vector2 = hero.tongue.hook
		for one: Array in PntFrogHold.face(solve):
			if String(one[0]).begins_with("eye"):
				var eye: Vector2 = hero.position + skin.position + Vector2(one[1].x * hero.facing, -one[1].y) * skin.tall
				var near := Geometry2D.get_closest_point_to_segment(eye, from, to)
				if words.has("say"):
					print(hero.t, " ", one[0], " %.1f of %.1f" % [near.distance_to(eye), (float(one[2]) * 0.8 + 0.020) * skin.tall], " lean %.0f still %.2f" % [hero.tongue.lean(), hero.tongue.still()])
				if near.distance_to(eye) < (float(one[2]) * 0.8 + 0.020) * skin.tall:
					eyes[0] += 1
					eyes[1] += " %d %s" % [hero.t, one[0]]
	await _go(4, J | R, looks)
	await _go(6, R, looks)
	await _go(3, R | ActInput.AIM, looks)
	await _go(40, R, looks)
	await _go(50, L, looks)
	await _go(40, R, looks)
	check(n[0] > 60, "he swings by his tongue: %d pictures" % n[0])
	check(off[0] < ROOT, "it comes out of his mouth: %.1f px, %s" % off)
	check(eyes[0] == 0, "and lies over no eye: %d %s" % [eyes[0], String(eyes[1]).left(160)])
	RemiTongue.hooks.clear()
	_ends()


## From the gathering to his feet on the ground: the pencil goes round his head, never through it.
func _whirligig() -> void:
	_world(_flat())
	hero.place(Vector2(2400, 16 * TILE))
	await _go(10)
	var bad := [0, "", 0]
	var looks := func() -> void:
		if hero.st in ["gather", "whirligig", "air", "stand"] and bad[2] >= 0:
			bad[2] += 1
			var in_him := PntFrogHold.pokes(solve, 0.012)
			if in_him.has("head"):
				bad[0] += 1
				bad[1] += " %s %d %.3f;" % [hero.st, hero.t, in_him.head]
	await _go(12, J | R)
	await _go(8, R)
	await _go(12, J | R)
	await _go(3, R)
	await _go(110, A | R, looks)
	await _go(80, 0, looks)
	check(bad[0] == 0, "whirligig: the pencil is in his head in no picture of %d: %d%s" % [bad[2], bad[0], String(bad[1]).left(200)])
	_ends()


## On a rising ground no end of his pencil goes into it, whatever he does.
func _slope() -> void:
	var ground := WldGround.new()                 # up by 0.42 px for each px ahead
	ground.level = WldLevel.new()
	ground.level.wide = 100 * TILE
	ground.level.deep = 40 * TILE
	ground.tile = TILE
	ground.cols = 100
	ground.rows = 40
	ground.line.resize(100 * TILE + 1)
	for x in ground.line.size():
		ground.line[x] = 2300 - roundi(x * 0.42)
	var stage := Node2D.new()
	root.add_child(stage)
	scene = CmbScene.make(stage, ground, {"feel": false, "camera": false, "hero": RemiHero.new(), "list": CmbList.open(home + "/data/hero.json")})
	_wears()
	for name: String in ["run and brake", "tip", "swing", "stand"]:
		hero.place(Vector2(2400, ground.line[2400]))
		hero.facing = 1
		await _go(20)
		var deep := [0.0, ""]
		var looks := func() -> void:
			if not hero.on_floor or moves.blow != "" and moves._phase == "active":
				return
			var ends := skin.fig.weapon_ends()
			for e: float in [ends.x, ends.y]:
				var v := solve.held + solve.weapon_way * (e - solve._slides)
				var at := _at(v)
				var under := at.y - (ground.line[int(at.x)] - solve.floor_at(v.z) * skin.tall)
				if under > deep[0]:
					deep.assign([under, "%s %s %d" % ["eraser" if e < 0.0 else "point", moves.blow if moves.blow != "" else moves.clip, moves._in]])
		match name:
			"run and brake":
				await _go(40, R, looks)
				await _go(40, 0, looks)
			"tip":
				await _go(2, A, looks)
				await _go(50, 0, looks)
			"swing":
				await _go(2, A, looks)
				await _go(14, 0, looks)
				await _go(2, A, looks)
				await _go(50, 0, looks)
			_: await _go(60, 0, looks)
		check(deep[0] < 9.0, "%s uphill: no end of the pencil is in the ground: %.1f px, %s" % [name, deep[0], deep[1]])
	_ends()


func _beetle() -> void:
	_world(_flat())
	hero.place(Vector2(2400, 16 * TILE))
	await _go(10)
	hero.throws(Vector2(-4.6, -7.2) * 240.0 / 60.0)
	var n := [0, 0, 0]
	var looks := func() -> void:
		if hero.st == "beetle" and moves._in > 10:
			n[0] += 1
			var belly := (solve.turn[skin.fig.id.belly] * Vector3.BACK).normalized().y
			n[1] += int(belly > 0.45)
			var eyes: float = (solve.place("eye_l").y + solve.place("eye_r").y) * 0.5
			n[2] += int(eyes < solve.place("head").y)
	await _go(110, 0, looks)
	check(n[0] > 25, "he lies on his back: %d pictures" % n[0])
	check(n[1] == n[0], "belly up in all of them: %d" % n[1])
	check(n[2] == n[0], "his eyes upside down: %d" % n[2])
	_ends()


## Out of the run he does not stand like a post when his stroke has landed: his hips go on over his front foot, the foot stays.
func _runs_out() -> void:
	_world(_flat())
	hero.place(Vector2(1200, 16 * TILE))
	await _go(10)
	await _go(24, R)
	await _go(2, R | A)
	var hips: Array[float] = []
	var foot: Array[float] = []
	var looks := func() -> void:
		if moves.homing or moves.blow == "" and not hips.is_empty():
			hips.append(_at(solve.place("hips")).x)
			foot.append(_at(solve.place("toes_l")).x)
		if words.has("say"):
			print(hero.st, " ", moves.blow, " ", moves._phase, " hips ", _at(solve.place("hips")).x, " r ", _at(solve.place("toes_r")).x, " l ", _at(solve.place("toes_l")).x)
	await _go(40, 0, looks)
	check(hips.size() > 12, "his blow is over: %d pictures" % hips.size())
	var most := 0.0
	var slips := 0.0
	for i in 12:
		most = maxf(most, hips[i] - hips[0])
		slips = maxf(slips, absf(foot[i] - foot[0]))
	check(most > 12.0, "after a stroke out of the run his hips go on: %.0f px" % most)
	check(slips < 4.0, "over a foot that stays: %.1f px" % slips)
	_ends()
