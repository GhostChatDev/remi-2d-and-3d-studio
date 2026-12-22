class_name NhLoad
extends RigidBody3D
## The coil: 90 kg, four handles. One person can lift an end and drag it, two can carry it.
## Only the host moves it, with forces at the handles; everybody else shows what the host says.

const HANDLES: Array[Vector3] = [Vector3(-0.3, 0.05, -1.38), Vector3(0.3, 0.05, -1.38), Vector3(-0.3, 0.05, 1.38), Vector3(0.3, 0.05, 1.38)]
const MASS_KG: float = 90.0
const HAND_HIGH: float = 0.80        # m over the feet of the one who carries
const HAND_FAR: float = 0.40         # m in front; must be the distance of stand(), or the two push each other along for ever
const SPRING: float = 3400.0         # N per m
const DAMP: float = 420.0
const MOST_SIDE: float = 520.0       # N one person can push or pull
const MOST_UP: float = 480.0         # N one person can lift; less than the weight, more than half of it
const LETS_GO: float = 1.25          # m between hand and handle

signal knocked(damage: int)

var net_pos := Vector3.ZERO
var net_rot := Quaternion.IDENTITY
var net_vel := Vector3.ZERO
var _was := Vector3.ZERO
var _rest: int = 0


func _init() -> void:
	name = "Load"
	mass = MASS_KG
	collision_layer = 4
	collision_mask = 1
	continuous_cd = true
	linear_damp = 0.3
	angular_damp = 2.5
	can_sleep = false
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.45
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(0.8, 0.66, 2.4)
	add_child(shape)
	_build()


func _build() -> void:
	var steel := NdPlace.surface(Color("#39435f"), 0.45, 0.4)
	var copper := NdPlace.surface(Color("#d9804a"), 0.3, 0.6)
	for z: float in [-1.12, 1.12]:
		NdPlace.box(self, Vector3(0.8, 0.66, 0.14), Vector3(0, 0, z), steel)
	for x: float in [-0.36, 0.36]:
		for y: float in [-0.29, 0.29]:
			NdPlace.box(self, Vector3(0.07, 0.07, 2.2), Vector3(x, y, 0), steel)
	for i in 15:                     # the winding
		var c := CylinderMesh.new()
		c.top_radius = 0.27 + 0.012 * (i % 2)
		c.bottom_radius = c.top_radius
		c.height = 0.13
		c.radial_segments = 20
		NdPlace.put(self, c, Vector3(0, 0, -0.98 + i * 0.14), copper).rotation.x = PI / 2.0
	var core := NdPlace.surface(NdPlace.MINT, 0.3, 0.0, NdPlace.MINT)
	for z: float in [-1.2, 1.2]:
		NdPlace.box(self, Vector3(0.2, 0.2, 0.03), Vector3(0, 0, z), core, false)
	for h in HANDLES:
		NdPlace.rod(self, h - Vector3(0.17, 0, 0), h + Vector3(0.17, 0, 0), 0.028, copper)
		for s: float in [-0.15, 0.15]:
			NdPlace.rod(self, h + Vector3(s, 0, 0), h + Vector3(s, 0, -signf(h.z) * 0.24), 0.02, steel)


func handle(i: int) -> Vector3:
	return global_transform * HANDLES[i]


## Where the one who holds this handle stands: behind the end, not inside the load.
func stand(i: int) -> Vector3:
	return handle(i) + global_basis.z * signf(HANDLES[i].z) * HAND_FAR


## One hand on one handle: a spring that is as strong as a person and no stronger. False when the grip is torn off.
func pull(i: int, feet: Vector3, speed: Vector3) -> bool:
	var at := handle(i)
	var arm := at - global_position
	var way := Vector3(at.x - feet.x, 0, at.z - feet.z)
	var goal := feet + (way.normalized() if way.length() > 0.05 else Vector3.FORWARD) * minf(HAND_FAR, way.length()) + Vector3(0, HAND_HIGH, 0)
	var off := goal - at
	if off.length() > LETS_GO:
		return false
	var f := off * SPRING + (speed - linear_velocity - angular_velocity.cross(arm)) * DAMP
	var side := Vector3(f.x, 0, f.z).limit_length(MOST_SIDE)
	apply_force(Vector3(side.x, clampf(f.y, -120.0, MOST_UP), side.z), arm)
	# two hands on one bar also keep the thing from rolling over
	var axis := global_basis.z
	var lean := global_basis.y.cross(Vector3.UP).dot(axis)
	apply_torque(axis * (lean * 260.0 - angular_velocity.dot(axis) * 34.0))
	return true


func _physics_process(_delta: float) -> void:
	if freeze:
		return
	var jolt := (linear_velocity - _was).length()
	_was = linear_velocity
	_rest = maxi(_rest - 1, 0)
	if jolt > 1.9 and _rest == 0:
		_rest = 20
		knocked.emit(clampi(int((jolt - 1.4) * 9.0), 3, 40))


func put(at: Vector3, turn: float) -> void:
	global_transform = Transform3D(Basis(Vector3.UP, turn), at)
	PhysicsServer3D.body_set_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, global_transform)   # a body just thawed would jump back
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_was = Vector3.ZERO
	_rest = 40


## Another machine shows the word of the host: a little behind, without a jump.
func follow() -> void:
	if global_position.distance_to(net_pos) > 3.0:
		global_transform = Transform3D(Basis(net_rot), net_pos)
	global_position = global_position.lerp(net_pos + net_vel * 0.05, 0.3)
	quaternion = quaternion.slerp(net_rot, 0.3)
