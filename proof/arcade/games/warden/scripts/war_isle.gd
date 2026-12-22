class_name WarIsle
extends RefCounted
## The shape of the island as plain numbers: how high the ground is, where the cave is, what belongs to which place.
## No nodes here, so rules, tests, the mesh and the camera all ask the same source. x east, z south, y up, metres.

const SEA: float = 0.0
const EAST: float = 40.0
const NORTH: float = -188.0
const CLIFF: float = -36.0           ## north of it the ground is the Crown, 23 m up
const CHANNEL: float = -16.0         ## the tide between the ferry and the cliff
const RIFT: float = -103.0           ## the crack across the Crown
const SHAFT := Vector3(0, -4, -94)   ## the wind goes up here, out of the cave to the Crown
const ARENA := Vector3(0, 30, -160)
const ARENA_R: float = 17.0

## Levelled ground: x, z, radius, height.
const PADS: Array = [
	[0.0, 10.0, 8.5, 2.4],         # the ferry court
	[-25.0, 3.0, 9.0, 3.6],        # the chapel
	[27.0, 6.0, 7.0, 2.0],         # the wreck
	[6.0, -28.5, 7.5, 2.2],        # in front of the gatehouse
	[27.0, -29.0, 5.5, 2.4],       # in front of the small door
	[0.0, -94.0, 11.0, 23.0],      # around the shaft
	[13.0, -91.0, 6.0, 23.0],      # third hearth
	[0.0, -118.0, 9.5, 23.4],     # the high court
	[-26.0, -114.0, 9.0, 24.0],    # the belfry
	[0.0, -135.0, 3.5, 25.0],      # the gate of the three embers
	[0.0, -160.0, 15.0, 30.0],     # the beacon
]
## Rooms of the cave: from x, z to x, z, radius, floor height at both ends, head room.
const ROOMS: Array = [
	[6.0, -42.0, 5.0, -52.0, 4.0, 2.0, -1.2, 6.0],
	[2.0, -62.0, 6.0, -63.0, 14.5, -3.0, -3.0, 12.0],
	[-10.0, -62.0, -22.0, -67.0, 3.6, -2.6, -1.4, 6.0],
	[-27.0, -71.0, -27.0, -71.0, 8.5, -1.4, -1.4, 9.0],
	[4.0, -76.0, 1.0, -88.0, 4.2, -3.0, -4.0, 7.0],
	[0.0, -94.0, 0.0, -94.0, 7.0, -4.0, -4.0, 9.0],
	[4.0, -85.0, 25.0, -74.0, 3.0, -3.6, -1.0, 5.0],
	[25.0, -74.0, 27.0, -42.0, 3.0, -1.0, 2.2, 5.0],
	[14.0, -68.0, 19.0, -76.0, 1.9, -3.0, -2.2, 4.0],
	[20.0, -65.0, 23.0, -62.0, 3.2, -2.0, -1.2, 5.0],
]
## Where the ground has a hole: x0, z0, x1, z1.
const HOLES: Array = [[1.5, -45.0, 10.5, -33.0], [23.8, -45.0, 30.2, -33.0]]

static var _noise: FastNoiseLite


static func noise(x: float, z: float) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 4127
		_noise.frequency = 0.045
		_noise.fractal_octaves = 3
	return _noise.get_noise_2d(x, z)


## The ground under the sky.
static func ground(x: float, z: float) -> float:
	var n: float = noise(x, z)
	var h: float = 2.6 + n * 2.4
	h = lerpf(h, -3.5, smoothstep(24.0, 43.0, z + n * 5.0))
	h = lerpf(h, -4.0, 1.0 - smoothstep(4.6, 6.6, absf(z - CHANNEL + sin(x * 0.13) * 1.4)))
	var up: float = smoothstep(CLIFF + 2.2 + n * 2.0, CLIFF - 2.6 + n * 2.0, z)
	var crown: float = 23.0 + n * 1.6 + 7.0 * smoothstep(-141.0, -146.0, z)
	h = lerpf(h, crown, up)
	for p: Array in PADS:
		var d: float = Vector2(x - p[0], z - p[1]).length()
		if d < float(p[2]) + 4.0 and (z < CLIFF - 4.0 or up < 0.05):
			h = lerpf(p[3], h, smoothstep(p[2], float(p[2]) + 4.0, d))
	h = lerpf(h, 1.0, (1.0 - smoothstep(2.6, 4.4, absf(z - RIFT + n * 2.0 + sin(x * 0.21)))) * up)
	var side: float = EAST + n * 7.0 - 9.0 * smoothstep(-122.0, -140.0, z)
	h = lerpf(h, -5.0, smoothstep(side - 1.5, side + (3.0 if z < CLIFF else 7.0), absf(x)))
	return lerpf(h, -5.0, smoothstep(NORTH + 4.0, NORTH, z))


static func in_hole(x: float, z: float) -> bool:
	for r: Array in HOLES:
		if x > r[0] and x < r[2] and z > r[1] and z < r[3]:
			return true
	return Vector2(x - SHAFT.x, z - SHAFT.z).length() < 4.4


## How far a place is outside the rooms of the cave (below 0 = inside), with the floor and head room there: (distance, floor, room).
static func cave(x: float, z: float) -> Vector3:
	var p := Vector2(x, z)
	var best: float = INF
	var floor_sum: float = 0.0
	var room_sum: float = 0.0
	var share: float = 0.0
	for r: Array in ROOMS:
		var a := Vector2(r[0], r[1])
		var b := Vector2(r[2], r[3])
		var way: Vector2 = b - a
		var t: float = 0.0 if way.length_squared() < 0.01 else clampf((p - a).dot(way) / way.length_squared(), 0.0, 1.0)
		var d: float = p.distance_to(a + way * t) - float(r[4])
		best = minf(best, d)
		var w: float = pow(clampf(1.0 - (d + 2.5) / 5.0, 0.0001, 1.0), 2.0)
		floor_sum += lerpf(r[5], r[6], t) * w
		room_sum += float(r[7]) * w
		share += w
	return Vector3(best, floor_sum / share, room_sum / share)


static func cave_floor(x: float, z: float) -> float:
	var c: Vector3 = cave(x, z)
	var n: float = noise(x * 2.3 + 90.0, z * 2.3)
	var h: float = c.y + n * 0.5
	# the lake in the hall
	h -= 1.1 * (1.0 - smoothstep(2.6, 7.0, Vector2(x - 9.0, z + 63.0).length()))
	return h + 9.0 * pow(smoothstep(-1.2, 2.6, c.x + n * 0.8), 1.4)


static func cave_roof(x: float, z: float) -> float:
	var c: Vector3 = cave(x, z)
	var n: float = noise(x * 2.0 - 50.0, z * 2.0)
	return c.y + c.z * (1.0 - 0.95 * smoothstep(-c.z * 0.42, 1.6, c.x)) + n * 1.6


## Which place a point belongs to: "shore", "cave" or "crown".
static func place(at: Vector3) -> String:
	if at.y < 14.0:
		return "cave" if at.z < -38.0 and cave(at.x, at.z).x < 3.0 else "shore"
	return "crown" if at.z < CLIFF + 6.0 else "shore"


## True where somebody falls into the sea or the rift and must be put back.
static func lost(at: Vector3) -> bool:
	if at.z > CLIFF:
		return at.y < -1.0
	if at.y < -12.0:
		return true
	return at.y < 14.0 and cave(at.x, at.z).x > 3.2 and at.z < CLIFF - 9.0
