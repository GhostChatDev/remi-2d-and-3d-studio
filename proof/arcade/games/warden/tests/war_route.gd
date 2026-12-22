class_name WarRoute
extends RefCounted
## The way through the island for the bot, in three parts. Each part starts where the one before ended and gives back true at its goal.
## If she falls she does what a player does: she stands up at the hearth and goes on with what is still missing.

var b: WarBot
var g: WarGame


func _init(bot: WarBot) -> void:
	b = bot
	g = bot.g


static func ground(x: float, z: float) -> Vector3:
	return WarSpots.place(Vector3(x, WarSpots.G, z))


static func cave(x: float, z: float) -> Vector3:
	return WarSpots.place(Vector3(x, WarSpots.C, z))


## Runs `part` again after a fall, at most `tries` times.
func _again(goal: Callable, part: Callable, tries: int = 7) -> bool:
	for i in tries:
		if goal.call():
			return true
		while g.mode != WarGame.Mode.PLAY:
			await b.step()
		await part.call()
		b.let_go()
		if not goal.call():
			b.note("once more")
	return goal.call()


## Presses through whatever is being said.
func listen() -> void:
	while g.mode == WarGame.Mode.TALK:
		if b.steps % 12 == 0:
			b.tap("war_ok")
		await b.step()
	await b.wait(4)


func shore() -> bool:
	if not await _again(func() -> bool: return "ferry" in g.save.lit, func() -> void:
			await b.go(ground(1.5, 11.4))
			await b.rest("ferry")):
		return false
	b.note("ferry hearth")
	await b.go(ground(-3.8, 9.6), 0.5)
	if await b.use("person", "maud"):
		await listen()
	if not await _again(func() -> bool: return "sail" in g.save.embers, _chapel):
		return false
	b.note("ember of dawn")
	if not await _again(func() -> bool: return "tide" in g.save.opened, _tide):
		return false
	b.note("bridge down")
	return await _again(func() -> bool: return "hall" in g.save.lit, func() -> void:
		if b.at().z > -20.0:
			await b.go(ground(10.0, -6.4), 0.6)
			await b.straight(Vector3(10.0, 2.4, -24.5), 0.8, 400)
		await b.go(cave(-5.4, -57.0))
		await b.rest("hall"))


func _chapel() -> void:
	if not await b.go(Vector3(-28.4, 3.6, 4.9), 0.5):
		return
	if not await b.climb(Vector3.FORWARD, 2.2):
		return
	if not await b.climb(Vector3.FORWARD, 2.2):
		return
	if not await b.climb(Vector3.FORWARD, 2.2):
		return
	await b.straight(Vector3(-29.8, 11.5, -0.8), 0.4, 120)
	await b.wait(10)


func _tide() -> void:
	if b.at().z > -20.0:
		if b.at().y > 5.5:
			await b.straight(Vector3(-22.0, 3.6, 3.0), 1.0, 400)
		if not await b.go(ground(3.0, 4.2), 0.5):
			return
		await b.straight(Vector3(3.0, 6.2, -6.4), 0.5, 300)
		if not await b.glide(Vector3(6.0, 2.2, -27.5), 1.6):
			return
	await b.go(ground(12.4, -25.4), 0.6)
	await b.use("lever", "tide")
	await b.wait(90)


func deep() -> bool:
	await b.go(cave(-9.0, -55.2), 0.6)
	if await b.use("person", "pell"):
		await listen()
	if not await _again(func() -> bool: return "west" in g.save.opened, _key):
		return false
	b.note("west gate")
	if not await _again(func() -> bool: return "draught" in g.save.embers, func() -> void:
			await b.go(cave(-20.0, -66.0), 1.0)
			await b.go(cave(-28.4, -72.0), 0.5)
			await b.straight(cave(-29.5, -73.0), 0.4, 200, true)
			await b.wait(10)):
		return false
	b.note("ember of noon")
	return await _again(func() -> bool: return "crown" in g.save.lit, func() -> void:
		if not await _up(Vector3(8.0, 23.0, -92.0)):
			return
		await b.go(ground(11.6, -92.0), 0.7)
		await b.rest("crown"))


func _key() -> void:
	var t: WarThings.Thing = g.things.get_thing("key", "")
	if "witch" in _awake_near():
		await b.go(cave(17.0, -64.0), 1.5)
	if not await b.go(cave(4.6, -60.6), 0.8):
		return
	var stone: Vector3 = t.body.global_position
	if stone.distance_to(Vector3(9, -3, -63)) < 2.5:
		await b.straight(stone, 1.2, 300, true)
	else:
		await b.go(stone, 1.2)
	if not await b.use("key", ""):
		return
	await b.straight(cave(4.2, -61.4), 0.8, 300)
	await b.go(cave(-5.4, -65.2), 0.5, 1200, false)
	b.lean(cave(-6.4, -65.6) - b.at())
	await b.wait(3)
	b.lean(Vector3.ZERO)
	b.tap("war_use")
	await b.wait(120)


## Out of the deep to the Crown, also after a step too far into the shaft.
func _up(out: Vector3) -> bool:
	if b.at().y > 15.0:
		return true
	return await b.go(cave(1.0, -89.5), 0.8, 4000) and await rise(Vector3(0.0, 0.0, -94.0), 24.6, out)


## Into a column of wind, up to a height, and out of it to a place at the side.
func rise(foot: Vector3, high: float, out: Vector3) -> bool:
	for i in 900:
		b.lean(foot - b.at(), clampf(b.far(foot), 0.0, 1.0))
		if b.g.hero.is_on_floor() and b.far(foot) < 1.4 and i % 50 == 20:
			Input.action_press("war_jump")
		elif b.g.hero.is_on_floor() and i % 50 == 45:
			Input.action_release("war_jump")
		await b.step()
		if b.at().y > high or not b.alive():
			break
	return b.alive() and await b.glide(out, 2.0, 500)


func crown() -> bool:
	if not await _again(func() -> bool: return "edge" in g.save.embers, _belfry):
		return false
	b.note("ember of dusk")
	if not await _again(func() -> bool: return "beacon" in g.save.opened, func() -> void:
			if not await _over_rift():
				return
			await b.go(Vector3(0.0, 25.0, -133.0), 0.8)
			await b.use("gate", "beacon")
			await b.wait(100)):
		return false
	b.note("beacon gate")
	return await _again(func() -> bool: return g.mode == WarGame.Mode.ENDING, func() -> void:
		if not await _over_rift():
			return
		if not await b.go(Vector3(0.0, 30.1, -147.4), 0.8):
			return
		await b.straight(Vector3(0.0, 30.1, -152.0), 0.8, 200)
		await listen()
		await b.fight()
		while g.mode == WarGame.Mode.TALK:
			await listen(), 12)


func _over_rift() -> bool:
	if b.at().z < -108.0:
		return true
	if not await _up(Vector3(-9.0, 23.0, -92.0)) or not await b.go(ground(-7.0, -96.4), 0.5):
		return false
	await b.straight(Vector3(-7.0, 23.4, -101.6), 0.4, 200)
	await b.glide(Vector3(-7.0, 23.4, -109.5), 1.2, 300)
	return b.alive() and b.at().z < -106.0


func _belfry() -> void:
	if not await _over_rift():
		return
	if not await b.go(ground(-20.0, -114.0), 0.8):
		return
	await b.straight(ground(-26.0, -114.0), 0.6, 300)
	if await rise(Vector3(-26.0, 0.0, -114.0), 34.6, Vector3(-26.0, 33.5, -110.6)):
		await b.wait(10)


## Who still stands around the lake.
func _awake_near() -> Array:
	var out: Array = []
	for f: WarActor in g.fight.foes:
		if f.global_position.distance_to(cave(9.0, -63.0)) < 18.0:
			out.append((f as WarFoe).kind)
	return out


# ---------------------------------------------------------------- off the way

## The four hidden shards, each from the hearth that lies nearest.
func shard(id: String) -> bool:
	return await _again(func() -> bool: return id in g.save.shards, Callable(self, "_shard_" + id), 5)


## Off the chapel tower with the sail, to the stack in the sea.
func _shard_stack() -> void:
	if not await b.go(Vector3(-28.4, 3.6, 4.9), 0.5):
		return
	for i in 3:
		if not await b.climb(Vector3.FORWARD, 2.2):
			return
	await b.glide(Vector3(-44.0, 5.2, 15.0), 1.6)
	await b.straight(Vector3(-44.0, 5.2, 15.0), 0.6, 120)
	await b.wait(5)
	if b.at().x < -40.0:                                     # home the short way: through the water
		await b.straight(Vector3(-30.0, 0.0, 15.0), 1.0, 200)


## The great stone to the wreck, up on it, up on the deck.
func _shard_wreck() -> void:
	await b.go(ground(20.6, 8.4), 0.6)
	var stone: RigidBody3D = null
	for t: WarThings.Thing in g.things.all:
		if t.kind == "block":
			stone = t.body
	for i in 400:
		if stone.global_position.x > 24.3 or not b.alive():
			break
		b.lean(Vector3(1.0, 0, clampf(stone.global_position.z - b.at().z, -0.5, 0.5)))
		await b.step()
	b.let_go()
	if await b.climb(Vector3.RIGHT, 1.3) and await b.climb(Vector3(1, 0, -0.3), 1.6):
		await b.straight(Vector3(28.0, 6.4, 5.0), 0.7, 200)
	await b.wait(5)


func _shard_nook() -> void:
	if not await b.go(cave(13.0, -67.0), 0.8, 4000):
		return
	for i in 12:
		b.lean(cave(17.0, -72.0) - b.at())
		b.tap("war_light")
		await b.wait(26)
	await b.straight(cave(17.0, -72.6), 0.8, 300, true)
	await b.straight(cave(19.4, -76.4), 0.6, 300, true)
	await b.wait(5)


## Under the west edge of the Crown; the wind there brings her back up.
func _shard_ledge() -> void:
	if not await _up(Vector3(-9.0, 23.0, -90.0)):
		return
	if not await b.go(ground(-34.0, -80.0), 1.0):
		return
	await b.glide(Vector3(-42.0, 16.8, -80.0), 1.4)
	await b.straight(Vector3(-41.4, 16.8, -79.0), 0.6, 120)
	await b.wait(5)
	await rise(Vector3(-42.6, 0.0, -80.9), 25.6, Vector3(-33.0, 23.0, -80.0))


## The two other short cuts, each opened from its far side.
func lever(id: String) -> bool:
	return await _again(func() -> bool: return id in g.save.opened, func() -> void:
		if id == "rift" and not await _over_rift():
			return
		await b.go(ground(17.6, -110.6) if id == "rift" else Vector3(27.4, 2.35, -38.4), 0.8, 4000)
		await b.use("lever", id)
		await b.wait(100), 4)
