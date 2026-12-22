extends TestKit
## One measure for every picture: body heights. What in_bodies() says is what a hero does when it is played, the painted hero
## of 240 px is as fast as the small ones, and a hero made k times as tall is the same hero.

const WIDE: int = 60                 # tiles

var hero: ActHero
var map: ActMap
var bits: int = 0


func run() -> void:
	await frames(2)
	var all := {}
	for which: String in ActFeel.names() + ["painted"]:
		var f := ActFeel.preset(which)
		var tile := 64 if f.size.y > 100 else 16
		var said := f.in_bodies()
		all[which] = said
		var did := await _play(f, tile)
		print("%s: %.2f bodies a second, jump %.2f, reach %.2f, dash %.2f" % [which, said.run, said.jump, said.reach, said.dash])
		near(did.run / said.run, 1.0, 0.02, "%s runs %.2f body heights a second, as it says" % [which, did.run])
		near(did.jump / said.jump, 1.0, 0.03, "%s jumps %.2f body heights, as it says" % [which, did.jump])
	_painted(all)
	await _launched()
	for k: float in [1.5, 240.0 / 26.0]:
		await _scaled(k)


## Body heights a second at full speed and at the top of a jump, by the buttons.
func _play(f: ActFeel, tile: int) -> Dictionary:
	var lines: Array = []
	for i in 16:
		lines.append(".".repeat(WIDE))
	lines.append("#".repeat(WIDE))
	map = ActMap.make(lines, tile)
	root.add_child(map)
	hero = ActHero.new()
	root.add_child(hero)
	hero.set_feel(f)
	hero.control = func() -> int: return bits
	hero.place(Vector2(4 * tile, 16 * tile))
	bits = ActInput.RIGHT
	await frames(12)
	var x := hero.position.x
	await frames(60)
	var out := {"run": (hero.position.x - x) / hero.size.y, "steps": 0}
	bits = 0
	await frames(20)
	var y := hero.position.y
	var top := y
	bits = ActInput.JUMP
	for i in 40:
		await physics_frame
		if hero.position.y < top:
			top = hero.position.y
			out.steps = i
	out.jump = (y - top) / hero.size.y
	bits = 0
	hero.free()
	map.free()
	await frames(1)
	return out


func _painted(all: Dictionary) -> void:
	var f := ActFeel.preset("painted")
	check(f.problems().is_empty() and f.size.y >= 220 and f.size.y <= 260, "the painted hero is %d px tall, without problems %s" % [f.size.y, f.problems()])
	for what: String in ["run", "jump", "reach"]:
		var small: Array = ActFeel.names().map(func(n: String) -> float: return all[n][what])
		small.sort()
		var it: float = all.painted[what]
		check(it >= small[0] and it <= small[-1] * 1.05, "%s: %.2f body heights, the small heroes %.2f to %.2f" % [what, it, small[0], small[-1]])


## Up and hit: the foe goes up as high as the hero can jump after it.
func _launched() -> void:
	map = ActMap.make(range(17).map(func(_i: int) -> String: return ".".repeat(30)) + ["#".repeat(30)], 64)
	root.add_child(map)
	hero = ActHero.new()
	root.add_child(hero)
	hero.set_feel(ActFeel.preset("painted"))
	hero.control = func() -> int: return bits
	hero.place(Vector2(600, 17 * 64))
	var foe := ActFoe.make("walker", {"size": Vector2i(120, 200), "hp": 999, "pull": 2.0, "fall_max": 46.0, "speed": 0.0, "touch": false, "rest": 999, "sight": 0})
	root.add_child(foe)
	foe.place(Vector2(780, 17 * 64))
	await frames(5)
	bits = ActInput.UP | ActInput.ATTACK
	await frames(3)
	bits = 0
	var top := foe.position.y
	for i in 60:
		await physics_frame
		top = minf(top, foe.position.y)
	var high := (17 * 64 - top) / hero.size.y
	check(high > 1.4 and high < 2.0, "the launcher lifts a foe %.2f body heights, the hero jumps %.2f" % [high, hero.feel.in_bodies().jump])
	foe.free()
	hero.free()
	map.free()
	await frames(1)


func _scaled(k: float) -> void:
	var a := ActFeel.preset("blade")
	var b := a.scaled(k)
	var one := a.in_bodies()
	var other := b.in_bodies()
	for what: String in one:
		near(other[what] / one[what], 1.0, 0.03, "%.1f times as tall: %s in body heights is the same" % [k, what])
	var tile := roundi(16 * k)
	var did_a := await _play(a, 16)
	var did_b := await _play(b, tile)
	near(did_b.jump / did_a.jump, 1.0, 0.03, "%.1f times as tall, played: the same jump" % k)
	check(absi(did_a.steps - did_b.steps) <= 1, "in the same time: %d and %d steps (whole pixels hide the last bit of a small jump)" % [did_a.steps, did_b.steps])
	var cut: ActAttack = a.attacks.slash_1
	var big: ActAttack = b.attacks.slash_1
	near(float(big.hit(null, 1).knock) / cut.hit(null, 1).knock, k, 0.01, "its blow pushes %.1f times as far" % k)
	check(big.startup == cut.startup and big.hit(null, 1).freeze == cut.hit(null, 1).freeze and big.damage == cut.damage and a.attacks.slash_1.box == ActFeel.preset("blade").attacks.slash_1.box, "steps, freeze and damage stay, and so does the small one")
	near(float(b.gun.charged.speed) / a.gun.charged.speed, k, 0.01, "its shots too")
