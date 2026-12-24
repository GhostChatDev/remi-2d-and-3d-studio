extends TestKit
## Mote's moods: each has a look of its own, the fight wakes them, a talk goes before the fight. Needs the kits action, combo, paint, world. No screen.

const TILE: int = 64

var scene: CmbScene
var hero: CmbHero


func run() -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	var lines: Array = range(16).map(func(_i: int) -> String: return ".".repeat(300))
	scene = CmbScene.make(stage, ActMap.make(lines + ["#".repeat(300)], TILE), {"feel": false, "camera": false})
	hero = scene.hero
	hero.control = func() -> int: return 0
	hero.place(Vector2(6000, 1024))
	MapFoeCrowd.lead(scene)
	await _mote()
	scene.world.free()


func _go(n: int) -> void:
	for i in n:
		await physics_frame


func _mote() -> void:
	var skin := MapMote.wear(scene.mote)
	var me := MapMote.of(skin)
	check(me != null, "Mote has moods of her own")
	await _go(30)
	var poses := {}
	for m: String in MapMote.book().moods:
		me.feels(m, 60)
		await _go(50)
		check(me.now == m, "she feels " + m)
		poses[m] = _turns(me)
	for a: String in poses:
		for b: String in poses:
			if a < b:
				check(poses[a] - poses[b] != Vector4.ZERO and (poses[a] - poses[b]).length() > 0.12, "%s does not look like %s" % [a, b])
	me.feels("")
	await _go(3)
	check(me.now == "calm", "she is calm again")
	var f := MapFoe.put(scene, "nibbler", hero.position + Vector2(300, 0))
	await _go(3)
	check(me.now == "brave", "a foe near makes her brave: " + me.now)
	hero.hp -= 5
	await _go(2)
	check(me.now == "scared", "when he is hit she is scared")
	me.feels("offended", 40)
	await _go(3)
	check(me.now == "offended", "a talk goes before the fight")
	f.free()
	var warned := false
	for what: String in MapMote.book().when:
		warned = warned or not (MapMote.book().moods as Dictionary).has(MapMote.book().when[what][0])
	check(not warned, "every mood that is woken is known")


## Lids, brows, feelers, light.
func _turns(me: MapMote) -> Vector4:
	return Vector4(float(me._k.lids[0]), float(me._k.brows[0]), float(me._k.feel[0]) / 40.0, me.light)
