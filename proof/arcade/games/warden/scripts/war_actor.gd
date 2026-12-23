class_name WarActor
extends CharacterBody3D
## Somebody who can fight: a body with bones, health, one state at a time counted in steps, attacks as data, being hit.
## The game calls step() for everyone in a fixed order; nobody has a clock of his own.

signal did(what: String, at: Vector3, more: Dictionary)      ## for sound, sparks, camera: "swing", "hit", "block", "parry", "hurt", "die", ...

const HIGH: float = 1.7              ## how far above or below a blow still reaches

var game: WarFight                   ## who else is there
var body: RigBody3
var trail: RigTrail
var good: bool = false               ## the hero's side
var hp: int = 100
var hp_most: int = 100
var radius: float = 0.35
var size: float = 1.0
var yaw: float = 0.0                 ## where the body looks, radians; 0 = to the north (-Z)
var st: String = "free"
var t: int = 0                       ## steps in this state
var speed := Vector3.ZERO            ## metres per second
var knock := Vector3.ZERO            ## pushed by a blow, dies out by itself
var attack: Dictionary = {}
var gait: float = 0.0                ## place in the walk loop, 0..1
var flash: float = 0.0
var twist: float = 0.0               ## the legs run another way than the eyes look, radians
var _hit_already: Array[WarActor] = []
var _pose_clip: String = "idle"


func setup(look: Dictionary, a_radius: float, a_size: float = 1.0) -> void:
	radius = a_radius
	size = a_size
	var form := CapsuleShape3D.new()
	form.radius = radius
	form.height = 1.72 * size
	var s := CollisionShape3D.new()
	s.shape = form
	s.position.y = form.height * 0.5
	add_child(s)
	floor_max_angle = deg_to_rad(48.0)
	floor_snap_length = 0.35
	safe_margin = 0.02
	body = RigBody3.build(look)
	body.scale = Vector3.ONE * size
	add_child(body)
	trail = RigTrail.make(body, "tip")
	add_child(trail)


## With her the island glides on a screen with more than 60 pictures a second; it goes back when she is gone.
func _ready() -> void:
	if good:
		Even.keep(self)


func ahead() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


static func yaw_to(way: Vector3) -> float:
	return atan2(-way.x, -way.z)


## Turns towards a yaw by at most `most` degrees. Gives back what is still missing, in degrees.
func turn_to(goal: float, most: float) -> float:
	var off: float = wrapf(goal - yaw, -PI, PI)
	var part: float = clampf(off, -deg_to_rad(most), deg_to_rad(most))
	yaw = wrapf(yaw + part, -PI, PI)
	return absf(rad_to_deg(off - part))


func flat_to(other: Vector3) -> Vector3:
	return Vector3(other.x - global_position.x, 0, other.z - global_position.z)


func dead() -> bool:
	return hp <= 0


func enter(state: String) -> void:
	st = state
	t = 0


func say(what: String, at: Vector3 = Vector3.INF, more: Dictionary = {}) -> void:
	did.emit(what, global_position + Vector3(0, 1.1 * size, 0) if at == Vector3.INF else at, more)


# ---------------------------------------------------------------- attacks

func begin(a: Dictionary) -> void:
	attack = a
	_hit_already.clear()
	enter("attack")


## Place in the attack: phase name and 0..1 in it. "" = over.
static func phase_of(a: Dictionary, at_step: int) -> Array:
	if at_step < int(a.startup):
		return ["startup", float(at_step) / int(a.startup)]
	at_step -= int(a.startup)
	if at_step < int(a.active):
		return ["active", float(at_step) / int(a.active)]
	at_step -= int(a.active)
	if at_step < int(a.recovery):
		return ["recovery", float(at_step) / int(a.recovery)]
	return ["", 1.0]


## The way of the body in this step of the attack: it leaves late in the warning and arrives with the blow.
func lunge(way: float) -> float:
	var from: int = int(attack.startup) - mini(int(attack.startup), 10)
	var to: int = int(attack.startup) + int(attack.active)
	if t < from or t >= to or way <= 0.0:
		return 0.0
	return way / float(to - from) * 60.0


## Everyone of the other side in the arc of the blow gets it once.
func strike(more: Dictionary = {}) -> void:
	if float(attack.reach) <= 0.0:
		return
	for other: WarActor in game.others(self):
		if other in _hit_already or not touches(other):
			continue
		_hit_already.append(other)
		var blow: Dictionary = attack.merged(more, true)
		blow["by"] = self
		blow["way"] = flat_to(other.global_position).normalized()
		var how: String = other.take(blow)
		if how != "missed":
			ActStep.freeze(int(attack.freeze) if how != "parry" else 10)
			hit_done(other, how)


func touches(other: WarActor) -> bool:
	if other.dead():
		return false
	var way: Vector3 = flat_to(other.global_position)
	var d: float = way.length()
	if d > float(attack.reach) * reach_factor() + other.radius or absf(other.global_position.y - global_position.y) > HIGH * size:
		return false
	if d < radius + other.radius + 0.1:
		return ahead().dot(way) > -0.2 * d       # body to body: only the back is safe
	if rad_to_deg(ahead().angle_to(way)) > float(attack.arc) * 0.5:
		return false
	return game.sees(global_position + Vector3(0, 1.0, 0), other.global_position + Vector3(0, 1.0, 0))


func reach_factor() -> float:
	return 1.0


func hit_done(_other: WarActor, _how: String) -> void:
	pass


## A blow arrives. Gives back "hit", "block", "parry" or "missed".
func take(_blow: Dictionary) -> String:
	return "missed"


# ---------------------------------------------------------------- moving and showing

## One step of the body through the world.
func travel() -> void:
	knock = knock.move_toward(Vector3.ZERO, 0.55 + knock.length() * 0.05)
	velocity = speed + knock
	move_and_slide()
	if is_on_floor() and velocity.y < 0.0:
		speed.y = 0.0


func show_pose(clip: String, phase: String = "loop", at: float = 0.0) -> void:
	_pose_clip = clip
	body.rotation.y = yaw + twist
	body.pose(clip, phase, at)
	trail.lit = st == "attack" and phase == "active"
	trail.step()
	if flash > 0.0:
		flash = maxf(flash - 0.12, 0.0)
		body.flash(flash)


## A walk whose feet stay on the ground: the loop goes on by the way really made.
func show_walk(clip: String, metres: float) -> void:
	var stride: float = RigClips.stride(clip)
	gait = fposmod(gait + (metres / (stride * size) if absf(stride) > 0.01 else 1.0 / 90.0), 1.0)
	show_pose(clip, "loop", gait)


func show_attack() -> void:
	var p: Array = phase_of(attack, t)
	if p[0] != "":
		show_pose(attack.clip, p[0], p[1])
