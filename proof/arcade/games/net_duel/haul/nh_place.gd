class_name NhPlace
extends Node3D
## The place of the haul: a yard, a gate, a ramp, a bridge over the sea with gusts of wind, and the last mast, whose coil is missing.
## Solid things are on layer 1.

const START := Vector3(-2.2, 0.36, 0.5)
const SOCKET := Vector3(15, 1.76, -26.5)
const HIGH: float = 1.4
## The way of the load, on the floor. The helper walks along it, and the checkpoints lie on it.
const WAY: Array[Vector3] = [Vector3(-2.2, 0, 0.5), Vector3(2, 0, -0.5), Vector3(2, 0, -7.0), Vector3(3.6, 0, -9.0), Vector3(11, HIGH, -9.0), Vector3(13.6, HIGH, -9.4), Vector3(15, HIGH, -11.0), Vector3(15, HIGH, -21.0), Vector3(15, HIGH, -26.5)]
const CHECKPOINTS: Array[Vector3] = [Vector3(-2.2, 0, 0.5), Vector3(3.0, 0, -8.6), Vector3(14.4, HIGH, -9.6), Vector3(15, HIGH, -22.5)]
const BRIDGE := AABB(Vector3(13.8, HIGH - 1.0, -20.0), Vector3(2.4, 4.0, 8.0))
const GUST_EVERY: int = 60 * 9
const GUST_WARN: int = 60
const GUST_STEPS: int = 110

var lamps: Array[StandardMaterial3D] = []   # along the way, light up when the coil is in
var ring: StandardMaterial3D
var _flags: Array[Node3D] = []


## 0 = still, 1 = warning, 2 = it blows. From the clock of the host alone, so everybody sees the same wind.
static func gust(clock: int) -> int:
	var t: int = clock % GUST_EVERY
	return 2 if t >= GUST_EVERY - GUST_STEPS else (1 if t >= GUST_EVERY - GUST_STEPS - GUST_WARN else 0)


func _ready() -> void:
	NdPlace.evening(self, -6.0)
	NdPlace.islands(self, -6.0)
	var top := NdPlace.surface(Color("#48536f"), 0.8)
	var low := NdPlace.surface(Color("#1d2438"), 0.95)
	var copper := NdPlace.surface(Color("#8a5a44"), 0.45, 0.4)
	_floor(Vector3(0, 0, -3.5), Vector2(11, 17), top, low)
	_floor(Vector3(15, HIGH, -8.5), Vector2(8, 7), top, low)
	_floor(Vector3(15, HIGH, -25), Vector2(11, 10), top, low)
	_wedge(low, top)
	_bridge()
	_gate(copper)
	_props(copper)
	_goal(copper)


func solid(size: Vector3, at: Vector3, mat: Material, turn := Basis.IDENTITY) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	b.transform = Transform3D(turn, at)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	b.add_child(shape)
	add_child(b)
	NdPlace.box(b, size, Vector3.ZERO, mat)


func _floor(at: Vector3, size: Vector2, top: Material, low: Material) -> void:
	solid(Vector3(size.x, 1.0, size.y), at - Vector3(0, 0.5, 0), low)
	NdPlace.box(self, Vector3(size.x - 1.0, 9, size.y - 1.0), at - Vector3(0, 5.4, 0), low)
	var dark := NdPlace.surface(Color("#3a4460"), 0.85)
	var nx: int = int(size.x / 1.9)
	var nz: int = int(size.y / 1.9)
	for x in nx:
		for z in nz:
			NdPlace.box(self, Vector3(size.x / nx - 0.06, 0.02, size.y / nz - 0.06), at + Vector3((x + 0.5) * size.x / nx - size.x / 2.0, 0.005, (z + 0.5) * size.y / nz - size.y / 2.0), top if (x * 3 + z * 5) % 4 != 0 else dark, false)
	var edge := NdPlace.surface(NdPlace.COPPER.darkened(0.35), 0.5, 0.3)
	for s: float in [-1.0, 1.0]:
		NdPlace.box(self, Vector3(size.x, 0.05, 0.08), at + Vector3(0, 0.02, s * (size.y / 2.0 - 0.04)), edge, false)
		NdPlace.box(self, Vector3(0.08, 0.05, size.y), at + Vector3(s * (size.x / 2.0 - 0.04), 0.02, 0), edge, false)


func _wedge(low: Material, top: Material) -> void:
	var from := Vector3(5.2, 0, -9)
	var to := Vector3(11.1, HIGH, -9)
	var along := (to - from).normalized()
	var turn := Basis(along, along.cross(Vector3.FORWARD).normalized(), Vector3.BACK)
	solid(Vector3(from.distance_to(to), 0.4, 3.6), (from + to) / 2.0 - turn.y * 0.2, low, turn)
	for i in 9:
		var u: float = (i + 0.5) / 9.0
		var m := NdPlace.box(self, Vector3(0.56, 0.03, 3.4), from.lerp(to, u) + turn.y * 0.005, top)
		m.basis = turn


func _bridge() -> void:
	var wood := NdPlace.surface(Color("#7a5238"), 0.85)
	var wood2 := NdPlace.surface(Color("#694530"), 0.85)
	solid(Vector3(2.4, 0.2, 8.2), Vector3(15, HIGH - 0.1, -16), NdPlace.surface(Color("#3b2a26"), 0.9))
	for i in 19:
		NdPlace.box(self, Vector3(2.5, 0.05, 0.36), Vector3(15 + 0.03 * sin(i * 7.0), HIGH + 0.005, -12.2 - i * 0.42), wood if i % 3 != 0 else wood2)
	var rope := NdPlace.surface(Color("#2a2030"), 0.9)
	for s: float in [-1.0, 1.0]:
		var last := Vector3.ZERO
		for i in 5:
			var foot := Vector3(15 + s * 1.28, HIGH, -12.1 - i * 1.95)
			NdPlace.rod(self, foot - Vector3(0, 0.3, 0), foot + Vector3(0, 0.62, 0), 0.05, wood2)
			if i > 0:
				NdPlace.rod(self, last + Vector3(0, 0.5, 0), foot + Vector3(0, 0.5, 0), 0.018, rope)
			last = foot
	for i in 2:                      # flags show the wind before it is felt
		var pole := Node3D.new()
		pole.position = Vector3(13.2, HIGH, -11.6 - i * 8.8)
		add_child(pole)
		NdPlace.rod(pole, Vector3.ZERO, Vector3(0, 3.0, 0), 0.04, rope)
		var cloth := NdPlace.box(pole, Vector3(0.9, 0.42, 0.02), Vector3(0.45, 0, 0), NdPlace.surface(NdPlace.COPPER, 0.8, 0.0, NdPlace.COPPER * 0.25))
		var arm := Node3D.new()
		arm.position = Vector3(0, 2.75, 0)
		pole.add_child(arm)
		cloth.reparent(arm, false)
		_flags.append(arm)


func _gate(copper: Material) -> void:
	var wall := NdPlace.surface(Color("#56607f"), 0.75)
	solid(Vector3(6.3, 2.6, 0.4), Vector3(-2.35, 1.3, -4), wall)
	solid(Vector3(2.3, 2.6, 0.4), Vector3(4.35, 1.3, -4), wall)
	solid(Vector3(11, 0.45, 0.55), Vector3(0, 2.8, -4), copper)
	for x: float in [0.8, 3.2]:
		NdPlace.box(self, Vector3(0.16, 2.6, 0.56), Vector3(x, 1.3, -4), copper)
		_lamp(Vector3(x, 2.35, -3.66))
	for x: float in [-4.2, -2.4, -0.6]:
		NdPlace.box(self, Vector3(1.1, 0.7, 0.44), Vector3(x, 1.6, -4), NdPlace.surface(Color("#2b3350"), 0.4))
	var word := Label3D.new()
	word.text = "LINE 4"
	word.font = NdUi.wide()
	word.font_size = 90
	word.pixel_size = 0.004
	word.outline_size = 0
	word.modulate = Color("#ffd9a8")
	word.position = Vector3(2, 2.8, -3.71)
	add_child(word)


func _lamp(at: Vector3) -> void:
	var glass := SphereMesh.new()
	glass.radius = 0.09
	glass.height = 0.18
	var m := NdPlace.surface(Color("#40384a"), 0.3, 0.0, Color(0.02, 0.02, 0.03))
	lamps.append(m)
	NdPlace.put(self, glass, at, m, false)


func _props(copper: Material) -> void:
	var crate := NdPlace.surface(Color("#6a4b3a"), 0.85)
	var steel := NdPlace.surface(Color("#39435f"), 0.5, 0.3)
	for c: Array in [[Vector3(-4.5, 0.5, 3.2), 1.0], [Vector3(-4.4, 0.45, 2.0), 0.9], [Vector3(-4.5, 1.3, 3.0), 0.6], [Vector3(4.5, 0.6, 2.6), 1.2], [Vector3(-4.3, 0.55, -6.4), 1.1], [Vector3(-3.0, 0.4, -6.0), 0.8], [Vector3(18.1, HIGH + 0.5, -6.2), 1.0], [Vector3(11.0, HIGH + 0.5, -28.6), 1.0]]:
		solid(Vector3.ONE * c[1], c[0], crate, Basis(Vector3.UP, c[0].x * 1.7))
		for k: float in [-0.36, 0.36]:
			var strip := NdPlace.box(self, Vector3(c[1] + 0.02, 0.07, c[1] + 0.02), c[0] + Vector3(0, k * c[1], 0), copper, false)
			strip.rotation.y = c[0].x * 1.7
	for i in 3:                      # drums of cable
		var drum := CylinderMesh.new()
		drum.top_radius = 0.75
		drum.bottom_radius = 0.75
		drum.height = 0.78
		var at := Vector3(3.6 + i * 0.2, 0.75, 4.2 - i * 0.02) if i == 0 else Vector3(-4.2 + i * 0.4, 0.75, -10.6 + i * 1.3 - 1.0)
		solid(Vector3(0.7, 1.5, 1.5), at, steel)
		NdPlace.put(self, drum, at, NdPlace.surface(Color("#a4603c"), 0.5, 0.4)).rotation.z = PI / 2.0
	for i in 5:
		var at: Vector3 = [Vector3(5.2, 0, -7.0), Vector3(11.3, HIGH, -7.0), Vector3(13.4, HIGH, -12.2), Vector3(16.6, HIGH, -12.2), Vector3(12.8, HIGH, -20.6)][i]
		NdPlace.rod(self, at, at + Vector3(0, 1.1, 0), 0.05, steel)
		_lamp(at + Vector3(0, 1.18, 0))


func _goal(copper: Material) -> void:
	var tops := NdPlace.mast(self, Vector3(15, HIGH, -28.6), 9.5, 0.0, NdPlace.MINT)
	var far := NdPlace.mast(self, Vector3(-24, -6, -50), 13.0, 0.8)
	var near := NdPlace.mast(self, Vector3(-4.6, 0, -11.2), 8.0, 0.9)
	var pairs: Array = []
	for k in 4:
		pairs.append([tops[k], near[k]])
		pairs.append([near[k], far[k]])
	NdPlace.wires(self, pairs, 1.0, 0.02)
	NdPlace.box(self, Vector3(1.7, 0.12, 3.3), SOCKET - Vector3(0, 0.33, 0), copper)
	ring = NdPlace.surface(NdPlace.MINT.darkened(0.3), 0.4, 0.0, NdPlace.MINT * 0.7)
	for s: float in [-1.0, 1.0]:
		NdPlace.box(self, Vector3(1.9, 0.06, 0.08), SOCKET + Vector3(0, -0.28, s * 1.72), ring, false)
		NdPlace.box(self, Vector3(0.08, 0.06, 3.5), SOCKET + Vector3(s * 0.94, -0.28, 0), ring, false)


## Every step: the flags hang, tremble or stand out in the wind; the frame of the goal breathes.
func show_step(clock: int, won: bool) -> void:
	var g := gust(clock)
	for f in _flags:
		var up: float = [-1.35, -0.7 + 0.25 * sin(clock * 0.4), 0.05 * sin(clock * 0.9)][g]
		f.rotation.z = lerpf(f.rotation.z, up, 0.12)
		f.rotation.y = 0.10 * sin(clock * 0.5) if g > 0 else 0.0
	ring.emission_energy_multiplier = 1.2 + 0.8 * sin(clock * 0.07)
	if won:
		for i in lamps.size():
			lamps[i].albedo_color = NdPlace.COPPER
			lamps[i].emission = NdPlace.COPPER * 1.6
