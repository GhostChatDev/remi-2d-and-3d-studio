extends TestKit
## The rules of the running game, one room after the other: fights and their ends, water, falling, doors, chest and scarf, hints, easy fights, saving by itself.

var game: MapGame


func run() -> void:
	MapKeys.file = "user://test_map_keys.cfg"
	MapSettings.file = "user://test_map_play.cfg"
	MapSettings.now = MapSettings.USUAL.duplicate()
	game = load("res://game/main.tscn").instantiate()
	game.quick = true
	root.add_child(game)
	game.tale.slots.folder = "user://test_play_"
	await _title()
	await _order()
	await _wave()
	await _inside()
	await _easy()
	await _water()
	await _falls()
	await _hints()
	await _chest()
	await _lamp()
	await _by_itself()
	await _beside()
	await _in_peace()
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	game.queue_free()
	await frames(3)


## Straight into a room, as if everything before it had been played.
func _into(room: String, flags: Array = [], letter: String = "L") -> void:
	game.screens.start("new", 1)
	await frames(3)
	while game.screens.top != null:
		game.screens.close()
	var before := ["landing", "field", "willow_bank", "broken_lamp", "ditch", "jetties", "toll_house", "nets", "market", "mill_wall", "wood_path", "stag_clearing", "ink_cellar", "high_stair", "tower_roof"]
	for r: String in before.slice(0, before.find(room)):
		game.tale.now.seen[r] = []
		if r != "landing":
			game.tale.now.cleared.append(r)
	game.whisper.hush()
	game.tale.now.flags.append_array(["feast", "dark", "odo_gone"] + flags)
	game.tale.enter(room, letter)
	MapSaves.forget_place(game.tale)
	game.build()
	await frames(4)


func _steps(n: int) -> void:
	for i in n:
		await physics_frame
		if game.screens.top != null and game.screens.top.what == "talk":
			game.screens.close()


## Until the quiet before a wave is over and they are here.
func _till_they_come() -> void:
	for i in 420:
		await _steps(1)
		if game.play.fights:
			return
	check(false, "they come within seven seconds")


func _title() -> void:
	await frames(3)
	check(game.screens.top != null and game.screens.top.what == "title", "it begins with the title")
	check(game.stage.room == "landing" and not game.keep(), "the landing lies behind it, and nothing is saved from there")
	check(not game.hud.visible or game.hud.modulate.a < 0.1, "no health and no jobs on the title")


func _wave() -> void:
	await _into("field", ["beat.field.straw"])
	var play := game.play
	await _steps(4)
	check(not play.fights and play.beats.now().id == "first", "nothing bites at the door")
	game.stage.remi.place(game.stage.stands(1900.0))
	await _till_they_come()
	check(play.fights and game.stage.scene.crowd.alive().size() == 3, "three of them come")
	check(play.sign != null and play.sign.actions == ["act_attack"], "a sign shows the one key")
	for f: CmbFoe in game.stage.scene.crowd.alive():
		check(absf(f.position.x - game.stage.remi.position.x) > 500.0, "none begins on top of him")
	game.stage.remi.place(game.stage.stands(play.lock.x + 400.0))
	Input.action_press("act_left")
	await _steps(120)
	Input.action_release("act_left")
	check(game.stage.remi.position.x > play.lock.x, "he can't walk out of a fight: %.0f" % game.stage.remi.position.x)
	game.stage.scene.crowd.alive()[0].place(game.stage.stands(4600.0))
	await _steps(MapWaves.LOST + 20)
	check(absf(game.stage.scene.crowd.alive()[0].position.x - game.stage.remi.position.x) < 1700.0, "who got lost comes back into it")
	_beat_all()
	await _steps(30)
	await _till_they_come()
	check(play.beats.now().get("id", "") == "five" and game.stage.scene.crowd.alive().size() == 5, "after three come five")
	_beat_all()
	await _steps(90)
	check("field" in game.tale.now.cleared and not play.fights, "then the field is quiet")
	check(game.tale.bag.count("reed") + game.tale.now.xp + game.tale.now.level > 1, "they leave something behind")
	game.stage.remi.place(Vector2(game.stage.wide() - 20.0, game.stage.remi.position.y))
	await _steps(6)
	check(game.tale.now.room == "willow_bank", "and the way on is open")


## Whoever hammers on the key while Odo speaks: the lamps go out first, then Odo goes.
func _order() -> void:
	game.screens.start("new", 1)
	await frames(3)
	while game.screens.top != null:
		game.screens.close()
	game.tale.now.flags.append_array(["feast", "beat.landing.run", "beat.landing.henna", "beat.landing.lampions", "beat.landing.people"])
	game.tale.do(["set dark"])
	game.build()
	game.stage.remi.place(game.stage.stands(game.room.things.filter(func(t: TalThing) -> bool: return t.what == "odo")[0].position.x))
	await _steps(2)
	var odo := game.folk.skin("odo")
	check(odo.get_parent().visible and odo.body.view.size.y > 200, "Odo is painted in full where one sees him: %s" % odo.body.view.size)
	check(game.folk.skin("henna").body.memory() < 200000, "and who is far away costs next to no memory: %d bytes" % game.folk.skin("henna").body.memory())
	var burns := 0
	for i in 40:
		await physics_frame
		check(game.screens.top == null, "no talk before the lamps are out") if game.screens.top != null else null
		Input.action_press("act_up") if i % 4 < 2 else Input.action_release("act_up")
		burns += 1 if game.moments.runs == "dark" else 0
	Input.action_release("act_up")
	check(burns > 30 and not "odo_gone" in game.tale.now.flags, "the lamps go out before Odo does")
	game.moments.t = MapMoments.LAST.dark
	await frames(6)
	check(game.screens.top != null and game.screens.top.what == "talk" and "beat.landing.dark" in game.tale.now.flags, "then he speaks")


## At the end of a fight, with water behind it: everybody has to come from inside.
func _inside() -> void:
	await _into("willow_bank", ["beat.willow_bank.pluck"])
	game.stage.remi.place(game.stage.stands(2900.0))
	await _till_they_come()
	var ends := game.play.lock
	check(game.stage.scene.crowd.alive().size() == 8 and game.stage.scene.crowd.alive().all(func(f: CmbFoe) -> bool: return f.position.x > ends.x and f.position.x < ends.y), "eight come, all inside the fight %s: %s" % [ends, game.stage.scene.crowd.alive().map(func(f: CmbFoe) -> int: return int(f.position.x))])
	game.stage.scene.crowd.alive()[0].place(game.stage.stands(4210.0))
	await _steps(MapWaves.LOST + 20)
	check(game.stage.scene.crowd.alive().all(func(f: CmbFoe) -> bool: return f.position.x < ends.y), "and who was thrown over the water is brought back")


func _beat_all() -> void:
	for f: CmbFoe in game.stage.scene.crowd.alive():
		f.hp = 1
		game.stage.strike(f, {"damage": 99, "weight": 2, "stun": 20, "knock": 1.0}, f.position, 1.0)


func _easy() -> void:
	var hurts := {}
	for easy in [0, 1]:
		MapSettings.now.easy = easy
		await _into("field", ["beat.field.straw"])
		game.stage.remi.place(game.stage.stands(1900.0))
		await _till_they_come()
		hurts[easy] = float(game.stage.scene.crowd.alive()[0].data.damage)
	MapSettings.now.easy = 0
	check(hurts[1] <= hurts[0] * 0.6 and hurts[1] >= 1.0, "easy fights: they bite half as hard, %s" % hurts)


func _water() -> void:
	await _into("willow_bank", ["beat.willow_bank.pluck", "beat.willow_bank.crowd", "beat.willow_bank.late", "beat.willow_bank.over"])
	game.stage.remi.place(game.stage.stands(3400.0))
	await _steps(20)
	var hp: int = game.stage.remi.hp
	game.stage.remi.place(Vector2(3700.0, game.stage.water_at(3700.0) + 60.0))
	await _steps(MapWet.STEPS + 30)
	check(absf(game.stage.remi.position.x - 3400.0) < 120.0 and game.stage.remi.on_floor, "out of the water he stands where he stood before: %.0f" % game.stage.remi.position.x)
	check(game.stage.remi.hp == hp - MapWet.COSTS, "it costs a little")
	game.stage.remi.hp = 2
	game.stage.remi.place(Vector2(3700.0, game.stage.water_at(3700.0) + 60.0))
	await _steps(MapWet.STEPS + 30)
	check(game.stage.remi.hp == 1 and game.stage.remi.st != "dead", "but water never beats him")
	for i in 3:
		game.stage.remi.place(Vector2(3700.0, game.stage.water_at(3700.0) + 60.0))
		await _steps(MapWet.STEPS + 30)
	check(game.stage.remi.position.x > 3990.0, "who falls in again and again is carried over: %.0f" % game.stage.remi.position.x)


func _falls() -> void:
	await _into("field", ["beat.field.straw"])
	game.stage.remi.place(game.stage.stands(1900.0))
	await _till_they_come()
	var xp: int = game.tale.now.xp
	game.stage.remi.hp = 1
	game.stage.remi.take({"damage": 50, "weight": 2, "dir": 1, "at": game.stage.remi.position - Vector2(0, 120), "push": Vector2(1, -0.2), "kind": "blow"})
	await _steps(3)
	check(game.stage.remi.st == "dead", "beaten")
	check(not game.keep(), "a beaten hero is not saved")
	await _steps(MapGame.LIES + 20)
	check(game.stage.remi.st != "dead" and game.stage.remi.hp == game.tale.most_health() and game.tale.now.room == "field", "he wakes in the same room, whole")
	check(MapWaves.is_inside(game.play.beats.now(), game.stage.remi.position.x) and game.stage.remi.on_floor, "where he fell, not at the far door: %.0f" % game.stage.remi.position.x)
	check(game.tale.now.xp >= xp and not game.play.fights, "nothing is lost, and nobody bites yet")
	game.stage.remi.place(game.stage.stands(1900.0))
	await _till_they_come()
	check(game.stage.scene.crowd.alive().size() == 3, "the same fight begins anew")


func _hints() -> void:
	await _into("ditch", ["mote"])
	game.stage.remi.place(game.stage.stands(600.0))
	await _steps(10)
	check(game.play.beats.runs("wide"), "the ditch waits")
	var before: int = game.whisper.told
	await _steps(60 * 21)
	check(game.whisper.told > before and game.whisper.last.who == "mote", "after twenty seconds Mote says how")
	check(game.stage.remi.hp > 40, "and who stands and thinks at the water is not eaten: %d left" % game.stage.remi.hp)
	game.whisper.says("mote", "calm", "And one more thing.")
	game.play._done({"id": "x", "do": "fly"})
	await _steps(16)
	check(game.whisper.now.is_empty(), "what she said about it goes away when it is done")
	check(game.stage.remi.feel.has("whirligig") and game.stage.remi.feel.has("pencil_wheel"), "here he can do both new moves")
	await _into("field")
	check(not game.stage.remi.feel.has("whirligig") and not game.stage.remi.feel.has("pencil_wheel"), "and not before he was shown them")


func _chest() -> void:
	await _into("ditch", ["mote", "beat.ditch.wide", "beat.ditch.flown"])
	game.tale.bag.add("reed", 4)
	game.stage.remi.place(game.stage.stands(3860.0))
	await _steps(4)
	var speed: float = game.stage.remi.feel.dash_speed
	game.room.use(game.room.nearest(game.stage.remi.position))
	await _steps(6)
	check(game.tale.now.patterns.has("reed_scarf") and "ditch.C" in game.tale.now.opened, "the chest gives the first pattern")
	while game.screens.top != null:
		game.screens.close()
	check(game.tale.trade.make("reed_scarf") == "", "what lies in it is enough for the scarf")
	game.tale.bag.wear("reed_scarf")
	game._arm()
	await _steps(2)
	check(game.stage.remi.feel.dash_speed > speed * 1.2, "with it he rolls farther: %.1f and %.1f" % [speed, game.stage.remi.feel.dash_speed])


func _lamp() -> void:
	await _into("ditch", ["mote", "beat.ditch.wide", "beat.ditch.flown", "beat.ditch.chest"])
	check(game.room.thing("first_light") == null, "the lamp waits until it is quiet here")
	game.tale.now.flags.append_array(["beat.ditch.crowd", "beat.ditch.old", "beat.ditch.over"])
	game.tale.clear_room("ditch")
	game.tale.do(["start road"])
	game.build()
	await _steps(4)
	check(game.stage.place.lights.burning() == 0, "no lamp burns in the meadow")
	game.stage.remi.place(game.stage.stands(MapGame.LAMP))
	await _steps(10)
	game.room.use(game.room.thing("first_light"))
	await _steps(200)
	check("lamp_lit" in game.tale.now.flags and game.stage.place.lights.burning() >= 1, "he lights it")
	check(absf(game.stage.remi.position.x - MapGame.LAMP) > 140.0, "and stands beside it, not before it: %.0f" % (game.stage.remi.position.x - MapGame.LAMP))
	await _steps(700)
	check("told" in game.tale.now.flags and game.tale.quests.is_in("road", "done"), "and the first job of the road is done")
	game._chosen("leave", 0)
	await frames(4)
	game.screens.start("load", 1)
	await frames(6)
	check(game.tale.now.room == "ditch" and game.stage.place.lights.burning() >= 1, "it still burns when one comes back")


func _by_itself() -> void:
	await _into("willow_bank")
	game.keep()
	game.stage.remi.place(game.stage.stands(900.0))
	await _steps(MapGame.KEEPS + 20)
	game.tale.now.x = -1.0
	game.screens.start("load", 1)
	await frames(5)
	check(absf(game.stage.remi.position.x - 900.0) < 40.0, "every ten seconds it saves by itself: %.0f" % game.stage.remi.position.x)


## Nobody is hidden behind him while they speak: he steps aside, stays dry and turns to them.
func _beside() -> void:
	for hour: String in ["noon", "dark"]:
		for who: String in ["henna", "kesra", "odo", "wick"]:
			if hour == "dark" and who == "odo":
				continue
			game.screens.start("new", 1)
			await frames(3)
			while game.screens.top != null:
				game.screens.close()
			if hour == "dark":
				game.tale.now.flags.append_array(["feast", "dark", "odo_gone"])
				MapSaves.forget_place(game.tale)
				game.build()
			await frames(6)
			while game.screens.top != null:
				game.screens.close()
			var thing: TalThing = game.room.things.filter(func(t: TalThing) -> bool: return t.what == who)[0]
			var remi := game.stage.remi
			remi.place(game.stage.stands(thing.position.x + 6.0))
			await frames(3)
			game.room.use(thing)
			check(game.screens.top != null and game.screens.top.what == "talk", "%s, %s: a talk" % [who, hour])
			for i in 100:
				await physics_frame
			var far := absf(remi.position.x - game.folk.who[who].position.x)
			check(far > 200.0 and far < 330.0 and remi.on_floor and not game.stage.is_under(remi.position), "%s, %s: he stands beside them: %.0f px" % [who, hour, far])
			check(signf(game.folk.who[who].position.x - remi.position.x) == float(remi.facing), "%s, %s: and looks at them" % [who, hour])
			while game.screens.top != null:
				game.screens.close()


## Who reads is not bitten, and afterwards the fight goes on as before.
func _in_peace() -> void:
	await _into("field", ["beat.field.straw"])
	var remi := game.stage.remi
	remi.place(game.stage.stands(1900.0))
	await _till_they_come()
	await _steps(MapWaves.GRACE + 4)
	var crowd := game.stage.scene.crowd
	var turns: int = crowd.usual_turns
	check(turns > 0 and crowd.alive().size() == 3, "a fight, and some of them may strike")
	var hp := remi.hp
	game.screens.talk(TalTalk.new(game.tale, "henna_day"))
	for i in 400:
		await physics_frame
	check(game.screens.top != null and remi.hp == hp, "nobody bites him while he reads: %d of %d" % [remi.hp, hp])
	check(crowd.alive().filter(func(f: CmbFoe) -> bool: return f.st in ["warn", "attack"]).is_empty(), "they wait")
	game.screens.close()
	await frames(3)
	check(crowd.usual_turns == turns, "then they may again")
	for i in 600:
		await physics_frame
	check(remi.hp < hp, "and they do")
	var over: Array = ["cold", "one", "two", "ice", "three", "asks", "duel", "free", "over"].map(func(b: String) -> String: return "beat.mill_wall." + b)
	await _into("mill_wall", ["mote", "lamp_lit", "told", "compass", "note", "drop", "ice_bridge"] + over)
	game.tale.clear_room("mill_wall")
	game.stage.remi.place(game.stage.stands(game.stage.wide() - 100.0))
	Input.action_press("act_right")
	await _steps(40)
	Input.action_release("act_right")
	check(game.whisper.last.get("say", "") == game.tale.book.t("map_ui.not_drawn"), "at the end of the road he says so: %s" % game.whisper.last.get("say", ""))
	await _into("ditch", ["mote", "beat.ditch.wide", "beat.ditch.flown", "beat.ditch.chest"])
	game.stage.remi.place(game.stage.stands(3900.0))
	await _till_they_come()
	check(game.play.beats.runs("crowd"), "the crowd at the ferry post")
	_beat_all()
	var quiet := 0
	for i in 200:
		await physics_frame
		quiet += int(not game.play.fights and game.screens.top == null)
		if game.screens.top != null:
			break
	check(quiet >= MapPlay.BREATH - 2 and game.screens.top != null, "the last blow is seen before somebody speaks: %d steps" % quiet)
	while game.screens.top != null:
		game.screens.close()
	await _into("ditch", ["mote"])
	game.stage.remi.place(game.stage.stands(600.0))
	await _steps(20)
	check(_flying() == 3, "three hang over the water")
	game.stage.remi.place(game.stage.stands(4040.0))              # past the chest
	await _steps(10)
	for i in 400:
		await physics_frame
		if game.play.beats.runs("crowd"):
			break
	game.stage.remi.hurt.safe = 9999
	await _till_they_come()
	await _steps(MapWaves.LEAVES + 20)
	check(game.play.fights and _flying() == 0 and game.stage.scene.crowd.alive().size() == 5, "over the ground they don't follow him: %d fly, %d in all" % [_flying(), game.stage.scene.crowd.alive().size()])

	await _ledges()
	await _the_end()


## A foe that lands on a ledge over him comes down again: who can't leap up there would never be done.
func _ledges() -> void:
	await _into("jetties", ["mote", "lamp_lit", "told", "compass", "beat.jetties.planks", "beat.jetties.first", "beat.jetties.compass"])
	game.stage.remi.place(game.stage.stands(3600.0))
	game.stage.remi.hurt.safe = 9999
	await _till_they_come()
	var up: CmbFoe = game.stage.scene.crowd.alive()[0]
	up.place(Vector2(3640.0, game.stage.stands_from(3640.0, 300.0)))
	var was := up.position.y
	check(was < game.stage.remi.position.y - MapWaves.ROOF, "it stands high over him: %.0f" % was)
	for i in 400:
		await physics_frame
		if absf(up.position.y - game.stage.floor_at(up.position.x).y) < 4.0:
			break
	check(up.st != "dead" and absf(up.position.y - game.stage.floor_at(up.position.x).y) < 4.0, "and climbs down to him, onto the deck: %s" % up.position)


func _flying() -> int:
	return game.stage.scene.crowd.alive().filter(func(f: CmbFoe) -> bool: return f.flies()).size()


## At the very end somebody whispers in the same moment in which the large words come: never one over the other.
func _the_end() -> void:
	await _into("ditch", ["mote", "lamp_lit"])
	var play := game.play
	game.tale.now.quests["nets"] = {"at": 0, "n": [], "done": true}        # then Mote remarks on the two in the inn
	play._begin({"do": "now", "line": "end.line"})
	var over := 0
	var seen := false
	var heard := false
	for i in 1500:
		await physics_frame
		var talks: bool = game.screens.remark.talk != null or not game.whisper.now.is_empty()
		var stands: bool = game.layer._line.modulate.a > 0.01
		over += int(stands and talks)
		heard = heard or game.screens.remark.id == "way_quiet"
		seen = seen or game.layer._line.modulate.a > 0.9
		if stands and game.layer._line.modulate.a > 0.9:
			game.whisper.says("mote", "calm", "And this too.")
	check(heard and seen and over == 0, "the last words stand alone, Mote's remark comes too: heard %s, %d steps over them" % [heard, over])
