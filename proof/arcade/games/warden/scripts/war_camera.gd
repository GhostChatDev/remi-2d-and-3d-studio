class_name WarCamera
extends Node3D
## The camera on a spring arm: a ball is pushed back from the hero's shoulders and stops at the first wall, so the picture never comes
## from inside a stone. In at once, out slowly. The lock keeps hero and foe in the picture.

const HIGH: float = 1.55             ## metres over the feet
const LONG: float = 4.6              ## arm in the open
const LONG_LOCK: float = 5.2
const SIDE_LOCK: float = 0.7        ## with a lock she stands a little to the left, so that she does not hide the foe
const BALL: float = 0.22             ## radius of the ball on the arm; bigger than the near plane's corner
const HARD: int = WarWorld.LAYER | WarWorld.LAYER_THING
const LIFTS: Array[float] = [0.0, 11.0, 22.0, 34.0, 48.0]  ## degrees the arm may rise to look over what hides her
const BLIND_STEPS: int = 7           ## hidden longer than this: the arm comes in until she is seen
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
var talk_with := Vector3.INF         ## during a talk the camera stands beside the two
var _mouse := Vector2.ZERO
var _still: int = 0                  ## steps without a hand on the camera
var _t: int = 0
var _fov: float = 62.0
var _side: float = 0.0
var _lift: float = 0.0               ## radians the arm stands higher than the player's pitch
var _lift_goal: float = 0.0
var _pull: float = 1.0               ## share of the arm that is left when nothing else shows her
var _aside: bool = true              ## the step to the side in a lock is free
var _blind: int = 0                  ## steps in a row without a sight of her


func _ready() -> void:
	top_level = true
	var ball := SphereShape3D.new()
	ball.radius = BALL
	arm.shape = ball
	arm.collision_mask = HARD | WarWorld.LAYER_SIGHT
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
	far = LONG_LOCK
	_lift = 0.0
	_pull = 1.0
	_blind = 0
	step(hero, Vector2.ZERO)


func step(hero: WarHero, stick: Vector2) -> void:
	_t += 1
	if talk_with != Vector3.INF:
		_beside(hero)
		return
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
	_side = lerpf(_side, SIDE_LOCK if hero.lock != null and _aside else 0.0, 0.07 if _aside else 0.2)
	# the point it looks at follows softly in height: steps and small hops do not shake the picture
	var goal: Vector3 = hero.global_position + Vector3(0, HIGH, 0)
	aim_at.x = lerpf(aim_at.x, goal.x, 0.42)
	aim_at.z = lerpf(aim_at.z, goal.z, 0.42)
	aim_at.y = lerpf(aim_at.y, goal.y, 0.16 if absf(aim_at.y - goal.y) < 1.6 else 0.4)
	global_position = aim_at
	var want: float = LONG_LOCK if hero.lock != null else LONG
	if hero.gliding:
		want = 6.4
	arm.spring_length = want
	arm.collision_mask = _mask()
	if _t % 3 == 0:
		_lift_goal = _over(hero, want)
	_lift = lerpf(_lift, _lift_goal, 0.22 if _lift_goal > _lift else 0.05)
	var tilt: float = _tilted(_lift)
	arm.rotation = Vector3(tilt, yaw, 0)
	arm.force_update_transform()
	_measure(want)
	var way: Vector3 = arm.global_basis.z
	var at: Vector3 = aim_at + way * far + arm.global_basis.x * _free_side(way)
	if _t % 3 == 0 and hero.lock != null:         # no step to the side if a pillar would then stand before her
		_aside = _sees(aim_at + way * far + arm.global_basis.x * SIDE_LOCK, hero.body.joint("chest"))
	# judged at the full arm, not at the one drawn in, or it would go in and out for ever
	_blind = 0 if _sees(at, hero.body.joint("chest")) else _blind + 1
	_pull = lerpf(_pull, _drawn_in(at - aim_at, hero) if _blind > BLIND_STEPS else 1.0, 0.3 if _blind > BLIND_STEPS else 0.06)
	at = aim_at + (at - aim_at) * _pull
	trauma = maxf(trauma - 0.035, 0.0)
	var s: float = trauma * trauma
	var kick := Vector3(sin(_t * 1.9), sin(_t * 2.7 + 1.0), 0) * s * 0.16
	eye.global_transform = Transform3D(Basis.from_euler(Vector3(tilt + sin(_t * 2.3) * s * 0.018, yaw + sin(_t * 1.7) * s * 0.018, sin(_t * 1.3) * s * 0.02)), at)
	eye.global_position += eye.global_basis * kick
	var fov: float = 62.0 + (6.0 if hero.sprinting or hero.gliding else 0.0) * (0.0 if calm else 1.0)
	_fov = lerpf(_fov, fov, 0.08)
	eye.fov = _fov


## The arm's own query runs with the physics step; the length is asked for here once more so that the very first picture is right too.
func _measure(want: float) -> void:
	var free: float = _room(arm.global_basis.z, want)
	far = free if free < far else lerpf(far, free, 0.10)


## Branches and caps stop the arm, but not while she herself stands in them: then it would shrink to nothing.
func _mask() -> int:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = aim_at
	q.collision_mask = WarWorld.LAYER_SIGHT
	return HARD if not get_world_3d().direct_space_state.intersect_point(q, 1).is_empty() else HARD | WarWorld.LAYER_SIGHT


## How far the ball gets from her shoulders along `way`, metres.
func _room(way: Vector3, want: float) -> float:
	return _room_from(aim_at, way, want)


func _room_from(from: Vector3, way: Vector3, want: float) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = arm.shape
	q.transform = Transform3D(Basis.IDENTITY, from)
	q.motion = way * want
	q.collision_mask = arm.collision_mask
	var space := get_world_3d().direct_space_state
	var free: float = want * space.cast_motion(q)[0]
	# a ball that touches something from the start is let through by the engine: a ray in its middle is not
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * want, arm.collision_mask))
	return free if hit.is_empty() else minf(free, maxf(from.distance_to(hit.position) - BALL, 0.1))


## Two people in the picture: from the side with more room, a little towards the face of the other one.
func _beside(hero: WarHero) -> void:
	_mouse = Vector2.ZERO
	var a: Vector3 = hero.global_position + Vector3(0, 1.35, 0)
	var way: Vector3 = (talk_with - a) * Vector3(1, 0, 1)
	var mid: Vector3 = a.lerp(talk_with, 0.55)      # their heights too: one of the two may stand on a slope
	if way.length() > 5.0:                  # far apart: over her shoulder
		var over: Vector3 = a + Vector3(0, 0.45, 0) - way.normalized() * 2.7 - way.normalized().cross(Vector3.UP) * 1.0
		eye.global_transform = Transform3D(Basis.IDENTITY, over).looking_at(talk_with + Vector3(0, 0.1, 0))
		eye.fov = 42.0
		yaw = WarActor.yaw_to(way)
		return
	var best := mid + Vector3(0, 0.5, 0)
	var most: float = -1.0
	var ahead: Vector3 = way.normalized()
	var want: float = 2.4 + (talk_with - a).length() * 0.45
	for back: float in [0.62, 0.25, 1.1]:
		for side: float in [1.0, -1.0]:
			for up: float in [0.16, 0.45]:
				var out: Vector3 = (ahead.cross(Vector3.UP) * side - ahead * back + Vector3(0, up, 0)).normalized()
				var free: float = _room_from(mid, out, want)
				var at: Vector3 = mid + out * free
				# both faces first, then room, then the liked side
				var good: float = 4.0 * (int(_sees(at, a + Vector3(0, 0.2, 0))) + int(_sees(at, talk_with + Vector3(0, 0.1, 0)))) + 2.0 * free / want - 0.3 * absf(back - 0.62) - 0.6 * (up - 0.16)
				if good > most + 0.1:
					most = good
					best = at
	eye.global_transform = Transform3D(Basis.IDENTITY, best).looking_at(mid - Vector3(0, 0.12, 0))
	eye.fov = 50.0
	yaw = WarActor.yaw_to(way)
	pitch = deg_to_rad(-12.0)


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
	# a little round her, so that a near foe stands beside her in the picture and not behind her
	var goal: float = WarActor.yaw_to(to) + deg_to_rad(15.0) * clampf(4.5 / maxf(Vector2(to.x, to.z).length(), 1.0), 0.0, 1.0)
	yaw = wrapf(yaw + wrapf(goal - yaw, -PI, PI) * 0.14, -PI, PI)
	var up: float = hero.lock.global_position.y - hero.global_position.y
	var wish: float = clampf(atan2(up, maxf(Vector2(to.x, to.z).length(), 4.0)) - deg_to_rad(13.0), deg_to_rad(-38.0), deg_to_rad(20.0))
	pitch = lerpf(pitch, wish, 0.10)
	pitch = clampf(pitch + hand.y * 0.3, deg_to_rad(PITCH_LOW), deg_to_rad(PITCH_HIGH))


## The pitch of the arm when it stands `more` radians higher.
func _tilted(more: float) -> float:
	return maxf(pitch - more, minf(pitch, deg_to_rad(PITCH_LOW)))


## The smallest rise of the arm from which head and chest can be seen over a crate or a low wall. If none helps it goes back.
func _over(hero: WarHero, want: float) -> float:
	for deg: float in LIFTS:
		var way: Vector3 = Basis.from_euler(Vector3(_tilted(deg_to_rad(deg)), yaw, 0)).z
		if _seen_from(aim_at + way * _room(way, want), hero) == 2:
			return deg_to_rad(deg)
	return 0.0


## The longest share of the arm from which her chest can be seen.
func _drawn_in(whole: Vector3, hero: WarHero) -> float:
	for share: float in [0.85, 0.7, 0.55, 0.4, 0.3]:
		if _sees(aim_at + whole * share, hero.body.joint("chest")):
			return share
	return 0.2


## How much of her can be seen from there: 0 nothing, 1 head or chest, 2 both.
func _seen_from(from: Vector3, hero: WarHero) -> int:
	return int(_sees(from, hero.body.joint("head"))) + int(_sees(from, hero.body.joint("chest")))


func _sees(from: Vector3, to: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, arm.collision_mask)).is_empty()


## True if a wall, a crate or branches hide her chest in the picture as it is now. For tests.
func hides(hero: WarHero) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(eye.global_position, hero.body.joint("chest"), HARD | WarWorld.LAYER_SIGHT)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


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
