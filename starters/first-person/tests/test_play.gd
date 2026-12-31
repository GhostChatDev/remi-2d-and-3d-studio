extends TestKit
## Eight minds play a whole match, the player's soldier too: every round ends, both sides win some, the charge is set, money goes the right way.

var game: GameMain
var ends: Dictionary = {}
var by_side: Dictionary = {"raider": 0, "warden": 0}
var most: float = 0.0
var set_: int = 0


func run() -> void:
	GameMain.comfort_file = "user://test_play.cfg"
	DirAccess.remove_absolute(GameMain.comfort_file)
	game = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await frames(10)
	game.hud.hide()                                                    # nobody looks: the rules alone, twice as fast
	check(game.mode == "title" and not GameMain.playing and GameMain.all.size() == GameData.MATCH.side * 2, "the title waits, all eight stand behind it")
	game.round_over.connect(func(winner: String, why: String) -> void:
		ends[why] = ends.get(why, 0) + 1
		by_side[winner] += 1)
	var rounds := 0
	seed(4)                                                            # the same match every time
	game._dice.seed = 4
	for m in 1:
		game.start("raider")
		_lend()
		for s in GameMain.all:
			s.body.process_mode = Node.PROCESS_MODE_DISABLED
		var n := 0
		var was := game.number
		var began := 0
		while game.mode != "end" and n < 60 * 60 * 18:
			await physics_frame
			n += 1
			if GameMain.charge.state == "set" and not GameMain.charge.has_meta("counted"):
				GameMain.charge.set_meta("counted", true)
				set_ += 1
			if GameMain.charge.state == "carried":
				GameMain.charge.remove_meta("counted")
			if game.number != was:
				was = game.number
				_lend()
				most = maxf(most, (n - began) / 60.0)
				began = n
		rounds += game.number
		check(game.mode == "end", "match %d comes to an end (%d rounds, %d : %d, %.0f s)" % [m + 1, game.number, game.wins.raider, game.wins.warden, n / 60.0])
		check(maxi(game.wins.raider, game.wins.warden) == GameData.MATCH.win and game.number > GameData.MATCH.half, "somebody has won enough, and the sides have changed")
	print("rounds %d, ended by %s, won by %s, charge set %d times, the longest %.0f s" % [rounds, ends, by_side, set_, most])
	check(by_side.raider >= 1 and by_side.warden >= 1, "both sides can win: %s" % by_side)
	check(set_ >= 1, "the charge is set now and then (%d)" % set_)
	check(most < GameData.MATCH.round + GameData.MATCH.fuse + 20.0, "no round goes on for ever (%.0f s)" % most)
	var fell := 0
	var down := 0
	for s in GameMain.all:
		fell += s.kills
		down += s.deaths
		check(s.money >= 0 and s.money <= GameData.MONEY.most, "%s has %d" % [s.called, s.money]) if s.money < 0 or s.money > GameData.MONEY.most else null
	check(fell > 8 and down >= fell, "they do hit each other (%d)" % fell)
	game.queue_free()
	await frames(3)


## The player's soldier thinks for himself too.
func _lend() -> void:
	var mind := GameMind.new(GameMain.you, 99)
	mind.plan("a" if game.number % 2 == 0 else "b")
	for s: GameSoldier in game.minds:                                   # with the others of his side, not alone
		if s.side == GameMain.you.side and s.side == "raider":
			mind.plan(game.minds[s].site)
	game._shop(GameMain.you)
	game.player.control = func() -> Dictionary:
		mind.think(1.0 / 60.0)
		return {}
