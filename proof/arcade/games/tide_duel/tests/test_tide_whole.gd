extends TestKit
## What makes Tide Duel a whole game: the rag doll under K.O., lessons, two at one device, settings that stay, controllers of both kinds, the card before a duel, the way to the end.

var g: TduGame


func run() -> void:
	TduBook.open(TideBook)
	TduSave.path = "user://test_tide_duel.json"
	DirAccess.remove_absolute(TduSave.path)
	_pads()
	_save()
	g = (load("res://games/tide_duel/main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await frames(14)
	await _settings()
	await _two_people()
	await _controller()
	await _lessons()
	await _to_the_end()
	await _dolls()
	await _winners()
	await _rows()
	g.queue_free()
	await frames(3)
	DirAccess.remove_absolute(TduSave.path)
	ActJuice.calm = false


func pick(word: String) -> void:
	await frames(12)
	g.menu.at = g.menu.words.find(word)
	check(g.menu.at >= 0, "%s stands in the menu" % word)
	g.menu.take()
	await frames(2)


func _pads() -> void:
	for one: Array in [["DualSense Wireless Controller", "playstation"], ["PS5 Controller", "playstation"], ["Sony DualShock 4", "playstation"], ["Wireless Controller", "playstation"], ["Xbox Series Controller", "xbox"], ["XInput Gamepad", "xbox"], ["Xbox Wireless Controller", "xbox"]]:
		check(TduPads.family(one[0]) == one[1], "%s: %s" % one)
	for does: String in TduPads.DOES:
		check(TduPads.NAMES.values().all(func(names: Dictionary) -> bool: return names.has(TduPads.DOES[does][1])), "%s has a name on every controller" % does)
	check([TduPads.pad_of(0, []), TduPads.pad_of(1, [])] == [-1, -1], "no controller: both at the keyboard")
	check([TduPads.pad_of(0, [3]), TduPads.pad_of(1, [3])] == [-1, 3], "one: the right one has it")
	check([TduPads.pad_of(0, [3, 5]), TduPads.pad_of(1, [3, 5])] == [3, 5], "two: one for each")
	var keys: Array = TduPads.KEYS.map(func(d: Dictionary) -> Array: return d.values().reduce(func(a: Array, b: Array) -> Array: return a + b, []))
	check(not keys[0].any(func(k: int) -> bool: return k in keys[1]), "no key belongs to both")


func _save() -> void:
	TduSave.read()
	TduSave.level = 2
	TduSave.calm = true
	TduSave.beaten("nerin", 5)
	TduSave.beaten("nerin", 7)
	TduSave.read()
	check(TduSave.level == 2 and TduSave.calm and ActJuice.calm and TduSave.won == {"nerin": 5}, "settings and the best way stay")
	for rubbish: String in ["", "{", "[1]", '{"level": "x", "music": null, "won": [1], "calm": 3}']:
		var f := FileAccess.open(TduSave.path, FileAccess.WRITE)
		f.store_string(rubbish)
		f.close()
		TduSave.read()
		check(TduSave.level == 1 and TduSave.music == 100 and not TduSave.calm and TduSave.won.is_empty(), "a broken file is as none: %s" % rubbish)
	TduSave.write()


func _settings() -> void:
	await pick("SETTINGS")
	await pick("LEVEL: NORMAL")
	check(g.menu.words[0] == "LEVEL: HARD" and g._level() == 4, "one press: hard")
	await pick("CALM: OFF")
	check(ActJuice.calm, "calm works at once")
	await pick("CALM: ON")
	await pick("LEVEL: HARD")
	await pick("LEVEL: EASY")
	check(TduSave.level == 1, "round and back to normal")
	await pick("BACK")
	check(g.place == "title", "back at the title")


func _two_people() -> void:
	await pick("TWO PLAYERS")
	await pick("remi")
	await pick("fisher")
	check(g.place == "duel" and g._how.left == "remi" and g._how.right == "fisher" and g.versus.visible and not g.stage.runs, "both have chosen, the card shows them")
	await frames(TduVersus.STEPS + 4)
	check(not g.versus.visible and g.stage.runs, "then it begins")
	check(g.stage.sim.window[0] == g.stage.sim.window[1] and g.stage.sim.fighters[1].data.get_move("cut").startup == TduBook.fighter("fisher").get_move("cut").startup, "the rules are the same for both")
	while g.stage.sim.phase_id != FightSim.FIGHT:
		await frames(1)
	await key(KEY_J)
	check(g.stage.sim.fighters[1].state == FightBody.State.ATTACK and g.stage.sim.fighters[0].state != FightBody.State.ATTACK, "J: only the right one cuts")
	await frames(60)
	await key(KEY_F)
	check(g.stage.sim.fighters[0].state == FightBody.State.ATTACK and g.stage.sim.fighters[1].state != FightBody.State.ATTACK, "F: only the left one")
	g.stage.over.emit(1)
	await frames(2)
	check(g.menu.head == "LIGHT FISHER WINS" and TduBook.PEOPLE.fisher.talk[1] in g.menu.sub, "the winner has the last word")
	g._title()


func key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await frames(3)


## Every button of a controller, also the triggers, with one player.
func _controller() -> void:
	g._duel({"left": "remi", "right": "toll_keeper", "stage": "street", "level": 1})
	g.stage.control[1] = func() -> int: return 0
	while g.stage.sim.phase_id != FightSim.FIGHT:
		await frames(1)
	var me := g.stage.sim.fighters[0]
	for one: Array in [[JOY_BUTTON_X, "cut"], [JOY_BUTTON_Y, "heavy"], [JOY_BUTTON_A, "jump"], [JOY_BUTTON_B, "dodge"], [JOY_BUTTON_LEFT_SHOULDER, "guard"], [JOY_BUTTON_RIGHT_SHOULDER, "skill"]]:
		await _pad_button(one[0], true)
		await frames(4)
		check(me.state > FightBody.State.RUN or me.y > 0 or g.stage.sim.sway[0] > 0 or g.stage.sim.guards[0] > 0, "controller: %s" % one[1])
		await _pad_button(one[0], false)
		await frames(110)
	check(TduPads.last == 0 and TduPads.name_of("CUT") in ["X", "SQUARE"], "the names of the buttons follow the controller")
	for one: Array in [[JOY_AXIS_TRIGGER_LEFT, ActInput.SPECIAL], [JOY_AXIS_TRIGGER_RIGHT, ActInput.AIM]]:
		for much: float in [1.0, 0.0]:
			var e := InputEventJoypadMotion.new()
			e.axis = one[0]
			e.axis_value = much
			Input.parse_input_event(e)
			await frames(2)
			check(TduPads.triggers(0) == (one[1] if much > 0 else 0), "trigger %d at %d" % [one[0], much])
	g._unplugged(0, false)
	check(g.place == "pause", "a controller that goes away makes a pause")
	await key(KEY_SHIFT)
	check(TduPads.name_of("CUT") == "X" and TduPads.last == -1, "a key: the names of the keys again")
	g._title()


func _pad_button(which: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = which
	e.pressed = down
	Input.parse_input_event(e)
	await frames(1)


## Somebody who does what each lesson says gets through all of them.
func _lessons() -> void:
	await pick("LEARN")
	var s := g.stage
	var learn := g.learn
	var n := [0]
	s.control[0] = func() -> int:
		n[0] += 1
		return _pupil(s.sim, learn, n[0])
	var steps := 0
	while g.place == "duel" and steps < 60 * 120:
		await frames(1)
		steps += 1
	check(g.place == "end" and TduSave.learned, "all %d lessons done after %d seconds (stopped at %d)" % [TduLearn.LESSONS.size(), steps / 60, learn.at if is_instance_valid(learn) else -1])
	g._title()


func _pupil(sim: TduFight, learn: TduLearn, n: int) -> int:
	var me := sim.fighters[0]
	var foe := sim.fighters[1]
	var on := FightInput.RIGHT if foe.x > me.x else FightInput.LEFT
	var back := FightInput.LEFT + FightInput.RIGHT - on
	match learn.at:
		0, 6:
			return on if sim.gap > 1300 else FightInput.LP if n % 9 < 2 else 0
		1:
			var to: int = sim.boards[0][0]
			return (FightInput.RIGHT if to > me.x + 200 else FightInput.LEFT if to < me.x - 200 else 0) | (FightInput.UP if n % 24 < 3 else 0)
		2:
			if sim.floor_[0] > 0:
				return FightInput.DOWN
			return TduFight.GUARD if foe.state == FightBody.State.ATTACK and foe.move().startup - foe.t in range(-2, 4) else 0
		3:
			return back if foe.state == FightBody.State.ATTACK and foe.move().startup - foe.t in [3, 4] else 0
		4:
			return on if sim.gap > 1300 else FightInput.LK if n % 40 < 2 else 0
		5:
			return FightInput.AUX2 if n % 40 < 2 else 0
	return 0


func _to_the_end() -> void:
	for id: String in TduBook.ORDER:
		for i in TduBook.BOSSES.size():
			g.you = id
			g.rung = i
			g._climb()
			var boss: String = TduBook.BOSSES[i].who
			check(g._how.left == id and g._how.right == (boss if boss != id else "remi") and g._how.right != id, "step %d of the ladder as %s: against %s" % [i + 1, id, g._how.right])
			await frames(1)
	g._title()
	await frames(2)
	await pick("BOSS LADDER")
	await pick("toll_keeper")
	check(g._how.right == "remi", "nobody meets himself on the way up")
	for i in 3:
		g.stage.over.emit(0)
		if i < 2:
			await pick("NEXT")
	check(TduSave.won.get("toll_keeper") == 3, "it is remembered who beat them all")
	await pick("THE END")
	check(not g.stage.hud.visible and not g.stage.hud.writing.visible, "nothing shows through the ending")
	check(g.place == "ending" and g.menu.tale.size() == 3, "and everybody has an ending of his own")
	for id: String in TduBook.ORDER:
		var talk: Array = TduBook.PEOPLE[id].talk
		check(talk.size() == 3 and talk[2].size() == 3 and talk[2].all(func(t: String) -> bool: return TduHud.FONT.get_string_size(t, 0, -1, 46).x < 1500.0) and TduHud.FONT.get_string_size(talk[0], 0, -1, 40).x < 760.0, "%s: his words fit" % id)
	await pick("TITLE")


## Everybody is a rag doll once: he flies away from the winner, drops once without rolling, stays on the stage and in the picture, lies still in time, and stands there as always in the next round.
## Whoever wins shows it, and the words come only after that.
func _winners() -> void:
	var tops := {}
	for i in TduBook.ORDER.size():
		var id: String = TduBook.ORDER[i]
		var s := TduStage.of({"left": id, "right": TduBook.ORDER[(i + 2) % 5], "stage": ["street", "toll", "roof"][i % 3]})
		root.add_child(s)
		s.control = [func() -> int: return 0, func() -> int: return 0]
		while s.sim.phase_id != FightSim.FIGHT:
			await physics_frame
		await frames(40)
		var f := s.fighters[0]
		s.sim.wins[0] = 1
		s.fighters[1].body.hp = 0
		var lay := -1
		var shown := 0
		var steps := 0
		while not s._done and steps < 700:
			await physics_frame
			steps += 1
			if lay < 0 and s.fighters[1].doll != null and s.fighters[1].doll.lies > 0:
				lay = steps
			if f.win != null:
				shown += 1
				if shown == 1:
					check(lay >= 0, "%s: he waits until the other one lies still" % id)
				if f.win.clock == TduWins.AT + 4:
					tops[id] = f.position.y - f.tip().y
		check(f.win != null and f.win.clock > TduWins.AT + 60 and s._done, "%s: he shows that he has won, long enough to be seen, before the words come (%d steps)" % [id, shown])
		var there := f.get_global_transform_with_canvas().origin
		check(there.x > 500.0 and there.x < 1420.0, "%s: and the camera is with him (x %d)" % [id, there.x])
		var win := f.win
		s.sim.phase_id = FightSim.FIGHT                    # and all of it is taken back for the next fight
		f.follow()
		check(f.win == null and f.skin_.mood == "" and (win._was == null or f.skin_.take == win._was), "%s: then he stands there as before" % id)
		s.queue_free()
		await frames(2)
	check(tops.size() == 5, "all five have a way of their own")


## DEFLECT x3 means three in a row: a hit or a while of quiet begins it anew.
func _rows() -> void:
	var s := TduStage.of({"left": "remi", "right": "nerin", "stage": "street"})
	root.add_child(s)
	s.control = [func() -> int: return 0, func() -> int: return 0]
	while s.sim.phase_id != FightSim.FIGHT:
		await physics_frame
	var f := s.fighters[0]
	var counts: Array[int] = []
	for wait: int in [0, 30, 30, TduFighter.ROW + 5, 30]:
		var until := s.sim.step_no + wait                 # his own clock: another duel behind it may hold the world for a moment
		while s.sim.step_no < until:
			await physics_frame
		f.counts_row()
		counts.append(f.row)
	check(counts == [1, 2, 3, 1, 2], "deflects in a row are counted, and a while of quiet ends the row (%s)" % [counts])
	s._happened({"id": "hit", "who": 1, "move": s.sim.fighters[1].data.moves[0].id, "level": 1, "x": f.body.x, "y": 900, "damage": 1})
	check(f.row == 0, "and so does a hit (%d)" % f.row)
	var foe := s.fighters[1]                       # knocked off his feet: one thud, when he lies flat
	foe.body.state = FightBody.State.LAUNCHED
	foe.body.y = 600
	foe.body.vy = 0
	await frames(90)
	check(s.thuds == 1, "a fall is one thud (%d)" % s.thuds)
	var ink := s.fx                                  # a blow that is sent back takes its stroke along
	var line := PackedVector2Array([Vector2(0, 0), Vector2(200, 0), Vector2(400, 60)])
	var strokes: Array = [TduFx.Stroke.new(), TduFx.Stroke.new()]
	for one: TduFx.Stroke in strokes:
		one.line = line
		one.lives = 24
		ink.strokes.append(one)
	ink._trail[0] = [0, strokes[0], strokes[1], []]
	ink.breaks(f, Vector2.LEFT)
	check(not strokes[0] in ink.strokes and not strokes[1] in ink.strokes, "a blow that is sent back leaves no stroke in the air")
	s.queue_free()
	await frames(2)


func _dolls() -> void:
	for i in TduBook.ORDER.size():
		for falls: bool in [false, true]:
			var id: String = TduBook.ORDER[i]
			var s := TduStage.of({"left": TduBook.ORDER[(i + 1) % 5], "right": id, "stage": ["street", "toll", "roof"][i % 3]})
			root.add_child(s)
			s.control = [func() -> int: return 0, func() -> int: return 0]
			while s.sim.phase_id != FightSim.FIGHT:
				await physics_frame
			var f := s.fighters[1]
			f.body.x = s.sim.rules.half_x - 400 * i
			s.fighters[0].body.x = f.body.x - (5600 if falls else 3600)
			await frames(40)
			f.body.hp = 0
			s.sim.last[1] = 3 if falls else 0
			var seen := {}
			var inside := true
			var sound := true
			var rests := 0
			var turned := 0.0
			var xs := Vector2(INF, -INF)
			var ys := 0.0
			var steps := 0
			while s.sim.phase_id != FightSim.INTRO and steps < 600:
				await physics_frame
				steps += 1
				if f.doll == null:
					continue
				for one in f.doll.said:
					seen[one.what] = true
				rests = maxi(rests, f.doll.lies)
				turned = maxf(turned, absf(f.doll.angle))
				var there := f.get_global_transform_with_canvas().origin
				xs = Vector2(minf(xs.x, there.x), maxf(xs.y, there.x))
				ys = maxf(ys, f.floor_y - f.doll.at.y)
				if f.doll.lies > 40:
					var head := f.get_viewport().get_canvas_transform() * f.doll.head()
					inside = inside and head.x > 60.0 and head.x < 1860.0
				inside = inside and there.x > 40.0 and there.x < 1880.0 and ys < 900.0 and f.doll.at.y < f.floor_y + 1.0
				for t in f.doll.tips:
					sound = sound and t.is_finite() and t.distance_to(f.doll.at) < f.skin_.tall
			var word := "%s, %s" % [id, "nobody struck" if falls else "struck"]
			check(seen.has("slam") and seen.has("rest") and seen.has("knees") == falls and rests > 30, "%s: one drop, and he lies still (%s, %d)" % [word, seen.keys(), rests])
			check(turned <= 95.0, "%s: he never rolls over (%d degrees)" % [word, turned])
			check(inside and sound, "%s: he stays in the picture and in one piece (%s %s, x %d to %d, up to %d)" % [word, inside, sound, xs[0], xs[1], ys])
			await frames(3)
			check(f.doll == null and f.skin_.mood == "" and absf(f.position.x - f.at(f.body.x, 0).x) < 1.0 and f.body.hp > 0, "%s: he stands there again in the next round" % word)
			s.queue_free()
			await frames(2)
