extends TestKit
## Her blows and legs and the things of the stages, in small worlds, driven by the buttons.

const ROOM: Array[String] = [
	"##############################",
	"#............................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"#....P.......................#",
	"##############################",
	"##############################",
]
var stage: BlaStage
var hero: BlaHero
var bits: int = 0


func room(lines: Array = ROOM, skills: Array = BlaFeel.SKILLS) -> void:
	if stage != null:
		stage.free()
	stage = BlaStage.from("foundry", lines, {"ways": [], "fights": [], "boss": ""}, skills, 0)
	hero = stage.hero
	bits = 0
	hero.control = func() -> int: return bits
	root.add_child(stage)
	await frames(30)


func hold(b: int, n: int) -> void:
	bits = b
	await frames(n)


func run() -> void:
	await _first_picture()
	await _chain()
	await _juggle()
	await _great()
	await _legs()
	await _skills()
	await _shots()
	await _things()
	await _thorns()


## From the button to the first changed picture, in steps.
func _first_picture() -> void:
	var worst := 0
	for b: int in [ActInput.JUMP, ActInput.DASH, ActInput.ATTACK, ActInput.RIGHT, ActInput.SHOOT, ActInput.SPECIAL]:
		await room()
		var before := [hero.frame()[0], hero.position]
		bits = b
		var n := 0
		while [hero.frame()[0], hero.position] == before and n < 20:
			await physics_frame
			n += 1
		worst = maxi(worst, n)
		print("  %s: %d" % [ActInput.ACTIONS.keys().filter(func(a: String) -> bool: return ActInput.ACTIONS[a][0] == b)[0], n])
	check(worst <= 2, "every button changes the picture in the next step (worst %d, one of them the test waits itself)" % worst)
	await room()
	var foe := stage.add_foe("dummy", hero.position + Vector2(30, 0))
	bits = ActInput.ATTACK
	var n := 0
	while foe.hp == 9999 and n < 30:
		await physics_frame
		n += 1
	check(n <= 5, "the first cut lands %d steps after the button" % n)


func _chain() -> void:
	await room()
	var foe := stage.add_foe("dummy", hero.position + Vector2(30, 0))
	var blows: Array[String] = []
	stage.hit_landed.connect(func(blow: String, _f: ActFoe) -> void: blows.append(blow))
	for i in 3:
		await hold(ActInput.ATTACK, 3)
		await hold(0, 9)
	await frames(20)
	check(blows == ["slash_1", "slash_2", "slash_3"], "three presses are three different cuts: %s" % [blows])
	check(9999 - foe.hp == 9, "2, 2 and 5 damage: %d" % (9999 - foe.hp))


func _juggle() -> void:
	await room()
	var foe := stage.add_foe("dummy", hero.position + Vector2(26, 0))
	var hits: Array[int] = [0]
	stage.hit_landed.connect(func(_b: String, f: ActFoe) -> void: hits[0] += int(f.st == "fly"))
	await hold(ActInput.UP | ActInput.ATTACK, 6)
	var high := 0.0
	for i in 90:
		high = maxf(high, 160.0 - foe.position.y)
		if i == 2:
			await hold(ActInput.JUMP | ActInput.RIGHT, 8)
		elif i > 2:
			await hold(ActInput.ATTACK, 3)
			await hold(0, 3)
	check(high > 40.0, "the rising cut lifts a foe %d px" % high)
	check(hits[0] >= 4, "she jumps after it and keeps it in the air: %d hits" % hits[0])


func _great() -> void:
	await room()
	var full: Array[int] = [0]
	hero.power_full.connect(func() -> void: full[0] += 1)
	var foe := stage.add_foe("dummy", hero.position + Vector2(40, 0))
	await hold(ActInput.ATTACK, BlaFeel.POWER - 2)
	bits = 0
	await frames(30)
	var small := 9999 - foe.hp
	check(full[0] == 0 and small == 2, "let go too early: one small cut")
	await hold(ActInput.ATTACK, BlaFeel.POWER + 5)
	var before := foe.hp
	check(full[0] == 1, "%d steps held (time that stands still does not count): the blade is ready" % BlaFeel.POWER)
	await hold(0, 24)
	check(before - foe.hp >= 8, "let go: the great slash takes %d" % (before - foe.hp))


func _legs() -> void:
	await room()
	var x := hero.position.x
	await hold(ActInput.RIGHT | ActInput.JUMP, 60)
	var plain := hero.position.x - x
	await room()
	x = hero.position.x
	await hold(ActInput.RIGHT | ActInput.DASH, 4)
	await hold(ActInput.RIGHT | ActInput.JUMP | ActInput.DASH, 3)
	while not hero.on_floor:
		await physics_frame
	var fast := hero.position.x - x
	check(fast > 150.0 and fast < 200.0, "a jump out of a dash carries %d px" % fast)
	print("  running jump and landing %d px" % plain)
	await room([
		"############", "#..........#", "#..........#", "#..........#", "#..........#", "#..........#", "#..........#", "#..........#", "#..........#", "#..........#", "#..........#", "#..........#", "#........P.#", "############"])
	var from := hero.position.y
	var top := from
	for i in 100:
		bits = ActInput.RIGHT | (ActInput.JUMP if hero.st != "wall" or i % 4 < 2 else 0)
		await physics_frame
		top = minf(top, hero.position.y)
	check(from - top > 110.0, "she climbs one wall by kicks: %d px in 100 steps, a jump is 50" % (from - top))


func _skills() -> void:
	await room(ROOM, [])
	await hold(ActInput.JUMP, 20)
	await hold(ActInput.UP | ActInput.ATTACK, 3)
	check(hero.attack != null and hero.attack.name == "air_slash", "without the skill, up and blade in the air is the plain cut")
	await room()
	await hold(ActInput.JUMP, 20)
	var y := hero.position.y
	await hold(ActInput.UP | ActInput.ATTACK, 18)
	check(y - hero.position.y > 24.0, "gale lifts her %d px more" % (y - hero.position.y))
	await hold(0, 6)
	await hold(ActInput.UP | ActInput.ATTACK, 3)
	check(hero.attack == null or hero.attack.name != "gale", "but only once until she lands")
	var cellar := ROOM.duplicate()
	cellar[10] = "####%%%#######################"
	cellar.insert(11, "#............................#")
	cellar.insert(11, "#............................#")
	await room(cellar)
	await hold(ActInput.JUMP, 14)
	await hold(ActInput.DOWN | ActInput.ATTACK, 60)
	check(hero.position.y > 180.0, "anvil breaks the cracked stone and falls through")
	var thorns := ROOM.duplicate()
	thorns[9] = "#....P...^^^^................#"
	await room(thorns)
	hero.place(Vector2(8 * 16 - 2, 160))
	await hold(ActInput.RIGHT | ActInput.SPECIAL, 26)
	check(hero.hp == hero.feel.max_hp and hero.position.x > 13 * 16, "rush goes through thorns unhurt")
	var foe := stage.add_foe("dummy", hero.position + Vector2(50, 0))
	await hold(0, 40)
	await hold(ActInput.SPECIAL, 24)
	check(foe.hp <= 9999 - 5 and hero.position.x > foe.position.x, "and through a foe, which it cuts")


func _shots() -> void:
	await room()
	for i in 3:
		stage.shots.fire(ActBox.FOE, hero.position + Vector2(60 + i * 30, -18), Vector2(-2.5, 0), {"damage": 2, "size": 6})
	for i in 60:
		var close := stage.shots.list.any(func(s: Dictionary) -> bool: return s.team == ActBox.FOE and s.at.x - hero.position.x < 44.0)
		bits = ActInput.ATTACK if close and i % 4 < 2 else 0
		await physics_frame
	check(stage.shots.cuts == 3 and hero.hp == hero.feel.max_hp, "the blade cuts three shots out of the air")


func _things() -> void:
	var lines := ROOM.duplicate()
	lines[1] = "#.......p....................#"
	lines[10] = "##############RRRRRRRR########"
	await room(lines)
	var p := stage.get_children().filter(func(n: Node) -> bool: return n is BlaThings.Press)[0] as BlaThings.Press
	hero.place(Vector2(p.position.x + 16, 160))
	hero.safe_ground = Vector2(48, 160)
	var trembled := 0
	for i in 200:
		trembled += int(p.state == "tremble")
		if hero.hp < hero.feel.max_hp:
			break
		await physics_frame
	check(trembled == BlaThings.Press.TREMBLE, "a press trembles %d steps before it falls" % trembled)
	check(hero.hp == hero.feel.max_hp - 3 and hero.position.x < 100.0, "who stays is squashed: 3 health, and back to safe ground")
	hero.place(Vector2(15 * 16, 160))
	var x := hero.position.x
	await frames(30)
	check(absf(hero.position.x - x - 33.0) <= 2.0, "a belt carries her %d px in 30 steps" % (hero.position.x - x))
	lines = ROOM.duplicate()
	lines[9] = "#....P.UU....EEEEEEEEEE......#"
	lines[8] = "#......UU....................#"
	lines[7] = "#......UU....................#"
	lines[6] = "#......UU....................#"
	await room(lines)
	hero.place(Vector2(8 * 16, 160))
	await hold(ActInput.JUMP, 3)
	await hold(0, 60)
	check(hero.position.y < 125.0, "rising air holds her up without a button")
	hero.place(Vector2(15 * 16, 160))
	hero.vel = Vector2.ZERO
	stage.gust = 0
	x = hero.position.x
	await frames(20)
	check(absf(hero.position.x - x - 25.0) <= 3.0, "a gust shoves her %d px in 20 steps" % (hero.position.x - x))
	lines = ROOM.duplicate()
	lines[6] = "#..........AAAA..BBBB........#"
	lines[9] = "#....P.o.....................#"
	await room(lines)
	var a := stage.bridges.filter(func(b: BlaThings.Bridge) -> bool: return b.kind == "A")[0] as BlaThings.Bridge
	var b := stage.bridges.filter(func(q: BlaThings.Bridge) -> bool: return q.kind == "B")[0] as BlaThings.Bridge
	check(a.on and not b.on, "blue is lit first")
	await hold(ActInput.ATTACK, 4)
	bits = 0
	while not b.on:
		await physics_frame
	var both := 0
	while a.on and both < 100:
		both += 1
		await physics_frame
	check(both >= 25 and both <= 60, "a blow on a flower lights rose; blue still holds %d steps" % both)


func _thorns() -> void:
	var lines := ROOM.duplicate()
	lines[9] = "#....P.......^^^.............#"
	await room(lines)
	bits = ActInput.RIGHT
	for i in 90:
		if hero.hp == hero.feel.max_hp:
			await physics_frame
	await hold(0, 60)
	check(hero.hp == hero.feel.max_hp - 3 and hero.position.x < 13 * 16, "thorns cost 3 once and put her back before them (health %d)" % hero.hp)
