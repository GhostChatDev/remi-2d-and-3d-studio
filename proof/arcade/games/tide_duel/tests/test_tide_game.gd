extends TestKit
## Tide Duel through its real scene with real keys: title, choice, the wheel, a duel, pause, the end, the ladder.

var g: TduGame


func key(code: Key, n: int = 3) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await frames(n)


func run() -> void:
	g = (load("res://games/tide_duel/main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await frames(20)
	check(g.place == "title" and g.stage != null and not g.stage.shows_bars, "the title, with a duel behind it")
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	check(g.menu.words[g.menu.at] == TduGame.CHANCE, "down twice: all random")
	await key(KEY_X)
	await frames(100)
	check(g.place == "duel" and g._how.left != g._how.right, "the wheel stops, and two different ones stand there: %s" % g._how)
	while g.stage.sim.phase_id != FightSim.FIGHT:
		await frames(1)
	g.stage.control[1] = func() -> int: return 0
	await key(KEY_X)
	check(g.stage.sim.fighters[0].state == FightBody.State.ATTACK, "X cuts")
	await key(KEY_ESCAPE)
	await frames(12)
	var step: int = g.stage.sim.step_no
	await frames(10)
	check(g.place == "pause" and g.stage.sim.step_no == step, "Escape: everything stands still")
	await key(KEY_X)
	await frames(6)
	check(g.place == "duel" and g.stage.sim.step_no > step, "GO ON")
	var floor_y: float = g.stage.fighters[0].floor_y
	for id: String in TduBook.STAGES:
		g._duel({"left": "remi", "right": "nerin", "stage": id, "level": 2})
		await frames(4)
		var ground: WldGround = g.stage.place.ground
		var x: float = TduBook.STAGES[id].x
		floor_y = g.stage.fighters[0].floor_y
		check(absf(g.stage.fighters[0].position.y - floor_y) < 1.0 and absf(ground.way(g.stage.fighters[0].position.x) - floor_y) < 9.0, "%s: his feet are on the painted ground" % id)
		for one: Array in TduBook.STAGES[id].boards:
			var y: float = floor_y - one[2] * TduBook.PX
			check(absf(ground.stands(x + one[0] * TduBook.PX, y - 5.0) - y) < 2.0, "%s: the painted plank lies where the rules have it" % id)
	g.rung = 0
	g.stage.over.emit(0)
	await frames(14)
	check(g.menu.words[0] == "NEXT", "a boss is beaten: the next one waits")
	await key(KEY_X)
	await frames(4)
	check(g.rung == 1 and g._how.right == TduBook.BOSSES[1].who, "and comes")
	g.stage.over.emit(1)
	await frames(14)
	await key(KEY_X)
	await frames(4)
	check(g.place == "duel" and g.rung == 1, "lost: once more against the same one, at once")
	g.rung = 2
	g.stage.over.emit(0)
	check(g.place == "won", "the last boss: the end")
	for id: String in TduBook.ORDER:
		for clip: String in TduBook.PEOPLE[id].clips.values() + TduBook.PEOPLE[id].skills.values().map(func(m: Dictionary) -> String: return m.clip):
			var f := TduFighter.enter(id, TduBook.sim(id, "nerin"), 0)
			root.add_child(f)
			f.dress(1.0)
			check(f.skin_.moves.has(clip + ".hit") or f.skin_.moves.has(clip + ".go"), "%s has the drawn blow %s" % [id, clip])
			f.free()
	g.queue_free()
	await frames(3)
