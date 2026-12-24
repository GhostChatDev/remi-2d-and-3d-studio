extends TestKit
## The rules of the game around the fights: ladder, story, save file, keys, the last opponent, stages, looks.


func run() -> void:
	_letters_on_the_sun()
	ArnSave.path = "user://arena_test_parts.json"
	_ladder()
	_save()
	_keys()
	_last_one()
	_moves()
	await _stages()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArnSave.path))


func _ladder() -> void:
	for hero in ArnCast.PLAYABLE:
		var l := ArnLadder.new(hero, 3)
		var met: Dictionary = {}
		var levels: Array[int] = []
		var words: int = 0
		while not l.done():
			var n: Dictionary = l.next()
			met[n.name] = true
			levels.append(n.level)
			words += n.words.size()
			check(n.variant == (2 if l.at == 3 else 0) and n.night == (l.at == 4), "%s, fight %d: %s" % [hero, l.at + 1, ["own colours", "own colours", "own colours", "a shadow", "at night"][l.at]])
			check(ArnStage.ids().has(n.stage), "%s, fight %d is on a real stage" % [hero, l.at + 1]) if not ArnStage.ids().has(n.stage) else null
			l.won()
		check(met.size() == 5 and met.has("The Snuffer") and met.has("Your own shadow") and not met.has(ArnCast.data(hero).name), "%s meets five different opponents: %s" % [hero, ", ".join(met.keys())])
		check(levels[0] == 2 and levels[4] == 4 and levels == _sorted(levels), "%s: they get stronger %s" % [hero, str(levels)])
		check(words == 10 and l.person().ending.size() >= 2 and l.person().why.length() > 40, "%s has words before every fight and an ending" % hero)
	check(ArnLadder.new("tove", 1).next().level == 1 and _last_level(5) == 5, "levels stay between 1 and 5")


func _last_level(level: int) -> int:
	var l := ArnLadder.new("tove", level)
	l.at = 4
	return l.next().level


func _sorted(a: Array[int]) -> Array[int]:
	var b: Array[int] = a.duplicate()
	b.sort()
	return b


func _save() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ArnSave.path))
	ArnSave.load_all()
	check(ArnSave.data.rounds == 3 and ArnSave.data.best.is_empty(), "without a file everything is fresh")
	check(ArnSave.ladder_done("nima", 2, 3, 200), "the first result is the best one")
	check(not ArnSave.ladder_done("nima", 2, 4, 100), "more tries are not better, even when faster")
	check(ArnSave.ladder_done("nima", 2, 3, 150), "faster with as many tries is better")
	check(ArnSave.ladder_done("nima", 3, 9, 900), "a harder level beats all of it")
	ArnSave.data.music = 4
	ArnSave.write()
	ArnSave.load_all()
	check(ArnSave.data.music == 4 and ArnSave.data.best.nima.level == 3, "the file brings it back")
	for bad: String in ["{", "[]", "{\"music\": \"loud\", \"rounds\": 77, \"best\": 3}"]:
		var f := FileAccess.open(ArnSave.path, FileAccess.WRITE)
		f.store_string(bad)
		f.close()
		ArnSave.load_all()
		check(ArnSave.data.music == 7 and ArnSave.data.rounds == 3 and ArnSave.data.best is Dictionary, "a broken file does no harm: %s" % bad)


func _keys() -> void:
	ArnSave.data = ArnSave.FRESH.duplicate(true)
	ArnPad.ready_up()
	var used: Dictionary = {}
	for p in 2:
		for move in ArnPad.MOVES:
			used[ArnPad.binding(p, move)] = true
	check(used.size() == 22, "22 different keys for two players")
	ArnPad.bind(0, "lp", "k%d" % KEY_K)
	check(ArnPad.binding(0, "lp") == "k%d" % KEY_K and ArnPad.binding(0, "rk") == "k%d" % KEY_U, "a key that is taken changes places")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_K
	e.pressed = true
	check(e.is_action_pressed(ArnPad.action(0, "lp")) and not e.is_action_pressed(ArnPad.action(0, "rk")), "the new key does the work")
	ArnPad.bind(1, "up", "k%d" % KEY_W)
	check(ArnPad.binding(0, "up") == "k%d" % KEY_UP, "also between the two players")
	ArnPad.unbind_all()
	check(ArnPad.binding(0, "lp") == "k%d" % KEY_U, "and everything goes back")
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_X
	b.pressed = true
	b.device = 1
	check(b.is_action_pressed(ArnPad.action(1, "lp")) and not b.is_action_pressed(ArnPad.action(0, "lp")), "the second pad belongs to player 2")
	ArnSave.data.pad_first = 2
	ArnPad.ready_up()
	check(b.is_action_pressed(ArnPad.action(0, "lp")), "or to player 1, as he likes")
	ArnSave.data.pad_first = 1
	ArnPad.ready_up()
	Input.action_press(ArnPad.action(0, "left"))
	Input.action_press(ArnPad.action(0, "right"))
	Input.action_press(ArnPad.action(0, "throw"))
	check(ArnPad.bits(0) == FightInput.LP | FightInput.LK, "left and right together are nothing, the throw key is two buttons")
	for move: String in ["left", "right", "throw"]:
		Input.action_release(ArnPad.action(0, move))


func _last_one() -> void:
	var boss := ArnCast.data(ArnCast.BOSS)
	check(boss.problems().is_empty(), "the data of the last opponent has no problems %s" % str(boss.problems()))
	var names: Dictionary = {}
	for id in ArnCast.PLAYABLE:
		for m in ArnCast.data(id).moves:
			names[m.name] = true
	var same: Array[String] = []
	for m in boss.moves:
		if names.has(m.name):
			same.append(m.name)
	check(same.is_empty(), "its moves have names of their own %s" % str(same))


## Every move of the list has a way to do it that can be read.
func _moves() -> void:
	for id in ArnCast.PLAYABLE:
		var data := ArnCast.data(id)
		var without: Array[String] = []
		for m in data.moves:
			if ArnMain._way_to(data, m) == "":
				without.append(m.id)
		check(data.moves.size() >= 30 and without.is_empty(), "%s: %d moves, each with its buttons %s" % [id, data.moves.size(), str(without)])
	var tove := ArnCast.data("tove")
	check(ArnMain._way_to(tove, tove.get_move("jab_cross")) == "LP+5+RP", "a string begins with the move before it")


func _stages() -> void:
	for id in ArnStage.ids():
		var s := ArnStage.make(id)
		root.add_child(s)
		await process_frame
		var were: int = s.cracked
		s.crack(Vector3(5, 1, 0), 2.0)
		check(s.cracked == were + 1 and s.env != null and s.sun != null, "%s stands, with light, and its wall cracks" % ArnStage.name_of(id))
		s.mend()
		check(s.cracked == 0, "and is whole again")
		s.queue_free()
		await process_frame
	for id in ArnStage.ids():                          # the sound of the place: loud enough, never clipped, no click where it loops
		var air := ArnAir.make(id)
		var w: AudioStreamWAV = air.stream
		air.free()
		var most: int = 0
		var sum: float = 0.0
		for i in w.loop_end:
			var v: int = w.data.decode_s16(i * 2)
			most = maxi(most, absi(v))
			sum += float(v) * v
		var jump: int = absi(w.data.decode_s16(0) - w.data.decode_s16(w.loop_end * 2 - 2))
		check(most < 32000 and sqrt(sum / w.loop_end) > 500.0 and jump < 9000, "air of %s: loudest %d, mean %d, step at the seam %d" % [id, most, sqrt(sum / w.loop_end), jump])
	for id in ArnCast.PLAYABLE:
		check(ArnCast.look(id, 0) != ArnCast.look(id, 1) and ArnCast.look(id, 2).skin.get_luminance() < 0.2, "%s has second colours and a shadow" % id)


## White letters on the cards of the choice must be readable before the brightest sky: contrast 4.5 to 1 or more.
func _letters_on_the_sun() -> void:
	var behind: Color = Color.WHITE.lerp(ArnStyle.INK, ArnPages.CARD_DARK)
	var ratio: float = (ArnStyle.PAPER.srgb_to_linear().get_luminance() + 0.05) / (behind.srgb_to_linear().get_luminance() + 0.05)
	check(ratio >= 4.5, "the words about a fighter stand out %.1f to 1 before a white sun" % ratio)
