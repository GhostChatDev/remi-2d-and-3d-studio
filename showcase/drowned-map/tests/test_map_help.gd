extends TestKit
## Whoever does not know what to do: hints that come in any case, on the right side, the arrow, words at a shut end, the apples; and what is kept when somebody quits while others speak.

var game: MapGame


func run() -> void:
	MapKeys.file = "user://test_help_keys.cfg"
	MapSettings.file = "user://test_help.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_help_"
	await frames(3)
	await _masher()
	await _sides()
	await _shut()
	await _net()
	await _easy_apples()
	await _quits_in_a_talk()
	await _straw()
	await _scraps()
	await _ride()
	await _letters()
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


func _into(room: String, flags: Array = [], letter: String = "L") -> void:
	game.screens.start("new", 1)
	await frames(3)
	while game.screens.top != null:
		game.screens.close()
	game.whisper.hush()
	var order := ["landing", "field", "willow_bank", "broken_lamp", "ditch", "jetties", "toll_house", "nets", "market", "mill_wall", "wood_path", "stag_clearing", "ink_cellar", "high_stair", "tower_roof"]
	for r: String in order.slice(0, order.find(room)):
		game.tale.now.seen[r] = []
		if r != "landing":
			game.tale.now.cleared.append(r)
	if room != "landing":
		game.tale.now.flags.append_array(["feast", "dark", "odo_gone"])
	game.tale.now.flags.append_array(flags)
	game.tale.enter(room, letter)
	MapSaves.forget_place(game.tale)
	game.build()
	await frames(4)


func _steps(n: int) -> void:
	for i in n:
		await physics_frame
		while game.screens.top != null:
			game.screens.close()


## He hammers on the key beside a garland, and nothing of it is what the people wait for.
func _masher() -> void:
	await _into("landing", ["beat.landing.run", "beat.landing.henna", "beat.landing.lampions"])
	game.tale.do(["start pencils"])
	game.stage.remi.place(game.stage.stands(2150.0))
	await _steps(200)
	var hints := game.play.guide.hints
	for i in 60 * 24:
		if i % 9 == 0:
			Input.action_press("act_attack")
		elif i % 9 == 4:
			Input.action_release("act_attack")
		if i % 90 == 20:
			Input.action_press("act_jump")
		elif i % 90 == 34:
			Input.action_release("act_jump")
		await _steps(1)
	check(game.play.guide.hints > hints, "a hint comes also to somebody who strikes all the time: %d" % game.play.guide.hints)
	check(game.play.guide.arrow().is_empty() or game.play.guide.hints >= MapGuide.ARROW_FROM, "the arrow waits for the second one")
	for i in 60 * 26:
		await _steps(1)
	Input.action_release("act_attack")
	Input.action_release("act_jump")
	check(game.play.guide.hints >= 2, "and a second one")
	var guide := game.play.guide
	for x: float in [500.0, 3000.0, 6300.0]:
		game.stage.remi.place(game.stage.stands(x))
		await _steps(90)
		var to := guide.aim(game.play.beats.now())
		var far: float = to.x - (ActWorld.camera.exact.x + 960.0)
		if absf(far) > MapGuide.ASIDE:
			check(guide.arrow() == {"way": int(signf(far)), "who": to.who}, "then an arrow says where and who, from %.0f: %s" % [x, guide.arrow()])
		else:
			check(guide.arrow().is_empty(), "no arrow to somebody who is in the picture, from %.0f" % x)


func _sides() -> void:
	await _into("landing", ["beat.landing.run"])
	var row := game.play.beats.now()
	var henna: float = game.room.things.filter(func(t: TalThing) -> bool: return t.what == "henna")[0].position.x
	game.stage.remi.place(game.stage.stands(henna - 700.0))
	await _steps(2)
	var before := game.play.guide.words(row)
	game.stage.remi.place(game.stage.stands(henna + 900.0))
	await _steps(2)
	var after := game.play.guide.words(row)
	check(before != after and "right" in before.to_lower() and "left" in after.to_lower(), "the hint knows the side: \"%s\", \"%s\"" % [before, after])


func _shut() -> void:
	await _into("landing")
	game.stage.remi.place(game.stage.stands(6400.0))
	var said := 0
	var was := false
	Input.action_press("act_right")
	for i in 800:
		await _steps(1)
		var now: bool = game.whisper.now.get("say", "") == game.tale.book.t("map_ui.rope")
		said += int(now and not was)
		was = now
	Input.action_release("act_right")
	check(said == 1, "the same words are said once in fifteen seconds: %d times" % said)
	check(game.play.guide.hints >= 2, "and from then on the arrow shows the way")
	await _into("broken_lamp")
	game.stage.remi.place(game.stage.stands(game.stage.wide() - 200.0))
	Input.action_press("act_right")
	await _steps(60)
	Input.action_release("act_right")
	check(game.tale.now.room == "broken_lamp" and game.whisper.last.get("say", "") == game.tale.book.t("map_ui.shut_mote"), "at the end of the broken lamp he speaks of Mote, not of foes: %s" % game.whisper.last.get("say", ""))


## Nobody runs past the apples.
func _net() -> void:
	await _into("willow_bank")
	Input.action_press("act_right")
	await _steps(300)
	Input.action_release("act_right")
	check(game.stage.remi.position.x < 2700.0 and game.play.beats.runs("pluck"), "the net holds him: %.0f" % game.stage.remi.position.x)
	check(game.play.sign != null, "and the sign stands")
	game.play.apples.shake()
	await _steps(8)
	check(game.play.beats.now().get("id", "") == "crowd" and game.play.way.bars.is_empty(), "when they have fallen it is gone")
	check(game.play.sign != null and is_instance_valid(game.play.sign), "the sign stays for the crowd")


func _easy_apples() -> void:
	await _into("willow_bank")
	game.stage.remi.place(game.stage.stands(1900.0))
	await _steps(20)
	for n in MapApples.TRIES:
		check(not game.play.apples.is_easy, "try %d is still the real one" % (n + 1))
		Input.action_press("act_jump")
		await _steps(12)
		Input.action_release("act_jump")
		await _steps(70)
	check(game.play.apples.is_easy, "after three leaps it becomes easy")
	Input.action_press("act_jump")
	await _steps(14)
	Input.action_release("act_jump")
	Input.action_press("act_attack")
	await _steps(4)
	Input.action_release("act_attack")
	await _steps(30)
	check("beat.willow_bank.pluck" in game.tale.now.flags, "then one leap and one stroke bring them down")


## Quits in the second box: the talk comes again, and the bag is right after it.
func _quits_in_a_talk() -> void:
	for one: Array in [["landing", "wick", "wick_first", "short_pencil"], ["willow_bank", "old_letter", "letter_read", "old_letter"]]:
		if one[0] == "landing":
			await _into("landing", ["beat.landing.run", "beat.landing.henna", "beat.landing.lampions"])
			game.tale.do(["start pencils"])
		else:
			await _into("willow_bank", ["beat.willow_bank.pluck", "beat.willow_bank.crowd", "beat.willow_bank.late", "beat.willow_bank.over"])
			game.tale.quests.start("nets")
		await frames(2)
		var before: Dictionary = game.tale.now.bag.duplicate(true)
		var thing: TalThing = game.room.things.filter(func(t: TalThing) -> bool: return t.what == one[1])[0]
		game.stage.remi.place(game.stage.stands(thing.position.x + 90.0))
		await frames(6)
		game.room.use(thing)
		await frames(20)
		check(game.screens.top != null and game.screens.top.what == "talk" and game.screens.top.talk.id == one[2], "%s speaks" % one[2])
		await _reads_on(1)
		game.keep()
		game.tale.now = TalGame.empty()
		game.screens.forgets()
		game.screens.close()
		game.screens.start("load", 1)
		await frames(6)
		check(not game.tale.now.heard.has(one[2]) and str(game.tale.now.bag) == str(before), "quit in the second box of %s: it was not heard, the bag is as before: %s" % [one[2], game.tale.now.bag])
		thing = game.room.things.filter(func(t: TalThing) -> bool: return t.what == one[1])[0]
		game.stage.remi.place(game.stage.stands(thing.position.x + 90.0))
		await frames(6)
		game.room.use(thing)
		await frames(20)
		check(game.screens.top != null and game.screens.top.what == "talk" and game.screens.top.talk.id == one[2], "%s speaks again" % one[2])
		await _reads_on(12)
		await frames(4)
		check(game.tale.now.heard.has(one[2]), "now it was heard")
		if one[2] == "wick_first":
			check(game.tale.bag.count("short_pencil") == int(before.get("short_pencil", 0)) - 1, "one pencil went to Wick, not two: %d of %d" % [game.tale.bag.count("short_pencil"), before.get("short_pencil", 0)])
		else:
			check(game.tale.bag.count("old_letter") == 1, "one letter is in the bag: %d" % game.tale.bag.count("old_letter"))


func _reads_on(boxes: int) -> void:
	for i in boxes * 2:
		if game.screens.top == null or game.screens.top.what != "talk":
			return
		game.screens.top.call("yes")
		await frames(3)


func _straw() -> void:
	await _into("field")
	await _steps(30)
	check(game.play.beats.runs("straw") and game.play.sign != null, "the straw man comes first, with the sign")
	game.stage.remi.place(game.stage.stands(910.0))
	game.stage.remi.facing = 1
	for i in 260:
		if i % 14 == 0:
			Input.action_press("act_attack")
		elif i % 14 == 4:
			Input.action_release("act_attack")
		await _steps(1)
	Input.action_release("act_attack")
	check("beat.field.straw" in game.tale.now.flags and absf(game.stage.remi.position.x - 1040.0) < 260.0, "he is struck, and he stands in the way: %.0f" % game.stage.remi.position.x)


func _scraps() -> void:
	await _into("broken_lamp", ["mote", "beat.broken_lamp.mote", "beat.broken_lamp.joins", "beat.broken_lamp.sparks", "beat.broken_lamp.over"])
	var scraps := game.play.scraps
	check(scraps.which == 2, "a shaving of the map lies there")
	game.stage.remi.place(scraps.at + Vector2(0, 60))
	await _steps(6)
	check("scrap_2" in game.tale.now.flags and game.tale.bag.count("map_scrap") == 1, "touched, it is his")
	game.keep()
	game.screens.start("load", 1)
	await frames(6)
	check(game.play.scraps.which < 0, "and it is not there a second time")


## Those over the ditch come one after the other into the rotor.
func _ride() -> void:
	await _into("ditch", ["mote"])
	var remi := game.stage.remi
	remi.place(game.stage.stands(470.0))
	await _steps(20)
	var ride := game.play.waves.ride
	check(ride != null and ride.husks.size() == 3, "three hang over the water")
	var hangs := 0
	Input.action_press("act_right")
	for i in 260:
		if i in [29, 53]:
			Input.action_press("act_jump")
		elif i in [50, 70]:
			Input.action_release("act_jump")
		elif i == 76:
			Input.action_press("act_attack")
		await _steps(1)
		hangs += int(remi.st == "whirligig")
		if "beat.ditch.wide" in game.tale.now.flags:
			break
	Input.action_release("act_attack")
	Input.action_release("act_right")
	check(ride.bursts == 3, "each of them bursts: %d" % ride.bursts)
	check(hangs >= 110, "he hangs at the pencil for about two seconds: %d steps" % hangs)
	await _steps(60)
	check(game.play.wet.all == 0 and remi.hp == game.tale.most_health() and "beat.ditch.wide" in game.tale.now.flags, "and comes over whole and dry")


## The slip with what is to be done never lies on the pencil.
func _letters() -> void:
	await _into("field")
	var was: int = TalSettings.now.big
	var small := 0.0
	for wide in [1280, 1920]:
		for large in [1, 2, 3]:
			TalSettings.put("big", large)
			root.size = Vector2i(wide, wide * 9 / 16)
			await frames(6)
			game.screens.relook()
			await frames(2)
			var hud := game.hud
			var u: float = game.screens.look.size
			if large == 3:
				check(u > small * 1.3, "very large letters are larger: %.0f and %.0f" % [u, small])
			elif large == 1:
				small = u
			var font: Font = game.screens.look.theme.default_font
			for id: String in ["quest.pencils.1", "quest.road.1", "quest.road.2"]:
				var words: String = game.tale.book.t(id)
				var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u)).x
				var at := hud.job_at(w)
				var pencil := Rect2(0, 0, hud.pencil_end(), u * 1.95)
				check(not pencil.intersects(Rect2(at, Vector2(w + u * 1.4, u * 1.75))) and at.x >= 0.0, "letters %d at %d: the slip leaves the pencil free" % [large, wide])
	TalSettings.put("big", was)
	game.screens.relook()
