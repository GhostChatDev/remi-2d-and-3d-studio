class_name WarSpots
extends RefCounted
## Where everything lies that can move, be used or fight. Heights: G = the ground under the sky, C = the floor of the cave, else metres.

const G: float = 1000.0
const C: float = 2000.0

const START := Vector3(-1.6, G, 30.0)
## id, place, yaw the hero gets up with (degrees)
const HEARTHS: Array = [["ferry", Vector3(1.5, 2.62, 9.0), 0.0], ["hall", Vector3(-6.5, C, -55.5), -30.0], ["crown", Vector3(13.0, G, -91.0), 60.0]]
const EMBERS: Array = [["sail", Vector3(-29.8, 11.5, -0.8)], ["draught", Vector3(-29.5, C + 0.7, -73.0)], ["edge", Vector3(-26.0, 33.5, -110.4)]]
const SHARDS: Array = [["stack", Vector3(-44.0, 5.2, 15.0)], ["nook", Vector3(19.4, C, -76.4)], ["ledge", Vector3(-41.4, 16.8, -79.0)], ["wreck", Vector3(28.0, 6.4, 5.0)]]
## id, place of the foot, wide, high, yaw, opened by: a plate, a lever, or the three embers
const GATES: Array = [["west", Vector3(-11.6, C - 0.2, -62.6), 4.3, 3.9, 78.0, "plate"], ["east", Vector3(27.0, 2.2, -33.7), 2.9, 4.0, 0.0, "lever"], ["beacon", Vector3(0.0, 24.9, -135.0), 5.6, 6.9, 0.0, "embers"]]
## id, hinge, length to the south (+z), wide
const BRIDGES: Array = [["tide", Vector3(10.0, 2.3, -22.2), 12.4, 3.4], ["rift", Vector3(20.0, 23.05, -109.4), 13.4, 3.0]]
## what it opens, place, yaw
const LEVERS: Array = [["tide", Vector3(13.4, G, -24.6), 0.0], ["east", Vector3(28.0, 2.35, -37.2), -90.0], ["rift", Vector3(17.4, G, -111.4), 90.0]]
const PLATES: Array = [["west", Vector3(-6.4, C, -65.6), 1.15]]
## kind, place: "key" = a heavy stone to carry, "block" = to push, "jar" = to throw, "crate" = breaks
const LOOSE: Array = [
	["key", Vector3(9.0, -2.7, -63.0)], ["block", Vector3(23.2, G + 0.8, 8.4)],
	["jar", Vector3(-8.6, G, 9.6)], ["jar", Vector3(-9.3, G, 10.4)], ["jar", Vector3(-3.0, C, -53.6)], ["jar", Vector3(-2.2, C, -53.2)], ["jar", Vector3(15.0, G, -89.2)], ["jar", Vector3(15.6, G, -90.0)], ["jar", Vector3(9.4, G, -29.4)],
	["crate", Vector3(14.6, C, -69.0)], ["crate", Vector3(15.9, C, -69.6)], ["crate", Vector3(15.1, C + 1.1, -69.3)], ["crate", Vector3(-6.0, G, 13.4)], ["crate", Vector3(24.8, C, -47.0)], ["crate", Vector3(-20.5, G, 8.0)],
]
## foot, radius, height
const WINDS: Array = [[Vector3(0.0, -4.6, -94.0), 3.9, 31.0], [Vector3(-26.0, 23.4, -114.0), 2.3, 13.0], [Vector3(-42.6, 15.5, -80.9), 1.7, 11.0]]
## kind, x, z, yaw; "great" ones do not come back after a rest
const FOES: Array = [
	["drowned", -1.6, 16.6, 180.0], ["drowned", -15.5, 8.0, -90.0], ["drowned", -20.5, 6.6, -100.0], ["drowned", -23.0, 0.8, -140.0], ["reaver", -25.0, 4.2, -90.0],
	["drowned", 22.0, 9.6, 90.0], ["reaver", 25.6, 11.8, 100.0], ["bulwark", 6.0, -28.6, 180.0], ["drowned", 15.5, -27.0, 150.0],
	["drowned", 2.0, -70.5, 160.0], ["reaver", -7.0, -70.5, 180.0], ["witch", 21.6, -63.4, 90.0], ["bulwark", -17.5, -64.8, -90.0], ["tolman", -26.0, -70.0, -100.0, "great"],
	["drowned", 3.6, -80.0, 180.0], ["reaver", 1.5, -84.0, 180.0], ["drowned", 15.0, -79.5, 60.0], ["witch", 25.6, -62.0, 0.0],
	["reaver", -7.0, -111.5, 180.0], ["bulwark", 0.0, -112.5, 150.0], ["witch", 0.5, -125.0, 180.0], ["drowned", -5.5, -119.0, 160.0], ["drowned", 5.5, -119.0, 200.0],
	["tolman", -24.0, -108.0, 230.0, "great"], ["reaver", 20.0, -119.0, 0.0], ["bulwark", 20.0, -126.0, 0.0],
	["drowned", 9.5, -73.0, 170.0], ["drowned", -23.0, -76.0, -60.0], ["reaver", 9.0, -122.0, 120.0], ["witch", -16.0, -120.0, 60.0], ["drowned", 24.0, -66.5, 20.0], ["reaver", 11.0, -124.0, 90.0],
]
const PEOPLE: Array = [["maud", Vector3(-4.8, G, 9.0), -70.0, "talk"], ["pell", Vector3(-5.4, C, -53.2), 26.0, "idle"]]
## x, radius, z: here only small mushrooms grow. Around Pell, and over the crates before the nook.
const CLEAR: Array[Vector3] = [Vector3(-5.4, 5.5, -53.2), Vector3(16.0, 3.2, -70.4)]
const BOSS := Vector3(0.0, 30.1, -166.0)
## x, z, radius, key of the text, only while this is missing ("" = always)
const HINTS: Array = [
	[1.0, 30.0, 4.5, "hint_move", ""], [-1.4, 23.0, 5.0, "hint_fight", ""], [-14.0, 8.0, 5.0, "hint_roll", ""], [-24.5, 0.5, 5.5, "hint_climb", "sail"], [3.0, -2.0, 6.5, "hint_glide", "tide"],
	[23.2, 8.4, 4.0, "hint_push", "wreck"], [6.0, -24.0, 4.0, "hint_shield", "hall"], [-6.4, -65.6, 3.6, "hint_plate", "west"], [0.0, -90.0, 5.0, "hint_wind", "crown"], [16.0, -68.0, 3.5, "hint_break", "nook"],
]


static func place(at: Vector3) -> Vector3:
	if at.y >= C - 100.0:
		return Vector3(at.x, WarIsle.cave_floor(at.x, at.z) + at.y - C, at.z)
	if at.y >= G - 100.0:
		return Vector3(at.x, WarIsle.ground(at.x, at.z) + at.y - G, at.z)
	return at


static func foe_place(f: Array) -> Vector3:
	var in_cave: bool = f[2] < -44.0 and f[2] > -86.0
	return place(Vector3(f[1], (C if in_cave else G) + 0.1, f[2]))
