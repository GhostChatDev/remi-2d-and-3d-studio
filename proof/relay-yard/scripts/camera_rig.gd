class_name CameraRig
extends Node3D
## Third-person camera: a pivot above the player, a 3 m SpringArm3D, a Camera3D at its end.
## The arm gets shorter when a wall is between the player and the camera, and comes back.

const ARM_LENGTH: float = 3.0          # m
const NEAR: float = 0.9                # m, a shorter arm than this looks out of the player's neck
const PIVOT_HEIGHT: float = 1.5        # m above the player's feet
const PROBE_RADIUS: float = 0.2        # m, the arm's sphere probe
const PITCH_START: float = deg_to_rad(-20.0)
const PITCH_MIN: float = deg_to_rad(-60.0)
const PITCH_MAX: float = deg_to_rad(30.0)
const MOUSE_SENS: float = 0.003        # rad per pixel
const STICK_LOOK_SPEED: float = 2.5    # rad/s at full stick

const SENS_MIN: float = 0.25           # look sensitivity multiplier limits
const SENS_MAX: float = 4.0
const REDUCED_MOTION_LOOK: float = 0.5 # stick look speed factor when reduced motion is on

var player: YardPlayer
## What one sees of the player. In a tight corner, with the arm shorter than NEAR, it is not shown.
var body: Node3D
## Look sensitivity multiplier (1.0 = the values above). Use set_sensitivity().
var sensitivity: float = 1.0
## Reduced motion: the stick turns the view at half speed. Mouse and touch stay direct.
var reduced_motion: bool = false
var yaw: float = 0.0
var pitch: float = PITCH_START
var arm: SpringArm3D
var camera: Camera3D
## True after a real click asked to capture the mouse (Escape clears it). Kept apart from
## Input.mouse_mode because a headless run always reports the mouse as visible.
var capture_requested: bool = false
var _born: int = Engine.get_physics_frames()


func _init(p_player: YardPlayer) -> void:
	player = p_player


func _ready() -> void:
	top_level = true
	arm = SpringArm3D.new()
	arm.spring_length = ARM_LENGTH
	var probe := SphereShape3D.new()
	probe.radius = PROBE_RADIUS
	arm.shape = probe
	arm.collision_mask = 1
	arm.add_excluded_object(player.get_rid())
	add_child(arm)
	camera = Camera3D.new()
	camera.current = true
	arm.add_child(camera)
	_follow()


func set_sensitivity(value: float) -> void:
	sensitivity = clampf(value, SENS_MIN, SENS_MAX)


func look(delta_yaw: float, delta_pitch: float) -> void:
	yaw = wrapf(yaw + delta_yaw, -PI, PI)
	pitch = clampf(pitch + delta_pitch, PITCH_MIN, PITCH_MAX)


func _unhandled_input(event: InputEvent) -> void:
	handle_look_input(event, Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)


## Mouse look. Mouse events copied from a touch (device DEVICE_ID_EMULATION) are ignored:
## touch_controls.gd handles touch, so a finger never captures the mouse or turns the view twice.
## Returns true when the event turned the view.
func handle_look_input(event: InputEvent, captured: bool) -> bool:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	if event is InputEventMouseButton and event.pressed:
		capture_requested = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		capture_requested = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and captured:
		var rel: Vector2 = event.relative
		look(-rel.x * MOUSE_SENS * sensitivity, -rel.y * MOUSE_SENS * sensitivity)
		return true
	return false


func _physics_process(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick != Vector2.ZERO:
		var speed := STICK_LOOK_SPEED * sensitivity * (REDUCED_MOTION_LOOK if reduced_motion else 1.0)
		look(-stick.x * speed * delta, -stick.y * speed * delta)
	_follow()


func _follow() -> void:
	global_position = player.global_position + Vector3(0.0, PIVOT_HEIGHT - YardPlayer.HEIGHT * 0.5, 0.0)
	rotation = Vector3(pitch, yaw, 0.0)
	player.view_yaw = yaw
	if is_instance_valid(body):
		body.visible = arm_length() > NEAR or Engine.get_physics_frames() - _born < 3      # the arm has measured nothing yet


## Current arm length in metres (3.0 when nothing is in the way).
func arm_length() -> float:
	return arm.get_hit_length()
