class_name WarRuins
extends RefCounted
## What stands on the island: walls, towers, trees, glowing plants. Only things that never move; the rest is in war_spots.gd.

const STONE := Color(0.66, 0.62, 0.56, 0.8)
const STONE_COLD := Color(0.58, 0.57, 0.58, 0.7)
const STONE_DARK := Color(0.60, 0.60, 0.65, 0.3)
const FLAG := Color(0.56, 0.54, 0.54, 0.15)
const WOOD := Color(0.42, 0.29, 0.20, 0.2)
const BARK := Color(0.33, 0.25, 0.22, 0.2)
const NEEDLES := Color(0.22, 0.36, 0.30, 0.3)
const RUST := Color(0.62, 0.30, 0.18, 0.0)
const TEAL := Color(0.25, 0.95, 0.85, 0.0)
const VIOLET := Color(0.72, 0.42, 1.0, 0.0)
const AMBER := Color(1.0, 0.72, 0.30, 0.0)

const HEAD_ROOM: float = 2.3         ## metres under the branches of a pine

var b: WarBuild


func _init(build: WarBuild) -> void:
	b = build


static func on_ground(x: float, z: float, lift: float = 0.0) -> Vector3:
	return Vector3(x, WarIsle.ground(x, z) + lift, z)


static func in_cave(x: float, z: float, lift: float = 0.0) -> Vector3:
	return Vector3(x, WarIsle.cave_floor(x, z) + lift, z)


func build_all() -> void:
	_shore()
	_chapel()
	_wreck()
	_gatehouses()
	_cave()
	_crown()
	_beacon()
	_wild()


func _shore() -> void:
	# the boat she came with
	var at: Vector3 = on_ground(4.5, 33.0)
	at.y = maxf(at.y, 0.1)
	for s: float in [-1.0, 1.0]:
		b.box(at + Vector3(s * 0.75, 0.45, 0), Vector3(0.12, 0.7, 3.6), WOOD, Basis(Vector3.BACK, s * -0.3))
		b.box(at + Vector3(s * 0.35, 0.5, -2.1), Vector3(0.12, 0.7, 1.2), WOOD, Basis(Vector3.UP, s * 0.62) * Basis(Vector3.BACK, s * -0.3), false)
	b.box(at + Vector3(0, 0.2, 0), Vector3(1.3, 0.12, 3.6), WOOD.darkened(0.2), Basis.IDENTITY, false)
	b.box(at + Vector3(0, 0.62, 0.4), Vector3(1.4, 0.08, 0.4), WOOD.lightened(0.1), Basis.IDENTITY, false)
	# an old sea wall with an open arch: the first picture of the game leads through it
	b.arch(on_ground(-2.6, 24.0, -0.2), 3.4, 4.4, 1.1, STONE, 8.0)
	b.wall(on_ground(-13.0, 23.0), on_ground(-5.6, 24.4), 2.6, 0.9, STONE, 0.6)
	b.wall(on_ground(0.4, 23.6), on_ground(9.0, 21.0), 2.2, 0.9, STONE, 0.7)
	# ferry court
	var y: float = 2.4
	for i in 10:
		var a: float = TAU * i / 10.0 + 0.2
		var p := Vector3(cos(a) * 8.0, y, 10.0 + sin(a) * 7.6)
		if i in [1, 2, 6, 7]:
			continue
		b.turned(p, [[0, 0.62], [0.3, 0.62], [0.32, 0.45], [b.rng.randf_range(1.6, 4.4), 0.40]], 8, STONE)
	for ring: Array in [[3.4, 0.10], [2.2, 0.20]]:
		b.turned(Vector3(1.5, y - 0.3, 9.0), [[0, ring[0] + 0.1], [0.3 + ring[1], ring[0]]], 14, STONE.lightened(0.06), true)
	# the ferry house
	b.lines = 1.0
	b.block(Vector3(-7.6, y - 0.2, 14.6), Vector3(4.6, 2.9, 0.4), STONE, 40.0)
	b.block(Vector3(-9.4, y - 0.2, 12.0), Vector3(0.4, 2.9, 4.4), STONE, 40.0)
	b.lines = 0.0
	b.box(Vector3(-7.4, y + 3.0, 12.3), Vector3(5.4, 0.22, 3.0), WOOD, Basis(Vector3.UP, deg_to_rad(40.0)) * Basis(Vector3.RIGHT, 0.42), false)
	b.block(Vector3(-5.6, y, 10.6), Vector3(0.24, 2.4, 0.24), WOOD)
	b.block(Vector3(-7.0, y, 12.6), Vector3(1.3, 0.5, 0.6), WOOD, 40.0)
	b.block(Vector3(-8.0, y, 11.0), Vector3(0.8, 0.8, 0.8), WOOD.lightened(0.1), 12.0)
	# the ramp from which one glides over the tide
	b.stairs(Vector3(3.0, 2.5, 3.0), Vector3(3.0, 6.2, -4.4), 3.2, STONE)
	b.lines = 1.0
	b.block(Vector3(3.0, -4.0, -6.8), Vector3(4.2, 10.2, 5.0), STONE)
	b.lines = 0.0
	for s: float in [-1.0, 1.0]:
		b.block(Vector3(3.0 + s * 1.8, 6.2, -8.8), Vector3(0.5, 1.5, 0.5), STONE)
	# the piers of the bridge, near and far
	for z: float in [-9.6, -22.4]:
		for s: float in [-1.0, 1.0]:
			b.block(Vector3(10.0 + s * 2.3, -3.5, z), Vector3(1.0, 8.6 if z > -15.0 else 10.2, 1.4), STONE)
	b.block(Vector3(10.0, -4.0, -9.4), Vector3(3.6, 6.3, 1.4), STONE)
	b.block(Vector3(10.0, -4.0, -22.6), Vector3(3.6, 6.3, 1.4), STONE)


## A broken tower in steps: each step is one climb. At its top lies the first ember.
func _chapel() -> void:
	var y: float = 3.6
	b.lines = 1.0
	b.block(Vector3(-29.0, y - 1.0, 0.0), Vector3(7.4, 3.6, 7.4), STONE)
	b.block(Vector3(-29.4, y + 2.6, -0.4), Vector3(4.9, 2.7, 4.9), STONE.lightened(0.04))
	b.block(Vector3(-29.8, y + 5.3, -0.8), Vector3(2.9, 2.6, 2.9), STONE.lightened(0.08))
	b.lines = 0.0
	b.block(Vector3(-32.0, y + 2.6, 2.8), Vector3(0.9, 2.1, 0.9), STONE, 14.0)
	b.wall(Vector3(-32.0, y, 10.4), Vector3(-19.0, y, 11.0), 3.6, 0.8, STONE, 0.7)
	b.wall(Vector3(-24.0, y, -5.6), Vector3(-17.4, y, -5.2), 3.4, 0.8, STONE, 0.6)
	b.arch(Vector3(-16.6, y - 0.4, 5.4), 3.2, 4.2, 0.9, STONE, 82.0)
	for i in 3:
		for s: float in [0.0, 6.4]:
			b.turned(Vector3(-24.6 + i * 3.0, y, 0.6 + s), [[0, 0.5], [0.25, 0.5], [0.27, 0.36], [b.rng.randf_range(0.7, 3.8), 0.33]], 8, STONE)
	for i in 5:
		b.block(Vector3(b.rng.randf_range(-25, -18), y - 0.1, b.rng.randf_range(2.4, 5.4)), Vector3(1.6, 0.28, 0.5), WOOD, b.rng.randf_range(-30, 30))


func _wreck() -> void:
	var y: float = 2.0
	var turn := Basis(Vector3.UP, 0.35)
	var mid := Vector3(28.0, y, 5.0)
	b.box(mid + Vector3(0, 2.0, 0), Vector3(4.6, 4.4, 8.4), WOOD, turn)
	b.box(mid + Vector3(0, 4.3, 0), Vector3(5.0, 0.2, 8.8), WOOD.lightened(0.12), turn)
	for i in 6:
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = mid + turn * Vector3(s * 2.5, 1.6, -4.0 + i * 1.6)
			b.box(p, Vector3(0.28, 4.6 + 0.5 * (i % 2), 0.34), BARK, turn * Basis(Vector3.BACK, s * -0.16), false)
	b.box(mid + turn * Vector3(0, 7.0, -1.2), Vector3(0.34, 6.4, 0.34), BARK, turn * Basis(Vector3.RIGHT, 0.2))
	b.box(mid + turn * Vector3(0, 8.4, -1.4), Vector3(4.6, 0.2, 0.2), BARK, turn * Basis(Vector3.BACK, 0.25), false)
	b.box(mid + turn * Vector3(0.9, 7.2, -1.35), Vector3(2.2, 2.2, 0.05), Color(0.74, 0.69, 0.58, 0.0), turn * Basis(Vector3.BACK, 0.25), false)


func _gatehouses() -> void:
	# the great gate: stone from the forecourt up to the Crown, with a way through its foot
	b.lines = 1.0
	b.block(Vector3(6.0, 7.6, -39.2), Vector3(10.2, 15.5, 12.2), STONE_COLD)
	for s: float in [-1.0, 1.0]:
		b.block(Vector3(6.0 + s * 3.85, 0.0, -39.2), Vector3(2.5, 7.7, 12.2), STONE_COLD)
		b.block(Vector3(6.0 + s * 4.6, 0.0, -32.6), Vector3(1.9, 17.0, 1.9), STONE)
		b.block(Vector3(6.0 + s * 4.6, 17.0, -32.6), Vector3(2.4, 0.5, 2.4), STONE)
	b.lines = 0.0
	b.block(Vector3(6.0, 1.2, -39.2), Vector3(5.4, 1.0, 13.0), STONE)
	b.stairs(Vector3(6.0, -2.5, -51.6), Vector3(6.0, 2.2, -45.2), 4.4, STONE)
	b.arch(Vector3(6.0, 2.1, -32.8), 4.2, 5.6, 0.9, STONE)
	b.turned(Vector3(6.0, 11.0, -32.9), [[0, 0.0], [0.02, 1.6], [0.3, 1.6]], 3, STONE.lightened(0.1), false)
	b.glow = 1.6
	b.box(Vector3(6.0, 13.2, -32.95), Vector3(0.5, 2.6, 0.3), AMBER, Basis.IDENTITY, false)
	b.glow = 0.0
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(6.0 + s * 2.6, 11.6, -32.95), Vector3(1.0, 4.4, 0.1), Color(0.55, 0.20, 0.17, 0.0), Basis.IDENTITY, false)
	# the small door in the east
	b.lines = 1.0
	b.block(Vector3(27.0, 6.6, -39.2), Vector3(6.6, 16.6, 12.0), STONE_COLD)
	for s: float in [-1.0, 1.0]:
		b.block(Vector3(27.0 + s * 2.35, 0.0, -39.2), Vector3(1.9, 6.7, 12.0), STONE_COLD)
	b.lines = 0.0
	b.block(Vector3(27.0, 1.35, -39.2), Vector3(3.2, 1.0, 13.0), STONE)
	b.arch(Vector3(27.0, 2.2, -33.0), 2.6, 4.2, 0.7, STONE)


## A mushroom of light. `size` 1 is as tall as a person.
func shroom(at: Vector3, size: float, color: Color) -> void:
	var lean := Vector3(b.rng.randf_range(-0.3, 0.3), 0, b.rng.randf_range(-0.3, 0.3)) * size
	b.turned(at, [[-0.2, 0.17 * size], [0.5 * size, 0.10 * size], [1.5 * size, 0.09 * size]], 6, Color(0.75, 0.80, 0.90, 0.0), size > 0.9, lean)
	b.glow = 1.1
	b.turned(at + lean + Vector3(0, 1.38 * size, 0), [[0, 0.12 * size], [0.02, 0.78 * size], [0.20 * size, 0.70 * size], [0.42 * size, 0.40 * size], [0.52 * size, 0.0]], 9, color, false)
	b.glow = 0.0


func _cave() -> void:
	var r: RandomNumberGenerator = b.rng
	# a wood of lights around the lake, thicker at the walls
	var spots: int = 0
	for i in 900:
		var x: float = r.randf_range(-36, 32)
		var z: float = r.randf_range(-101, -45)
		var c: Vector3 = WarIsle.cave(x, z)
		if c.x > 0.6 or c.x < -3.4 or r.randf() < 0.45:
			continue
		var at: Vector3 = in_cave(x, z)
		if c.x > -0.9 or r.randf() < 0.18:
			var big: float = r.randf_range(0.25, 0.8) if r.randf() < 0.8 else r.randf_range(1.2, 2.3)
			if c.x < -2.0:
				big = minf(big, 0.5)
			for p: Vector3 in WarSpots.CLEAR:       # nothing tall between two who talk and the camera, or over a climb
				if Vector2(x - p.x, z - p.z).length() < p.y:
					big = minf(big, 0.3)
			shroom(at, big, TEAL if WarIsle.noise(x * 0.8, z * 0.8) > -0.1 else VIOLET)
			spots += 1
		elif c.x > -1.6:
			b.turned(at + Vector3(0, -0.3, 0), [[0, r.randf_range(0.4, 0.9)], [r.randf_range(1.2, 3.4), 0.05]], 6, Color(0.66, 0.66, 0.74, 0.0))
	# teeth and threads of light under the roof
	for i in 260:
		var x: float = r.randf_range(-36, 32)
		var z: float = r.randf_range(-100, -45)
		if WarIsle.cave(x, z).x > -1.2 or Vector2(x, z + 94.0).length() < 5.5:
			continue
		var top := Vector3(x, WarIsle.cave_roof(x, z) + 0.3, z)
		if i % 3 == 0:
			b.glow = 1.3
			var long: float = r.randf_range(0.8, 3.2)
			b.box(top - Vector3(0, long * 0.5, 0), Vector3(0.03, long, 0.03), TEAL, Basis.IDENTITY, false)
			b.rock(top - Vector3(0, long, 0), Vector3.ONE * 0.18, AMBER if i % 2 == 0 else TEAL, false)
			b.glow = 0.0
		else:
			var long2: float = r.randf_range(0.8, 2.6)
			b.turned(top - Vector3(0, long2, 0), [[0, 0.03], [long2, long2 * 0.26]], 6, Color(0.58, 0.57, 0.68, 0.0), false)
	# old stonework: somebody lived here
	for x: float in [-1.0, 9.0]:
		b.turned(in_cave(x, -52.5, -0.3), [[0, 0.8], [0.4, 0.8], [0.42, 0.55], [6.0, 0.5]], 8, STONE_DARK)
	b.arch(in_cave(-11.6, -62.6, -0.3), 4.0, 5.0, 0.9, STONE_DARK, 78.0)
	b.wall(in_cave(-11.2, -59.6), in_cave(-9.6, -56.8), 5.0, 0.9, STONE_DARK, 0.2)
	b.wall(in_cave(-11.6, -65.4), in_cave(-10.6, -68.2), 5.0, 0.9, STONE_DARK, 0.2)
	for i in 7:
		var a: float = TAU * i / 7.0
		b.turned(in_cave(-27.0 + cos(a) * 6.4, -71.0 + sin(a) * 6.4, -0.3), [[0, 0.6], [r.randf_range(1.0, 4.5), 0.5]], 7, STONE_DARK)
	b.turned(in_cave(-29.5, -73.0, -0.2), [[0, 1.5], [0.5, 1.4], [0.52, 1.0], [0.9, 0.95]], 8, STONE_DARK)
	# an island in the lake with the key stone
	b.turned(Vector3(9.0, -5.0, -63.0), [[0, 2.0], [1.9, 1.6]], 9, STONE_DARK)
	# the shaft up to the Crown
	for i in 16:
		var a: float = TAU * i / 16.0
		var p := Vector3(WarIsle.SHAFT.x + cos(a) * 5.0, 13.0, WarIsle.SHAFT.z + sin(a) * 5.0)
		b.lines = 1.0
		b.box(p, Vector3(1.2, 20.6, 2.1), STONE_DARK, Basis(Vector3.UP, -a))
		b.lines = 0.0


func _crown() -> void:
	var r: RandomNumberGenerator = b.rng
	for i in 16:
		var a: float = TAU * i / 16.0
		b.box(Vector3(cos(a) * 5.0, 23.2, -94.0 + sin(a) * 5.0), Vector3(1.4, r.randf_range(0.7, 1.1), 2.1), STONE_COLD, Basis(Vector3.UP, -a))
	b.wall(Vector3(16.0, 22.8, -86.0), Vector3(18.4, 22.8, -94.0), 3.4, 0.9, STONE_COLD, 0.5)
	b.wall(Vector3(9.0, 22.8, -85.8), Vector3(15.6, 22.8, -85.6), 3.2, 0.9, STONE_COLD, 0.6)
	# the broken bridge over the rift
	for i in 6:
		if i == 3:
			continue
		var z: float = -97.6 - i * 2.0
		b.box(Vector3(-7.0 + r.randf_range(-0.15, 0.15), 22.75, z), Vector3(3.6, 0.7, 1.96), STONE_COLD, Basis(Vector3.FORWARD, r.randf_range(-0.03, 0.03)))
	for z: float in [-97.4, -108.6]:
		for s: float in [-1.0, 1.0]:
			b.block(Vector3(-7.0 + s * 2.3, 14.0, z), Vector3(1.1, r.randf_range(10.6, 12.6), 1.1), STONE_COLD)
	# the high court
	for i in 14:
		var a: float = TAU * i / 14.0
		if i in [3, 4, 7, 10, 11]:
			continue
		var tall: float = r.randf_range(1.4, 6.5)
		b.turned(Vector3(cos(a) * 11.0, 23.2, -118.0 + sin(a) * 9.6), [[0, 0.85], [0.4, 0.85], [0.42, 0.6], [tall, 0.55]] if tall < 5.0 else [[0, 0.85], [0.4, 0.85], [0.42, 0.6], [tall, 0.55], [tall + 0.05, 0.9], [tall + 0.5, 0.9]], 8, STONE_COLD)
	b.turned(Vector3(0, 22.9, -118.0), [[0, 5.2], [0.62, 5.0]], 16, STONE_COLD.lightened(0.05))
	b.wall(Vector3(15.6, 22.6, -109.0), Vector3(15.6, 22.6, -129.0), 4.4, 1.0, STONE_COLD, 0.12)
	b.wall(Vector3(25.0, 22.4, -108.0), Vector3(25.0, 23.0, -131.0), 3.6, 1.0, STONE_COLD, 0.5)
	# the belfry: four legs, a wind inside, the third ember on top
	b.lines = 1.0
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.block(Vector3(-26.0 + sx * 3.2, 23.4, -114.0 + sz * 3.2), Vector3(1.5, 9.4, 1.5), STONE_COLD)
	b.lines = 0.0
	for s: float in [-1.0, 1.0]:
		b.block(Vector3(-26.0 + s * 3.0, 32.8, -114.0), Vector3(2.6, 0.7, 8.6), STONE_COLD)
		b.block(Vector3(-26.0, 32.8, -114.0 + s * 3.5), Vector3(3.4, 0.7, 1.6), STONE_COLD)
		b.block(Vector3(-26.0 + s * 3.7, 33.5, -117.6), Vector3(0.8, 3.2, 0.8), STONE_COLD)
	b.box(Vector3(-26.0, 36.9, -117.6), Vector3(9.0, 0.6, 1.2), STONE_COLD, Basis(Vector3.BACK, 0.04), false)
	b.turned(Vector3(-26.0, 34.9, -117.6), [[0, 0.85], [0.3, 0.7], [1.2, 0.5], [1.6, 0.2]], 10, RUST, false)
	# the wall in front of the beacon
	for s: float in [-1.0, 1.0]:
		b.wall(Vector3(s * 4.4, 23.6, -135.0), Vector3(s * 37.0, 22.0, -134.0), 6.4, 1.6, STONE_DARK, 0.15)
		b.lines = 1.0
		b.block(Vector3(s * 3.9, 23.8, -135.0), Vector3(2.4, 9.0, 2.6), STONE_DARK)
		b.lines = 0.0
		b.block(Vector3(s * 3.9, 32.8, -135.0), Vector3(3.0, 0.6, 3.2), STONE_DARK)
	b.block(Vector3(0, 31.6, -135.0), Vector3(6.0, 1.4, 2.0), STONE_DARK)


## Fire bowls on the wall round the arena: warm light against the cold storm.
static func bowls() -> Array:
	return [40.0, 140.0, 215.0, 325.0].map(func(deg: float) -> Vector3: return WarIsle.ARENA + Vector3(cos(deg_to_rad(deg)) * 16.2, 2.5, sin(deg_to_rad(deg)) * 16.2))


func _beacon() -> void:
	b.stairs(Vector3(0, 25.0, -136.6), Vector3(0, 30.08, -143.8), 5.0, STONE_DARK.lightened(0.1))
	var c: Vector3 = WarIsle.ARENA
	b.turned(c + Vector3(0, -1.0, 0), [[0, 16.6], [1.08, 16.2]], 28, FLAG)
	b.turned(c + Vector3(0, 0.05, 0), [[0, 6.0], [0.08, 5.9]], 24, FLAG.lightened(0.10), false)
	for i in 18:
		var a: float = TAU * i / 18.0 + TAU / 36.0
		var p := Vector3(cos(a) * 16.4, 0, sin(a) * 16.4)
		if p.z > 14.5:
			continue
		b.block(c + p + Vector3(0, -0.4, 0), Vector3(1.3, b.rng.randf_range(1.6, 2.2), 5.4), STONE_DARK, -rad_to_deg(a))
		if i % 2 == 0:
			b.turned(c + p * 1.05, [[0, 0.9], [0.5, 0.9], [0.52, 0.62], [b.rng.randf_range(3.0, 8.0), 0.55]], 8, STONE_COLD)
	for at: Vector3 in bowls():
		b.turned(at - Vector3(0, 0.6, 0), [[0, 0.3], [0.3, 0.2], [0.6, 0.62], [0.72, 0.66]], 9, RUST, false)
		b.glow = 2.4
		for i in 5:
			var a: float = TAU * i / 5.0
			b.turned(at + Vector3(cos(a) * 0.24, 0.05, sin(a) * 0.24), [[0, 0.2], [0.4, 0.15], [0.8 + 0.3 * (i % 2), 0.0]], 5, Color(1.0, 0.50 + 0.08 * (i % 3), 0.14, 0.0), false, Vector3(cos(a), 0, sin(a)) * -0.12)
		b.glow = 0.0
	# the tower of the light
	b.lines = 1.0
	b.turned(c + Vector3(0, -1.0, -20.5), [[0, 3.8], [9.0, 2.9], [9.1, 3.6], [9.9, 3.6]], 12, STONE_COLD)
	b.lines = 0.0
	for i in 6:
		var a: float = TAU * i / 6.0
		b.turned(c + Vector3(cos(a) * 2.9, 8.9, -20.5 + sin(a) * 2.9), [[0, 0.22], [3.2, 0.18]], 6, STONE_DARK, false)
	b.turned(c + Vector3(0, 12.0, -20.5), [[0, 3.6], [0.4, 3.5], [2.6, 0.1]], 12, RUST.darkened(0.3), false)
	b.turned(c + Vector3(0, 8.9, -20.5), [[0, 0.5], [0.8, 0.5], [1.0, 1.2], [1.3, 1.3]], 10, STONE_DARK, false)


## Bent pines, boulders, stones of the sea.
func _wild() -> void:
	var r: RandomNumberGenerator = b.rng
	for i in 420:
		var x: float = r.randf_range(-39, 39)
		var z: float = r.randf_range(-132, 30)
		if z < -31.0 and z > -46.0:
			continue
		var y: float = WarIsle.ground(x, z)
		var clear: float = WarLand.on_path(x, z)
		var steep: float = absf(WarIsle.ground(x + 1.0, z) - y) + absf(WarIsle.ground(x, z + 1.0) - y)
		if y < 1.2 or (y > 6.0 and y < 21.0) or steep > 1.1 or WarIsle.in_hole(x, z) or _on_pad(x, z):
			continue
		var kind: float = r.randf()
		if kind < 0.24 and clear > 4.8 and not (absf(x) < 9.0 and z > 13.0) and WarIsle.noise(x, z) > -0.25:
			pine(Vector3(x, y - 0.2, z), r.randf_range(0.8, 1.5) * (1.0 if y < 14.0 else 0.75), y > 14.0)
		elif kind < 0.55 and clear > 2.6:
			var s: float = r.randf_range(0.6, 1.4) if r.randf() < 0.75 else r.randf_range(1.6, 3.0)
			b.rock(Vector3(x, y + s * 0.12, z), Vector3(s * r.randf_range(0.8, 1.4), s * r.randf_range(0.6, 1.0), s), WarLand.CLIFF, s > 1.0)
	for i in 26:
		var a: float = r.randf() * TAU
		var x2: float = cos(a) * r.randf_range(46, 72)
		var z2: float = sin(a) * r.randf_range(20, 40) + 26.0
		if z2 > -30.0 and absf(x2) > 12.0:
			var s2: float = r.randf_range(2.0, 7.0)
			b.rock(Vector3(x2, -0.4, z2), Vector3(s2, s2 * r.randf_range(0.6, 1.8), s2), WarLand.CLIFF_LOW, false)
	# the stack in the sea, and a ledge under the west edge of the Crown
	b.turned(Vector3(-44.0, -5.0, 15.0), [[0, 4.2], [4.0, 3.2], [9.2, 2.6], [10.2, 2.3]], 9, WarLand.CLIFF)
	b.turned(Vector3(-42.0, 4.0, -80.0), [[0, 1.2], [9.0, 2.2], [12.0, 3.2], [12.8, 3.0]], 9, WarLand.CLIFF)


static func _on_pad(x: float, z: float) -> bool:
	for p: Array in WarIsle.PADS:
		if Vector2(x - p[0], z - p[1]).length() < float(p[2]) + 1.0:
			return true
	return false


func pine(at: Vector3, size: float, storm: bool) -> void:
	var lean := Vector3(1.1 if storm else 0.35, 0, 0.3) * size
	# the lowest branches hang over her head: inside them neither she nor her foe could be seen
	var up: float = maxf(HEAD_ROOM - 1.7 * size, 0.0)
	b.turned(at, [[0, 0.26 * size], [2.0 * size + up, 0.18 * size], [5.0 * size + up, 0.05 * size]], 6, BARK, true, lean)
	for i in 4:
		var h: float = (1.7 + i * 0.95) * size
		var wide: float = (1.75 - i * 0.36) * size
		var off: Vector3 = lean * pow(h / (5.0 * size), 1.5)
		b.turned(at + off + Vector3(0, h + up, 0), [[0, wide * 0.25], [0.05, wide], [1.5 * size, 0.0]], 7, NEEDLES.lightened(0.05 * i), false, lean * 0.12)
