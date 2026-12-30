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


## Before the first round each comes in his own way, and stands where the rules have him when it begins. Any button cuts it short.
func _comes() -> void:
	for two: Array in [["remi", "nerin"], ["toll_keeper", "warden"], ["fisher", "remi"]]:
		var s := TduStage.of({"left": two[0], "right": two[1], "stage": "street", "comes": true, "number": 3})
		root.add_child(s)
		var said := {}
		var sound := true
		var steps := 0
		while s.coming() and steps < 300:
			await physics_frame
			steps += 1
			for f in s.fighters:
				sound = sound and f.position.is_finite() and f.position.y <= f.floor_y + 1.0 and absf(f.position.x - f.stage_x) <= s.sim.rules.half_x * TduBook.PX
				if f.comes != null:
					for what in f.comes.said:
						said[f.id + " " + what] = true
		check(absi(steps - TduComes.STEPS) <= 1 and s.sim.step_no <= 1 and sound, "%s and %s come in %d steps, over the ground of the place, before the rules begin" % [two[0], two[1], steps])
		check(two.all(func(id: String) -> bool: return said.has(id + " blow")), "and show what they carry: %s" % [said.keys()])
		check(s.fighters.all(func(f: TduFighter) -> bool: return f.position.distance_to(f.at(f.body.x, 0)) < 1.0), "both stand where the fight begins")
		s.queue_free()
		await frames(2)
	var s := TduStage.of({"left": "warden", "right": "nerin", "comes": true})
	root.add_child(s)
	await frames(12)
	s.arrive()
	await frames(2)
	check(not s.coming() and s.fighters[0].position.distance_to(s.fighters[0].at(s.fighters[0].body.x, 0)) < 1.0 and float(s.fighters[0].skin_.body._show.get_shader_parameter("ash")) == 0.0, "whoever is in a hurry has them there at once, and whole")
	s.queue_free()
	await frames(2)


func run() -> void:
	TduBook.open(TideBook)
	await _comes()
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
	var bones := PntFrogSolve.new(PntFigure.open("res://games/tide_duel/art/remi"))
	bones.mirror()                                   # on a slow phone he may turn round before his first picture
	bones.lives = true
	bones.pose(PntPose.rest())
	check(Array(bones.spot).all(func(v: Vector3) -> bool: return v.is_finite()), "turned round before his first picture he still has all his bones")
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
	await _writes_and_hits()
	g.rung = 0
	g.stage.over.emit(0)
	await frames(14)
	check(g.menu.words[0] == "NEXT", "a boss is beaten: the next one waits")
	await key(KEY_X)
	await frames(4)
	check(g.rung == 1 and g._how.right == (TduBook.BOSSES[1].who if g.you != TduBook.BOSSES[1].who else "remi"), "and comes")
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


## FIGHT! is written until the very step in which the fight begins, and a blow that lands is seen in the same step: burst, hurt pose, all before the stillness.
func _writes_and_hits() -> void:
	for word: String in ["ROUND 1", "ROUND 2", "ROUND 3", "FIGHT!", "FINISH!", "K.O."]:
		for c in word:
			check(TduWriting.GLYPHS.has(c), "Remi can write %s of %s" % [c, word])
	g._duel({"left": "remi", "right": "nerin", "stage": "toll", "level": 2})
	var s := g.stage
	s.control = [func() -> int: return 0, func() -> int: return 0]
	var last := [-1]
	s.hud.writing.landed.connect(func() -> void: last[0] = s.sim.step_no)
	while s.sim.phase_id != FightSim.FIGHT:
		await frames(1)
	var begins := s.sim.step_no
	await frames(6)
	check(absi(last[0] - begins) <= 1, "the last stroke falls with the first step of the fight: %d and %d" % [last[0], begins])
	await frames(40)
	check(s.hud.writing.words.is_empty(), "and the word is gone when it matters")
	var b := s.sim.fighters[0]
	s.sim.fighters[1].x = b.x + 1500
	FightAct.start(s.sim, b, b.data.get_move("cut").index, true)
	for i in 40:
		await frames(1)
		if b.contact != 0:
			break
	check(s.fx.splats.size() == 1, "one blow, one burst")
	check(s.fighters[1].skin_.moves.face == "hurt" and not ActStep.running(), "he is hurt already while the world stands still: %s" % s.fighters[1].skin_.moves.face)
	await frames(30)
	check(s.fx.splats.is_empty(), "and the burst is gone")
