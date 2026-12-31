extends SceneTree
## Who wins, when eight minds play: numbers before you change GameData.TOWN, GUNS or MATCH. No screen. seed=1 matches=2
##   for s in 1 2 3 4; do godot --headless --fixed-fps 60 -s tools/balance.gd -- seed=$s & done; wait
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var said := {"seed": "1", "matches": "2"}
	for word in OS.get_cmdline_user_args(): said[word.get_slice("=", 0)] = word.get_slice("=", 1)
	seed(said.seed.to_int())
	var g: GameMain = load("res://game/main.tscn").instantiate(); root.add_child(g); g._dice.seed = said.seed.to_int()
	var ends := {}; var by := {"raider": 0, "warden": 0}; var guns := {}; var heads := [0, 0]
	g.round_over.connect(func(w: String, why: String) -> void: by[w] += 1; ends[why] = ends.get(why, 0) + 1)
	await physics_frame
	for m in said.matches.to_int():
		g.start("raider")
		for s in GameMain.all: s.fell.connect(func(_b: GameSoldier, with: String, head: bool) -> void: guns[with] = guns.get(with, 0) + 1; heads[int(head)] += 1)
		var mind := GameMind.new(GameMain.you, said.seed.to_int() * 7 + m); var was := 0
		g.player.control = func() -> Dictionary: mind.think(1.0 / 60.0); return {}
		while g.mode != "end":
			if g.number != was:
				was = g.number; g._shop(GameMain.you)
				var other: GameSoldier = g.minds.keys().filter(func(s: GameSoldier) -> bool: return s.side == GameMain.you.side)[0]
				mind.plan(g.minds[other].site)
			await physics_frame
	print("BALANCE seed %s: raiders %d, wardens %d, ends %s, by %s, %d %% in the head" % [said.seed, by.raider, by.warden, ends, guns, 100 * heads[1] / maxi(heads[0] + heads[1], 1)]); quit()
