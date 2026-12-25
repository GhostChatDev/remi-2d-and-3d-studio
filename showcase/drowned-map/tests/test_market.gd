extends TestKit
## The night market: whoever stands there, what they sell, what each thing does once it is worn or eaten, and the three small jobs.

var game: MapGame


func run() -> void:
	MapKeys.file = "user://test_market_keys.cfg"
	MapSettings.file = "user://test_market_set.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_market_"
	await frames(3)
	_goods()
	await _into()
	await _people()
	await _wears()
	await _eats()
	await _jobs()
	await _sails()
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


func _into() -> void:
	game.screens.start("new", 1)
	await frames(3)
	await _shut()
	for r: String in ["landing", "field", "willow_bank", "broken_lamp", "ditch", "jetties", "toll_house", "nets"]:
		game.tale.now.seen[r] = []
		if r != "landing":
			game.tale.now.cleared.append(r)
	game.tale.now.flags.append_array(["feast", "dark", "odo_gone", "lamp_lit", "mote", "drop"])
	game.tale.quests.start("market")
	game.tale.enter("market", "L")
	MapSaves.forget_place(game.tale)
	game.build()
	await frames(5)
	await _shut()


func _shut() -> void:
	for i in 12:
		if game.screens.top == null:
			return
		game.screens.close()
		await frames(1)


## All of it can be bought, has words and a use, and nothing sells for more than it costs.
func _goods() -> void:
	var tale := game.tale
	var sold := {}
	for shop: String in tale.book.shops:
		check(tale.book.t("shop." + shop) != "shop." + shop, shop + " has a name")
		for item: String in tale.book.shops[shop].sells:
			sold[item] = true
			var it: Dictionary = tale.book.items[item]
			check(it.price > 0 and tale.book.t("item." + item + ".says") != "item." + item + ".says", "%s has a price and words" % item)
			var does: bool = it.heals > 0 or not SkillBook.gear(item).is_empty()
			for stat in TalForm.STATS:
				does = does or it[stat] != 0
			check(does, item + " is good for something")
	check(sold.keys().filter(func(id: String) -> bool: return tale.book.items[id].kind == "gear" and tale.book.items[id].slot == "pencil").size() == 5, "five pencils to buy")
	for word: String in ["pencil", "head", "neck", "belt", "tool"]:
		check(word in tale.book.slots and tale.book.t("slot." + word) != "slot." + word, "a place for " + word)


func _people() -> void:
	check(not game.is_dark() and game.stage.row.get("quiet", false), "here the lamps burn and nobody bites")
	for who: String in ["henna", "wick", "kesra"]:
		check(game.folk.who.has(who), who + " stands there")
	check(game.tale.people.talk_of("kesra") == "kesra_market" and game.tale.people.talk_of("henna") == "henna_market", "they speak of what is now")
	game.tale.now.coins = 100
	check(game.tale.trade.buy("wick", "steel_nib") == "no.coins", "what is too dear stays there")
	check(game.tale.trade.buy("wick", "oak_pencil") == "" and game.tale.now.coins == 10 and game.tale.bag.count("oak_pencil") == 1, "what he can pay is his")
	check(game.tale.trade.buy("wick", "oak_pencil") == "no.stock", "there is only one of each pencil")
	game.screens.open("shop", "kesra")
	await frames(3)
	check(game.screens.top != null and game.screens.top.what == "shop", "the page opens")
	await _shut()


func _puts(item: String) -> void:
	game.tale.bag.add(item)
	game.tale.bag.wear(item)
	game._arm()


func _wears() -> void:
	var remi := game.stage.remi
	for slot: String in game.tale.book.slots:
		game.tale.bag.take_off(slot)
	game._arm()
	var before := {"jump": remi.feel.jump_height, "dash": remi.feel.dash_speed, "run": remi.feel.run_speed, "hit": int(remi.list.moves.tip.damage), "quick": int(remi.list.moves.swing.startup), "knock": float(remi.list.moves.great_swing.knock), "mana": remi.skill.most, "health": game.tale.most_health(), "far": remi.tongue._far()}
	_puts("steel_nib")
	check(int(game.stage.remi.list.moves.tip.damage) > before.hit and remi.gifts.get("ward", 0) == 2, "the nib strikes harder, and he has more time to repel")
	_puts("two_ends")
	check(int(remi.list.moves.swing.startup) < before.quick and not remi.gifts.has("ward"), "red and blue: quicker, and the nib is off again")
	_puts("moon_chalk")
	check(remi.skill.most == before.mana + 20 and remi.skill.thrift > 0.05, "chalk: more mana")
	_puts("spring_shoes")
	check(remi.feel.jump_height > before.jump * 1.1, "spring shoes: higher")
	_puts("kneaded_eraser")
	check(float(remi.list.moves.great_swing.knock) > before.knock * 1.2 and is_equal_approx(remi.feel.jump_height, before.jump), "the eraser throws them farther, and one tool at a time")
	_puts("hook_line")
	check(remi.tongue._far() > before.far * 1.2, "the hook line reaches farther")
	_puts("ferry_belt")
	check(remi.feel.dash_speed > before.dash * 1.1 and game.tale.most_health() == before.health + 10, "the ferryman's belt: farther rolls")
	_puts("bell_collar")
	check(remi.feel.run_speed > before.run * 1.04, "the bell collar: faster")
	for slot: String in game.tale.book.slots:
		game.tale.bag.take_off(slot)
	game._arm()
	check(is_equal_approx(remi.feel.run_speed, before.run) and int(remi.list.moves.tip.damage) == before.hit and remi.skill.most == before.mana, "all off: he is as he was")


func _eats() -> void:
	var remi := game.stage.remi
	game.tale.heal(999)
	remi.skill.mana = 10.0
	game.tale.bag.add("ink_tea")
	check(game.tale.bag.best_food() == "", "the quick button leaves the tea alone")
	check(game.tale.bag.eat("ink_tea") > 0 and remi.skill.mana >= 70.0 and game.tale.bag.count("ink_tea") == 0, "ink tea fills his mana, also when he is whole: %.0f" % remi.skill.mana)
	game.tale.bag.add("pepper_bun")
	game.tale.bag.eat("pepper_bun")
	check(remi.hot > 1000, "a pepper bun burns for a while")
	game.tale.bag.add("berry_cake")
	check(game.tale.bag.eat("berry_cake") == 0 and game.tale.bag.count("berry_cake") > 0, "a cake is not wasted")
	await frames(2)


func _says(who: String, picks: Array) -> void:
	var t := game.tale.talk_to(who)
	for i in 40:
		var got := t.next()
		if got.has("choose"):
			t.answer(picks.pop_front())
		elif t.over or got.is_empty() or got.get("over", false):
			return


func _jobs() -> void:
	var tale := game.tale
	for spec: Array in [["henna", "soup", "reed", 5, "fish_soup"], ["wick", "wicks", "thread", 4, "lamp_oil"]]:
		tale.now.bag.erase(spec[2])
		_says(spec[0], [1])
		check(tale.quests.is_in(spec[1], "on"), spec[0] + " asks for help")
		tale.bag.add(spec[2], spec[3])
		_says(spec[0], [1])
		check(tale.quests.is_in(spec[1], "done") and tale.bag.count(spec[4]) > 0 and tale.bag.count(spec[2]) == 0, "%s is thanked for" % spec[1])
	_says("kesra", [1])
	check(tale.now.heard.has("kesra_market"), "Kesra tells of the lantern that drinks")
	_says("kesra", [1])
	check(tale.quests.is_in("bell", "on"), "and of her bell")
	await frames(20)
	await _shut()
	var bell := game.room.thing("little_bell")
	var pier := game.stage.stands_from(2330.0, game.stage.stands(1500.0).y - 40.0)
	check(bell != null and bell.position.y < pier - 380.0, "it lies high up, with the cat: %s, the pier %.0f" % [bell.position if bell != null else Vector2.ZERO, pier])
	tale.bag.add("little_bell")
	_says("kesra", [1])
	check(tale.quests.is_in("bell", "done") and tale.bag.count("sailor_knot") == 1, "and she ties him a knot for it")


## Under the umbrella he comes down slowly, only while leap is held.
func _sails() -> void:
	await _shut()
	var remi := game.stage.remi
	var fell := [0.0, 0.0]
	for k in 2:
		if k == 1:
			_puts("umbrella")
		remi.place(game.stage.stands(1500.0) - Vector2(0, 900))
		remi.go("air")
		remi.on_floor = false
		var from := remi.position.y
		remi.control = func() -> int: return ActInput.JUMP
		for i in 90:                                 # the first press is his leap in the air: from its top on it counts
			await physics_frame
			from = minf(from, remi.position.y)
			if remi.vel.y > 1.0:
				break
		for i in 30:
			await physics_frame
		fell[k] = remi.position.y - from
	remi.control = game._buttons
	check(fell[1] < fell[0] * 0.75 and fell[1] > 20.0, "he sails: %.0f instead of %.0f px" % [fell[1], fell[0]])
