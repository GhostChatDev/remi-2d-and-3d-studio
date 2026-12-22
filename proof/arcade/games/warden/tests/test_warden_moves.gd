extends WarRing
## The legs: speeds, jump, coyote, buffer, climbing, gliding, and that nothing of it depends on luck.


func run() -> void:
	check(WarData.problems().is_empty(), "the lists of attacks have no mistakes %s" % [WarData.problems()])
	await make_ring()
	Input.action_press("war_up")
	await go(20)
	near(hero.flat_speed(), WarData.HERO.run, 0.05, "running speed after 20 steps")
	check(hero.speed.z < -5.0, "up on the stick is away from the camera")
	Input.action_release("war_up")
	await go(12)
	near(hero.flat_speed(), 0.0, 0.05, "stands 12 steps after letting go")
	# jump: height from the numbers, and a short press jumps lower
	var top: Array = [0.0]
	var watch := func() -> void: top[0] = maxf(top[0], hero.global_position.y - 100.0)
	Input.action_press("war_jump")
	await go(50, watch)
	Input.action_release("war_jump")
	near(top[0], pow(WarData.HERO.jump, 2) / (2.0 * WarData.HERO.gravity), 0.10, "height of a full jump")
	var full: float = top[0]
	await go(10)
	top[0] = 0.0
	await press("war_jump", 3)
	await go(50, watch)
	check(top[0] < full * 0.7 and top[0] > 0.3, "a short press jumps lower: %.2f of %.2f m" % [top[0], full])
	# coyote: a platform, off its edge, the button comes late
	block(Vector3(20, 101.0, 0), Vector3(6, 2, 6))
	for late: Array in [[4, true], [12, false]]:
		await clear()
		hero.global_position = Vector3(21.5, 102.05, 0)
		await go(4)
		Input.action_press("war_right")
		while hero.is_on_floor():
			await go(1)
		await go(late[0])
		said.clear()
		await press("war_jump", 3)
		Input.action_release("war_right")
		check((count("jump") == 1) == late[1], "%d steps over the edge a jump is %s" % [late[0], "still given" if late[1] else "too late"])
		await go(40)
	# buffer: asked for while still falling
	await clear()
	hero.global_position = Vector3(0, 101.2, 0)
	hero.speed = Vector3.ZERO
	await go(1)
	while hero.global_position.y > 100.45:
		await go(1)
	said.clear()
	await press("war_jump", 2)
	await go(12)
	check(count("jump") == 1, "a jump asked for just before the landing comes with the landing")
	# ledge: 2.7 m is climbed, 4 m is not
	for wall: Array in [[2.7, true], [4.0, false]]:
		await clear()
		block(Vector3(-20, 100.0 + wall[0] * 0.5, -5), Vector3(6, wall[0], 6))
		hero.global_position = Vector3(-20, 100.05, 0)
		await go(3)
		Input.action_press("war_up")
		await go(16)
		Input.action_press("war_jump")
		await go(70)
		Input.action_release("war_jump")
		Input.action_release("war_up")
		check((hero.global_position.y > 100.0 + wall[0] - 0.1) == wall[1], "an edge at %.1f m is %s" % [wall[0], "climbed" if wall[1] else "too high"])
		solids.get_child(solids.get_child_count() - 1).free()
	# glide: only with the ember, sinks slowly, rises in the wind
	for sail: bool in [false, true]:
		await clear()
		hero.can_glide = sail
		hero.global_position = Vector3(0, 108, 0)
		hero.speed = Vector3.ZERO
		Input.action_press("war_up")
		Input.action_press("war_jump")
		await go(60)
		if sail:
			near(hero.speed.y, -WarData.HERO.glide_sink, 0.05, "sinking under the sail")
			near(hero.flat_speed(), WarData.HERO.glide_speed, 0.3, "speed under the sail")
			await go(1)
			for i in 40:
				hero.wind = WarData.HERO.wind_up
				await go(1)
			hero.wind = 0.0
			near(hero.speed.y, WarData.HERO.wind_up, 0.05, "rising in the wind")
		else:
			check(hero.speed.y < -15.0, "without the ember she falls")
		Input.action_release("war_up")
		Input.action_release("war_jump")
	# carrying: slow, no jump
	await clear()
	var stone := RigidBody3D.new()
	stone.freeze = true
	world.add_child(stone)
	hero.held = stone
	Input.action_press("war_up")
	await go(20)
	near(hero.flat_speed(), WarData.HERO.carry, 0.05, "speed with a stone in the arms")
	said.clear()
	await press("war_jump", 3)
	check(count("jump") == 0, "no jump with a stone in the arms")
	Input.action_release("war_up")
	hero.held = null
	await _hands()


## Real events of keyboard and controller, not only actions: both reach the same hero.
func _hands() -> void:
	for pad: bool in [false, true]:
		await clear()
		for on: bool in [true, false]:
			if pad:
				var stick := InputEventJoypadMotion.new()
				stick.axis = JOY_AXIS_LEFT_Y
				stick.axis_value = -1.0 if on else 0.0
				Input.parse_input_event(stick)
			else:
				var key := InputEventKey.new()
				key.physical_keycode = KEY_W
				key.pressed = on
				Input.parse_input_event(key)
			await go(15)
			if on:
				check(hero.speed.z < -5.0, "%s: she runs" % ("the stick" if pad else "the W key"))
		said.clear()
		var hit: InputEvent = InputEventJoypadButton.new() if pad else InputEventMouseButton.new()
		hit.set("button_index", JOY_BUTTON_X if pad else MOUSE_BUTTON_LEFT)
		hit.set("pressed", true)
		Input.parse_input_event(hit)
		await go(4)
		check(hero.st == "attack", "%s: she strikes" % ("button X" if pad else "a click"))
		hit = hit.duplicate()
		hit.set("pressed", false)
		Input.parse_input_event(hit)
		await go(40)
