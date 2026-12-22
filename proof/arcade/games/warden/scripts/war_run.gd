class_name WarRun
extends RefCounted
## One run of the game: everything that belongs to it is made anew from what is saved. After a death, after "New watch" and at the start.


static func build(g: WarGame) -> void:
	for n: Node in g.stage.get_children():
		g.stage.remove_child(n)
		n.queue_free()
	g.fallen.clear()
	g.fight = WarFight.new()
	g.fight.camera = g.camera.eye
	g.fight.space = g.world.get_world_3d().direct_space_state
	g.hero = WarHero.new()
	g.stage.add_child(g.hero)
	g.hero.born()
	g.hero.game = g.fight
	g.hero.did.connect(g._on_did)
	g.fight.hero = g.hero
	g.shots = WarShots.new()
	g.shots.game = g.fight
	g.stage.add_child(g.shots)
	g.shots.did.connect(g._on_did)
	g.things = WarThings.new()
	g.things.hero = g.hero
	g.things.fight = g.fight
	g.things.world = g.world
	g.stage.add_child(g.things)
	g.things.did.connect(g._on_did)
	g.things.build(g.save)
	give_powers(g)
	_at_hearth(g)
	wake_foes(g)


## What embers and shards give.
static func give_powers(g: WarGame) -> void:
	g.hero.can_glide = "sail" in g.save.embers
	g.hero.burning = "edge" in g.save.embers
	g.hero.flasks_most = int(WarData.HERO.flasks) + (2 if "draught" in g.save.embers else 0)
	g.hero.hp_most = int(WarData.HERO.hp) + int(WarData.HERO.shard_hp) * g.save.shards.size()


static func _at_hearth(g: WarGame) -> void:
	var at: Vector3 = WarSpots.place(WarSpots.START)
	var yaw: float = 0.0
	for h: Array in WarSpots.HEARTHS:
		if h[0] == g.save.hearth:
			yaw = deg_to_rad(h[2])
			at = WarSpots.place(h[1]) + Vector3(sin(yaw), 0, cos(yaw)) * 1.7
	g.hero.position = at + Vector3(0, 0.15, 0)
	g.hero.yaw = yaw
	g.hero.speed = Vector3.ZERO
	g.hero.velocity = Vector3.ZERO
	g.hero.safe_spots.clear()
	g.hero.safe_spots.append(g.hero.position)
	g.hero.rest_up()
	g.hero.enter("free")
	g.camera.jump_to(g.hero)
	g.place = WarIsle.place(g.hero.position)
	g.world.mood.jump_to(g.place)


## All foes stand up again, the great ones only until they have fallen once.
static func wake_foes(g: WarGame) -> void:
	for f: WarActor in g.fight.foes:
		f.queue_free()
	g.fight.foes.clear()
	g.fight.tokens.clear()
	for r: WarRagdoll in g.fallen:
		r.queue_free()
	g.fallen.clear()
	g.shots.clear()
	for i in WarSpots.FOES.size():
		var f: Array = WarSpots.FOES[i]
		if not i in g.save.fallen:
			add_foe(g, f[0], WarData.FOES[f[0]], WarSpots.foe_place(f), deg_to_rad(f[3])).set_meta("number", i)
	g.boss = add_foe(g, "boss", WarData.BOSS, WarSpots.BOSS, PI) as WarBoss
	g.boss.enter("talk")
	g.boss.phase_changed.connect(func(_n: int) -> void: g.fx.burst("ember", g.boss.global_position + Vector3(0, 1.5, 0), Vector3.UP, 3.0))
	close_arena(g, false)


static func add_foe(g: WarGame, kind: String, data: Dictionary, at: Vector3, yaw: float) -> WarFoe:
	var foe: WarFoe = WarFoe.make(kind, data, WarClips.looks()[kind])
	foe.game = g.fight
	foe.shots = g.shots
	g.stage.add_child(foe)
	foe.put(at, yaw)
	foe.did.connect(g._on_foe.bind(foe))
	g.fight.foes.append(foe)
	return foe


## A wall of mist shuts the arena while the last warden fights.
static func close_arena(g: WarGame, on: bool) -> void:
	g.boss_on = on
	g.wall.visible = on
	g.wall.collision_layer = WarWorld.LAYER if on else 0
