extends TestKit
## The small things that make walking, talking, shopping and saving feel right, on the real game without a window.

const FILE: String = "user://test_murmur.save"

var g: MurGame


func fresh() -> MurGame:
	if g != null:
		g.free()
	g = MurGame.new()
	g.save_path = FILE
	g.rng.seed = 9
	g.options = {"text": 3, "show": false}
	g._fresh()
	g.mode = MurGame.Mode.WORLD
	for row: Array in [["fernip", 12], ["pebbin", 10]]:
		g.team.add(MonBeast.make(g.book.rules, row[0], row[1]))
	return g


func go(n: int, held: int = 0) -> void:
	for i in n:
		g.step(held)


func press(bit: int) -> void:
	g.step(bit)
	g.step(0)


## Presses A until nothing is open any more.
func read_on(most: int = 600) -> void:
	for i in most:
		if not g.busy():
			return
		g.step(MurPad.A if i % 2 == 0 else 0)


func run() -> void:
	MonSave.remove(FILE)
	_steps()
	_buffer()
	_ledge_and_door()
	_sight()
	_finds_and_shop()
	_box()
	_save()
	_fifth_move()
	_song()
	_defeat()
	_title()
	g.free()
	MonSave.remove(FILE)


func _steps() -> void:
	fresh()
	g.world.enter("low_reed", Vector2i(9, 8), "up")
	go(3, MurPad.RIGHT)
	go(10)
	check(g.world.at == Vector2i(9, 8) and g.world.face == "right", "a short tap only turns")
	go(1, MurPad.RIGHT)
	go(20)
	check(g.world.at == Vector2i(9, 8) or g.world.at == Vector2i(10, 8), "a tap in the same direction is a whole step or none")
	g.world.enter("low_reed", Vector2i(6, 8), "right")
	var n := 0
	while g.world.at.x < 10 and n < 200:
		go(1, MurPad.RIGHT)
		n += 1
	check(n >= 62 and n <= 66, "4 tiles take 64 steps walking (%d)" % n)
	g.world.enter("low_reed", Vector2i(6, 8), "right")
	n = 0
	while g.world.at.x < 10 and n < 200:
		go(1, MurPad.RIGHT | MurPad.B)
		n += 1
	check(n >= 30 and n <= 34, "and 32 running (%d)" % n)
	g.world.enter("low_reed", Vector2i(1, 8), "left")
	go(40, MurPad.LEFT)
	check(g.world.at == Vector2i(1, 8) and g.world.off == Vector2.ZERO, "a tree stops you, exactly on the tile")


func _buffer() -> void:
	fresh()
	g.world.enter("low_reed", Vector2i(6, 8), "right")
	go(10, MurPad.RIGHT)
	go(2, MurPad.RIGHT | MurPad.DOWN)    # early, let go again before the tile ends
	go(40)
	check(g.world.at == Vector2i(7, 9), "a direction pressed before the tile ends is kept: %s" % g.world.at)
	g.world.enter("low_reed", Vector2i(6, 8), "right")
	go(2, MurPad.RIGHT)
	go(2, MurPad.DOWN)
	go(40)
	check(g.world.at == Vector2i(7, 8), "but not one pressed long before: %s" % g.world.at)


func _ledge_and_door() -> void:
	fresh()
	g.flags["beat_isla"] = true
	g.world.enter("fennel_way", Vector2i(3, 5), "down")
	g.world.safe = 99
	go(2, MurPad.DOWN)
	go(30)
	check(g.world.at == Vector2i(3, 7), "a ledge is hopped down in one go")
	go(40, MurPad.UP)
	check(g.world.at == Vector2i(3, 7), "and never up")
	g.world.enter("low_reed", Vector2i(4, 6), "up")
	go(18, MurPad.UP)
	go(40)
	check(g.world.map.id == "home" and g.world.at == Vector2i(4, 5), "a door leads into the house")
	go(24, MurPad.DOWN)
	go(40)
	check(g.world.map.id == "low_reed" and g.world.at == Vector2i(4, 6), "and out again")


func _sight() -> void:
	fresh()
	g.world.enter("fennel_way", Vector2i(10, 20), "up")
	go(17, MurPad.UP)
	check(g.world.spotted.get("id", "") == "nell", "Nell sees you at three tiles")
	go(150)
	check(g.box.open and g.world.person("nell").at == Vector2i(11, 19) and g.world.face == "right", "she walks over and you turn to her")
	read_on()
	for i in 200:
		press(MurPad.A)
		if g.battle != null and g.battle.ask == "main":
			break
	check(g.battle != null and not g.battle.fight.wild, "and the test begins")
	var bot: RefCounted = load("res://games/monsters/tests/mur_bot.gd").new(g)
	for i in 4000:
		if g.flags.has("beat_nell") and not g.busy():
			break
		bot.one()
	check(g.flags.has("beat_nell") and g.team.money > MurGame.START_MONEY, "a win is kept and paid")
	g.world.enter("fennel_way", Vector2i(10, 20), "up")
	go(17, MurPad.UP)
	check(g.world.spotted.is_empty(), "she does not ask twice")


func _finds_and_shop() -> void:
	fresh()
	g.flags["beat_isla"] = true
	g.world.enter("fennel_way", Vector2i(3, 7), "left")
	press(MurPad.A)
	check(g.team.count("tea") == 2, "a bundle on the ground is picked up")
	read_on()
	press(MurPad.A)
	check(g.team.count("tea") == 2, "only once")
	g.world.enter("lantern_house", Vector2i(9, 4), "up")
	press(MurPad.A)
	for i in 20:
		if g.menu.open() and not g.box.open:
			break
		press(MurPad.A)
	check(g.menu.open() and g.menu.top().id == "shop", "one talks to the seller over the counter")
	press(MurPad.A)
	press(MurPad.DOWN)
	press(MurPad.A)
	check(g.team.count("silver_reed") == 1 and g.team.money == 250, "350 shells for a silver reed")
	press(MurPad.A)
	check(g.box.open and g.team.money == 250, "no debts")
	press(MurPad.A)
	press(MurPad.B)
	press(MurPad.B)
	go(3)
	check(not g.busy(), "B leads out of the shop")
	press(MurPad.START)
	check(g.menu.open(), "the menu opens")
	press(MurPad.START)
	check(not g.menu.open(), "and closes with the same button")


func _box() -> void:
	fresh()
	g.box.speed = 1
	g.options.text = 1
	g.box.say("One two three four five six seven")
	go(10)
	var slow := g.box._shown
	g.options.text = 2
	g.box.say("One two three four five six seven")
	go(10)
	check(not g.box.typed() and g.box._shown > slow * 2.0, "text speed changes the typing")
	press(MurPad.A)
	check(g.box.open, "A does not close a text that is still being typed")
	go(60)
	press(MurPad.A)
	check(not g.box.open, "but closes it afterwards")


func _save() -> void:
	fresh()
	g.flags = {"starter": true, "beat_nell": true}
	g.first = "fernip"
	g.team.give("tea", 7)
	g.team.party[0].hp = 3
	g.world.enter("tinwick", Vector2i(7, 7), "left")
	var before := JSON.stringify(g.state())
	check(g.save_game(), "saving works")
	g.team.money = 1
	check(g.save_game(), "a second time")
	fresh()
	g.resume()
	check(g.team.money == 1 and g.world.map.id == "tinwick" and g.world.at == Vector2i(7, 7) and g.flags.has("beat_nell"), "the newest game comes back")
	var bytes := FileAccess.get_file_as_bytes(FILE)
	bytes[bytes.size() / 2] = bytes[bytes.size() / 2] ^ 1
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	fresh()
	g.resume()
	check(JSON.stringify(g.state()) == before and g.box.open, "one changed bit: the second copy is used, and you are told")
	check(not g.load_state({"map": "nowhere", "team": {}}), "nonsense is refused")
	g.load_state(JSON.parse_string(before))
	var broken: Dictionary = JSON.parse_string(before)
	broken.at = [0, 0]
	check(g.load_state(broken) and not g.world.map.solid(g.world.at), "a place inside a wall is not used")


func _fifth_move() -> void:
	fresh()
	var b := g.team.party[0]
	b.level = 8
	b.points = MonData.exp_for(9) - 1
	b.moves.clear()
	for m: String in ["nudge", "glare", "leaf_flick", "pounce"]:
		b.learn(m, 9)
	b._count()
	b.heal_all()
	g.world.enter("fennel_way", Vector2i(10, 8), "up")
	g.wild_battle({"kind": "pebbin", "level": 2})
	for i in 3000:
		if g.box.open and g.box.answers.size() == 5:
			break
		g.step(MurPad.A if i % 2 == 0 else 0)
	check(g.box.answers.size() == 5, "a fifth move asks which one to forget")
	go(2)
	press(MurPad.DOWN)
	press(MurPad.A)
	check(b.moves.size() == 4 and b.knows("prickle_seed") and not b.knows("glare"), "the chosen one is replaced")
	read_on(2000)
	check(g.battle == null, "and the battle ends")


func _song() -> void:
	fresh()
	g.team.give("silver_reed", 1)
	g.world.enter("fennel_way", Vector2i(10, 8), "up")
	g.wild_battle({"kind": "whifflet", "level": 3})
	for i in 200:
		if g.battle != null and g.battle.ask == "main":
			break
		go(1)
	g.battle.fight.sides[1].beast().hp = 1
	press(MurPad.RIGHT)
	press(MurPad.A)
	check(g.battle.ask == "songs", "SING opens the list of songs")
	for i in 3:
		if g.book.rules.songs[g.battle.options()[g.battle.at.songs]] == g.battle.fight.mood:
			break
		press(MurPad.DOWN)
	press(MurPad.A)
	check(g.team.count("silver_reed") == 0, "the reed is used up")
	var seen: WeakRef = weakref(g.battle)
	var caught := g.battle.fight.caught != null
	read_on(3000)
	check(seen.get_ref() == null, "a finished battle leaves nothing in memory")
	check(caught and g.team.party.size() == 3 and g.team.party[2].kind == "whifflet" and g.team.owned.has("whifflet"), "the right song on a tired creature brings it along")


func _defeat() -> void:
	fresh()
	g.team.money = 1000
	g.rest = ["lantern_house", Vector2i(3, 4), "up"]
	for b in g.team.party:
		b.hp = 1
	g.world.enter("windstair", Vector2i(8, 20), "up")
	g.wild_battle({"kind": "galeron", "level": 40})
	for i in 4000:
		if g.world.map.id == "lantern_house" and not g.busy():
			break
		if g.menu.open():
			press(MurPad.DOWN)
		press(MurPad.A)
	check(g.world.map.id == "lantern_house" and g.team.party[0].hp == g.team.party[0].max_hp() and g.team.money == 900, "a defeat brings you to the last bed and costs a tenth")


func _title() -> void:
	MonSave.remove(FILE)
	fresh()
	g.mode = MurGame.Mode.TITLE
	check(g.title_lines() == (["new", "leave"] as Array[String]), "without a save there is nothing to continue")
	var gone := [false]
	g.left.connect(func() -> void: gone[0] = true)
	press(MurPad.START)
	check(gone[0], "Escape on the title goes back to the arcade")
