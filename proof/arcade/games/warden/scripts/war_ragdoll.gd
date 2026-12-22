class_name WarRagdoll
extends Node3D
## The fall of a body: eleven rigid limbs held together by joints of the physics engine; the skeleton follows them. The clips stop
## the moment this starts, so everybody falls in his own way, over walls and down stairs too.

const REST_STEPS: int = 150          ## then the limbs are frozen; a pile of the fallen costs nothing
## limb: bone, end bone (its far end), thickness, weight, parent limb, swing in degrees
const LIMBS: Array = [
	["hips", RigBones.HIPS, RigBones.SPINE, 0.13, 14.0, -1, 0.0],
	["chest", RigBones.CHEST, RigBones.NECK, 0.15, 16.0, 0, 28.0],
	["head", RigBones.HEAD, -1, 0.10, 5.0, 1, 35.0],
	["uarm_l", RigBones.UARM_L, RigBones.FARM_L, 0.05, 2.6, 1, 75.0],
	["farm_l", RigBones.FARM_L, RigBones.HAND_L, 0.045, 2.0, 3, 60.0],
	["uarm_r", RigBones.UARM_R, RigBones.FARM_R, 0.05, 2.6, 1, 75.0],
	["farm_r", RigBones.FARM_R, RigBones.HAND_R, 0.045, 2.0, 5, 60.0],
	["thigh_l", RigBones.THIGH_L, RigBones.SHIN_L, 0.075, 7.0, 0, 55.0],
	["shin_l", RigBones.SHIN_L, RigBones.FOOT_L, 0.055, 4.0, 7, 45.0],
	["thigh_r", RigBones.THIGH_R, RigBones.SHIN_R, 0.075, 7.0, 0, 55.0],
	["shin_r", RigBones.SHIN_R, RigBones.FOOT_R, 0.055, 4.0, 9, 45.0],
]

var body: RigBody3
var limbs: Array[RigidBody3D] = []
var steps: int = 0
var _off: Array[Transform3D] = []    ## from the limb to its bone


## Takes the body over in the pose it has now. `push` is the speed the blow gives it.
static func make(a_body: RigBody3, push: Vector3, parent: Node3D) -> WarRagdoll:
	var r := WarRagdoll.new()
	r.body = a_body
	parent.add_child(r)
	var at: Transform3D = a_body.global_transform
	if a_body.get_parent() != null:
		a_body.get_parent().remove_child(a_body)
	r.add_child(a_body)
	a_body.global_transform = at
	var size: float = a_body.scale.x
	var pose: RigPose = a_body.solved()
	for l: Array in LIMBS:
		var from: Vector3 = at * pose.place[l[1]]
		var to: Vector3 = at * pose.place[l[2]] if l[2] >= 0 else from + (at.basis * pose.turn[l[1]]).orthonormalized().y * 0.2 * size
		var thick: float = float(l[3]) * size
		var way: Vector3 = to - from
		var limb := RigidBody3D.new()
		limb.name = l[0]
		limb.collision_layer = WarWorld.LAYER_LIMB
		limb.collision_mask = WarWorld.LAYER
		limb.mass = l[4]
		limb.angular_damp = 2.2
		limb.linear_damp = 0.15
		limb.continuous_cd = true
		var form := CapsuleShape3D.new()
		form.radius = thick
		form.height = maxf(way.length() + thick, thick * 2.05)
		var s := CollisionShape3D.new()
		s.shape = form
		limb.add_child(s)
		r.add_child(limb)
		var up: Vector3 = way.normalized()
		var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		limb.global_transform = Transform3D(Basis(side, up, side.cross(up)), (from + to) * 0.5)
		limb.linear_velocity = push * (1.15 if l[0] in ["chest", "head"] else 0.85)
		limb.angular_velocity = push.cross(Vector3.DOWN) * 0.35
		r.limbs.append(limb)
		var bone := Transform3D((at.basis.orthonormalized() * pose.turn[l[1]]).orthonormalized(), from)
		r._off.append(limb.global_transform.affine_inverse() * bone)
		if l[5] >= 0:
			var j := ConeTwistJoint3D.new()
			r.add_child(j)
			var x: Vector3 = -up
			var z: Vector3 = side
			j.global_transform = Transform3D(Basis(x, z.cross(x), z), from)
			j.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, deg_to_rad(l[6]))
			j.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, deg_to_rad(18.0))
			j.node_a = j.get_path_to(r.limbs[l[5]])
			j.node_b = j.get_path_to(limb)
	return r


## Once per step: the bones go where the limbs are.
func step() -> void:
	steps += 1
	if steps > REST_STEPS:
		return
	if steps == REST_STEPS:
		for l: RigidBody3D in limbs:
			l.freeze = true
	var sk: Skeleton3D = body.skeleton
	var back: Transform3D = sk.global_transform.affine_inverse()
	var spin: Basis = sk.global_transform.basis.orthonormalized().inverse()
	var done: Dictionary[int, Basis] = {}
	for i in limbs.size():
		var bone: int = LIMBS[i][1]
		var world: Transform3D = limbs[i].global_transform * _off[i]
		var turn: Basis = (spin * world.basis).orthonormalized()
		var parent: int = sk.get_bone_parent(bone)
		var above: Basis = Basis.IDENTITY
		if parent >= 0:
			above = _turn_of(sk, parent, done)
		else:
			sk.set_bone_pose_position(bone, back * world.origin)
		sk.set_bone_pose_rotation(bone, (above.inverse() * turn).get_rotation_quaternion())
		done[bone] = turn


## Rotation of a bone in the skeleton, from the limbs already placed and the frozen pose of the small bones between them.
func _turn_of(sk: Skeleton3D, bone: int, done: Dictionary[int, Basis]) -> Basis:
	if bone < 0:
		return Basis.IDENTITY
	if not done.has(bone):
		done[bone] = _turn_of(sk, sk.get_bone_parent(bone), done) * Basis(sk.get_bone_pose_rotation(bone))
	return done[bone]


func middle() -> Vector3:
	return limbs[0].global_position


## Sinks and goes out: the last steps before it is taken away. x 0..1.
func fade(x: float) -> void:
	body.flash(minf(x * 1.6, 1.0), Color(1.0, 0.72, 0.35))
	body.scale = Vector3.ONE * body.scale.x
	if x > 0.55:
		body.visible = int(x * 60.0) % 2 == 0
