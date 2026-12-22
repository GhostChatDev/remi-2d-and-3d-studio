extends TestKit
## The whole game from outside: every room of the House as it is really built, pause, settings, map, falling, both ends, the way back.

var game: CasGame


func run() -> void:
	CasSave.path = "user://castle_test_game.json"
	CasSave.forget()
	game = load("res://games/castle/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await frames(10)
	await _key(KEY_Z)
	await frames(40)
	check(game.play is CasPlayHouse and not game.lines.is_empty(), "Z on the first row begins the House with its story")
	await _all_said()
	await _rooms()
	await _throws()
	await _stop_and_go()
	await _fall()
	await _ends()
	await _shop()
	await _home()
	CasSave.forget()


func _key(key: Key, wait: int = 4) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.keycode = key
		e.pressed = down
		Input.parse_input_event(e)
		await frames(wait)


func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await frames(4)


func _all_said() -> void:
	for i in 60:
		if game.lines.is_empty():
			return
		await _key(KEY_Z, 2)


## Each thing one can throw, thrown with the real button at a butler: it leaves the hand, costs its wax and does what its line says.
func _throws() -> void:
	var p := game.play as CasPlayHouse
	for id: String in CasArms.THROWN:
		if id == "guard":
			continue
		p.enter("h6", -1, 0)
		p.stage.start_at(p.hero.position + Vector2(60, 0), 1)
		var foe := CasFoes.make("butler", 5.0)
		p.stage.actors.add_child(foe)
		foe.place(p.hero.position + Vector2(46, 0))
		p.h.d.subs = [id]
		p.h.d.sub = id
		p.hero.wax = 20
		await _key(KEY_V, 12)
		var left := p.hero.wax
		var pains: CasPains = p.stage.pains[foe]
		var clip: String = p.stage.shots.list[0].clip if not p.stage.shots.list.is_empty() else "none"
		var froze := false
		for i in 60:
			await physics_frame
			froze = froze or pains.frozen > 0
		check(foe.hp < int(foe.data.hp) and left == 20 - int(CasArms.THROWN[id].cost), "%s hits (%d of %d) for its wax (%d left, seen as '%s')" % [id, foe.hp, foe.data.hp, left, clip])
		check(froze == (id == "bell"), "%s %s" % [id, "freezes" if froze else "does not freeze"])


func _rooms() -> void:
	var p := game.play as CasPlayHouse
	p.hero.god = true
	var bad: Array[String] = []
	var doors := 0
	for id: String in p.h.rooms:
		var r: CasRooms.Room = p.h.rooms[id]
		for side: int in [-1, 1]:
			for k: int in (r.left if side < 0 else r.right):
				doors += 1
				p.enter(id, side, k)
				await frames(3)
				if ActWorld.solid(p.hero.box()):
					bad.append("%s: the hero stands in a wall at door %d/%d %s" % [id, side, k, p.hero.position])
				for n in p.stage.actors.get_children():
					var f := n as ActFoe
					if f != null and (ActWorld.solid(f.box()) or not f.flies() and not f.on_floor):
						bad.append("%s: %s stands badly at %s" % [id, f.kind, f.position])
					if f != null and not f is ActBoss and absf(f.position.x - p.hero.position.x) < 56.0 and absf(f.position.y - p.hero.position.y) < 30.0:
						bad.append("%s: %s waits right at door %d/%d" % [id, f.kind, side, k])
	check(bad.is_empty() and doors >= 78, "40 rooms, %d doors: nobody stands in a wall, in the air or in the door: %s" % [doors, bad])
	p.enter("h3", -1, 0)
	await frames(3)


func _stop_and_go() -> void:
	var p := game.play as CasPlayHouse
	await _key(KEY_ESCAPE)
	check(game.menu != null and paused, "Escape stops the clock")
	var at: Vector2 = p.hero.position
	var steps: int = p.h.d.steps
	await _key(KEY_RIGHT)
	await frames(10)
	check(p.hero.position == at and p.h.d.steps == steps, "nothing moves and no time runs in the pause")
	for i in game.menu.rows.size():
		if game.menu.rows[game.menu.i].text != "Sound and motion":
			await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_A)
	await _key(KEY_LEFT)
	check(is_equal_approx(game.settings.music, 0.7) or game.settings.music < 0.8, "the music is turned down to %.1f" % game.settings.music)
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _pad(JOY_BUTTON_A)
	check(game.settings.calm and ActJuice.calm, "less motion is on")
	check(CasSave.read().get("settings", {}).get("calm", false), "and written down")
	ActJuice.shake(1.0)
	await frames(2)
	check(ActJuice.current.offset == Vector2i.ZERO, "nothing shakes any more")
	await _pad(JOY_BUTTON_B)
	await _pad(JOY_BUTTON_B)
	check(game.menu == null and not paused, "B goes back to the game")
	await _pad(JOY_BUTTON_BACK)
	check(game.map_open, "Back opens the map")
	await _key(KEY_M)
	check(not game.map_open, "M closes it")


func _fall() -> void:
	var p := game.play as CasPlayHouse
	p.hero.god = false
	p.h.d.level = 3
	p.hero.feel.max_hp = p.h.hp_max()
	p.enter("l4", -1, p.h.rooms.l4.left[0])
	await frames(3)
	p.stage.start_at(p.stage.spots.filter(func(s: Dictionary) -> bool: return s.sign == "s")[0].at, 1)
	await frames(3)
	await _key(KEY_UP)
	check(CasSave.read().get("house", {}).get("chair", "") == "l4", "the chair writes the game down")
	p.enter("h3", -1, 0)
	await frames(3)
	var full: int = p.hero.hp
	p.hero.take({"damage": 5, "dir": 1, "knock": 1.0})
	check(p.hero.hp < full and p.hero.regain_left > 0, "what is lost can be won back for %d steps" % p.hero.regain_left)
	await frames(40)
	p.hero.hurt.safe = 0
	p.hero.take({"damage": 999, "dir": 1, "knock": 1.0})
	await frames(150)
	check(game.menu != null and int(p.h.d.falls) == 1, "falling opens the choice")
	await _key(KEY_Z)
	await frames(60)
	check(p.stage.room.id == "l4" and p.hero.st != "dead" and p.hero.hp == p.hero.feel.max_hp and int(p.h.d.level) == 3, "he wakes up in the last chair, full, and keeps his level: %s %s %d/%d level %d" % [p.stage.room.id, p.hero.st, p.hero.hp, p.hero.feel.max_hp, p.h.d.level])


func _ends() -> void:
	for names: Array in [[], CasThings.NAMES.duplicate()]:
		game.start_house(true)
		await frames(50)
		await _all_said()
		var p := game.play as CasPlayHouse
		p.h.d.names = names
		p.h.d.told = names.duplicate()
		p.finish()
		await frames(50)
		var want := "chair" if names.is_empty() else "dawn"
		check(game.ending != null and game.ending.which == want, "%d names told: the end is '%s'" % [names.size(), want])
		await _all_said()
		await frames(50)
		await _key(KEY_Z)
		await frames(60)
		check(game.title != null, "and it leads back to the title")


func _shop() -> void:
	game.start_turn(77, 1)
	await frames(60)
	await _all_said()
	var p := game.play as CasPlayTurn
	p.t.coins = 500
	var id := p.t.plan.first("shop")
	p.enter(id, -1, -1)
	p.stage.start_at(p.stage.spots.filter(func(s: Dictionary) -> bool: return s.sign == "S")[0].at, 1)
	await frames(5)
	await _key(KEY_UP)
	check(game.menu != null and "coins" in game.menu.title, "a price stands at the goods")
	var price: int = p.stage.spots.filter(func(s: Dictionary) -> bool: return s.sign == "S")[0].price
	await _key(KEY_Z)
	check(p.t.coins == 500 - price and game.menu == null, "bought for %d coins" % price)
	p.hero.take({"damage": 999, "dir": 1, "knock": 1.0})
	await frames(160)
	check(game.menu != null and int(game.saved.turn.runs) == 1, "a fall ends the night and is counted")


func _home() -> void:
	game.leave()
	await frames(6)
	check(current_scene != null and current_scene != game and current_scene.scene_file_path == Launcher.MAIN, "the way back leads to the arcade")
	check(not paused, "and nothing stays paused")
