class_name Fox
extends CharacterBody2D
## The hero. Numbers in tiles and seconds (04), times T for pixels. Drawn with shapes, no pictures.

signal jumped
signal landed

const T: float = 40.0                   # px per tile
const RUN_SPEED: float = 8.0 * T        # px/s
const ACCEL_TIME: float = 0.08          # s
const STOP_TIME: float = 0.07           # s
const AIR_CONTROL: float = 0.8
const JUMP_HEIGHT: float = 3.5 * T      # px
const APEX_TIME: float = 0.36           # s
const GRAVITY: float = 2.0 * JUMP_HEIGHT / (APEX_TIME * APEX_TIME)
const JUMP_SPEED: float = 2.0 * JUMP_HEIGHT / APEX_TIME
const FALL_MULT: float = 1.8
const CUT_MULT: float = 0.5
const COYOTE_TIME: float = 0.10         # s
const JUMP_BUFFER: float = 0.10         # s
const MAX_FALL: float = 18.0 * T        # px/s
const LIFT_SPEED: float = 9.0 * T       # px/s in rising air
const LIFT_ACCEL: float = 60.0 * T
const SIZE: Vector2 = Vector2(1.1 * T, 0.8 * T)
const DRAWN: float = 1.25               # drawn bigger than the box: near misses feel fair
const RIM: Color = Color("#ffb98a")
const INK: Color = Color("#0d0a14")

var in_updraft: bool = false
var frozen: bool = false
var facing: float = 1.0
var coyote: float = 0.0
var buffer: float = 0.0
var deaf: float = 0.0                   # s without jump input: the press that starts a run is not a jump
var rising: bool = false                # a jump that can still be cut short
var stride: float = 0.0                 # px run, drives the legs
var squash: float = 0.0                 # 1 right after landing, back to 0
var tail: Array[Vector2] = []           # the tail follows late


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = SIZE
	shape.shape = box
	add_child(shape)
	for i in 6:
		tail.append(Vector2.ZERO)


func _physics_process(delta: float) -> void:
	if frozen:
		velocity = Vector2.ZERO
		queue_redraw()
		return
	var move := Input.get_axis("left", "right")
	deaf = maxf(0.0, deaf - delta)
	buffer = JUMP_BUFFER if Input.is_action_just_pressed("jump") and deaf == 0.0 else maxf(0.0, buffer - delta)
	coyote = COYOTE_TIME if is_on_floor() else maxf(0.0, coyote - delta)
	var rate := RUN_SPEED / (ACCEL_TIME if move != 0.0 else STOP_TIME) * (1.0 if is_on_floor() else AIR_CONTROL)
	velocity.x = move_toward(velocity.x, move * RUN_SPEED, rate * delta)
	if absf(move) > 0.1:
		facing = signf(move)
	if buffer > 0.0 and coyote > 0.0:
		velocity.y = -JUMP_SPEED
		buffer = 0.0
		coyote = 0.0
		rising = true
		jumped.emit()
	if rising and velocity.y < 0.0 and not Input.is_action_pressed("jump"):
		velocity.y *= CUT_MULT
		rising = false
	if in_updraft:
		velocity.y = move_toward(velocity.y, -LIFT_SPEED, LIFT_ACCEL * delta)
		rising = false
	else:
		# Half before the move, half after: the jump reaches the same height at any step length.
		velocity.y += _gravity() * delta * 0.5
	var falling := velocity.y
	move_and_slide()
	if not in_updraft and not is_on_floor():
		velocity.y = minf(velocity.y + _gravity() * delta * 0.5, MAX_FALL)
	if is_on_floor() and falling > 5.0 * T:
		squash = 1.0
		landed.emit()
	squash = move_toward(squash, 0.0, delta * 6.0)
	stride += velocity.x * delta
	queue_redraw()


func _gravity() -> float:
	return GRAVITY * (FALL_MULT if velocity.y >= 0.0 else 1.0)


## Everything is drawn in one ink colour; only the eye and the ember in the mouth shine.
func _draw() -> void:
	var s := Vector2(facing * (1.0 + 0.18 * squash), 1.0 - 0.22 * squash) * DRAWN
	var air := not is_on_floor() and not frozen
	var tilt := clampf(velocity.y / MAX_FALL, -0.6, 0.6) * facing
	draw_set_transform(Vector2(0, SIZE.y * 0.5 * (1.0 - s.y)), tilt, s)
	var phase := stride / 26.0
	for i in 4:
		var hip := Vector2(-13.0 if i < 2 else 13.0, 2.0)
		var swing := sin(phase + [0.0, 2.6, PI, PI + 2.6][i]) * minf(absf(velocity.x) / RUN_SPEED, 1.0) * 11.0
		var foot := hip + (Vector2(swing, 14.0) if not air else Vector2(-12.0 if i < 2 else 12.0, 9.0))
		draw_line(hip, hip.lerp(foot, 0.5) + Vector2(3, 0), INK, 6.0, true)
		draw_line(hip.lerp(foot, 0.5) + Vector2(3, 0), foot, INK, 4.0, true)
	_blob(Vector2(0, -2), Vector2(22, 9.5))
	_blob(Vector2(15, -5), Vector2(10, 11))
	_blob(Vector2(25, -14), Vector2(10, 8.5))
	draw_colored_polygon([Vector2(30, -19), Vector2(45, -10), Vector2(30, -8)], INK)
	draw_colored_polygon([Vector2(17, -18), Vector2(18, -34), Vector2(26, -20)], INK)
	draw_colored_polygon([Vector2(23, -20), Vector2(27, -34), Vector2(31, -18)], INK)
	# A thin edge of light keeps the fox apart from dark trees.
	draw_polyline([Vector2(-18, -7), Vector2(-8, -11), Vector2(6, -12), Vector2(14, -17), Vector2(18, -33), Vector2(24, -22), Vector2(27, -33), Vector2(31, -20), Vector2(44, -10)], RIM, 1.6, true)
	draw_circle(Vector2(29, -15), 1.8, Color("#ffd98a"))
	# The tail: each point follows the one before.
	var root := Vector2(-20, -4)
	var wind := Vector2(-13.0, -4.0 + 3.0 * sin(Time.get_ticks_msec() * 0.004)) + Vector2(0, velocity.y * -0.012)
	tail[0] = root
	for i in range(1, tail.size()):
		tail[i] = tail[i].lerp(tail[i - 1] + wind * (0.85 if i < 4 else 0.6), 0.35)
		draw_circle(tail[i], [0.0, 6.0, 8.5, 9.0, 7.0, 3.5][i], INK)
		draw_line(tail[i - 1], tail[i], INK, 9.0, true)
		if i > 1:
			draw_line(tail[i - 1] - Vector2(0, 7.5), tail[i] - Vector2(0, 7.5 if i < 5 else 3.0), RIM, 1.4, true)


func _blob(at: Vector2, r: Vector2) -> void:
	var points: PackedVector2Array = []
	for i in 18:
		points.append(at + Vector2(cos(TAU * i / 18.0) * r.x, sin(TAU * i / 18.0) * r.y))
	draw_colored_polygon(points, INK)
