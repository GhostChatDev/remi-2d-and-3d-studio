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


func _test_speed() -> void:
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
	# Back in the open: the arm comes back.
	_place(Vector3(0.0, 0.0, 0.0), PI / 4.0)
	await _frames(10)
	var back_len := yard.rig.arm_length()
	print("NUMBER: arm length back in the open = %.3f m" % back_len)
	_check(back_len >= 2.9, "the arm comes back to about 3 m (%.3f m)" % back_len)
