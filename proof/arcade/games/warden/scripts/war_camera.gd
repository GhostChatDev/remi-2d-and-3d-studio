class_name WarCamera
extends Node3D
## The camera on a spring arm: a ball is pushed back from the hero's shoulders and stops at the first wall, so the picture never comes
## from inside a stone. In at once, out slowly. The lock keeps hero and foe in the picture.

const HIGH: float = 1.55             ## metres over the feet
const LONG: float = 4.6              ## arm in the open
const LONG_LOCK: float = 5.2
const SIDE_LOCK: float = 1.0        ## with a lock she stands a little to the left, so that she does not hide the foe
const BALL: float = 0.22             ## radius of the ball on the arm; bigger than the near plane's corner
const PITCH_LOW: float = -62.0
const PITCH_HIGH: float = 35.0
const MOUSE: float = 0.0026          ## radians per pixel
const STICK_DEG: float = 3.1         ## degrees per step at full stick

var yaw: float = 0.0                 ## 0 = looks north
var pitch: float = deg_to_rad(-14.0)
var arm := SpringArm3D.new()
var eye := Camera3D.new()
var sense: float = 1.0
var flip_y: bool = false
var calm: bool = false               ## less motion: no shake, no kick of the view angle
var trauma: float = 0.0
var far: float = LONG                ## the arm as shown
var aim_at := Vector3.ZERO
var talk_with: Node3D                ## during a talk the camera stands beside the two
var _mouse := Vector2.ZERO
var _still: int = 0                  ## steps without a hand on the camera
var _t: int = 0
var _fov: float = 62.0
var _side: float = 0.0


func _ready() -> void:
	top_level = true
	var ball := SphereShape3D.new()
	ball.radius = BALL
	arm.shape = ball
	arm.collision_mask = WarWorld.LAYER | WarWorld.LAYER_THING
	arm.margin = 0.03
	arm.spring_length = LONG
	add_child(arm)
	add_child(eye)
	eye.top_level = true
	eye.fov = _fov
	eye.near = 0.08
	eye.far = 420.0
	eye.current = true


## Mouse moves arrive between the steps and are used up in the next one.
func feed(relative: Vector2) -> void:
	_mouse += relative


func shake(amount: float) -> void:
	if not calm:
		trauma = minf(trauma + amount, 1.0)


func jump_to(hero: WarHero) -> void:
	yaw = hero.yaw
	pitch = deg_to_rad(-14.0)
	aim_at = hero.global_position + Vector3(0, HIGH, 0)
	far = 0.5
	step(hero, Vector2.ZERO)


func step(hero: WarHero, stick: Vector2) -> void:
	_t += 1
	var hand := Vector2(-_mouse.x, -_mouse.y) * MOUSE * sense
	_mouse = Vector2.ZERO
	hand -= Vector2(stick.x * absf(stick.x), stick.y * absf(stick.y) * 0.7) * deg_to_rad(STICK_DEG) * sense * (0.6 if calm else 1.0)
	if flip_y:
		hand.y = -hand.y
	_still = 0 if hand.length() > 0.0005 else _still + 1
	if hero.lock != null:
		_follow_lock(hero, hand)
	else:
		yaw = wrapf(yaw + hand.x, -PI, PI)
		pitch = clampf(pitch + hand.y, deg_to_rad(PITCH_LOW), deg_to_rad(PITCH_HIGH))
		# after a while without a hand it drifts behind her while she runs
		if _still > 70 and hero.flat_speed() > 3.0 and hero.wish.length() > 0.4:
			var off: float = wrapf(hero.yaw - yaw, -PI, PI)
			if absf(off) < deg_to_rad(140.0):
				yaw = wrapf(yaw + off * 0.012, -PI, PI)
			pitch = lerpf(pitch, deg_to_rad(-14.0), 0.01)
	_side = lerpf(_side, SIDE_LOCK if hero.lock != null else 0.0, 0.07)
	# the point it looks at follows softly in height: steps and small hops do not shake the picture
	var goal: Vector3 = hero.global_position + Vector3(0, HIGH, 0)
	aim_at.x = lerpf(aim_at.x, goal.x, 0.42)
	aim_at.z = lerpf(aim_at.z, goal.z, 0.42)
	aim_at.y = lerpf(aim_at.y, goal.y, 0.16 if absf(aim_at.y - goal.y) < 1.6 else 0.4)
	global_position = aim_at
	arm.rotation = Vector3(pitch, yaw, 0)
	var want: float = LONG_LOCK if hero.lock != null else LONG
	if hero.gliding:
		want = 6.4
	arm.spring_length = want
	arm.force_update_transform()
	_measure(want)
	var way: Vector3 = arm.global_basis.z
	var at: Vector3 = aim_at + way * far + arm.global_basis.x * _free_side(way)
	trauma = maxf(trauma - 0.035, 0.0)
	var s: float = trauma * trauma
	var kick := Vector3(sin(_t * 1.9), sin(_t * 2.7 + 1.0), 0) * s * 0.16
	eye.global_transform = Transform3D(Basis.from_euler(Vector3(pitch + sin(_t * 2.3) * s * 0.018, yaw + sin(_t * 1.7) * s * 0.018, sin(_t * 1.3) * s * 0.02)), at)
	eye.global_position += eye.global_basis * kick
	var fov: float = 62.0 + (6.0 if hero.sprinting or hero.gliding else 0.0) * (0.0 if calm else 1.0)
	_fov = lerpf(_fov, fov, 0.08)
	eye.fov = _fov


## The arm's own query runs with the physics step; the length is asked for here once more so that the very first picture is right too.
func _measure(want: float) -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = arm.shape
	q.transform = Transform3D(Basis.IDENTITY, aim_at)
	q.motion = arm.global_basis.z * want
	q.collision_mask = arm.collision_mask
	var free: float = want * get_world_3d().direct_space_state.cast_motion(q)[0]
	far = free if free < far else lerpf(far, free, 0.10)


func _free_side(way: Vector3) -> float:
	if _side < 0.02:
		return 0.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = arm.shape
	q.transform = Transform3D(Basis.IDENTITY, aim_at + way * far)
	q.motion = arm.global_basis.x * _side
	q.collision_mask = arm.collision_mask
	return _side * get_world_3d().direct_space_state.cast_motion(q)[0]


func _follow_lock(hero: WarHero, hand: Vector2) -> void:
	var to: Vector3 = hero.lock.global_position + Vector3(0, 0.9 * hero.lock.size, 0) - (hero.global_position + Vector3(0, HIGH, 0))
	var goal: float = WarActor.yaw_to(to)
	yaw = wrapf(yaw + wrapf(goal - yaw, -PI, PI) * 0.14, -PI, PI)
	var up: float = hero.lock.global_position.y - hero.global_position.y
	var wish: float = clampf(atan2(up, maxf(Vector2(to.x, to.z).length(), 4.0)) - deg_to_rad(13.0), deg_to_rad(-38.0), deg_to_rad(20.0))
	pitch = lerpf(pitch, wish, 0.10)
	pitch = clampf(pitch + hand.y * 0.3, deg_to_rad(PITCH_LOW), deg_to_rad(PITCH_HIGH))


## True if a wall stands between the hero and the eye, or cuts the front of the picture. For tests.
func buried() -> bool:
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(aim_at, eye.global_position, arm.collision_mask)
	if not space.intersect_ray(ray).is_empty():
		return true
	var q := PhysicsShapeQueryParameters3D.new()
	var small := SphereShape3D.new()
	small.radius = 0.1
	q.shape = small
	q.transform = Transform3D(Basis.IDENTITY, eye.global_position)
	q.collision_mask = arm.collision_mask
	return not space.intersect_shape(q, 1).is_empty()
