extends "res://game/tests/test_nerin.gd"
## Faults that a hunt through the whole game found, each one as it happened to a player. Rules only, no picture.
##   godot --headless --path <project> --fixed-fps 60 -s res://game/tests/test_map_hunt.gd

const TOLL := preload("res://game/tests/test_toll_house.gd")


func run() -> void:
	MapKeys.file = "user://test_hunt_keys.cfg"
	MapSettings.file = "user://test_hunt.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MapKeys.file))
	MapSettings.now = MapSettings.USUAL.duplicate()
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_hunt_"
	await frames(3)
	await _sticks()
	await _cooks()
	await _chord()
	await _wakes()
	await _second_thumb()
	await _ice_stays()
	await _duel_bars()
	await _flies()
	await _small_blots()
	await _fought_again()
	await _scarf()
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


func _field_with(flags: Array) -> void:
	await _into("field", ["straw", "thanks", "first", "five", "over"].map(func(b: String) -> String: return "beat.field." + b) + flags)
	game.stage.remi.control = func() -> int: return 0
	game.stage.remi.place(game.stage.stands(2600.0))
	await _quiet(30)


func _tap_pad(code: int) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = code as JoyButton
		e.pressed = down
		Input.parse_input_event(e)
		await frames(3)


## The sticks pressed in are skills. They do not also eat his cake or open the map in the middle of a fight.
func _sticks() -> void:
	await _field_with([])
	game.tale.bag.add("berry_cake", 2)
	var had := game.tale.bag.count("berry_cake")
	game.stage.remi.hp = 20
	await _tap_pad(JOY_BUTTON_RIGHT_STICK)
	check(game.tale.bag.count("berry_cake") == had, "the right stick eats no cake: %d of %d" % [game.tale.bag.count("berry_cake"), had])
	await _tap_pad(JOY_BUTTON_LEFT_STICK)
	await frames(6)
	check(game.screens.top == null, "the left stick opens no map: %s" % ("nothing" if game.screens.top == null else game.screens.top.what))


## No day passes in this story, so what Henna cooks is there again when he comes into a room. A thing she sells once stays sold.
func _cooks() -> void:
	await _field_with([])
	game.tale.bag.pay_in(9999)
	var cakes := int(game.tale.trade.stock("henna").get("berry_cake", 0))
	for i in cakes:
		game.tale.trade.buy("henna", "berry_cake")
	game.tale.trade.buy("wick", "charcoal")
	check(cakes > 0 and int(game.tale.trade.stock("henna").get("berry_cake", 0)) == 0 and int(game.tale.trade.stock("wick").get("charcoal", 0)) == 0, "all bought")
	game.build()
	await frames(4)
	check(int(game.tale.trade.stock("henna").get("berry_cake", 0)) == cakes, "cooked again: %d" % int(game.tale.trade.stock("henna").get("berry_cake", 0)))
	check(int(game.tale.trade.stock("wick").get("charcoal", 0)) == 0, "the charcoal stays sold")


## L1 and R1 change the two, also when one thumb is a little earlier than the other, and nothing else comes of it.
func _chord() -> void:
	await _field_with(["nerin"])
	var remi := game.stage.remi
	var held := [0]
	remi.control = func() -> int: return held[0]
	held[0] = ActInput.AIM
	await _quiet(4)
	held[0] = ActInput.AIM | ActInput.SPECIAL
	await _quiet(4)
	check(game.form.leads, "the right shoulder a little early: they change")
	check(remi.st != "tongue" and remi.st != "spin", "and no tongue and no whirl stays of it: %s" % remi.st)
	held[0] = 0
	await _quiet(40)
	held[0] = ActInput.AIM | ActInput.SPECIAL
	await _quiet(8)
	check(not game.form.leads, "back again")
	check(remi.st != "tongue" and remi.st != "spin", "and still nothing else: %s" % remi.st)
	held[0] = 0
	await _quiet(40)


## Changing who leads keeps what the guard has: a "Stand up" not yet used, and the balance already lost.
func _wakes() -> void:
	await _field_with(["nerin"])
	var remi := game.stage.remi
	remi.guard.wakes = 1
	remi.guard.balance.now = remi.guard.balance.most * 0.5
	var lost := remi.guard.balance.now
	check(game.form.swaps(), "change")
	check(remi.guard.wakes == 1, "he may still stand up once: %d" % remi.guard.wakes)
	check(absf(remi.guard.balance.now - lost) < 1.0, "and the balance is as it was: %.0f of %.0f" % [remi.guard.balance.now, lost])
	await _quiet(40)
	game.form.swaps()
	await _quiet(4)


## With one thumb on the joystick, the other one still reaches the pictures of the two and the words at the top.
func _second_thumb() -> void:
	await _field_with(["nerin"])
	var touch := func(finger: int, at: Vector2, down: bool) -> void:
		var e := InputEventScreenTouch.new()
		e.index = finger
		e.position = root.get_final_transform() * at
		e.pressed = down
		Input.parse_input_event(e)
	var middle: Vector2 = root.get_visible_rect().size * 0.5
	touch.call(0, middle, true)                            # the first touch only shows the buttons
	touch.call(0, middle, false)
	await frames(40)
	for i in 3:
		await process_frame
	check(TchPad.on() and game.hud._tap != null, "thumbs are used and the two pictures stand there")
	var leads: bool = game.form.leads
	var stick: Vector2 = TchPad._one.spots.pad.at             # the joystick: the thumb stays on it
	touch.call(0, stick, true)
	await frames(3)
	touch.call(1, game.hud._tap.get_global_rect().get_center(), true)
	await frames(3)
	touch.call(1, game.hud._tap.get_global_rect().get_center(), false)
	check(game.form.leads != leads, "a second finger on their pictures changes them")
	await frames(40)
	var bag: Button = game.screens.hud._row.get_child(0)
	touch.call(1, bag.get_global_rect().get_center(), true)
	await frames(3)
	touch.call(1, bag.get_global_rect().get_center(), false)
	touch.call(0, stick, false)
	await frames(6)
	check(game.screens.top != null and game.screens.top.what == "bag", "and opens the bag: %s" % ("nothing" if game.screens.top == null else game.screens.top.what))
	await _quiet(4)
	var key := InputEventKey.new()                          # a key puts the thumb buttons away again
	key.physical_keycode = KEY_F12
	key.pressed = true
	Input.parse_input_event(key)
	await frames(2)


## What is frozen stays frozen, also when a dark pool lets go of it.
func _ice_stays() -> void:
	await _field_with([])
	var arts := game.stage.remi.skill.arts
	var iced := Node.new()
	root.add_child(iced)
	iced.set_meta("ice", true)
	iced.set_physics_process(false)
	arts._slowed[iced] = true
	arts._holds_back(MapStage.TALL)
	check(not iced.is_physics_processing(), "out of the pool and still ice")
	arts._slowed[iced] = true
	arts._lets_go()
	check(not iced.is_physics_processing(), "the pool gone and still ice")
	iced.queue_free()


## A duel that is left, by falling or by walking out, leaves no bars at the top behind.
func _duel_bars() -> void:
	await _into("toll_house", TOLL.BEFORE.map(func(b: String) -> String: return "beat.toll_house." + b))
	game.tale.quests.start("crossing")
	game.tale.now.heard["toll_ask"] = 1
	game.stage.remi.place(game.stage.stands(3900.0))
	await _quiet(12)
	check(game.play.duel.fights and is_instance_valid(game.play.duel.hud), "the duel is on")
	game.build()
	await frames(6)
	var bars := game.layer.get_children().filter(func(c: Node) -> bool: return c is DuelHud and not c.is_queued_for_deletion()).size()
	check(bars <= int(game.play.duel.fights), "no bars of an old duel: %d" % bars)


## The two halves of a great blot are foes like any other: beaten, they are worth something.
func _small_blots() -> void:
	await _field_with([])
	var crowd: MapFoeCrowd = game.stage.scene.crowd
	var had := int(game.tale.now.beaten.get("blot_small", 0))
	var big := MapFoe.put(game.stage.scene, "blot", game.stage.stands(3300.0))
	big.died.connect(crowd._splits)
	big.hp = 0
	big.died.emit(big)
	await _quiet(4)
	var small := crowd.alive().filter(func(f: CmbFoe) -> bool: return f.kind_name == "blot_small")
	check(small.size() == 2, "two halves: %d" % small.size())
	for f: CmbFoe in small:
		f.died.emit(f)
	await _quiet(4)
	check(int(game.tale.now.beaten.get("blot_small", 0)) == had + 2, "and both count: %d" % int(game.tale.now.beaten.get("blot_small", 0)))
	for f: CmbFoe in small + [big]:
		if is_instance_valid(f):
			f.queue_free()


## The lights of the last scene do not stay in the room by the hundred.
func _flies() -> void:
	await _field_with([])
	game.moments.play("end_two")
	for i in 900:
		await _quiet(1)
		if game.moments.runs == "":
			break
	await frames(3)
	var flies := game.stage.place.get_children().filter(func(c: Node) -> bool: return c is MapFlies and not c.is_queued_for_deletion()).size()
	check(game.moments.runs == "" and flies <= 1, "one swarm stays at most: %d" % flies)


## A fight fought again and won, then the game closed before he was taken back: after loading he is taken back.
func _fought_again() -> void:
	await _field_with([])
	game.tale.now["again"] = {"room": "field", "x": 900.0, "hour": 12.0, "flag": "beat.field.first"}
	game.build()
	for i in 240:
		await _quiet(1)
		if not game.tale.now.has("again"):
			break
	check(not game.tale.now.has("again"), "he is back where he was")


## A scarf of reeds can be made later too: Kesra lends her needle.
func _scarf() -> void:
	await _field_with([])
	var asked: Array[String] = []
	var hears := func(what: String, _id: String) -> void: asked.append(what)
	game.tale.asks.connect(hears)
	for pick in 4:
		var t := TalTalk.new(game.tale, "kesra_shop")
		var first := true
		for i in 40:
			var got := t.next()
			if got.has("choose"):
				t.answer(mini(pick, got.choose.size() - 1) if first else got.choose.size() - 1)
				first = false
			elif t.over or got.is_empty():
				break
	game.tale.asks.disconnect(hears)
	while game.screens.top != null:
		game.screens.close()
	check(asked.has("craft") and asked.has("shop"), "one answer opens the shop, one the workbench: %s" % [asked])
