extends SceneTree
## Headless tests of the 3D test room.
## Run from proof/relay-yard:  godot --headless --fixed-fps 60 -s tests/test_yard.gd
## --fixed-fps 60 makes every frame exactly 1/60 s, so the numbers are the same on every run.

var yard: Yard
var failures: int = 0


func _initialize() -> void:
	yard = (load("res://main.tscn") as PackedScene).instantiate() as Yard
	root.add_child(yard)
	_run.call_deferred()


func _run() -> void:
	await _frames(2)
	_test_input_map()
	await _test_real_input()
	_test_mouse_look()
	await _test_speed()
	await _test_wall()
	await _test_camera_arm()
	print("RESULT: %s (%d failed)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		failures += 1


func _place(pos: Vector3, yaw: float = 0.0, pitch: float = CameraRig.PITCH_START) -> void:
	var p := yard.player
	p.input_override = Vector2.ZERO
	p.global_position = Vector3(pos.x, YardPlayer.HEIGHT * 0.5 + 0.01, pos.z)
	p.velocity = Vector3.ZERO
	yard.rig.yaw = yaw
	yard.rig.pitch = pitch


func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _test_input_map() -> void:
	for action: String in InputSetup.ACTIONS:
		var has_key := false
		var has_pad := false
		for ev in InputMap.action_get_events(action):
			has_key = has_key or ev is InputEventKey
			has_pad = has_pad or ev is InputEventJoypadMotion
		_check(has_key and has_pad, "action %s has a key and a controller axis" % action)
	_check(yard.get_node_or_null("TouchControls") != null, "touch controls are in the scene")


## Moves the player for 0.5 s with real input (no input_override) and returns the flat move.
func _move_with(press: Callable, release: Callable) -> Vector2:
	_place(Vector3(0.0, 0.0, 3.0))
	await _frames(3)
	yard.player.input_override = null
	var a := _flat(yard.player.global_position)
	press.call()
	await _frames(30)
	release.call()
	await _frames(15)
	var moved := _flat(yard.player.global_position) - a
	yard.player.input_override = Vector2.ZERO
	return moved


func _key(code: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)


func _axis(axis: JoyAxis, value: float, device: int = 0) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = device
	ev.axis = axis
	ev.axis_value = value
	Input.parse_input_event(ev)


func _test_real_input() -> void:
	var by_key := await _move_with(func() -> void: _key(KEY_W, true), func() -> void: _key(KEY_W, false))
	print("NUMBER: W key for 0.5 s moved (%.3f, %.3f) m" % [by_key.x, by_key.y])
	_check(by_key.y < -1.5 and absf(by_key.x) < 0.01, "the W key moves the player forward (-Z)")
	var by_pad := await _move_with(func() -> void: _axis(JOY_AXIS_LEFT_X, 1.0), func() -> void: _axis(JOY_AXIS_LEFT_X, 0.0))
	print("NUMBER: left stick right for 0.5 s moved (%.3f, %.3f) m" % [by_pad.x, by_pad.y])
	_check(by_pad.x > 1.5 and absf(by_pad.y) < 0.01, "the controller stick moves the player right (+X)")
	var by_pad2 := await _move_with(func() -> void: _axis(JOY_AXIS_LEFT_X, 1.0, 1), func() -> void: _axis(JOY_AXIS_LEFT_X, 0.0, 1))
	print("NUMBER: second controller (device 1) stick right for 0.5 s moved (%.3f, %.3f) m" % [by_pad2.x, by_pad2.y])
	_check(by_pad2.x > 1.5, "a second controller (device 1) also moves the player")
	var touch: TouchControls = yard.get_node("TouchControls")
	var size := touch.get_viewport().get_visible_rect().size
	var start := Vector2(size.x * 0.25, size.y * 0.5)
	var press := func() -> void:
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.position = start
		t.pressed = true
		touch._input(t)
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = start + Vector2(0.0, -TouchControls.STICK_RADIUS)
		touch._input(d)
	var release := func() -> void:
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.position = start
		t.pressed = false
		touch._input(t)
	var by_touch := await _move_with(press, release)
	print("NUMBER: touch stick up for 0.5 s moved (%.3f, %.3f) m" % [by_touch.x, by_touch.y])
	_check(by_touch.y < -1.5 and absf(by_touch.x) < 0.01, "the touch stick moves the player forward (-Z)")
	_check(yard.player.touch_move == Vector2.ZERO, "lifting the finger stops the touch stick")


func _test_mouse_look() -> void:
	var rig := yard.rig
	rig.yaw = 0.0
	var real := InputEventMouseMotion.new()
	real.relative = Vector2(100.0, 0.0)
	var turned := rig.handle_look_input(real, true)
	var real_yaw := rig.yaw
	_check(turned and absf(real_yaw + 100.0 * CameraRig.MOUSE_SENS) < 0.0001, "a real mouse move turns the view (yaw %.3f rad)" % real_yaw)
	rig.yaw = 0.0
	var copied := InputEventMouseMotion.new()
	copied.relative = Vector2(100.0, 0.0)
	copied.device = InputEvent.DEVICE_ID_EMULATION
	_check(not rig.handle_look_input(copied, true) and rig.yaw == 0.0, "a mouse move copied from a touch does not turn the view")
	var tap := InputEventMouseButton.new()
	tap.pressed = true
	tap.device = InputEvent.DEVICE_ID_EMULATION
	rig.capture_requested = false
	rig.handle_look_input(tap, false)
	_check(not rig.capture_requested, "a tap copied from a touch does not capture the mouse")
	var click := InputEventMouseButton.new()
	click.pressed = true
	rig.handle_look_input(click, false)
	_check(rig.capture_requested, "a real mouse click does capture the mouse")
	var esc := InputEventKey.new()
	esc.pressed = true
	esc.keycode = KEY_ESCAPE
	rig.handle_look_input(esc, true)
	_check(not rig.capture_requested, "Escape lets the mouse go")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Distance covered in 1 s at full speed (after a 0.5 s run-up), straight and diagonal.
func _distance_in_1s(start: Vector3, stick: Vector2) -> float:
	_place(start)
	await _frames(3)
	yard.player.input_override = stick
	await _frames(30)
	var a := _flat(yard.player.global_position)
	await _frames(60)
	var b := _flat(yard.player.global_position)
	yard.player.input_override = Vector2.ZERO
	return a.distance_to(b)


## Frames until the flat speed reaches (or drops to) a target, at most 60.
func _frames_until(stick: Vector2, done: Callable) -> int:
	yard.player.input_override = stick
	for i in range(1, 61):
		await physics_frame
		if done.call():
			return i
	return 99


func _test_speed() -> void:
	_place(Vector3(0.0, 0.0, 5.5))
	await _frames(3)
	var up := await _frames_until(Vector2(0.0, -1.0), func() -> bool: return yard.player.flat_speed() >= YardPlayer.RUN_SPEED - 0.001)
	print("NUMBER: rest to full speed = %d frames = %.3f s" % [up, up / 60.0])
	_check(up / 60.0 <= YardPlayer.ACCEL_TIME + 0.001, "full speed in %.3f s (ACCEL_TIME %.2f s)" % [up / 60.0, YardPlayer.ACCEL_TIME])
	var down := await _frames_until(Vector2.ZERO, func() -> bool: return yard.player.flat_speed() <= 0.001)
	print("NUMBER: full speed to stop = %d frames = %.3f s" % [down, down / 60.0])
	_check(down / 60.0 <= YardPlayer.STOP_TIME + 0.001, "stops in %.3f s (STOP_TIME %.2f s)" % [down / 60.0, YardPlayer.STOP_TIME])
	var straight := await _distance_in_1s(Vector3(0.0, 0.0, 5.5), Vector2(0.0, -1.0))
	print("NUMBER: straight distance in 1 s = %.3f m" % straight)
	_check(absf(straight - 5.0) <= 0.25, "5 m in 1 s at full speed, within 5%% (got %.3f m)" % straight)
	var diag := await _distance_in_1s(Vector3(-3.0, 0.0, 5.5), Vector2(1.0, -1.0))
	print("NUMBER: diagonal distance in 1 s = %.3f m (ratio %.4f)" % [diag, diag / straight])
	_check(diag <= straight + 0.001, "diagonal is no faster than straight (%.3f <= %.3f m)" % [diag, straight])
	yard.player.input_override = Vector2(1.0, -1.0)
	var stick_len := yard.player.read_move().length()
	yard.player.input_override = Vector2.ZERO
	_check(stick_len <= 1.0001, "a two-key diagonal stick is clamped to length 1 (%.4f)" % stick_len)


func _test_wall() -> void:
	# Corner wall A: its near face is at z = 4.8. Walk into it for 2 s.
	_place(Vector3(3.5, 0.0, 2.5))
	await _frames(3)
	yard.player.input_override = Vector2(0.0, 1.0)
	await _frames(120)
	var z := yard.player.global_position.z
	var limit := 4.8 - YardPlayer.RADIUS
	print("NUMBER: player z against the wall = %.3f m (face at 4.8, radius %.1f)" % [z, YardPlayer.RADIUS])
	_check(z <= limit + 0.02, "the wall stops the player (z %.3f <= %.3f)" % [z, limit + 0.02])
	_check(absf(yard.player.velocity.z) < 0.5, "no speed into the wall (vz %.3f m/s)" % yard.player.velocity.z)
	yard.player.input_override = Vector2.ZERO


func _test_camera_arm() -> void:
	# Free: the arm is 3 m.
	_place(Vector3(0.0, 0.0, 0.0), PI / 4.0)
	await _frames(10)
	var free_len := yard.rig.arm_length()
	print("NUMBER: arm length in the open = %.3f m" % free_len)
	_check(free_len >= 2.9, "the arm is about 3 m in the open (%.3f m)" % free_len)
	# In the corner, looking out of it: the camera would be behind the walls.
	_place(Vector3(4.2, 0.0, 4.2), PI / 4.0)
	await _frames(10)
	var corner_len := yard.rig.arm_length()
	print("NUMBER: arm length in the corner = %.3f m" % corner_len)
	_check(corner_len < 2.0, "the arm gets shorter in the corner (%.3f m)" % corner_len)
	# As far into the corner as the walls let him: he would fill the picture, so he is not shown.
	var body := Node3D.new()
	yard.player.add_child(body)
	yard.rig.body = body
	_place(Vector3(4.5, 0.0, 4.5), PI / 4.0)
	await _frames(10)
	print("NUMBER: arm length with the back in the corner = %.3f m" % yard.rig.arm_length())
	_check(yard.rig.arm_length() < CameraRig.NEAR and not body.visible, "too near: the body is not shown")
	# Back in the open: the arm comes back.
	_place(Vector3(0.0, 0.0, 0.0), PI / 4.0)
	await _frames(10)
	var back_len := yard.rig.arm_length()
	print("NUMBER: arm length back in the open = %.3f m" % back_len)
	_check(back_len >= 2.9, "the arm comes back to about 3 m (%.3f m)" % back_len)
	_check(body.visible, "and he is seen again")
