extends TestKit
## Reed Yard played with real keys and by bots: title, first blow, pause, a whole evening won, an evening lost, once more, and out.

var game: ReedGame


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
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://reed_yard.cfg"))
	game = (load("res://games/reed_yard/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await steps(10)
	_words()
	check(game.mode == ReedGame.Mode.TITLE and CmbFoe.all.is_empty(), "the title waits, nobody comes")
	await key(KEY_X)
	await steps(4)
	check(game.mode == ReedGame.Mode.PLAY and game.s.hero.st == "stand", "the blade begins, and is no blow yet")
	await steps(70)
	check(CmbFoe.all.size() == 4 and game.wave == 0, "the first wave comes: %d foes" % CmbFoe.all.size())
	await key(KEY_X)
	check(game.s.hero.st == "attack" or game.s.hero.chain_left > 0, "X strikes")
	await _pause()
	await _back()
	await _won()
	await _again()
	await _lost()
	await _broken_files()
	await _own_words()
	game.free()
	await steps(2)
	check(not paused and CmbFoe.all.is_empty(), "nothing stays behind it")


func _words() -> void:
	for w: Dictionary in game.waves.waves:
		check(game.words.mote.has(w.line) and (w.names as Array).all(func(n: String) -> bool: return CmbFoe.kinds().has(n)) and w.names.size() >= 4 and w.names.size() <= 8, "%s: 4 to 8 foes that exist, and a line" % w.line)
	for id: String in CmbMote.SAYS:
		check(game.words.mote.has(id) or id in game.s.mote.quiet, "Mote has words for \"%s\"" % id)


func _pause() -> void:
	await key(KEY_ESCAPE)
	var at := [game.clock, game.s.hero.steps]
	await steps(20)
	check(game.menu.is_pause() and [game.clock, game.s.hero.steps] == at, "Escape stops everything")
	await key(KEY_ESCAPE)
	await steps(5)
	check(game.clock > at[0], "and again lets it go on")
	await key(KEY_ESCAPE)
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	await key(KEY_Z)
	var cfg := ConfigFile.new()
	cfg.load("user://reed_yard.cfg")
	check(CmbHero.easy and not paused and int(cfg.get_value("game", "settings", {}).get("hold", 0)) == 1, "in the pause: hold the blade instead of pressing it, and it is remembered")
	game._keep_hold(false)


func _won() -> void:
	game.s.play("mixed", 4)
	var most := 0
	var early := game.clock
	for i in 60 * 150:
		await physics_frame
		most = maxi(most, CmbFoe.all.size())
		if game.mode != ReedGame.Mode.PLAY:
			break
	check(game.mode == ReedGame.Mode.WON, "a bot that uses everything wins: wave %d, health %d, after %d s" % [game.wave + 1, game.s.hero.hp, (game.clock - early) / 60])
	check(most == 8 and game.s.counter.best >= 50 and game.s.counter.xp > 200, "crowds of up to %d, longest chain %d, %d XP" % [most, game.s.counter.best, game.s.counter.xp])
	check(SndBox.counts.get("warn", 0) >= 5, "each wave is heard")
	game.s.hero.hp = 1
	check(game.s.shots.list.is_empty(), "nothing flies on after the last foe fell")
	await steps(60)
	check(game.s.hero.st != "dead", "so who has won stays alive")


func _again() -> void:
	await steps(120)
	check(str(game.menu.words) == str([ReedGame.AGAIN, ReedGame.LEAVE]), "at the end: once more or leave")
	await key(KEY_Z)
	await steps(5)
	check(game.mode == ReedGame.Mode.PLAY and game.wave == -1 and game.s.hero.hp == game.s.hero.feel.max_hp, "once more: a fresh evening")


func _lost() -> void:
	game.s.play("still")
	game.s.hero.hp = 12
	for i in 60 * 40:
		await physics_frame
		if game.mode != ReedGame.Mode.PLAY:
			break
	check(game.mode == ReedGame.Mode.LOST, "who does nothing loses")


## The press that says GO ON is neither a blow nor a jump, and the next one is one again.
func _back() -> void:
	game.s.hero.hurt.safe = 900             # so that no foe disturbs the look at it
	for code: Key in [KEY_X, KEY_Z]:
		await steps(60)
		var blows := [0]
		var count := func(_id: String) -> void: blows[0] += 1
		game.s.hero.attacked.connect(count)
		await key(KEY_ESCAPE)
		await key(code, 9)
		await steps(6)
		game.s.hero.attacked.disconnect(count)
		check(not paused and blows[0] == 0 and game.s.hero.on_floor, "GO ON with %s only goes on: %d blows, %s" % [OS.get_keycode_string(code), blows[0], game.s.hero.st])
	await key(KEY_Z, 6)
	check(not game.s.hero.on_floor, "the next press jumps")
	game.s.hero.hurt.safe = 0
	await steps(60)


func _put(file: String, text: String) -> String:
	var out := FileAccess.open(file, FileAccess.WRITE)
	out.store_string(text)
	out.close()
	return file


## What a beginner may do to the files: each is told, and the evening can be played.
func _broken_files() -> void:
	var cases := {
		"{\"waves\": [{\"names\": [\"grunt\", \"gruntt\"]}, {\"names\": []}, 5]}": ["mean \"grunt\"", "wave 2: nobody comes", "wave 3: here stand"],
		"{\"waves\": []}": ["no wave in it"],
		"{\"waves\": [{\"names\": [\"grunt\"], \"turns\": \"two\", \"over\": {\"heath\": 3}}], \"rest\": \"long\"}": ["turns needs", "mean \"health\"", "rest needs"],
		"{\"waves\": [": ["line 1"],
	}
	for text: String in cases:
		game.read(_put("user://reed_waves.json", text), ReedGame.WORDS, ReedGame.HERO)
		var told := "\n".join(game.wrong)
		check((cases[text] as Array).all(func(w: String) -> bool: return w in told), "waves: %s" % told.replace("\n", " / "))
		game.build()
		game.begin()
		await steps(70)
		check(CmbFoe.all.size() >= 1 and game.waves.waves.size() == 1, "and somebody comes: %d" % CmbFoe.all.size())
	game.read(ReedGame.WAVES, _put("user://reed_words.json", "{\"title\": 5, \"ranks\": [\"\"], \"mote\": {\"wave_1\": 7}}"), ReedGame.HERO)
	check("title needs a text" in "\n".join(game.wrong) and game.words.title == "title", "a word that is missing is its own name")
	game.build()
	game.begin()
	game.s.counter.rank = 4
	game.s.counter.best_rank = 4
	await steps(80)
	game._over(ReedGame.Mode.WON)
	await steps(90)
	check(game.hud.rank_word(4) == "", "more ranks than words are no fault")
	game.read(ReedGame.WAVES, ReedGame.WORDS, ReedGame.HERO)
	check(game.wrong.is_empty(), "the real files have no slip %s" % [game.wrong])
	for file: String in ["user://reed_waves.json", "user://reed_words.json"]:
		DirAccess.remove_absolute(file)


## Hints name the buttons of what the player holds, and the menu speaks the words of the file.
func _own_words() -> void:
	check(game.hud._button("attack") == "X" and game.hud._button("special") == "F", "on keys: the keys")
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_DPAD_UP
	game._input(e)
	check(game.hud._button("special") == "LB", "on a controller: its buttons")
	game.words.menu["GO ON"] = "WEITER"
	game.words.menu["SOUND"] = "TON"
	check(game.hud._translated("- GO ON -") == "- WEITER -" and game.hud._translated("SOUND  ===--") == "TON  ===--", "the menu can speak any language")
	await steps(1)
