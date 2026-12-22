class_name YardPlayer
extends CharacterBody3D
## The 1.8 m capsule. Moves relative to the camera's yaw, never faster on a diagonal.
## Units: metres, metres per second, seconds.

const HEIGHT: float = 1.8
const RADIUS: float = 0.3
const RUN_SPEED: float = 5.0        # m/s at full stick
const ACCEL_TIME: float = 0.1       # s from rest to RUN_SPEED
const STOP_TIME: float = 0.1        # s from RUN_SPEED to rest
const JUMP_HEIGHT: float = 1.2      # m, peak above the take-off point
const JUMP_RISE_TIME: float = 0.4   # s from take-off to the peak
const GRAVITY: float = 2.0 * JUMP_HEIGHT / (JUMP_RISE_TIME * JUMP_RISE_TIME)  # 15 m/s^2
const JUMP_SPEED: float = 2.0 * JUMP_HEIGHT / JUMP_RISE_TIME                   # 6 m/s up

## False while the run is over: the player ignores move and jump input.
var controls_enabled: bool = true
## Set by a touch button (or a test) to ask for a jump on the next physics frame.
var jump_request: bool = false
## Yaw of the camera rig in radians; set by CameraRig every physics frame.
var view_yaw: float = 0.0
## Stick from the touch controls (x right, y down, like Input.get_vector).
var touch_move: Vector2 = Vector2.ZERO
## Tests set this to drive the player without real input. null = read real input.
var input_override: Variant = null


func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.height = HEIGHT
	capsule.radius = RADIUS
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	add_child(shape)
	var mesh := CapsuleMesh.new()
	mesh.height = HEIGHT
	mesh.radius = RADIUS
	var body := MeshInstance3D.new()
	body.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#e8a23a")
	body.material_override = mat
	add_child(body)
	collision_layer = 2   # layer 2: player
	collision_mask = 1    # bumps into layer 1: world


func read_move() -> Vector2:
	if not controls_enabled:
		return Vector2.ZERO
	if input_override != null:
		return (input_override as Vector2).limit_length(1.0)
	var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return (v + touch_move).limit_length(1.0)


func _physics_process(delta: float) -> void:
	var stick := read_move()
	# Forward follows the view: rotate the stick by the camera's yaw.
	var dir := Vector3(stick.x, 0.0, stick.y).rotated(Vector3.UP, view_yaw)
	var target := dir * RUN_SPEED
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var rate := RUN_SPEED / (ACCEL_TIME if stick.length() > 0.0 else STOP_TIME)
	flat = flat.move_toward(target, rate * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	var wants_jump := controls_enabled and (jump_request or Input.is_action_just_pressed("jump"))
	jump_request = false
	if is_on_floor():
		velocity.y = JUMP_SPEED if wants_jump else 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()


func flat_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()
