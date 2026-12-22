extends TestKit
## In the games: the streak of every blow lies on the way that the blade of the baked pictures goes, up to its tip; it is not there
## before the blow counts; and no wind-up shows the blade in the foe already.

const ON_WAY: float = 0.5            # of the streak, at least, lies where the blade passed (a tenth of the body wider)
const LIGHT: Array[String] = ["great"]     # a charged slash: its light reaches farther than the blade, as its box does


func run() -> void:
	var courier := BlaHero.sheet()
	var blows: Array = []
	for id: String in BlaFx.SMEARS:
		blows.append([id, BlaFeel.make().attacks[id], BlaFx.SMEARS[id]])
	check(blows.size() == 7, "%d blows of the courier's blade have a streak" % blows.size())
	_look_at("the courier", courier, blows)
	var feel := ActFeel.new()
	CasArms.teach(feel)
	blows = []
	for id: String in feel.attacks:
		if CasHeroView.SMEARS.has(CasArms.of_attack(id)):
			blows.append([id, feel.attacks[id], CasHeroView.SMEARS[CasArms.of_attack(id)]])
	check(blows.size() == 20, "%d blows of the warden's arms have a streak" % blows.size())
	_look_at("the warden", SprSheet.open("res://games/castle/art/hero"), blows)
	await _in_play()


func _look_at(who: String, art: SprSheet, blows: Array) -> void:
	var image := art.texture.get_image()
	image.decompress()
	var off: Array[String] = []
	var short: Array[String] = []
	var early: Array[String] = []
	var old: Array[String] = []
	var box: Array[String] = []
	for b: Array in blows:
		var a: ActAttack = b[1]
		var name := "%s (%s)" % [b[0], a.clip]
		if not art.ways.has(a.clip):
			old.append(name + " has no way")
			continue
		var tip := art.blade(a.clip, 0.0)[0]
		# the picture of the contact really has something there: the ways belong to these pictures
		if not _drawn(image, art.numbers(a.clip, "active", 0.0), tip):
			old.append("%s: nothing at the tip %s" % [name, tip])
		var last := art.place(a.clip, "startup", 1.0) - 1.0
		if art.blade(a.clip, last)[0].distance_to(tip) < art.height_px * 0.25:
			early.append("%s: %.0f px before the contact" % [name, art.blade(a.clip, last)[0].distance_to(tip)])
		var band := SprSmear.shape(art, a.clip, 0, a.active, b[2])
		var on := _on_way(art, a.clip, band)
		if on < ON_WAY and not b[0] in LIGHT:
			off.append("%s: %.0f %%" % [name, on * 100])
		var gap := INF
		var front := tip.x
		for p in band:
			gap = minf(gap, Geometry2D.get_closest_point_to_segment(tip, p[0], p[1]).distance_to(tip))
			front = maxf(front, maxf(p[0].x, p[1].x))
		if gap > art.height_px * 0.12:
			short.append("%s: %.0f px" % [name, gap])
		if absf(front - a.box.end.x) > art.height_px * 0.25:
			box.append("%s: seen %.0f, hits %d" % [name, front, a.box.end.x])
		if not SprSmear.shape(art, a.clip, -1, a.active, b[2]).is_empty() or not SprSmear.shape(art, a.clip, SprSmear.steps(a.active, b[2]), a.active, b[2]).is_empty():
			early.append(name + ": a streak before the blow, or one that never ends")
	check(old.is_empty(), "%s: the ways are those of the pictures %s" % [who, old])
	check(early.is_empty(), "%s: no wind-up shows the blow already %s" % [who, early])
	check(off.is_empty(), "%s: the streaks lie on the way of the blade %s" % [who, off])
	check(short.is_empty(), "%s: and reach its tip %s" % [who, short])
	check(box.is_empty(), "%s: what is seen reaches as far as what hits %s" % [who, box])


func _drawn(image: Image, f: Array, at: Vector2) -> bool:
	for y in range(-3, 4):
		for x in range(-3, 4):
			var p := Vector2i(at.round()) + Vector2i(x, y) + Vector2i(int(f[4]), int(f[5]))
			if Rect2i(0, 0, f[2], f[3]).has_point(p) and image.get_pixelv(p + Vector2i(int(f[0]), int(f[1]))).a > 0.5:
				return true
	return false


## The part of the streak, 0..1, that is nearer than a tenth of the body to a place where the blade was.
func _on_way(art: SprSheet, clip: String, band: Array[PackedVector2Array]) -> float:
	var near_by := art.height_px * 0.1
	var steel: Array[PackedVector2Array] = []
	for i in 41:
		steel.append(art.blade(clip, lerpf(art.ways[clip][0][0], 0.0, i / 40.0)))
	var all := 0
	var on := 0
	for y in range(-100, 20):
		for x in range(-70, 90):
			var p := Vector2(x + 0.5, y + 0.5)
			var inside := false
			for i in band.size() - 1:
				if Geometry2D.point_is_inside_triangle(p, band[i][0], band[i + 1][0], band[i + 1][1]) or Geometry2D.point_is_inside_triangle(p, band[i][0], band[i + 1][1], band[i][1]):
					inside = true
					break
			if inside:
				all += 1
				on += int(steel.any(func(s: PackedVector2Array) -> bool: return Geometry2D.get_closest_point_to_segment(p, s[0], s[1]).distance_to(p) <= near_by))
	return float(on) / maxi(all, 1)


## The courier strikes three times: the clock of each streak is that of her blow, also through the freeze of a hit.
func _in_play() -> void:
	var world := Node2D.new()
	root.add_child(world)
	world.add_child(ActMap.make(["....................", "....................", "....................", "....................", "####################"]))
	var hero := BlaHero.new()
	var fx := BlaFx.new()
	hero.fx = fx
	world.add_child(fx)
	world.add_child(hero)
	hero.place(Vector2(60, 64))
	hero.control = func() -> int: return ActInput.ATTACK if Engine.get_physics_frames() % 6 < 2 else 0
	var bad: Array[String] = []
	var seen := {}
	for i in 90:
		await frames(1)
		if i % 17 == 0:
			ActStep.freeze(3)
		if hero.st != "attack" or fx.arcs.is_empty() or fx.arcs[-1].name != hero.attack.name:
			continue
		seen[hero.attack.name] = true
		if fx.arcs[-1].t != hero.t - hero.attack.startup:
			bad.append("%s step %d: streak %d" % [hero.attack.name, hero.t - hero.attack.startup, fx.arcs[-1].t])
	check(seen.size() == 3 and bad.is_empty(), "the clock of the streak is that of the blow in %s: %s" % [seen.keys(), bad.slice(0, 5)])
	world.free()
