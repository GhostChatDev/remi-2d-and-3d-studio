extends TestKit
## Block and repel with Remi himself, his list and data/duel.json: the file is whole, the press answers out of his own moves, a repel in the air gives him his pond leap back,
## Odo teaches until three repels in a row ring out, a nibbler kneels, the great bite goes through. The rules themselves: kit/combo/tests/test_cmb_guard.gd and test_cmb_duel.gd. No screen.

const G: int = CmbGuard.BIT
const A: int = ActInput.ATTACK
const J: int = ActInput.JUMP
const SIDES: Array[String] = ["high", "middle", "low"]

var home: String
var bits: int = 0
var scene: CmbScene
var hero: RemiHero
var told: Array[String] = []


func run() -> void:
	home = (get_script() as Script).resource_path.get_base_dir().get_base_dir()
	_the_file()
	await _answers()
	await _air()
	await _teacher()
	await _nibbler()
	await _bosses()
	await _with_a_camera()
	scene.clear()


func _fresh() -> void:
	if scene != null:
		scene.clear()
	scene = CmbScene.make(root, CmbScene.yard(50), {"feel": false, "camera": false, "hero": RemiHero.new(), "list": CmbList.open(home + "/data/hero.json")})
	hero = scene.hero
	hero.control = func() -> int: return bits
	told.clear()
	hero.repelled.connect(func(_h: Dictionary, chain: int, _a: Vector2) -> void: told.append("repel %d" % chain))
	hero.guarded.connect(func(_h: Dictionary) -> void: told.append("block"))
	hero.was_hurt.connect(func(_d: int) -> void: told.append("hurt"))
	await _go(6)


func _go(n: int, buttons: int = 0) -> void:
	for i in n:
		bits = buttons
		await physics_frame
	bits = 0


func _the_file() -> void:
	var book := CmbDuel.learn(home + "/data/duel.json")
	check(book.has("guard") and book.has("small"), "the duel file can be read")
	for who: String in book.duelists:
		var d: Dictionary = book.duelists[who]
		for word: String in ["body", "blows", "rows", "answers", "balance"]:
			check(d.has(word), "%s has %s" % [who, word])
		for id: String in d.blows:
			var b: Dictionary = d.blows[id]
			check(b.side in SIDES and (b.box as Array).size() == 4 and int(b.damage) > 0 and b.get("answer", "") in ["", "thrust", "sweep", "grab"], "%s, %s: a whole blow" % [who, id])
		for r: Dictionary in d.rows + d.answers:
			check((r.blows as Array).size() == (r.beats as Array).size() + 1 and (r.blows as Array).all(func(id: String) -> bool: return d.blows.has(id)), "%s, %s: blows and beats fit" % [who, r.id])
			check(int(r.warn) >= 18 and (r.beats as Array).all(func(n: float) -> bool: return n >= 18), "%s, %s: long enough to be seen" % [who, r.id])
			for i in range(0, (r.blows as Array).size()):
				if d.blows[r.blows[i]].has("answer"):
					check(int(r.warn if i == 0 else r.beats[i - 1]) >= 44, "%s, %s: a warning lasts at least 44 steps" % [who, r.id])
		for at in range(1, int(d.lamps) + 1):
			check((d.rows as Array).any(func(r: Dictionary) -> bool: return not r.has("in") or (at - 1.0) in (r["in"] as Array)), "%s: lamp %d has rows" % [who, at])


func _hit(way: int, more: Dictionary = {}) -> String:
	return hero.take({"name": "test", "damage": 20, "dir": way, "kind": "blow", "weight": 2, "from": null, "at": hero.middle()}.merged(more, true))


## Out of each of his moves on the ground, at the latest when its contact is over.
func _answers() -> void:
	for id: String in ["tip", "swing", "eraser_end", "great_swing", "cross_out", "upstroke", "underline"]:
		await _fresh()
		hero.start_attack(id)
		var to: int = hero.attack.startup + hero.attack.active
		await _go(to)
		await _go(1, G)
		check(hero.st == "guard", "%s: guard in the very next step out of its end" % id)
		check(_hit(-hero.facing) == "repel", "and it repels at once")


func _air() -> void:
	await _fresh()
	await _go(12, J)
	await _go(4)
	await _go(3, J)
	await _go(6)
	check(hero.air.leapt and hero.air_jumps == 0, "the pond leap is used up")
	await _go(1, G)
	check(_hit(-hero.facing) == "repel" and hero.vel.y < 0.0, "a repel in the air lifts him")
	await _go(12)
	await _go(3, J)
	check(hero.air.leapt and hero.vel.y < -4.0, "and he has his pond leap once more")
	await _fresh()
	await _go(12, J)
	await _go(4)
	await _go(3, J)
	await _go(30, A)
	check(hero.st == "whirligig", "he hangs below his whirligig")
	await _go(1, G)
	check(hero.st == "guard", "and out of it into his guard")


## Presses in time against whatever comes, until `most` steps are over or `done` says so.
func _repels(foe: CmbFoe, done: Callable, most: int = 1500) -> void:
	var last := {}
	for i in most:
		if done.call():
			return
		var c := foe.duel.coming()
		var press: bool = not c.is_empty() and int(c["in"]) <= 4 and last != c.blow and c.danger == ""
		if press:
			last = c.blow
		await _go(1, G if press else 0)


func _teacher() -> void:
	await _fresh()
	var foe := scene.duelist("odo", hero.position + Vector2(260, 0))
	foe.go("move")
	hero.hp = 3
	await _go(700)
	check(told.count("hurt") >= 2 and hero.hp >= 1 and hero.st != "dead", "Odo strikes and never beats him: %d times, health %d" % [told.count("hurt"), hero.hp])
	var taught := [0]
	foe.duel.taught.connect(func() -> void: taught[0] += 1)
	await _repels(foe, func() -> bool: return taught[0] > 0)
	check(taught[0] == 1 and foe.duel.stop, "after three repels in a row he is content")
	told.clear()
	await _go(300)
	check(told.is_empty(), "and stops")
	foe.duel.again()
	await _go(400)
	check(not told.is_empty(), "until he is asked again")


func _nibbler() -> void:
	await _fresh()
	MapFoeCrowd.lead(scene)
	for at in 2:
		var foe := MapFoe.put(scene, ["nibbler_small", "nibbler"][at], hero.position + Vector2(230, 0))
		await _go(1, G)
		check(_hit(-hero.facing, {"from": foe}) == "repel" and (foe.is_open() if at == 0 else foe.st == "stun"), "%s: its bite springs off, %s" % [foe.kind_name, foe.st])
		foe.free()
		await _go(60)
	var old := MapFoe.put(scene, "old_nibbler", hero.position + Vector2(230, 0))
	await _go(1, G)
	hero.hurt.safe = 0
	check(_hit(-hero.facing, {"from": old, "pierces_guard": true}) == "hit", "the great bite of the old one goes through")


## The bosses run through both lamps without a slip.
func _bosses() -> void:
	for who: String in ["lancer", "rusthull", "bailiff", "huntsman", "shutter_guard"]:
		await _fresh()
		hero.god = true
		var foe := scene.duelist(who, hero.position + Vector2(400, 0))
		foe.go("move")
		var bot := CmbDuelBot.new(scene, foe, "duel", 4)
		hero.control = func() -> int: return bot.bits()
		var out := [0]
		foe.lamp_out.connect(func(_f: CmbFoe, _left: int) -> void: out[0] += 1)
		var lamps := foe.duel.lamps
		for i in 60 * 150:
			if foe.st == "dead":
				break
			await physics_frame
		check(foe.st == "dead" and out[0] == lamps, "%s falls when %d lamps are out" % [who, lamps])


## A foe never strikes from outside of the picture: with a camera of the right size it strikes as it does without one.
func _with_a_camera() -> void:
	await _fresh()
	var cam := ActCamera.new()
	cam.size = Vector2i(1920, 1080)
	scene.world.add_child(cam)
	cam.follow(hero)
	hero.god = true
	var foe := scene.duelist("toll_keeper", hero.position + Vector2(500, 0))
	foe.go("move")
	var swings := [0]
	foe.moved.connect(func(what: String, _how: Dictionary) -> void: swings[0] += int(what == "swing"))
	await _go(900)
	check(swings[0] >= 6, "with a camera at 1920x1080 it strikes too: %d blows in 15 seconds" % swings[0])
	cam.free()
