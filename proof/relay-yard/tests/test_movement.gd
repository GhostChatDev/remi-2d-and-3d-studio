extends SceneTree
## Headless tests: jump, slope, "forward follows the view", camera limits, sensitivity, reduced motion.
## Run from proof/relay-yard:  godot --headless --fixed-fps 60 -s tests/test_movement.gd

var yard: Yard
var failures: int = 0


func _initialize() -> void:
	yard = (load("res://main.tscn") as PackedScene).instantiate() as Yard
	root.add_child(yard)
	_run.call_deferred()


func _run() -> void:
	await _frames(2)
	await _test_jump()
	await _test_touch_buttons()
	await _test_forward_after_turn()
	await _test_slope()
	_test_camera_limits()
	await _test_sensitivity_and_reduced_motion()
	print("RESULT: %s (%d failed)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		failures += 1


func _place(pos: Vector3, yaw: float = 0.0) -> void:
	var p := yard.player
	p.input_override = Vector2.ZERO
	p.controls_enabled = true
	p.global_position = Vector3(pos.x, YardPlayer.HEIGHT * 0.5 + 0.01, pos.z)
	p.velocity = Vector3.ZERO
	yard.rig.yaw = yaw
	yard.rig.pitch = CameraRig.PITCH_START


func _feet() -> float:
	return yard.player.global_position.y - YardPlayer.HEIGHT * 0.5


func _test_jump() -> void:
	_place(Vector3(0.0, 0.0, 0.0))
	await _frames(10)
	var start := _feet()
	yard.player.jump_request = true
	var top := start
	var top_frame := 0
	for i in range(1, 121):
		await physics_frame
		if _feet() > top:
			top = _feet()
			top_frame = i
		if i > top_frame + 3:
			break
	var height := top - start
	var rise := top_frame / 60.0
	print("NUMBER: jump height = %.3f m, time to the top = %d frames = %.3f s" % [height, top_frame, rise])
	_check(absf(height - YardPlayer.JUMP_HEIGHT) <= YardPlayer.JUMP_HEIGHT * 0.05, "the jump is 1.2 m high within 5%% (%.3f m)" % height)
	_check(absf(rise - YardPlayer.JUMP_RISE_TIME) <= 1.5 / 60.0, "the top is reached in 0.4 s within 1 frame (%.3f s)" % rise)
	await _frames(40)
	_check(yard.player.is_on_floor() and absf(_feet() - start) < 0.02, "the player lands back on the floor (feet %.3f m)" % _feet())
	# No jump in the air: a request while falling does nothing.
	_place(Vector3(0.0, 0.0, 0.0))
	await _frames(5)
	yard.player.jump_request = true
	await _frames(18)  # about 0.3 s up: still rising slowly, far from the 6 m/s of a take-off
	var v_before := yard.player.velocity.y
	yard.player.jump_request = true
	await _frames(1)
	var v_after := yard.player.velocity.y
	print("NUMBER: vy before a mid-air request %.2f m/s, one frame after %.2f m/s" % [v_before, v_after])
	_check(not yard.player.is_on_floor() and v_after < v_before and v_after < YardPlayer.JUMP_SPEED - 3.0, "a jump request in the air is ignored (vy %.2f -> %.2f m/s)" % [v_before, v_after])
	await _frames(60)
	# No jump when the controls are off (a finished run).
	_place(Vector3(0.0, 0.0, 0.0))
	await _frames(5)
	yard.player.controls_enabled = false
	yard.player.jump_request = true
	await _frames(10)
	_check(absf(_feet()) < 0.02, "no jump while the controls are off (feet %.3f m)" % _feet())
	yard.player.controls_enabled = true


## The touch buttons press the same actions as the keys: jump, pause and retry work on a phone.
func _test_touch_buttons() -> void:
	var touch: TouchControls = yard.get_node("TouchControls")
	for name_: String in ["jump", "pause", "retry"]:
		_check(touch.buttons.has(name_) and touch.buttons[name_] is Button, "the touch control has a %s button" % name_)
	_place(Vector3(0.0, 0.0, 0.0))
	await _frames(5)
	var start := _feet()
	(touch.buttons["jump"] as Button).button_down.emit()
	await _frames(24)
	(touch.buttons["jump"] as Button).button_up.emit()
	var h := _feet() - start
	print("NUMBER: jump from the touch button reached %.3f m" % h)
	_check(h > 1.0, "the touch Jump button makes the player jump (%.3f m)" % h)
	await _frames(40)
	var game := yard.game
	(touch.buttons["pause"] as Button).button_down.emit()
	await _frames(2)
	(touch.buttons["pause"] as Button).button_up.emit()
	_check(game.paused, "the touch Pause button pauses")
	(touch.buttons["pause"] as Button).button_down.emit()
	await _frames(2)
	(touch.buttons["pause"] as Button).button_up.emit()
	_check(not game.paused, "the touch Pause button resumes")
	game.lose()
	(touch.buttons["retry"] as Button).button_down.emit()
	await _frames(2)
	(touch.buttons["retry"] as Button).button_up.emit()
	_check(game.state == RunGame.State.PLAYING, "the touch Retry button restarts a lost run")
	_place(Vector3(0.0, 0.0, 0.0))


## Turn the view 90 degrees with a real mouse move, then push forward: the player must walk
## the way the camera looks (-X for a +90 degree yaw), not -Z.
func _test_forward_after_turn() -> void:
	_place(Vector3(0.0, 0.0, 0.0))
	await _frames(3)
	var turn := InputEventMouseMotion.new()
	turn.relative = Vector2(-(PI / 2.0) / CameraRig.MOUSE_SENS, 0.0)
	yard.rig.handle_look_input(turn, true)
	await _frames(2)
	print("NUMBER: yaw after the mouse turn = %.4f rad (90 degrees = %.4f)" % [yard.rig.yaw, PI / 2.0])
	_check(absf(yard.rig.yaw - PI / 2.0) < 0.001, "a 90 degree mouse turn sets the yaw to 90 degrees")
	var cam_fwd := -yard.rig.camera.global_transform.basis.z
	var cam_flat := Vector2(cam_fwd.x, cam_fwd.z).normalized()
	var a := Vector2(yard.player.global_position.x, yard.player.global_position.z)
	yard.player.input_override = Vector2(0.0, -1.0)  # stick forward
	await _frames(30)
	yard.player.input_override = Vector2.ZERO
	await _frames(10)
	var moved := Vector2(yard.player.global_position.x, yard.player.global_position.z) - a
	print("NUMBER: forward after a 90 degree turn moved (%.3f, %.3f) m; camera looks (%.3f, %.3f)" % [moved.x, moved.y, cam_flat.x, cam_flat.y])
	_check(moved.x < -1.5 and absf(moved.y) < 0.05, "forward after a 90 degree turn walks along -X")
	_check(moved.normalized().dot(cam_flat) > 0.999, "forward follows the way the camera looks (dot %.4f)" % moved.normalized().dot(cam_flat))
	# Back and strafe turn with the view too.
	_place(Vector3(0.0, 0.0, 0.0), PI / 2.0)
	await _frames(3)
	yard.player.input_override = Vector2(1.0, 0.0)  # stick right
	await _frames(15)
	yard.player.input_override = Vector2.ZERO
	_check(yard.player.global_position.z < -0.5, "right after a 90 degree turn walks along -Z (z %.3f)" % yard.player.global_position.z)


func _test_slope() -> void:
	# The ramp (15 degrees) rises towards -Z along x = -3.5, z from -0.5 to -4.5.
	_place(Vector3(-3.5, 0.0, 1.0))
	await _frames(5)
	yard.player.input_override = Vector2(0.0, -1.0)
	await _frames(40)
	var y_up := _feet()
	var speed_up := yard.player.flat_speed()
	print("NUMBER: on the ramp after 0.67 s: feet %.3f m, flat speed %.3f m/s, on floor %s" % [y_up, speed_up, str(yard.player.is_on_floor())])
	_check(y_up > 0.3 and yard.player.is_on_floor(), "the player climbs the 15 degree ramp (feet %.3f m)" % y_up)
	yard.player.input_override = Vector2.ZERO
	await _frames(10)
	var y1 := _feet()
	await _frames(60)
	var y2 := _feet()
	print("NUMBER: standing on the ramp for 1 s: feet moved %.4f m" % (y2 - y1))
	_check(absf(y2 - y1) < 0.02, "the player does not slide down the ramp (%.4f m)" % (y2 - y1))


func _test_camera_limits() -> void:
	var rig := yard.rig
	rig.look(0.0, 10.0)
	_check(is_equal_approx(rig.pitch, CameraRig.PITCH_MAX), "looking up stops at +30 degrees (%.1f)" % rad_to_deg(rig.pitch))
	rig.look(0.0, -10.0)
	_check(is_equal_approx(rig.pitch, CameraRig.PITCH_MIN), "looking down stops at -60 degrees (%.1f)" % rad_to_deg(rig.pitch))
	rig.yaw = 0.0
	rig.look(7.0, 0.0)
	_check(rig.yaw >= -PI and rig.yaw <= PI, "yaw stays inside -180..180 degrees (%.1f)" % rad_to_deg(rig.yaw))
	rig.pitch = CameraRig.PITCH_START


func _test_sensitivity_and_reduced_motion() -> void:
	var rig := yard.rig
	var ev := InputEventMouseMotion.new()
	ev.relative = Vector2(100.0, 0.0)
	rig.yaw = 0.0
	rig.handle_look_input(ev, true)
	var base := rig.yaw
	rig.yaw = 0.0
	rig.set_sensitivity(2.0)
	rig.handle_look_input(ev, true)
	_check(absf(rig.yaw - base * 2.0) < 0.0001, "sensitivity 2.0 turns twice as far (%.3f vs %.3f rad)" % [rig.yaw, base])
	rig.set_sensitivity(100.0)
	_check(rig.sensitivity == CameraRig.SENS_MAX, "sensitivity is clamped to the maximum")
	rig.set_sensitivity(0.0)
	_check(rig.sensitivity == CameraRig.SENS_MIN, "sensitivity is clamped to the minimum")
	rig.set_sensitivity(1.0)
	# Stick look: full stick for 30 frames, normal and with reduced motion.
	_place(Vector3(0.0, 0.0, 0.0))
	rig.reduced_motion = false
	Input.action_press("look_left", 1.0)
	await _frames(30)
	Input.action_release("look_left")
	var normal := absf(rig.yaw)
	_place(Vector3(0.0, 0.0, 0.0))
	rig.reduced_motion = true
	Input.action_press("look_left", 1.0)
	await _frames(30)
	Input.action_release("look_left")
	var reduced := absf(rig.yaw)
	rig.reduced_motion = false
	print("NUMBER: stick look in 0.5 s: normal %.3f rad, reduced motion %.3f rad" % [normal, reduced])
	_check(normal > 0.5 and absf(reduced - normal * CameraRig.REDUCED_MOTION_LOOK) < 0.01, "reduced motion halves the stick turn speed")
