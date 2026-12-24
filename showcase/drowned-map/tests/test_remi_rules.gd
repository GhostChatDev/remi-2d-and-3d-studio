extends TestKit
## The rules of what only Remi can: pond leap, pencil wheel, whirligig, skipping stone, tongue, sticky feet, on his back like a beetle; and that every blow of his list has a picture of its own.
## Needs the kits action, combo, paint, feel and the scripts of the game. No screen.

const FLOOR: int = 1024
const TILE: int = 64
const TALL: float = 240.0
const R := ActInput.RIGHT
const L := ActInput.LEFT
const DOWN := ActInput.DOWN
const A := ActInput.ATTACK
const J := ActInput.JUMP
const ROLL := ActInput.DASH
const LICK := ActInput.AIM
const NAMES: Array[String] = ["tip", "swing", "eraser_end", "great_swing", "cross_out", "upstroke", "underline", "round_stroke", "air_stroke_1", "air_stroke_2", "full_stop"]

var bits: int = 0
var scene: CmbScene
var hero: RemiHero
var skin: PntFrogSkin
var home: String
var hits: Dictionary = {}                  # name of a blow -> how often it hit
var seen: Array[String] = []               # states he went through


func run() -> void:
	home = (get_script() as Script).resource_path.get_base_dir().get_base_dir()
	_stage()
	_list()
	await _cross()
	await _pond()
	await _wheel()
	await _all_round()
	await _whirligig()
	await _never_flies_for_ever()
	await _ends_it()
	await _skips()
	await _locks()
	await _leaps_out_of_the_whirl()
	await _licks()
	await _swings()
	await _clings()
	await _climbs()
	await _taken()
	await _dries()
	await _draws_on_the_earth()
	await _stays_whole()
	await _talks_on()
	await _pictures()
	scene.world.free()


func _stage() -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	var lines: Array = range(16).map(func(i: int) -> String: return ".".repeat(200) + ("#" if i > 4 else ".").repeat(10) + ".".repeat(90))
	scene = CmbScene.make(stage, ActMap.make(lines + ["#".repeat(300)], TILE), {"feel": false, "camera": false, "hero": RemiHero.new(), "list": CmbList.open(home + "/data/hero.json")})
	hero = scene.hero
	hero.control = func() -> int: return bits
	hero.connected_hit.connect(func(name: String, _r: String) -> void: hits[name] = int(hits.get(name, 0)) + 1)
	skin = PntSkin.wear(hero, home + "/art/remi") as PntFrogSkin


func _go(n: int, buttons: int = 0) -> void:
	for i in n:
		bits = buttons
		await physics_frame
		if seen.is_empty() or seen[-1] != hero.st:
			seen.append(hero.st)


func _fresh(x: float = 6400.0, high: float = 0.0) -> void:
	for f in CmbFoe.all.duplicate():
		f.free()
	CmbFoe.all.clear()
	hero.go("stand")
	hero.place(Vector2(x, FLOOR - high))
	hero.vel = Vector2.ZERO
	hero.facing = 1
	hero.hp = hero.feel.max_hp
	hero.hurt.safe = 0
	hero.air.rests()
	await _go(12)
	hits.clear()
	seen.clear()


## High up, at rest, with the pond leap behind him.
func _up(high: float) -> void:
	await _fresh()
	hero.place(Vector2(6400.0, FLOOR - high))
	hero.go("air")
	hero.vel = Vector2.ZERO
	hero.air.leapt = true


func _dummy(dx: float, up: float = 0.0) -> CmbFoe:
	return scene.foe("dummy", hero.position + Vector2(dx, -up) * TALL, {"patience": 999, "health": 9999})


func _pond_leap() -> void:
	await _go(12, J)
	await _go(6)
	await _go(10, J)
	await _go(2)


# --- rules -----------------------------------------------------------------------------------------------------------------------------------------

func _list() -> void:
	var l := hero.list
	for n in NAMES:
		check(l.moves.has(n), "his list has %s" % n)
	for n: String in l.moves:
		var inner: String = PntFrogMoves.HIS_NAMES.get(n, "")
		check(inner != "" or n in PntFrogAir.MINE or PntFrogBlow.has(n) or skin.moves.has_pose(n + ".hit") or n in ["pole", "bell", "lark", "anchor", "whirl"], "%s: he has a picture of his own for it" % n)


## Stroke, stroke, wait, stroke: the X.
func _cross() -> void:
	await _fresh()
	var f := _dummy(0.9)
	var names: Array[String] = []
	for k in 3:
		await _go(2, A)
		names.append(hero.attack.name)
		for i in 60:
			if hero.st != "attack" or hero.attack.allows("next", hero.t + 1, hero.connected):
				break
			await _go(1)
		if k == 1:
			await _go(int(hero.list.time("pause")) + 1)
	check(names == ["tip", "swing", "cross_out"], "stroke, stroke, wait, stroke is the X: %s" % [names])
	await _go(20)
	check(int(hits.get("cross_out", 0)) == 2, "two strokes, two hits: %s" % hits.get("cross_out", 0))
	check(f.hp > 0, "the dummy stands")


func _pond() -> void:
	await _fresh()
	await _go(14, J)
	var first := 0.0
	var low := hero.position.y
	for i in 40:
		await _go(1, J)
		first = maxf(first, low - hero.position.y)
		if hero.vel.y > 0:
			break
	await _go(1)
	low = hero.position.y
	var second := 0.0
	for i in 22:
		await _go(1, J)
		second = maxf(second, low - hero.position.y)
	check(second >= 0.8 * first - 2.0, "pond leap: at least 0.8 of the first jump: %.0f of %.0f px" % [second, first])
	await _go(1)
	var at := hero.vel.y
	await _go(2, J)
	check(hero.vel.y >= at, "pond leap: once until he touches the ground")
	await _go(80)
	check(hero.on_floor, "he is down again")


func _wheel() -> void:
	await _fresh()
	await _go(12, J)
	await _go(3)
	await _go(2, A)
	await _go(14)
	check(not "gather" in seen and not "pencil_wheel" in seen, "no wheel before the pond leap: the stroke is a stroke")
	await _fresh()
	await _pond_leap()
	await _go(3, A)
	await _go(40)
	check("pencil_wheel" in seen and not "whirligig" in seen, "a tap after the pond leap is the pencil wheel: %s" % [seen])
	await _up(700.0)
	await _go(3, A)
	await _go(40)
	seen.clear()
	await _go(3, A)
	await _go(6)
	check(not "pencil_wheel" in seen and not "gather" in seen or "attack" in seen, "the wheel once until he touches the ground: %s" % [seen])


## Before him, behind him, above and below: the wheel hits all of them, and no foe more often than its turns say.
func _all_round() -> void:
	for d: Array in [["before him", 0.75, 0.0], ["behind him", -0.75, 0.0], ["above him", 0.1, 1.05], ["below him", 0.1, -0.85]]:
		await _up(620.0)
		await _go(3, A)
		await _go(1)
		var f := _dummy(d[1], d[2])
		for i in 8:
			f.position = hero.position + Vector2(d[1], -d[2]) * TALL
			await _go(1)
		check(int(hits.get("pencil_wheel", 0)) >= 1, "pencil wheel: hits %s" % d[0])
	await _up(620.0)
	var f := _dummy(0.6)
	await _go(3, A)
	for i in 60:
		f.position = hero.position + Vector2(0.5, 0.0) * TALL
		await _go(1)
	var most := ceili(float(RemiAir.WHEEL.long) / RemiAir.WHEEL.every)
	check(int(hits.get("pencil_wheel", 0)) <= most and int(hits.get("pencil_wheel", 0)) >= 3, "pencil wheel: one foe is hit %d times, %d at most" % [hits.get("pencil_wheel", 0), most])


func _whirligig() -> void:
	await _up(700.0)
	await _go(RemiAir.DECIDES + 3, A)
	check(hero.st == "whirligig", "held for %d steps it is the whirligig: %s" % [RemiAir.DECIDES, hero.st])
	var f := _dummy(0.6, 1.0)
	var y := hero.position.y
	for i in 60:
		f.position = hero.position + Vector2(0.7, -0.55) * TALL
		await _go(1, A)
	var sank := (hero.position.y - y) / TALL
	check(sank > 0.2 and sank < 0.75, "whirligig: he sinks %.2f body heights in a second" % sank)
	var most := ceili(60.0 / float(RemiAir.ROTOR.every)) + 1
	check(int(hits.get("whirligig", 0)) >= 3 and int(hits.get("whirligig", 0)) <= most, "whirligig: one foe at the height of the rotor is hit %d times in a second, %d at most" % [hits.get("whirligig", 0), most])
	check(not "pencil_wheel" in seen, "and never mixed up with the wheel")


func _never_flies_for_ever() -> void:
	await _up(900.0)
	var steps := 0
	for i in 260:
		await _go(1, A)
		steps += 1 if hero.st == "whirligig" else 0
	check(steps <= int(RemiAir.ROTOR.long) + 1, "whirligig: over after its time: %d steps" % steps)
	check(steps > 60, "but he had %d steps of it" % steps)
	await _up(900.0)
	await _go(RemiAir.DECIDES + 20, A)
	await _go(3)
	seen.clear()
	await _go(20, A)
	check(not "whirligig" in seen, "let go and held again: no second one in the same jump")
	check("pencil_wheel" in seen, "but it goes over into the wheel: %s" % [seen])


func _ends_it() -> void:
	for one: Array in [["let go", 0], ["the full stop", DOWN | A], ["the roll", ROLL | A]]:
		await _up(700.0)
		await _go(RemiAir.DECIDES + 20, A)
		if one[0] == "the full stop":
			await _go(1, DOWN)
		await _go(3, one[1])
		check(hero.st != "whirligig", "%s ends the whirligig at once: %s" % [one[0], hero.st])


func _skips() -> void:
	await _up(420.0)
	var f := _dummy(0.4)
	await _go(3, A)
	for i in 10:
		f.position = hero.position + Vector2(0.4, 0.0) * TALL
		await _go(1)
	await _go(5, J)                            # a hit holds him for two steps
	check(hero.st == "air" and hero.vel.y < -5.0, "skipping stone: the wheel hit, jump brings him up again: %s %.1f, %d hits" % [hero.st, hero.vel.y, hero.air.hits])
	await _up(420.0)
	await _go(3, A)
	await _go(10)
	await _go(2, J)
	check(hero.st == "pencil_wheel", "no foe, no skipping stone")


func _locks() -> void:
	hero.feel.lock("whirligig")
	hero.feel.lock("pencil_wheel")
	await _fresh()
	await _pond_leap()
	await _go(14, A)
	check(not "gather" in seen, "what he has not learned yet he can't do: %s" % [seen])
	hero.feel.unlock("whirligig")
	hero.feel.unlock("pencil_wheel")


# --- tongue and sticky feet ------------------------------------------------------------------------------------------------------------------------

func _licks() -> void:
	await _fresh()
	var f := _dummy(1.8)
	var from := absf(f.position.x - hero.position.x)
	await _go(3, LICK)
	await _go(3)
	check(skin.moves.clip == "tongue" and skin.moves.blow == "", "and it looks like a tongue, not like a blow: %s %s" % [skin.moves.clip, skin.moves.blow])
	await _go(27)
	var now := absf(f.position.x - hero.position.x)
	check(now < from * 0.62, "tongue: a light foe comes to him: %.0f to %.0f px" % [from, now])
	check(hero.st == "stand", "and he has his hands free again: %s" % hero.st)
	await _fresh()
	var heavy := scene.foe("plated", hero.position + Vector2(1.8 * TALL, 0), {"patience": 999, "health": 9999, "stands": true})
	from = absf(heavy.position.x - hero.position.x)
	await _go(3, LICK)
	await _go(30)
	check(absf(heavy.position.x - hero.position.x) > from * 0.85, "one in armour does not")
	var kinds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string((get_script() as Script).resource_path.get_base_dir() + "/../data/foes.json")).kinds
	for which: String in ["nibbler_small", "flitter"]:
		check(float(kinds[which].weight) >= RemiTongue.PULLS_FROM, "tongue: a %s of this game comes along" % which)
	for which: String in ["nibbler", "old_nibbler"]:
		check(float(kinds[which].weight) < RemiTongue.PULLS_FROM, "tongue: a %s only feels it" % which)


func _swings() -> void:
	await _fresh()
	RemiTongue.hooks.append(hero.position + Vector2(260, -800))
	await _go(10, J | R)
	await _go(3, R | LICK)
	await _go(9, R)
	check(hero.st == "swing", "tongue: it holds the lamp hook and he swings: %s" % [seen])
	var left := hero.position.x
	var right := hero.position.x
	for i in 150:
		await _go(1)
		left = minf(left, hero.position.x)
		right = maxf(right, hero.position.x)
	check(hero.st == "swing" and right - left > TALL * 0.8, "he swings to and fro: %.0f px" % (right - left))
	await _go(2, J)
	check(hero.st == "air" and hero.vel.y < 0.0, "jump lets go and carries him up")
	check(hero.can("jump"), "and the pond leap is there again")
	RemiTongue.hooks.clear()


func _clings() -> void:
	await _fresh(200 * TILE - 330.0)
	await _go(16, R | J)
	await _go(20, R)
	check(hero.st == "wall", "sticky feet: he holds the wall: %s" % hero.st)
	var y := hero.position.y
	await _go(20, R)
	check(hero.st == "wall" and hero.position.y - y < 12.0, "first he sticks: %.1f px in 20 steps" % (hero.position.y - y))
	await _go(30, R)
	y = hero.position.y
	await _go(20, R)
	check(hero.position.y - y > 20.0, "then he slides: %.0f px in 20 steps" % (hero.position.y - y))
	await _go(3, R | J)
	check(hero.vel.x < 0.0 and hero.vel.y < 0.0, "and leaps off, away from it: %s %s" % [hero.st, hero.vel])


func _climbs() -> void:
	await _fresh(200 * TILE - 260.0)
	var top := 5 * TILE
	hero.place(Vector2(200 * TILE - 200, top + 530))
	hero.go("air")
	hero.vel = Vector2(8, -25)
	await _go(18, R | J)
	await _go(70, R)
	check("ledge" in seen, "he catches the edge: %s" % [seen])
	await _go(26, ActInput.UP)
	check(hero.on_floor and absf(hero.position.y - top) < 2.0, "and is on top of it: %.0f of %d" % [hero.position.y, top])


# --- taking it -------------------------------------------------------------------------------------------------------------------------------------

func _hit(weight: int) -> void:
	hero.hurt.safe = 0
	hero.take({"damage": 1, "weight": weight, "dir": -1, "at": hero.position - Vector2(0, 120), "push": Vector2(-1, -0.2), "kind": "blow"})


func _taken() -> void:
	await _fresh()
	_hit(1)
	await _go(2)
	check(hero.st == "hurt", "a light blow: he stands it: %s" % hero.st)
	check(hero.facing == 1, "and goes on looking at them")
	await _go(50)
	await _fresh()
	hero.take({"damage": 1, "weight": 1, "dir": 1, "at": hero.position - Vector2(0, 120), "push": Vector2(1, -0.2), "kind": "blow"})
	await _go(2)
	check(hero.facing == 1 and hero.vel.x > 0.0, "from behind it pushes him ahead, he does not turn round")
	await _go(50)
	await _fresh()
	_hit(3)
	await _go(3)
	check(hero.st == "thrown" and not hero.on_floor, "a heavy one throws him: %s" % hero.st)
	var slow := 0
	while hero.st != "stand" and slow < 300:
		await _go(1)
		if hero.st == "up" and hero.t > 2:
			check(skin.moves.clip == "up", "he gets up like a frog: %s %s" % [skin.moves.clip, skin.moves.blow])
		slow += 1
	check("beetle" in seen and "up" in seen and hero.st == "stand", "onto his back, and up again: %s" % [seen])
	await _fresh()
	_hit(3)
	var quick := 0
	while hero.st != "stand" and quick < 300:
		await _go(1, J if quick / 3 % 2 == 0 else 0)
		quick += 1
	check(quick < slow - 10, "pressing buttons brings him up sooner: %d steps, not %d" % [quick, slow])
	await _fresh()
	hero.hp = 1
	_hit(2)
	await _go(60)
	check(hero.st == "dead", "beaten")
	hero.go("stand")


## Out of the water he shakes himself, once, and not before he stands on dry ground.
func _dries() -> void:
	await _fresh()
	var feel := RemiFeel.wear(hero, skin)
	RemiAir.waters.append(Rect2(hero.position.x - 100, FLOOR - 60, 300, 100))
	await _go(20)
	check(hero.in_water and String(skin.moves.act) != "shake", "in the water he does not shake himself")
	hero.position.x += 400
	await _go(4)
	check(not hero.in_water and feel.drips > 0, "out of it he drips")
	var shook := 0
	var before := ""
	for i in 260:
		await _go(1)
		if String(skin.moves.act) == "shake" and before != "shake":
			shook += 1
		before = String(skin.moves.act)
	check(shook == 1, "and shakes himself once, not %d times" % shook)
	RemiAir.waters.clear()
	feel.free()


## Every clip of his has poses of his own, and none is an error.
func _pictures() -> void:
	await _fresh()
	for act: String in ["doodle", "fly", "yawn", "listen", "laugh", "small", "pick", "drink", "lamp_up", "light_lamp", "map", "cheer", "sit", "sleep", "shake", "proud"]:
		check(skin.play(act), "he can: %s" % act)
		await _go(20)
	for mood: String in ["calm", "effort", "hurt", "glad", "worried", "sad", "angry", "surprised", "frightened", "proud"]:
		check(PntFrogBody.MOODS.has(mood), "his face: %s" % mood)


## While he can't be hurt an edge of light swells round him; he never gets thin and never vanishes.
func _stays_whole() -> void:
	await _fresh()
	hero.hurt.safe = 60
	var least := 1.0
	var lit := 0.0
	for i in 40:
		await _go(1)
		if hero.hurt.safe > 0:
			least = minf(least, hero.modulate.a * skin.modulate.a)
		lit = maxf(lit, skin._edge_lit)
	check(least >= 0.99, "he is seen well while he can't be hurt, at least %.2f" % least)
	check(lit > 0.8, "and a light edge tells it: %.2f" % lit)
	hero.hurt.safe = 0


## Whoever talks is not bored: no doodling in the middle of a sentence.
func _talks_on() -> void:
	await _fresh()
	skin.talk(true)
	var acts := {}
	for i in 700:
		await _go(1)
		acts[String(skin.moves.act)] = true
	check(not acts.keys().any(func(a: String) -> bool: return a in ["doodle", "oar", "mote", "stretch", "yawn", "fly"]), "he talks and does not doodle: %s" % [acts.keys()])
	skin.talk(false)


## The wheel and the strokes of the air near the ground: their lines end on the earth, not in it.
func _draws_on_the_earth() -> void:
	for high: float in [60.0, 130.0, 220.0]:
		await _up(high)
		var deep := 0.0
		var drawn := 0
		for i in 45:
			await _go(1, A if i < 3 else 0)
			for on: PntSmear in [skin.over, skin.under]:
				for one: Dictionary in on.strokes:
					for quad: PackedVector2Array in one.poly:
						drawn += 1
						for at in quad:
							deep = maxf(deep, on.to_global(at).y + (one.get("off", Vector2.ZERO) as Vector2).y - FLOOR)
		check(drawn > 0 and deep <= 8.0, "a wheel from %d px over the ground draws %d px into the earth, %d pieces" % [high, deep, drawn])


## Out of the whirl by a leap, and the button is still held: he leaps, and the whirl does not begin again in the air, nor on the ground before the button is pressed anew.
func _leaps_out_of_the_whirl() -> void:
	await _fresh()
	hero.spin.meter = hero.spin.numbers.meter
	await _go(40, ActInput.SPECIAL)
	check(hero.st == "spin", "he whirls: %s" % hero.st)
	await _go(3, ActInput.SPECIAL | J)
	check(hero.st == "air", "jump brings him out of it: %s" % hero.st)
	var aloft := 0
	for i in 90:
		await _go(1, ActInput.SPECIAL)
		if hero.st == "spin":
			aloft += 1
	check(aloft == 0, "the button still held: no whirl in the air and none on the ground, %d steps" % aloft)
	await _go(3)
	await _go(5, ActInput.SPECIAL)
	check(hero.st == "spin", "pressed anew he whirls again")
	await _go(30)
