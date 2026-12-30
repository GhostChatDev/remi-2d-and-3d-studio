extends SceneTree
## Who beats whom, computer against computer, without a picture: godot --headless -s kit/duel/tools/balance.gd -- [level=3] [rounds=6] [from=0]
func _initialize() -> void:
	if not TduBook.open_by_words():
		return quit(1)
	var o := {"level": 3, "rounds": 6, "from": 0}
	for w in Array(OS.get_cmdline_user_args()).filter(func(x: String) -> bool: return not x.begins_with("book=")):
		o[w.get_slice("=", 0)] = int(w.get_slice("=", 1))
	var won := {}
	var time := 0
	var count := 0
	var acts := {}
	for a: String in TduBook.ORDER:
		for b: String in TduBook.ORDER:
			if a == b:
				continue
			for n: int in o.rounds:
				var seed_: int = o.from + n * 101 + TduBook.ORDER.find(a) * 7 + TduBook.ORDER.find(b)
				var s := TduBook.sim(a, b, o.level, seed_, TduBook.STAGES.keys()[n % TduBook.STAGES.size()])
				s.fighters[1].data = TduBook.fighter(b)
				s.window = PackedInt32Array([6, 6])
				var minds := [TduMind.new(o.level, seed_ * 3 + 1), TduMind.new(o.level, seed_ * 5 + 2)]
				while s.phase_id != FightSim.OVER and s.step_no < 20000:
					s.step(minds[0].think(s, 0), minds[1].think(s, 1))
					for e: Dictionary in s.events:
						if e.id in ["repel", "sway", "finish", "broken", "ko"]:
							acts[e.id] = acts.get(e.id, 0) + 1
				time += s.step_no
				count += 1
				if s.winner >= 0:
					var w := a if s.winner == 0 else b
					won[w] = won.get(w, 0) + 1
					won[w + ">" + (b if s.winner == 0 else a)] = won.get(w + ">" + (b if s.winner == 0 else a), 0) + 1
	print("level %d, %d duels, %.0f s each, per duel: " % [o.level, count, time / 60.0 / count], acts.keys().map(func(k: String) -> String: return "%s %.1f" % [k, acts[k] / float(count)]))
	for a: String in TduBook.ORDER:
		var row := ""
		for b: String in TduBook.ORDER:
			row += "%6s" % ("-" if a == b else "%d" % won.get(a + ">" + b, 0))
		print("%12s %3d %%  %s" % [a, 100 * won.get(a, 0) / (o.rounds * 2 * (TduBook.ORDER.size() - 1)), row])
	quit()
