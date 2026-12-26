extends TestKit
## All of it with keys, from the title to the first lamp: once in a good way, once in a clumsy one. On the way it is saved, left and gone on with.
##   -- only=good      -- only=clumsy lead=nerin      -- say=1 tells what happened when

const MOST: int = 60 * 60 * 55          # 14 minutes to the end of the jetties, four for the toll house, five for the nets
const ROOMS: Array[String] = ["landing", "field", "willow_bank", "broken_lamp", "ditch", "jetties", "toll_house", "nets", "market", "mill_wall", "wood_path", "stag_clearing", "ink_cellar", "high_stair", "tower_roof"]

var words: Dictionary = {}


func run() -> void:
	for a in OS.get_cmdline_user_args():
		words[a.get_slice("=", 0)] = a.get_slice("=", 1)
	MapKeys.file = "user://test_map_keys.cfg"
	MapSettings.file = "user://test_map_play.cfg"
	if words.get("only", "good") == "good":
		await _play(true)
	if words.get("only", "clumsy") == "clumsy":
		await _play(false)
	if words.get("only", "") == "timid":
		await _play(false, true)


## The kit stops a test after ten minutes of play; this one plays the whole game, up to three times when nobody says which one.
func _watch() -> void:
	await frames((MOST + 3600) * (1 if words.has("only") else 2))
	check(false, "the test ran longer than its limit of steps")
	finish()


func _game() -> MapGame:
	var game: MapGame = load("res://game/main.tscn").instantiate()
	game.quick = words.get("quick", "1") == "1"          # quick=0: with the fades, as a person sees it
	root.add_child(game)
	game.tale.slots.folder = "user://test_game_%s_%s_" % [words.get("only", "all"), words.get("lead", "remi")]          # two may run side by side
	for n in [1, 2, 3]:
		game.tale.slots.remove(n)
	return game


func _play(good: bool, slow: bool = false) -> void:
	var name_ := "the good one" if good else "the timid one" if slow else "the clumsy one"
	MapKeys.usual()
	var game := _game()
	game.screens.top.rebuild()
	check(game.screens.top != null and game.screens.top.what == "title", name_ + ": the title is there")
	var bot := MapBot.on(game, {"good": good, "job": good, "slow": slow, "reads": float(words.get("reads", "0"))})
	var seen := {}
	var last := ""
	var since := 0
	for i in MOST:
		await physics_frame
		if words.get("lead", "") == "nerin" and i % 60 == 0 and game.form != null and not game.form.leads:      # lead=nerin: she goes first as soon as she can
			game.form.swaps()
		var room: String = game.tale.now.room
		if room != "":
			seen[room] = seen.get(room, i)
		var at := str(bot.log.size())
		since = 0 if at != last else since + 1
		last = at
		if "jetties" in game.tale.now.cleared and not words.has("jetties"):
			words["jetties"] = i
		if "beat.tower_roof.over" in game.tale.now.flags and game.screens.top == null and game.moments.runs == "":
			break
		if since > 60 * 100:
			print("  foes left: ", game.stage.scene.crowd.alive().map(func(f: CmbFoe) -> String: return "%s %d,%d %s %s" % [f.get("kind_name"), f.position.x, f.position.y, f.st, f.hp]), " fights ", game.play.fights, " turns ", game.stage.scene.crowd.turns)
			print("  stuck at ", bot._seen, " x=", game.stage.remi.position if game.stage != null else Vector2.ZERO, " st=", game.stage.remi.st, " top=", game.screens.top.what if game.screens.top != null else "", " jobs=", game.tale.now.quests, " heard=", game.tale.now.heard, " bag=", game.tale.now.bag, " flags=", game.tale.now.flags, " foes=", game.stage.scene.crowd.alive().map(func(f: CmbFoe) -> Array: return [f.name_id if "name_id" in f else "", f.position, f.st, f.hp]))
			break
	if words.has("say"):
		for one: Array in bot.log:
			print("  %5.1f s  %s" % [one[0] / 60.0, one[1]])
	var f := bot.facts
	print("  %s: %.1f minutes, chain %d, health lost %d, water %d, fell %d, keys %d, level %d, gold %d" % [name_, bot.steps / 3600.0, f.chain, f.hurt, f.falls, f.deaths, f.presses, game.tale.now.level, game.tale.now.coins])
	for room in ROOMS:
		check(seen.has(room), "%s: he came to %s" % [name_, room])
	check("lamp_lit" in game.tale.now.flags and "told" in game.tale.now.flags, name_ + ": the first lamp burns")
	for job: String in ["crossing", "market", "lantern", "paper"]:
		check(game.tale.quests.is_in(job, "done"), "%s: the job %s is done" % [name_, job])
	check(game.tale.quests.is_in("ferry", "done") and "compass" in game.tale.now.flags, name_ + ": Odo's compass is found")
	check(int(words.get("jetties", MOST)) < 60 * 60 * 14, name_ + ": over the jetties in less than 14 minutes: %.1f" % (int(words.get("jetties", MOST)) / 3600.0))
	check(game.tale.quests.is_in("crossing", "done"), name_ + ": the toll is paid")
	check(game.tale.quests.is_in("cold", "done") and game.tale.quests.is_in("river", "done"), name_ + ": the riddle is solved, and Nerin has her river")
	check(game.nerin != null, name_ + ": and she came along")
	words.erase("jetties")
	check(bot.steps < MOST, name_ + ": in less than %d minutes" % (MOST / 3600))
	check(game.tale.now.patterns.has("reed_scarf"), name_ + ": the first pattern is his")
	if good:
		check(game.tale.quests.is_in("nets", "done"), "the job of the nets is done")
		check(f.chain >= 30, "chains of thirty and more: %d" % f.chain)
		check(f.deaths <= 2, "it hardly falls, not more than once in a story: %d" % f.deaths)
	check(game.tale.quests.is_in("road", "done") and game.tale.quests.is_in("pencils", "done"), name_ + ": both jobs of the story are done")
	bot.free()
	if game.quick:
		await _goes_on(game, name_)
	game.queue_free()
	await frames(3)


## Leave to the title, go on, and all is as it was.
func _goes_on(game: MapGame, name_: String) -> void:
	game.keep()
	var before := game.tale.now.duplicate(true)
	var x := game.play.safe.x
	game._chosen("leave", 0)
	await frames(4)
	check(game.screens.top != null and game.screens.top.what == "title" and game.tale.now.room == "", name_ + ": back at the title")
	game.screens.start("load", 1)
	await frames(6)
	var now := game.tale.now
	check(now.room == before.room and absf(game.stage.remi.position.x - x) < 90.0, "%s: go on brings him back to the same place: %.0f and %.0f" % [name_, x, game.stage.remi.position.x])
	check(now.health == before.health and now.flags == before.flags and now.bag == before.bag and now.wears == before.wears, name_ + ": health, bag and all that happened are the same")
	check(game.play.beats.now().is_empty(), name_ + ": and nothing happens twice")
