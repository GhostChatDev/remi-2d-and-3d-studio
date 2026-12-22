extends TestKit
## The hidden lamp of each stage: found with the right skill, and there is a way out again.

var stage: BlaStage
var hero: BlaHero
var bits: int = 0


func begin(id: String, x: int, y: int) -> void:
	if stage != null:
		stage.free()
	stage = BlaStage.make(id, [BlaStages.ALL[id].needs], 0)
	hero = stage.hero
	hero.control = func() -> int: return bits
	root.add_child(stage)
	for a in ActWorld.actors.duplicate():       # the way is looked at, not the fight
		if a is BlaFoe:
			a.free()
	hero.place(Vector2(x * 16 + 8, y * 16 + 16))
	hero.god = true
	bits = 0
	await frames(4)


func hold(b: int, n: int) -> void:
	bits = b
	await frames(n)


func found() -> bool:
	return stage.things.any(func(d: Dictionary) -> bool: return d.kind == "H" and not d.on)


func run() -> void:
	await begin("foundry", 197, 14)
	await hold(ActInput.RIGHT | ActInput.DASH, 3)
	await hold(ActInput.RIGHT | ActInput.DASH | ActInput.JUMP, 22)
	await hold(ActInput.RIGHT | ActInput.UP | ActInput.ATTACK, 22)
	for i in 40:
		bits = ActInput.RIGHT if hero.position.x < 207 * 16 + 4 else (ActInput.LEFT if hero.position.x > 207 * 16 + 14 else 0)
		await physics_frame
	check(found(), "foundry: gale step reaches the lamp on the high plank (she stands at %s)" % (hero.position / 16.0))

	await begin("spires", 169, 14)
	await hold(ActInput.JUMP, 14)
	await hold(ActInput.DOWN | ActInput.ATTACK, 50)
	check(hero.position.y > 16 * 16, "spires: anvil breaks the cracked stone")
	await hold(0, 10)
	await hold(ActInput.RIGHT, 40)
	check(found(), "spires: the lamp is in the cellar")
	await hold(0, 5)
	await hold(ActInput.LEFT | ActInput.JUMP, 14)
	for i in 60:
		bits = ActInput.LEFT if hero.position.x > 170 * 16 else 0
		await physics_frame
	for i in 120:
		bits = ActInput.RIGHT | (ActInput.JUMP if (hero.st != "wall" and not hero.on_floor) or i % 6 < 3 else 0)
		if hero.on_floor and hero.position.y <= 15 * 16:
			break
		await physics_frame
	check(hero.position.y <= 15 * 16 and hero.on_floor, "spires: and she comes out by the plank (%s)" % (hero.position / 16.0))

	await begin("garden", 184, 19)
	hero.god = false
	for way in 2:
		var b := ActInput.RIGHT if way == 0 else ActInput.LEFT
		for i in 120:
			var ahead := ActWorld.spikes(Rect2i(hero.box().end.x if way == 0 else hero.box().position.x - 8, hero.box().position.y, 8, 20))
			bits = b | (ActInput.SPECIAL if ahead and hero.rush_rest <= 0 and i % 4 < 2 else 0)
			if way == 0 and found() or way == 1 and hero.position.x < 184 * 16:
				break
			await physics_frame
		if way == 0:
			check(found() and hero.hp == hero.feel.max_hp, "garden: the step between goes through the thorns unhurt")
		await hold(0, 40)
	for i in 100:
		bits = ActInput.LEFT | (ActInput.JUMP if hero.st != "wall" or i % 4 < 2 else 0)
		if hero.position.y <= 16 * 16:
			break
		await physics_frame
	check(hero.position.y <= 16 * 16 and hero.hp == hero.feel.max_hp, "garden: back and up again unhurt (%s)" % (hero.position / 16.0))
