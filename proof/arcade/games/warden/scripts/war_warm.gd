class_name WarWarm
extends RefCounted
## Shows every kind of material once behind the loading picture. The first time a shader is drawn it is compiled, and that must not
## happen in the middle of a fight.

static var shown: int = 0            ## things warmed up, for the test
static var worst_ms: float = 0.0     ## longest frame meanwhile


static func run(g: WarGame) -> void:
	var tree: SceneTree = g.get_tree()
	var holder := Node3D.new()
	g.stage.add_child(holder)
	var at: Vector3 = g.camera.eye.global_position - g.camera.eye.global_basis.z * 3.0
	shown = 0
	var fighters: Array = WarData.FOES.keys() + ["boss"]
	for i in fighters.size():
		var data: Dictionary = WarData.BOSS if fighters[i] == "boss" else WarData.FOES[fighters[i]]
		var f: WarFoe = WarFoe.make(fighters[i], data, WarClips.looks()[fighters[i]])
		holder.add_child(f)
		f.position = at + g.camera.eye.global_basis.x * (i - 2.5) * 0.7
		f.attack = {"clip": "sword_1", "startup": 1, "active": 4, "recovery": 1}
		f.st = "attack"
		for n in 4:
			f.t = 1 + n
			f.show_attack()
		shown += 1
	for call: Callable in [
			func() -> void: g.shots.bolt(at, Vector3.UP, null, {}), func() -> void: g.shots.wave(at, Vector3.RIGHT, {}),
			func() -> void: g.shots.ring(at, 1.0, {}), func() -> void: g.shots.sky(at, {})]:
		call.call()
		shown += 1
	for kind: String in WarFx.KINDS:
		g.fx.burst(kind, at, Vector3.ZERO, 0.2)
	g.fx.shine(at, Color.WHITE, 1.0, 3)
	g.hero.sail.visible = true
	g.wall.visible = true
	g.fx.step()
	# also the light of every place: another list of lights is another variant of the shader
	for mood: String in ["cave", "crown", "dawn", "shore"]:
		g.world.mood.jump_to(mood)
		for n in 2:
			var from: int = Time.get_ticks_usec()
			await tree.process_frame
			worst_ms = maxf(worst_ms, (Time.get_ticks_usec() - from) / 1000.0)
	g.shots.clear()
	g.wall.visible = false
	g.hero.sail.visible = false
	holder.queue_free()
