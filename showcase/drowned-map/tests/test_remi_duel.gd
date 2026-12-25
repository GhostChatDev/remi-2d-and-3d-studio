extends "test_remi_face.gd"
## Remi in the duel, as the eye sees him, with the real rules (CmbGuard) and blows made by hand:
##   where wood meets blade the pencil really is, within CONTACT px, in each picture in which the world holds its breath;
##   no picture and no way between two pictures hides an eye or his mouth, but for the contact itself; each side has two pictures that are clearly different;
##   the pencil stands between him and the foe two steps after the button; the last of a row throws his arm wide; he sits, stands on the weapon, kicks, and ends still.
## Words: say=1, only=high

const FIST: float = 0.092                  # body heights between the wheeling shaft and the palm that lets it go round
const CONTACT: float = 6.0                 # px
const DIFFERENT: float = 45.0              # degrees of the shaft, at least, between the two pictures of one side
const GUARD_IN: int = 2                    # steps
const STILL: float = 1.6                   # px a point of him moves in a picture in the end pose, at most
const G := CmbGuard.BIT
const SIDES: Array[String] = ["high", "middle", "low", "back", "air"]
const HIGH: Dictionary = {"high": 0.85, "middle": 0.55, "low": 0.15, "back": 0.6, "air": 0.5}

var contacts: int = 0
var clash: RemiClash
var worst: float = 0.0
var loose: String = ""                     # pictures in which the pencil wheels beside his hand
var wheeled: bool = false
var hidden: String = ""
var between_: String = ""
var _was: Dictionary = {}


func run() -> void:
	for a in OS.get_cmdline_user_args():
		words[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var home := (get_script() as Script).resource_path.get_base_dir().get_base_dir()
	var stage := Node2D.new()
	root.add_child(stage)
	scene = CmbScene.make(stage, ActMap.make((range(16).map(func(_i: int) -> String: return ".".repeat(300)) as Array) + ["#".repeat(300)], TILE), {"feel": false, "camera": false, "duel": home + "/data/duel.json", "hero": RemiHero.new(), "list": CmbList.open(home + "/data/hero.json")})
	hero = scene.hero
	hero.control = func() -> int: return bits
	skin = PntSkin.wear(hero, home + "/art/remi") as PntFrogSkin
	solve = skin.body.solve as PntFrogSolve
	moves = skin.moves as PntFrogMoves
	clash = RemiClash.wear(hero, skin)
	for clip in PntFrogGuard.CLIPS:
		check(hero.shows(clip), "he has a picture of his own for %s" % clip)
	await _raises()
	for side in SIDES:
		if not words.has("only") or words.only == side:
			await _both(side)
	await _dances()
	await _blocks()
	await _great()
	finish()


func _anew(up: bool = false) -> void:
	bits = 0
	hero.go("stand")
	hero.hp = hero.feel.max_hp
	hero.hurt.safe = 0
	hero.guard.balance.mend()
	hero.place(Vector2(9600, 1024))
	hero.facing = 1
	hero.vel = Vector2.ZERO
	await frames(60)
	_was = {}
	hidden = ""
	between_ = ""
	if up:
		await _go(J, 14)


func _blow(side: String, more: Dictionary = {}) -> String:
	var way := -hero.facing
	return hero.take({"name": "test", "damage": 6, "dir": way, "kind": "blow", "weight": 2, "from": null, "side": side if side in ["high", "middle", "low"] else "", "at": hero.position + Vector2(-way * 40.0, -float(HIGH[side]) * 240.0), "last": false}.merged(more, true))


func _ends() -> Array[Vector3]:
	var w: int = skin.fig.id.weapon
	var e := skin.fig.weapon_ends() * solve.size[w]
	return [solve.spot[w] + solve.weapon_way * e.x, solve.spot[w] + solve.weapon_way * e.y]


## So many steps of the picture, each one looked at.
func _go(what: int, steps: int, looks: bool = true) -> void:
	for i in steps:
		bits = what
		await physics_frame
		if looks:
			_look()


func _look() -> void:
	var e := _ends()
	var state := hero.state()
	var here := "%s %s %d" % [moves.clip, moves.guard.picture, int(state.get("step", hero.t))]
	if solve.meets != Vector3.INF:                # the contact: the place in the world, counted anew from the state, against the drawn shaft
		var at := ((state.at as Vector2) - skin._feet()) * Vector2(hero.facing, 1)
		var a := PntSolve.seen(e[0]) * 240.0
		var b := PntSolve.seen(e[1]) * 240.0
		var near := Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at)
		worst = maxf(worst, near)
		contacts += 1
		if words.has("say"):
			print(here, " contact ", near)
	if solve.spins != Vector3.ZERO and solve._palm("r").distance_to(solve.held) > FIST:
		loose += "%s %.3f; " % [here, solve._palm("r").distance_to(solve.held)]
	wheeled = wheeled or solve.spins != Vector3.ZERO
	var face_ := PntFrogHold.face(solve)
	var got := PntFrogHold.hides(face_, e[0], e[1], HIDES)
	if not got.is_empty():
		hidden += here + " " + str(got) + "; "
	if not _was.is_empty() and _was.facing == hero.facing:
		for k in range(1, 4):
			var u := k / 4.0
			var on := []
			for one: Array in face_:
				for old: Array in _was.face:
					if old[0] == one[0]:
						on.append([one[0], (old[1] as Vector2).lerp(one[1], u), one[2], lerpf(old[3], one[3], u)])
			var mid := PntFrogHold.hides(on, (_was.a as Vector3).lerp(e[0], u), (_was.b as Vector3).lerp(e[1], u), 0.020)
			if not mid.is_empty() and solve.meets == Vector3.INF:        # into the contact itself it goes as a blow goes
				between_ += here + " " + str(mid) + "; "
	_was = {"a": e[0], "b": e[1], "face": face_, "facing": hero.facing}


func _clean(what: String) -> void:
	check(loose == "", "%s: his fist stays on the wood as it wheels: %s" % [what, loose.left(220)])
	loose = ""
	check(hidden == "", "%s: his eyes and his mouth are free in every picture: %s" % [what, hidden.left(220)])
	check(between_ == "", "%s: nor does the pencil cross them on the way: %s" % [what, between_.left(220)])


func _raises() -> void:
	await _anew()
	await _go(G, GUARD_IN + 1)
	var e := _ends()
	var chest := PntSolve.seen(solve.place("chest"))
	var a := PntSolve.seen(e[0])
	var b := PntSolve.seen(e[1])
	var there := a.lerp(b, inverse_lerp(a.y, b.y, chest.y))
	check(moves.clip == "guard" and there.x > chest.x + 0.12 and there.x < 0.62, "%d steps after the button the pencil is between him and the foe: %.2f body heights before his chest" % [GUARD_IN, there.x - chest.x])
	await _go(G, 70)
	var feet := absf(solve.place("toes_l").x - solve.place("toes_r").x)
	check(feet > 0.36, "his feet stand wide: %.2f body heights" % feet)
	await _go(0, 40)
	_clean("the guard, up, held and down")


## One side, both pictures of it.
func _both(side: String) -> void:
	var ways: Array[Vector3] = []
	var hips: Array[Vector3] = []
	for turn_ in 2:
		await _anew(side == "air")
		worst = 0.0
		contacts = 0
		var button := G
		if side == "back":
			hero.facing = -1
			await _go(0, 40, false)
			button = G | ActInput.RIGHT
			_was = {}
		await _go(button, 2)
		var got := _blow(side)
		check(got == "repel" and hero.guard.side == side, "%s: it is repelled there: %s, %s" % [side, got, hero.guard.side])
		await _go(0, 1)
		ways.append(solve.weapon_way)
		hips.append(solve.place("hips"))
		await _go(0, 45)
		check(contacts >= 4 and worst <= CONTACT, "%s %s: wood meets blade: %.1f px beside it at most, in %d pictures" % [side, moves.guard.picture, worst, contacts])
		_clean("%s, %d" % [side, turn_ + 1])
	var by := rad_to_deg(ways[0].angle_to(ways[1]))
	check(by > DIFFERENT, "%s: two pictures, %.0f degrees of the shaft and %.0f px of his hips apart" % [side, by, hips[0].distance_to(hips[1]) * 240.0])


## A chain of four, and the last throws wide.
func _dances() -> void:
	await _anew()
	worst = 0.0
	contacts = 0
	var pictures: Array[String] = []
	for side: String in ["high", "middle", "low", "high"]:
		await _go(G, 2)
		await _go(0, 1)
		_blow(side, {"last": pictures.size() == 3, "weight": 3 if pictures.size() == 3 else 2})
		await _go(0, 1)
		pictures.append(moves.guard.picture)
		if pictures.size() < 4:
			await _go(0, 16)
	check(hero.guard.chain == 4 and pictures[0] != pictures[3], "a chain of four is a dance: %s" % [pictures])
	await _go(0, 17)
	var apart := PntSolve.seen(solve._palm("r")).distance_to(PntSolve.seen(solve._palm("l")))
	check(hero.guard.last and apart > 0.5, "the last of a row throws his arm wide: %.2f body heights between his hands" % apart)
	await _go(0, 50)
	check(worst <= CONTACT, "and each contact is where it is: %.1f px" % worst)
	check(wheeled, "after a repel the pencil wheels on in his hand")
	_clean("the chain")


func _blocks() -> void:
	for side: String in ["high", "middle", "low"]:
		await _anew()
		worst = 0.0
		await _go(G, 20)
		var x := hero.position.x
		check(_blow(side) == "block", "%s: held too long it is a block" % side)
		await _go(G, 30)
		check(worst <= CONTACT and hero.position.x < x - 20.0, "%s: the blow lands on the pencil (%.1f px) and pushes him back %.0f px" % [side, worst, x - hero.position.x])
		await _go(0, 30)
		_clean("a block, " + side)
	check(clash.marks.size() > 0, "and his heels have drawn on the ground")
	await _anew()
	await _go(G, 20)
	hero.guard.balance.add(95.0, false)
	_blow("high")
	await _go(0, 14)
	check(moves.clip == "guard_break" and solve.place("hips").y < 0.17 and moves.giddy > 0, "his balance is gone: he sits on his behind (%.2f body heights) and the world goes round" % solve.place("hips").y)
	await _go(0, 70)
	_clean("sat down")


class Kneels extends CmbFoe:
	func is_open() -> bool:
		return true


func _great() -> void:
	var foe := Kneels.new()
	foe.data = CmbFoe.called("grunt", 240.0, {"health": 9999}, scene.crowd.foes).data
	foe.size = Vector2i(90, 240)
	scene.world.add_child(foe)
	await _anew()
	foe.place(hero.position + Vector2(280, 0))
	foe.set_physics_process(false)
	await _go(A, 2)
	check(hero.st == "final_stroke", "a stroke at one who kneels is the final one")
	var held := []
	while hero.st == "final_stroke" and hero.t < 13:
		if hero.t in [7, 8, 9]:
			held.append(PntSolve.seen(solve.place("head")))
		await _go(0, 1)
	check(held.size() >= 2 and (held[0] as Vector2).distance_to(held[-1]) * 240.0 < 4.0, "first he holds his breath: his head is still: %s" % [held])
	while hero.st == "final_stroke" and hero.t < 22:
		await _go(0, 1)
	var a := PntSolve.seen(solve._palm("r"))
	var h := PntSolve.seen(solve.place("head"))
	var most := 0.0
	for i in 12:
		await _go(0, 1)
		most = maxf(most, maxf(PntSolve.seen(solve._palm("r")).distance_to(a), PntSolve.seen(solve.place("head")).distance_to(h)) * 240.0)
		a = PntSolve.seen(solve._palm("r"))
		h = PntSolve.seen(solve.place("head"))
	check(hero.st == "final_stroke" and most <= STILL, "and after it nothing moves: %.1f px a picture" % most)
	await _go(0, 60)
	_clean("the final stroke")
	foe.free()
	await _anew()
	await _go(ROLL | R, 2)
	await _go(0, 3)
	_blow("middle", {"danger": "thrust", "pierces_guard": true})
	await _go(0, 16)
	check(moves.clip == "stand_on" and minf(solve.place("toes_l").y, solve.place("toes_r").y) > 0.03, "into a thrust: he stands on the weapon with both feet: %s" % moves.clip)
	await _go(0, 50)
	_clean("on the weapon")
