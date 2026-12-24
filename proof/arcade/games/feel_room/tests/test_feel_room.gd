extends TestKit
## The training room played with real keys: title, course, foes, laboratory, pause, losing, and a bot that beats the trial boss.

var room: FeelRoom


func steps(n: int) -> void:
	await frames(n)
	await process_frame


func key(code: Key, n: int = 2) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await steps(n)


func run() -> void:
	room = (load("res://games/feel_room/main.tscn") as PackedScene).instantiate()
	root.add_child(room)
	await steps(5)
	check(ActMap.problems(FeelRoom.LEVEL).is_empty() and ActBoss.problems(FeelRoom.TRIAL).is_empty(), "level and trial have no problems")
	var y := room.hero.position.y
	await steps(20)
	check(room.mode == FeelRoom.Mode.TITLE and room.hero.steps == 0, "the title waits")
	await key(KEY_SPACE)
	await steps(20)
	check(room.mode == FeelRoom.Mode.PLAY and room.hero.position.y == y and room.hero.on_floor, "jump starts the game, and is not a jump of the hero")
	await key(KEY_SPACE, 24)
	await steps(30)
	near(room.jump_high, 50, 1, "the room measures the jump")
	await key(KEY_3)
	check(room.hero.feel.title == "hunter", "3 changes the feel")
	await key(KEY_TAB)
	check(room.hero.feel.title == "runner", "Tab takes the next one")
	await _test_pause()
	await _test_way()
	await _test_lab()
	await _test_lose()
	await _test_win()
	room.free()
	check(not paused, "nothing stays paused behind it")


func _test_pause() -> void:
	await key(KEY_ESCAPE)
	var at := room.hero.steps
	await steps(20)
	check(room.mode == FeelRoom.Mode.PAUSE and room.hero.steps == at, "Escape stops everything")
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	await key(KEY_SPACE)
	check(ActJuice.calm, "less motion can be switched on")
	await key(KEY_SPACE)
	await key(KEY_ESCAPE)
	await steps(5)
	check(room.mode == FeelRoom.Mode.PLAY and room.hero.steps > at and not ActJuice.calm, "and it goes on")


## From the course into the hall: through the weak wall with a blade.
func _test_way() -> void:
	room.set_preset(0)
	room.hero.place(Vector2(616, 144))
	room.hero.facing = 1
	await key(KEY_X)
	await steps(40)
	await key(KEY_DOWN)
	check(not ActWorld.solid(Rect2i(626, 146, 10, 8)), "the blade breaks the weak wall")
	for x in 3:
		await key(KEY_X)
		await steps(30)
	Input.action_press("act_right")
	for i in 200:
		await steps(1)
		if room.camera.room == 1 and room.hero.position.x > 690:
			break
	Input.action_release("act_right")
	check(room.camera.room == 1, "and the way leads into the hall of the foes (x %d)" % room.hero.position.x)
	var first := room.foe.kind
	await key(KEY_Q)
	check(first == "walker" and room.foe.kind == "shooter", "Q brings the next foe")
	room.hero.place(Vector2(726, 176))
	room.hero.facing = 1
	await steps(5)
	for i in 6:
		await key(KEY_X)
		await steps(6)
	check(room.combo >= 3 and room.combo_damage >= 9, "a combo on the dummy is counted: %d hits, %d damage" % [room.combo, room.combo_damage])


func _test_lab() -> void:
	room.hero.place(Vector2(1140, 176))
	await steps(40)
	check(room.camera.room == 2 and room.door.on and is_instance_valid(room.boss), "the boss waits behind a door that closes")
	room.hero.god = true
	await key(KEY_E)
	await steps(120)
	check(room.lab_name() == "strike" and room.boss.data.patterns.size() == 1, "E shows one pattern alone: %s" % room.lab_name())
	room.lab_i = -1


func _test_lose() -> void:
	room.hero.god = false
	room.call_boss()
	for i in 3000:
		await steps(1)
		if room.mode == FeelRoom.Mode.LOST:
			break
	check(room.mode == FeelRoom.Mode.LOST, "who stands still loses")
	await steps(60)
	await key(KEY_SPACE)
	await steps(5)
	check(room.mode == FeelRoom.Mode.PLAY and room.hero.hp == room.hero.feel.max_hp and room.camera.room == 0, "jump starts again")


## Plays by looking at the boss, with the same buttons a person has.
func _bot() -> int:
	var h := room.hero
	var b := room.boss
	if not is_instance_valid(b) or b.st == "dead":
		return 0
	var way := b.position.x - h.position.x
	var toward := ActInput.RIGHT if way > 0 else ActInput.LEFT
	var away := ActInput.LEFT if way > 0 else ActInput.RIGHT
	var what: String = b.pattern.get("type", "") if b.st in ["warn", "attack"] else ""
	var tap_ := ActInput.ATTACK if h.t % 4 == 0 else 0
	for s in room.shots.list:                          # low ones are jumped, the others are cut
		if s.team != ActBox.FOE or (s.v.x != 0.0 and signf(s.v.x) == signf(s.at.x - h.position.x)):
			continue
		var near_: float = absf(s.at.x - h.position.x)
		if s.clip == "wave" and near_ < 34.0:
			return ActInput.JUMP | (toward if near_ < 20.0 else 0)
		if s.clip != "wave" and near_ < 34.0 and absf(s.at.y - h.middle().y) < 26.0 and b.pattern.type != "rain":
			return tap_ | (ActInput.RIGHT if s.at.x > h.position.x else ActInput.LEFT)
	match what:
		"charge":
			if b.st == "attack" and (absf(way) < 92.0 or not h.on_floor):
				return ActInput.JUMP | toward if signf(way) == -b.facing else 0
			return away if absf(way) < 100.0 else 0
		"leap":
			var gap: float = h.position.x - b.mem.goal.x
			var side := (ActInput.RIGHT if gap >= 0.0 else ActInput.LEFT) if absf(b.mem.goal.x - 1270.0) < 70.0 else (ActInput.RIGHT if b.mem.goal.x < 1270.0 else ActInput.LEFT)
			return side if absf(gap) < 80.0 else 0
		"rain":
			for x: float in b.mem.spots:
				if absf(x - h.position.x) < 16.0:
					return ActInput.RIGHT if h.position.x >= x else ActInput.LEFT
			return 0
		"":
			if b.st == "change" or b.st == "move" and b.rest_left < 8:
				return away if absf(way) < 90.0 else 0
			return toward if absf(way) > 44.0 else tap_ | (toward if h.facing != signf(way) else 0)
	return away if absf(way) < 80.0 else 0


func _test_win() -> void:
	var tries := 0
	while tries < 3 and room.mode != FeelRoom.Mode.WON:
		tries += 1
		if room.mode == FeelRoom.Mode.LOST:
			room.build()
			room._go_on()
		room.set_preset(0)
		room.hero.control = _bot
		room.hero.place(Vector2(1140, 176))
		for i in 5000:
			await steps(1)
			if room.mode != FeelRoom.Mode.PLAY:
				break
		print("NUMBER: try %d: %s, boss %s, hero %d health, %d steps" % [tries, FeelRoom.Mode.keys()[room.mode], room.boss.hp if is_instance_valid(room.boss) else 0, room.hero.hp, room.clock])
	check(room.mode == FeelRoom.Mode.WON, "a bot with the buttons of a player beats the trial (try %d)" % tries)
	await steps(200)
	await key(KEY_ESCAPE)
