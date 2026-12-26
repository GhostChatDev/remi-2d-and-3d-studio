extends TestKit
## Room 1.7: lancers in the yard, and the first duel that belongs to the story. Rules only, no picture.

var game: MapGame
const BEFORE: Array[String] = ["light", "one", "guard", "both", "guards"]


func run() -> void:
	MapKeys.file = "user://test_toll_keys.cfg"
	MapSettings.file = "user://test_toll.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_toll_"
	await frames(3)
	await _lancers()
	await _cross()
	await _keeper()
	await _drawing()
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


func _into(done: Array) -> void:
	game.screens.start("new", 1)
	await frames(3)
	while game.screens.top != null:
		game.screens.close()
	game.whisper.hush()
	game.tale.now.flags.append_array(["feast", "dark", "odo_gone", "mote", "lamp_lit", "told", "compass"])
	game.tale.now.flags.append_array(done.map(func(b: String) -> String: return "beat.toll_house." + b))
	game.tale.quests.start("crossing")
	game.tale.enter("toll_house", "L")
	MapSaves.forget_place(game.tale)
	game.build()
	await frames(4)


func _quiet(n: int) -> void:
	for i in n:
		await physics_frame
		while game.screens.top != null:
			game.screens.close()


## They come in the yard, wait while somebody speaks, and the last one lets him go on.
func _lancers() -> void:
	await _into(["light"])
	check(MapBeats.problems(game.tale.book).is_empty(), "the beats are right: %s" % [MapBeats.problems(game.tale.book)])
	var remi := game.stage.remi
	remi.place(game.stage.stands(1300.0))
	for i in 400:
		await physics_frame
		if game.play.waves.fights:
			break
	var one: Array = game.stage.scene.crowd.alive()
	check(one.size() == 1 and one[0].duel != null and one[0].duel.name == "lancer", "one lancer to begin with, not two and not the one with the lamps: %d" % one.size())
	check(one[0].duel.stop, "he does not strike as soon as he is there")
	await _quiet(MapWaves.GRACE + 4)
	check(not one[0].duel.stop, "then he does")
	game.screens.talk(TalTalk.new(game.tale, "henna_day"))
	await frames(4)
	check(one[0].duel.stop, "he waits while somebody speaks")
	game.screens.close()
	remi.hurt.safe = 9999
	var bot := CmbDuelBot.new(game.stage.scene, one[0], "duel", 5)
	bot.slips = 0.0
	remi.control = bot.bits
	var steps := 0
	while is_instance_valid(one[0]) and one[0].st != "dead" and steps < 2400:
		await physics_frame
		steps += 1
	remi.control = func() -> int: return 0
	check(steps < 1500, "who repels and strokes has him down in less than 25 seconds: %.1f" % (steps / 60.0))
	await _quiet(200)
	check("beat.toll_house.one" in game.tale.now.flags and not is_instance_valid(one[0]), "and he is gone, and the next ones may come")


## The X costs a guard far more than any other stroke.
func _cross() -> void:
	await _into(["light"])
	var lost := {}
	for move: String in ["swing", "cross_out"]:
		var p := DuelPartner.make(game.stage.scene, "lancer", MapFoe.at_home("art/lancer"), game.stage.stands(1500.0))
		p.foe.duel.stop = true
		p.foe.facing = -1
		game.stage.remi.start_attack(move)
		p.foe.take((game.stage.remi.attack as CmbAttack).hit(game.stage.remi, 1))
		lost[move] = p.foe.duel.balance.part()
		check(p.foe.hp == int(p.foe.data.hp), move + ": he wards it off")
		p.gone()
	check(lost.cross_out > lost.swing * 2.5 and lost.cross_out * 4.0 >= 0.95, "two of them, two strokes each, break the guard of a lancer: %s" % [lost])


func _keeper() -> void:
	await _into(BEFORE)
	var remi := game.stage.remi
	var duel := game.play.duel
	var keeper := duel.keeper.foe
	check(game.stage.scene.crowd.alive().is_empty() and not keeper.hurt.on, "before the duel he is nobody's foe")
	remi.place(game.stage.stands(4600.0))
	remi.facing = 1
	Input.action_press("act_right")
	await _quiet(50)
	Input.action_release("act_right")
	check(remi.position.x < 4720.0, "the boom is down: %.0f" % remi.position.x)
	check(game.play.beats.runs("asks"), "he has to be asked")
	var person := game.room.things.filter(func(t: TalThing) -> bool: return t.what == "toll_keeper")
	check(person.size() == 1 and absf(person[0].position.x - keeper.position.x) < 4.0, "one can speak with him, where he stands")
	game.tale.now.heard["toll_ask"] = 1
	remi.place(game.stage.stands(3900.0))
	await _quiet(10)
	check(duel.fights and game.is_fighting() and keeper.hurt.on and not keeper.duel.stop, "then it begins")
	check(is_instance_valid(duel.hud) and duel.hud.alone and duel.hud.foe == keeper, "his lamps are seen at the top, Remi's health only once")
	var whole: float = keeper.duel.balance.most
	remi.place(game.stage.stands(3180.0))
	await _quiet(60)
	check(remi.position.x >= 3160.0 + MapWaves.EDGE - 12.0, "he stays on the bridge: %.0f" % remi.position.x)
	remi.hurt.safe = 0
	remi.hp = 1
	remi.take({"damage": 50, "dir": -1, "kind": "blow", "weight": 3, "name": "x", "from": keeper})
	check(remi.st == "dead", "he falls")
	for i in 900:
		await physics_frame
		if game._down == 0 and game.stage.remi.st != "dead" and game.play.duel.fights:
			break
	remi = game.stage.remi
	duel = game.play.duel
	keeper = duel.keeper.foe
	check(duel.fights and remi.hp == remi.feel.max_hp and remi.position.x > 3270.0, "he wakes on the bridge, whole, and it goes on: %.0f" % remi.position.x)
	check(keeper.duel.balance.most < whole and keeper.duel.balance.most > whole * 0.8, "the other one is a little tired by now: %.0f of %.0f" % [keeper.duel.balance.most, whole])
	remi.hurt.safe = 99999
	keeper.duel.stop = true
	for at: Array in [[4600.0, 5074.0], [3300.0, 3000.0], [4640.0, 4646.0]]:       # the timid bot stood before the boom, and he behind it
		remi.place(game.stage.stands(at[0]))
		keeper.place(game.stage.stands(at[1]))
		await _quiet(60)
		check(keeper.position.x > 3260.0 and keeper.position.x < 4664.0, "he never stands where nobody can reach him: from %.0f to %.0f" % [at[1], keeper.position.x])
		check(absf(remi.position.x - keeper.position.x) > 40.0, "nor do they stand in each other: %.0f" % (remi.position.x - keeper.position.x))
	remi.place(game.stage.stands(3900.0))
	var bot := CmbDuelBot.new(game.stage.scene, keeper, "duel", 3)
	bot.slips = 0.05
	remi.control = bot.bits
	var steps := 0
	while keeper.st != "dead" and steps < 60 * 90:
		await physics_frame
		steps += 1
	check(keeper.st == "dead" and steps > 60 * 8, "a real duel, not a moment: %.1f s" % (steps / 60.0))
	remi.control = func() -> int: return 0
	var talked := false
	for i in 400:
		await physics_frame
		if game.screens.top != null:
			talked = true
			break
	check(talked and "toll_house" in game.tale.now.cleared, "he kneels, then he speaks")
	check(game.tale.quests.is_in("crossing", "done") and game.tale.now.coins >= 80, "the job is done, and coins came out of his slot: %d" % game.tale.now.coins)
	await _quiet(120)
	check(is_instance_valid(keeper) and keeper.st == "dead" and duel.keeper.moves.up_again == 1.0, "he stands again beside his bridge")
	check(not is_instance_valid(duel.hud) or duel.hud == null, "his lamps at the top are gone")
	check(game.play.way.bars.is_empty(), "the boom is up")
	game.build()
	await frames(4)
	check(game.play.way.bars.is_empty() and game.play.beats.now().is_empty() and game.play.duel.keeper.foe.st != "dead", "come back later: the way is open and he stands there")


## Somebody gives him something for the first time.
func _drawing() -> void:
	check(game.room.things.all(func(t: TalThing) -> bool: return t.what != "toll_slip"), "nobody sees the slip before he knows of it")
	game.tale.quests.start("drawing")
	await frames(3)
	var slip := game.room.things.filter(func(t: TalThing) -> bool: return t.what == "toll_slip")
	check(slip.size() == 1, "then it hangs there")
	if slip.is_empty():
		return
	check(slip[0].position.y < game.stage.floor_at(slip[0].position.x).y - 150.0, "up on the ledge")
	game.stage.remi.place(slip[0].position)
	await _quiet(20)
	Input.action_press("act_up")
	await _quiet(3)
	Input.action_release("act_up")
	await _quiet(10)
	check(game.tale.bag.count("toll_slip") == 1, "he takes it")
	game.stage.remi.place(game.stage.stands(4340.0))
	await _quiet(20)
	Input.action_press("act_up")
	await frames(3)
	Input.action_release("act_up")
	await frames(3)
	check(game.screens.top != null and game.screens.top.what == "talk", "and draws him")
	for i in 60:
		if game.screens.top == null:
			break
		var box := game.screens.top as TalTalkBox
		if box != null:
			box.talk.next() if box.talk.has_method("next") else game.screens.close()
		await frames(2)
	await _quiet(5)
	check(game.tale.quests.is_in("drawing", "done") and game.tale.bag.count("toll_slip") == 0, "the job is done: %s" % [game.tale.now.quests.get("drawing")])
