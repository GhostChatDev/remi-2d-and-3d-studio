extends TestKit
## Changed buttons, held strokes, saved places, doors that wait, and the words. No screen.


func run() -> void:
	MapKeys.file = "user://test_map_keys.cfg"
	MapSettings.file = "user://test_map_play.cfg"
	_keys()
	_hold()
	_saves()
	_doors()
	_jobs()
	_pads()
	_words()
	_pages()
	_read_as_data()
	for f: String in [MapKeys.file, MapSettings.file]:
		DirAccess.remove_absolute(f)


## No picture that the game shrinks or changes while it runs is read back from the graphics chip: on phones it can come back black.
func _read_as_data() -> void:
	var bad: Array[String] = []
	for who: String in DirAccess.get_directories_at("res://game/art"):
		if ResourceLoader.exists("res://game/art/%s/paint.webp" % who) and not load("res://game/art/%s/paint.webp" % who) is Image:
			bad.append(who)
	check(bad.is_empty() and load("res://game/things/sheet_light.webp") is Image, "figures and the light of the things are plain data: %s" % [bad])


func _keys() -> void:
	MapKeys.usual()
	check(MapKeys.name_of("act_jump", false) == "Z" and MapKeys.name_of("act_jump", true) == "A", "the usual buttons")
	check(MapKeys.put("act_jump", KEY_N), "another key")
	check(MapKeys.name_of("act_jump", false) == "N", "it says so")
	check(_does(KEY_N) == ["act_jump"] and _does(KEY_Z) == [], "and does so")
	MapKeys.put("act_attack", KEY_N)
	check(_does(KEY_N) == ["act_attack"] and _does(KEY_X) == ["act_jump"], "two moves change places: %s %s" % [_does(KEY_N), _does(KEY_X)])
	MapKeys.put("act_dash", KEY_J)
	check(_does(KEY_J) == ["act_dash"], "the second usual key of a move can be taken too")
	check(not MapKeys.put("act_dash", KEY_ESCAPE) and not MapKeys.put("act_dash", JOY_BUTTON_START, true), "the menus keep theirs")
	MapKeys.put("act_dash", JOY_BUTTON_A, true)
	check(MapKeys.pad("act_dash") == JOY_BUTTON_A and MapKeys.pad("act_jump") == JOY_BUTTON_B, "the controller the same way")
	MapKeys.own = {}
	MapKeys.read()
	check(_does(KEY_N) == ["act_attack"] and MapKeys.pad("act_dash") == JOY_BUTTON_A, "all of it is remembered")
	for action in MapKeys.MOVES:
		check(not MapKeys.keys(action).is_empty(), "no move without a key: " + action)
	MapKeys.usual()
	check(_does(KEY_Z) == ["act_jump"] and _does(KEY_J) == ["act_attack"], "all as before")


func _does(key: int) -> Array:
	var e := InputEventKey.new()
	e.physical_keycode = key as Key
	e.pressed = true
	return MapKeys.MOVES.filter(func(a: String) -> bool: return InputMap.event_is_action(e, a))


func _hold() -> void:
	MapSettings.now = MapSettings.USUAL.duplicate()
	check(MapSettings.taps(ActInput.ATTACK, 50, false) == ActInput.ATTACK, "usually a held stroke is one stroke")
	MapSettings.turn("hold")
	MapSettings.now = {}
	MapSettings.read()
	check(MapSettings.is_on("hold") and not MapSettings.is_on("easy"), "remembered")
	var presses := 0
	var before := false
	for held in range(1, 61):
		var is_down := MapSettings.taps(ActInput.ATTACK | ActInput.RIGHT, held, false) & ActInput.ATTACK != 0
		presses += int(is_down and not before)
		before = is_down
	check(presses == 6, "held for a second it is six strokes: %d" % presses)
	check(range(1, 60).all(func(h: int) -> bool: return MapSettings.taps(ActInput.ATTACK, h, true) != 0), "in the air holding is holding")
	MapSettings.turn("hold")


func _saves() -> void:
	var tale := _tale()
	tale.slots.folder = "user://test_map_"
	for n in [1, 2, 3]:
		tale.slots.remove(n)
	check(MapSaves.free_slot(tale) == 1, "an empty one is found")
	tale.begin()
	check(MapSaves.place(tale).is_empty() and MapSaves.hour(tale, 12.6) == 12.6, "a new game begins where the room says")
	check(tale.bag.count("red_pencil") == 1 and tale.quests.is_in("pencils", "on"), "with two pencils and a job")
	tale.set_flag("beat.landing.run", true)
	tale.now.health = 61
	tale.slots.use(1)
	check(MapSaves.keep(tale, Vector2(2210.4, 300), -1, 15.42), "saved")
	check(MapSaves.free_slot(tale) == 2, "that one is not free any more")
	tale.begin()
	check(tale.now.health == 100 and MapSaves.place(tale).is_empty(), "a new game knows nothing of it")
	check(tale.slots.load(1) == "", "loaded")
	var p := MapSaves.place(tale)
	check(p.x == 2210.0 and p.facing == -1 and MapSaves.hour(tale, 12.6) == 15.42 and tale.now.health == 61, "place, way, hour and health are there again: %s" % str(p))
	check(MapBeats.of("landing", tale).now().id == "henna", "and the beat that ran")
	check(MapSaves.hour(tale, 20.1) == 20.1, "it is never earlier than the room wants")
	MapSaves.forget_place(tale)
	check(MapSaves.place(tale).is_empty(), "through a door the place is forgotten")
	tale.slots.remove(1)


func _doors() -> void:
	var tale := _tale()
	tale.begin()
	check(tale.map.door("landing", "L").has("no"), "nobody goes to the meadow before Odo has gone")
	tale.set_flag("odo_gone", true)
	check(tale.map.door("landing", "L").get("to", "") == "field", "then the way is free")
	var way := ["field", "willow_bank", "broken_lamp", "ditch"]
	for i in 3:
		tale.enter(way[i], "L")
		check(tale.map.door(way[i], "R").has("no"), way[i] + ": the way on waits for the fight")
		check(tale.map.door(way[i], "L").get("to", "") == (["landing"] + way)[i], way[i] + ": the way back is always free")
		tale.clear_room(way[i])
		check(tale.map.door(way[i], "R").get("to", "") == way[i + 1], way[i] + ": then it opens")
	tale.enter("ditch", "L")
	tale.clear_room("ditch")
	check(tale.map.door("ditch", "R").has("no"), "ditch: the way on waits for the lamp")
	tale.set_flag("lamp_lit", true)
	check(tale.map.door("ditch", "R").get("to", "") == "jetties", "then the ferry road is open")


## Each room of the meadow has its own page of things (tools/room_sheets.py): what its level.txt sets down has to be on it.
func _pages() -> void:
	for room in ["field", "willow_bank", "broken_lamp", "ditch", "jetties", "toll_house", "nets", "market", "mill_wall", "wood_path", "stag_clearing", "ink_cellar", "high_stair", "tower_roof"]:
		var home: String = "res://game/%s/" % MapStage.book()[room].place
		var page: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(home + "place.json"))
		var there: Array = page.props.map(func(p: Dictionary) -> String: return p.id)
		var lacks: Array[String] = []
		for line in FileAccess.get_file_as_string(home + "level.txt").split("\n"):
			if line.begins_with("thing:") and not line.get_slice(" ", 1) in there:
				lacks.append(line.get_slice(" ", 1))
		check(lacks.is_empty(), "%s: all things are on its page: %s" % [room, lacks])


## Controllers of every make say what is printed on them; the ways of a cross and the buttons really reach the hero; a trigger can be chosen.
func _pads() -> void:
	for one: Array in [["PS4 Controller", "ps"], ["Sony DualSense", "ps"], ["Wireless Controller", "ps"], ["Wireless Controller (STANDARD GAMEPAD Vendor: 054c Product: 09cc)", "ps"], ["Xbox Series X Controller", "xbox"],
			["Xbox Wireless Controller (STANDARD GAMEPAD Vendor: 045e Product: 0b13)", "xbox"], ["Nintendo Switch Pro Controller", "switch"], ["Pro Controller (Vendor: 057e Product: 2009)", "switch"], ["8BitDo SN30 Pro", "xbox"], ["", "xbox"]]:
		check(MapPads.make_of(one[0]) == one[1], "\"%s\" is %s" % [one[0], MapPads.make_of(one[0])])
	MapKeys.usual()
	for one: Array in [["ps", "Cross", "R1", "L1", "L1+R1", "L2"], ["xbox", "A", "RB", "LB", "LB+RB", "LT"], ["switch", "B", "R", "L", "L+R", "ZL"]]:
		MapPads.make = one[0]
		var got := ["act_jump", "act_attack", "act_guard", "act_special", "act_aim"].map(func(a: String) -> String: return MapKeys.name_of(a, true))
		check(got == one.slice(1), "%s: %s" % [one[0], got])
	MapPads.make = "xbox"
	for one: Array in [[JOY_BUTTON_DPAD_DOWN, ActInput.DOWN], [JOY_BUTTON_DPAD_RIGHT, ActInput.RIGHT], [JOY_BUTTON_RIGHT_SHOULDER, ActInput.ATTACK], [JOY_BUTTON_PADDLE1, ActInput.SPECIAL]]:
		for down: bool in [true, false]:
			var e := InputEventJoypadButton.new()
			e.button_index = one[0]
			e.pressed = down
			Input.parse_input_event(e)
			Input.flush_buffered_events()
			if down:
				check(ActInput.read() & int(one[1]) != 0, "button %d of a controller reaches him" % one[0])
	var pull := InputEventJoypadMotion.new()                      # the tongue lies on the left trigger
	pull.axis = JOY_AXIS_TRIGGER_LEFT
	pull.axis_value = 1.0
	Input.parse_input_event(pull)
	Input.flush_buffered_events()
	check(ActInput.read() & ActInput.AIM != 0, "the left trigger of a controller reaches him")
	pull.axis_value = 0.0
	Input.parse_input_event(pull)
	Input.flush_buffered_events()
	check(MapKeys.put("act_aim", TchLayout.AXIS + JOY_AXIS_TRIGGER_RIGHT, true) and MapKeys.name_of("act_aim", true) == "RT", "a trigger can be chosen too: %s" % MapKeys.name_of("act_aim", true))
	MapKeys.usual()
	var tale := _tale()
	for one: Array in MapPageMoves.MOVES:
		check(tale.book.words.has("combo." + one[0]), "a word for the move " + one[0])


func _words() -> void:
	var tale := _tale()
	for action in MapKeys.MOVES:
		check(tale.book.words.has("move." + action), "a word for " + action)
	for text: String in tale.book.words.all.values():
		if "\u2014" in text or "\u2013" in text:
			check(false, "a long dash: " + text)
	var asked := RegEx.create_from_string("\"((?:act|map_ui|wet|fall|end|hint|sign)\\.[a-z_0-9.]*[a-z_0-9])\"")
	var gone: Array[String] = []
	for file in DirAccess.get_files_at("res://game/scripts"):
		if file.begins_with("map_") and file.ends_with(".gd"):
			for found in asked.search_all(FileAccess.get_file_as_string("res://game/scripts/" + file)):
				if not tale.book.words.has(found.get_string(1)):
					gone.append(found.get_string(1))
	check(gone.is_empty(), "every word that a script asks for is there: %s" % str(gone))
	var font: Font = load("res://game/ui/remi_hand.ttf")
	var lacks := {}
	for id: String in tale.book.words.all:
		if id != "say":
			for c in tale.book.words.all[id]:
				if not c in " {}" and not font.has_char(c.unicode_at(0)):
					lacks[c] = id
	check(lacks.is_empty(), "our letters have every sign of the texts: %s" % str(lacks))
	for id: String in tale.book.talks.talks:
		var boxes := _boxes(tale, id)
		check(boxes <= 3, "%s: %d boxes one after the other, at most three" % [id, boxes])


## The most boxes that come one after the other without an answer.
func _boxes(tale: TalGame, id: String) -> int:
	var most := 0
	for first in 2:
		tale.begin()
		var t := TalTalk.new(tale, id)
		var n := 0
		for guard in 30:
			var now := t.next()
			if now.has("say"):
				n += 1
			elif now.has("choose"):
				t.answer(mini(first, now.choose.size() - 1))
				n = 0
			else:
				break
			most = maxi(most, n)
	return most


func _tale() -> TalGame:
	var tale := TalGame.new(TalBook.open("res://game/data/tale"))
	root.add_child(tale)
	return tale


## Whom he visits first is his choice, each pencil goes once, and the small job begins at the inn or with the letter itself.
func _jobs() -> void:
	for row: Array in [["henna", "odo", "wick"], ["wick", "henna", "odo"], ["odo", "wick", "henna"]]:
		var tale := _tale()
		tale.begin()
		for who: String in row:
			check(not "feast" in tale.now.flags, "the feast waits for " + who)
			_talks(tale, who)
		check("feast" in tale.now.flags and tale.bag.count("red_pencil") + tale.bag.count("short_pencil") == 0, "all three have been seen: " + ", ".join(row))
		tale.free()


func _talks(tale: TalGame, who: String) -> void:
	var t := tale.talk_to(who)
	for i in 30:
		if t == null or t.next().is_empty():
			return
