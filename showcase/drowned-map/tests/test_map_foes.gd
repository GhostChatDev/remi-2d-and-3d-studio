extends TestKit
## The rules of the foes of the first ten minutes: numbers without slips, sizes, how they bite and hop back, dive in a bow, keep apart, take turns, follow the old one and run when he falls and how they
## end as paper. Needs the kits action, combo, paint, world. No screen.

const TILE: int = 64
const TALL: float = 240.0
const KINDS: Array[String] = ["nibbler", "nibbler_long", "nibbler_small", "old_nibbler", "flitter", "flitter_pale"]
const LEAST_APART: float = 0.20            # body heights between the middles of two who stand
const PICTURE_MEMORY: int = 45             # MB for a crowd of eight, their paint counted once

var scene: CmbScene
var hero: CmbHero
var crowd: MapFoeCrowd
var bits: int = 0


func run() -> void:
	_book()
	_figures()
	_stage()
	await _bites()
	await _small_ones_hop_back()
	await _old_one()
	await _rolls_through()
	await _dives()
	await _is_drawn_in()
	await _hops_up()
	await _keeps_apart()
	await _takes_turns()
	await _brave()
	await _reacts()
	await _paper()
	scene.world.free()


func _book() -> void:
	var words := MapFoe.book()
	var known := CmbFoe.kinds(MapFoe.file())
	for k in KINDS:
		check(known.has(k), "foes.json knows " + k)
		check(words.manners.has(k), "and its manners")
	for k: String in words.mix:
		check(known.has(k) and not known[k].get("flies", false), "the mix names a foe that walks: " + k)
	for k in KINDS:
		for word: String in known[k]:
			check(CmbWords.FOE.has(word) or word == "say", "%s: \"%s\" is a word of kit combo" % [k, word])
		for word: String in words.manners[k]:
			check(words.words.manners.has(word), "%s: \"%s\" is told at the end of the file" % [k, word])
	check(int(known.old_nibbler.attack.warn) > int(known.nibbler.attack.warn) * 1.5, "the old one takes longer to strike")
	check(known.old_nibbler.attack.get("pierces_guard", false), "and his bite needs the roll")


func _figures() -> void:
	var paint := 0
	var sizes := {}
	for k in KINDS + (["mote"] as Array[String]):
		var f := PntFigure.open(MapFoe.at_home("art/" + k))
		check(f.is_whole(), "the figure %s is whole" % k)
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MapFoe.at_home("art/%s/figure.json" % k)))
		check(int(data.get("triangles", 0)) <= 16000, "%s has at most 16000 triangles" % k)
		sizes[k] = float(MapFoe.book().manners.get(k, {}).get("figure", 0.0))
		paint += 1
		if k == "mote":
			continue
		for line: String in FileAccess.get_file_as_string(MapFoe.at_home("art/%s/figure.txt" % k)).split("\n"):       # no foe is green
			for part in line.get_slice("//", 0).split(" "):
				var word := part.strip_edges().trim_suffix(",")
				if word.begins_with("#") and word.length() == 7:
					var c := Color(word)
					check(not (c.h > 0.19 and c.h < 0.48 and c.s > 0.15), "%s: %s is not green" % [k, word])
	check(sizes.nibbler_small < sizes.nibbler * 0.8 and sizes.nibbler < sizes.nibbler_long and sizes.nibbler_long < sizes.old_nibbler * 0.7, "three sizes and a big one")


func _stage() -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	var lines: Array = range(16).map(func(i: int) -> String: return ".".repeat(200) + ("#" if i > 13 else ".").repeat(8) + ".".repeat(92))
	scene = CmbScene.make(stage, ActMap.make(lines + ["#".repeat(300)], TILE), {"feel": false, "camera": false})
	hero = scene.hero
	hero.control = func() -> int: return bits
	crowd = MapFoeCrowd.lead(scene)
	check(scene.crowd == crowd and CmbCrowd.current == crowd, "the crowd of the scene is ours")


func _clean(at: float = 6000.0) -> void:
	for f in CmbFoe.all.duplicate():
		f.free()
	bits = 0
	hero.hp = hero.feel.max_hp
	hero.vel = Vector2.ZERO
	hero.hurt.safe = 0
	hero.go("stand")
	hero.place(Vector2(at, 1024))
	hero.facing = 1
	await _go(3)


func _go(n: int, buttons: int = 0) -> void:
	for i in n:
		bits = buttons
		await physics_frame


func _put(which: String, away: float, over: Dictionary = {}) -> MapFoe:
	var f := MapFoe.put(scene, which, hero.position + Vector2(away, -TALL * 1.3 if which.begins_with("flitter") else 0.0), over)
	f.go("move")
	f.rest_left = 0
	return f


func _until(f: MapFoe, state: String, most: int = 600) -> bool:
	for i in most:
		if not is_instance_valid(f):
			return false
		if f.st == state:
			return true
		await physics_frame
	return false


# --- each by itself --------------------------------------------------------------------------------------------------------------------------------

func _bites() -> void:
	await _clean()
	var f := _put("nibbler", 700.0)
	check(await _until(f, "warn"), "a nibbler runs in and warns")
	var from := absf(f.position.x - hero.position.x)
	check(from < TALL * 1.5, "from near: %.2f body heights" % (from / TALL))
	var hp := hero.hp
	check(await _until(f, "recover"), "it bites")
	check(hero.hp < hp and f.got_him, "and hits who stands still, for %d" % (hp - hero.hp))
	check(absf(f.position.x - hero.position.x) > TALL * 0.12, "it does not land in him")
	var after := absf(f.position.x - hero.position.x)
	var high := 0.0
	var open := 0
	while f.st == "recover":
		high = maxf(high, hero.position.y - f.position.y)
		open += int(f.hops_back() < 0.0)
		await physics_frame
	var gone := absf(f.position.x - hero.position.x) - after
	check(gone > TALL * 0.6, "then it hops back %.2f body heights" % (gone / TALL))
	check(high > TALL * 0.15, "in a bow, %.2f high" % (high / TALL))
	check(open >= 18, "it stands open for %d steps before and after" % open)


func _small_ones_hop_back() -> void:
	for k: String in ["nibbler_small", "nibbler_long"]:
		await _clean()
		var f := _put(k, -600.0)
		check(await _until(f, "recover", 900), k + " bites too")
		var x := f.position.x
		await _until(f, "move")
		check(absf(f.position.x - x) > TALL * 0.5, "%s hops back %.2f" % [k, absf(f.position.x - x) / TALL])


func _old_one() -> void:
	await _clean()
	var f := _put("old_nibbler", 760.0)
	check(await _until(f, "roar", 200), "the old one roars when he sees him")
	check(await _until(f, "warn", 900), "then he comes")
	var warned := 0
	while f.st == "warn":
		warned += 1
		await physics_frame
	check(warned >= 50, "his warning is %d steps" % warned)
	var hp := hero.hp
	await _until(f, "recover")
	check(hp - hero.hp >= 12, "his bite costs %d" % (hp - hero.hp))
	check(not f.stuck, "who hit is not stuck")
	hero.place(hero.position + Vector2(TALL * 9.0, 0))
	await _until(f, "warn", 1500)
	hero.place(hero.position + Vector2(TALL * 9.0, 0))        # he bites the ground
	await _until(f, "recover")
	check(f.stuck, "when he hit nobody his teeth stay in the ground")
	var stands := 0
	while f.st == "recover":
		stands += 1
		await physics_frame
	check(stands >= 80, "for %d steps he can be hit" % stands)


func _rolls_through() -> void:
	await _clean()
	var f := _put("old_nibbler", 330.0)
	f._roars = 1
	hero.facing = 1
	var hp := hero.hp
	await _until(f, "warn", 900)
	var long := int(f.pattern.warn)
	while f.st == "warn" and f.t < long - 2:
		await _go(1)
	await _go(1, ActInput.RIGHT)
	await _go(3, ActInput.DASH | ActInput.RIGHT)
	await _go(40, ActInput.RIGHT)
	check(hero.hp == hp, "a roll goes through his bite: %d of %d" % [hero.hp, hp])


func _dives() -> void:
	await _clean()
	var f := _put("flitter", 560.0)
	check(await _until(f, "warn", 900), "a flitter warns in the air")
	await _until(f, "attack")
	var from := f.position
	var low := -INF
	var side := signf(from.x - hero.position.x)
	var bent := 0.0
	var way: Array[Vector2] = []
	while f.st == "attack":
		low = maxf(low, f.position.y)
		way.append(f.position)
		await physics_frame
	for p in way:
		bent = maxf(bent, absf(p.y - lerpf(from.y, way[-1].y, clampf((p.x - from.x) / (way[-1].x - from.x), 0.0, 1.0))))
	check(low > from.y + TALL * 0.5, "it dives %.2f body heights down" % ((low - from.y) / TALL))
	check(way[-1].y < low - TALL * 0.4, "and up again")
	check(signf(way[-1].x - hero.position.x) == -side, "on his other side")
	check(bent > TALL * 0.5, "in a bow")
	check(f.got_him, "it hits who stands still")
	await _until(f, "warn", 900)
	await _until(f, "attack")
	f.got_him = false
	hero.hurt.safe = 0
	var hp := hero.hp
	hero.place(hero.position + Vector2(TALL * 1.6 * f.facing * -1.0, 0))
	await _until(f, "recover")
	check(hero.hp == hp, "who moved is not hit")


## His whirligig turns over his head: a flitter near it can't help it.
func _is_drawn_in() -> void:
	await _clean()
	var f := _put("flitter", 520.0)
	f.rest_left = 100000
	await _go(60)
	var before := f.position.distance_to(hero.position - Vector2(0, TALL * MapFoe.ROTOR))
	for i in 90:
		hero.st = "whirligig"
		hero.vel = Vector2.ZERO
		await physics_frame
	var after := f.position.distance_to(hero.position - Vector2(0, TALL * MapFoe.ROTOR))
	hero.go("stand")
	check(before > TALL * 0.8 and after < TALL * 0.45, "a flitter is drawn into his whirligig: %.2f, then %.2f body heights away" % [before / TALL, after / TALL])


func _hops_up() -> void:
	await _clean(12000.0)
	hero.hp = 100000
	var f := _put("nibbler", 2100.0)
	var up := 0.0
	for i in 700:
		up = maxf(up, 1024.0 - f.position.y)
		await physics_frame
		if f.st == "warn":
			break
	check(up >= 128.0, "a step two tiles high does not hold it back: it was %d px up" % int(up))
	check(absf(f.position.x - hero.position.x) < TALL * 2.6, "and it comes to him, %.1f body heights away" % (absf(f.position.x - hero.position.x) / TALL))


# --- the crowd -------------------------------------------------------------------------------------------------------------------------------------

func _keeps_apart() -> void:
	for many: int in [3, 5, 8]:
		await _clean()
		hero.hp = 100000
		crowd.come(many, [hero.position + Vector2(-900, 0), hero.position + Vector2(900, 0)])
		check(crowd.alive().size() == many, "%d come" % many)
		var hops := 0
		for i in 200:
			await physics_frame
			hops += crowd.alive().filter(func(f: CmbFoe) -> bool: return f.st == "hop").size()
		check(hops <= 34 * 2, "on a flat floor nobody hops about: %d steps in the air" % hops)
		var least := INF
		var bad := 0
		var looked := 0
		for i in 900:
			await physics_frame
			var all_ := crowd.alive().filter(func(f: CmbFoe) -> bool: return f.st in ["move", "warn"])
			for a in all_.size():
				for b in range(a + 1, all_.size()):
					var d := absf(all_[a].position.x - all_[b].position.x) / TALL
					least = minf(least, d)
					looked += 1
					bad += int(d < LEAST_APART)
		check(bad * 200 <= looked, "%d: two stand in each other in %.2f of 100 looks, least %.2f body heights" % [many, 100.0 * bad / maxi(looked, 1), least])


func _takes_turns() -> void:
	await _clean()
	hero.hp = 100000
	crowd.come(8, [hero.position + Vector2(-900, 0), hero.position + Vector2(900, 0)])
	var most := 0
	var began := 0
	var was := {}
	for i in 1500:
		await physics_frame
		var busy := crowd.alive().filter(func(f: CmbFoe) -> bool: return f.st in ["warn", "attack"])
		most = maxi(most, busy.size())
		for f in busy:
			began += int(was.get(f, "") == "move")
		was.clear()
		for f in crowd.alive():
			was[f] = f.st
	check(most <= 2, "of eight at most two strike at a time: %d" % most)
	check(began >= 12, "and they do strike: %d times in 25 seconds" % began)


func _brave() -> void:
	await _clean()
	hero.hp = 100000
	var got := crowd.come(["old_nibbler", "nibbler", "nibbler_small", "nibbler"], [hero.position + Vector2(-800, 0), hero.position + Vector2(800, 0)])
	await _go(30)
	check(crowd.turns == 3 and got[1].brave, "while he stands three may strike, and they are brave")
	got[0].take({"damage": 9999, "weight": "heavy", "dir": 1, "cracks": 99.0, "from": hero})
	got[0].plates = 0.0
	got[0].take({"damage": 9999, "weight": "heavy", "dir": 1, "from": hero})
	await _go(4)
	check(got[0].st == "dead", "he falls")
	check(crowd.turns == 2 and got[1].scared > 60 and not got[1].brave, "then their courage is gone")
	await _go(90)
	var near := INF
	for f in crowd.alive():
		near = minf(near, absf(f.position.x - hero.position.x) / TALL)
	check(near > 1.4, "and they run: the nearest is %.1f body heights away" % near)


# --- being hit -------------------------------------------------------------------------------------------------------------------------------------

func _reacts() -> void:
	for k in KINDS:
		await _clean()
		var f := _put(k, 1500.0, {"hp": 400, "patience": 0})
		f.plates = 0.0
		var poses := {}
		await _go(20)
		for how: Array in [["light", {"weight": "light", "knock": 1.0, "stun": 20}, 8], ["heavy", {"weight": "heavy", "knock": 4.0, "stun": 26}, 8], ["thrown", {"weight": "mid", "knock": 2.0, "lifts": 200.0}, 12], ["juggled", {"weight": "mid", "knock": 1.0, "pop": 120.0}, 10]]:
			if how[0] == "thrown" and f.st != "move":
				await _until(f, "move", 300)
			f.hurt.safe = 0
			f.take((how[1] as Dictionary).merged({"damage": 1, "dir": 1, "from": hero}))
			await _go(how[2])
			poses[how[0]] = [f.st, _pose_of(f)]
		check(poses.light[0] == "stun" and poses.thrown[0] == "fly" and poses.juggled[0] == "fly", "%s staggers, is thrown and juggled" % k)
		check(await _until(f, "down", 400), k + " comes down and lies")
		await _go(10)
		poses["down"] = ["down", _pose_of(f)]
		check(await _until(f, "rise", 200) and await _until(f, "move", 200), k + " gets up")
		f.stagger()
		await _go(12)
		poses["dizzy"] = ["dizzy", _pose_of(f)]
		check(f.st == "dizzy", k + " can be dizzy")
		for a: String in poses:
			for b: String in poses:
				if a < b:
					check(_far(poses[a][1], poses[b][1]) > 0.03, "%s: %s does not look like %s" % [k, a, b])


func _pose_of(f: MapFoe) -> PackedVector3Array:
	return ((f.skin as PntSkin).body.solve.spot as PackedVector3Array).duplicate() if (f.skin as PntSkin).body.solve.spot is PackedVector3Array else PackedVector3Array((f.skin as PntSkin).body.solve.spot)


func _far(a: PackedVector3Array, b: PackedVector3Array) -> float:
	var sum := 0.0
	for i in a.size():
		sum += a[i].distance_to(b[i])
	return sum / a.size()


func _paper() -> void:
	var code := MapFoeSkin.shader().code
	check(code.contains("uniform float burnt") and code.contains("burnt > 0.0") and code.contains("ash > 9.0"), "the shader of the kit takes our paper")
	for heavy: bool in [false, true]:
		await _clean()
		var f := _put("nibbler", 1500.0)
		await _go(5)
		f.take({"damage": 999, "weight": "heavy" if heavy else "light", "dir": 1, "knock": 3.0, "push": Vector2(1, -0.2), "from": hero})
		await _go(30)
		var dress := f.get_node("dress") as MapFoeSkin
		check(dress.halves.size() == (2 if heavy else 0), "a heavy blow tears it, a light one does not" if heavy else "a light blow leaves it whole")
		check(float(dress.paper.get_shader_parameter("burnt")) > 0.1, "it burns")
		check(not scene.world.get_children().any(func(n: Node) -> bool: return n is PntLeaves), "no leaves of the kit")
		await _go(60)
		check(not is_instance_valid(f), "and is gone")
		await _go(80)
		check(not scene.world.get_children().any(func(n: Node) -> bool: return n is MapFoeScraps), "its scraps too")
	await _clean()
	crowd.come(8, [hero.position + Vector2(-900, 0), hero.position + Vector2(900, 0)])
	await _go(2)
	var bytes := 0
	for f in crowd.alive():
		bytes += (f.skin as PntSkin).body.memory()
	check(bytes / 1048576 <= PICTURE_MEMORY, "eight take %d MB of pictures" % (bytes / 1048576))
