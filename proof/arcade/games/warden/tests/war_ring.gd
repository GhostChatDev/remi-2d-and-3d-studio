class_name WarRing
extends TestKit
## A flat floor with a hero and whatever a test wants, without the island. The tests of single rules stand here.

var inp := WarInput.new()
var fight := WarFight.new()
var hero: WarHero
var shots: WarShots
var world := Node3D.new()
var solids := StaticBody3D.new()
var said: Array = []                 ## every event: [step, what, more]
var now: int = 0


func make_ring() -> void:
	WarInput.add_actions()
	WarClips.install()
	ActStep.reset()
	SndBox.set_volume("Sfx", 0.0)
	root.add_child(world)
	solids.collision_layer = WarWorld.LAYER
	solids.add_to_group("war_walk")
	world.add_child(solids)
	block(Vector3(0, 99.5, 0), Vector3(80, 1, 80))
	hero = WarHero.new()
	world.add_child(hero)
	hero.born()
	hero.game = fight
	fight.hero = hero
	hero.global_position = Vector3(0, 100.05, 0)
	hero.did.connect(func(what: String, _at: Vector3, more: Dictionary) -> void: said.append([now, what, more]))
	shots = WarShots.new()
	shots.game = fight
	shots.land = func(_at: Vector3) -> float: return 100.0
	world.add_child(shots)
	var walk := NavigationRegion3D.new()
	var mesh := NavigationMesh.new()
	mesh.vertices = PackedVector3Array([Vector3(-39, 100, -39), Vector3(39, 100, -39), Vector3(39, 100, 39), Vector3(-39, 100, 39)])
	mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	walk.navigation_mesh = mesh
	world.add_child(walk)
	NavigationServer3D.map_set_use_async_iterations(walk.get_navigation_map(), false)
	await frames(3)
	fight.space = world.get_world_3d().direct_space_state
	await go(20)


func block(mid: Vector3, size: Vector3) -> void:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	c.position = mid
	solids.add_child(c)


func foe(kind: String, at: Vector3, awake: bool = true) -> WarFoe:
	var data: Dictionary = WarData.BOSS if kind == "boss" else WarData.FOES[kind]
	var f: WarFoe = WarFoe.make(kind, data, WarClips.looks()[kind])
	f.game = fight
	f.shots = shots
	world.add_child(f)
	f.put(at, WarActor.yaw_to(-at * Vector3(1, 0, 1)))
	f.did.connect(func(what: String, _at: Vector3, more: Dictionary) -> void: said.append([now, what, more]))
	fight.foes.append(f)
	if awake:
		f.enter("ring")
	return f


func clear() -> void:
	for f: WarActor in fight.foes:
		f.queue_free()
	fight.foes.clear()
	fight.tokens.clear()
	fight.most_seen = 0
	shots.clear()
	said.clear()
	ActStep.reset()
	inp.forget()
	hero.rest_up()
	hero.enter("free")
	hero.lock = null
	hero.global_position = Vector3(0, 100.05, 0)
	hero.speed = Vector3.ZERO
	hero.knock = Vector3.ZERO
	hero.yaw = 0.0
	hero.safe = 0
	await go(12)


## The same order as in the game.
func go(n: int, each: Callable = Callable()) -> void:
	for i in n:
		await physics_frame
		now += 1
		var runs: bool = ActStep.running()
		inp.step(not runs)
		if runs:
			fight.step()
			hero.step(inp, 0.0)
			for f: WarActor in fight.foes.duplicate():
				(f as WarFoe).step()
			shots.step()
		if each.is_valid():
			each.call()


func press(a: String, n: int = 2) -> void:
	Input.action_press(a)
	await go(n)
	Input.action_release(a)


func count(what: String) -> int:
	return said.filter(func(e: Array) -> bool: return e[1] == what).size()


## A foe that does exactly this attack now.
func make_strike(f: WarFoe, a: Dictionary) -> void:
	fight.tokens[f as WarActor] = fight.steps
	f.blow(a)
