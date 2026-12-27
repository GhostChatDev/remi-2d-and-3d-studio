extends SceneTree
# LV level, N duels; WHO bot | two (walks on, presses cut or great cut by turns, never guards)
func _init():
	var Bot = load("res://tests/bot.gd")
	var level := int(OS.get_environment("LV")); var who := OS.get_environment("WHO"); var many := 40
	var won := 0; var steps := 0; var first := 0; var ev := {}
	for n in many:
		var r = load("/tmp/claude-0/s/105609512597/scratchpad/fake.gd").new(); r.sim = GameBout.sim(n + 1)
		var bot = Bot.new(r, n + 1); var cpu = FightCpu.new(level, r.sim.rng)
		var hit := -1
		var dice := RandomNumberGenerator.new(); dice.seed = n
		while r.sim.phase_id != FightSim.OVER and r.sim.step_no < 20000:
			var held := 0
			if who == "bot": held = bot.think()
			else:
				var me: FightBody = r.sim.fighters[0]
				held = ActInput.RIGHT if me.looks_right else ActInput.LEFT
				if r.sim.gap < 1900 and r.sim.step_no % 24 < 3: held |= ActInput.ATTACK if (r.sim.step_no / 24) % 3 else ActInput.DASH
			r.sim.step(GameBout.bits(held, r.sim.fighters[0].meter), cpu.think(r.sim, 1))
			for e in r.sim.events:
				if e.id in ["hit", "counter", "block"] and hit < 0: hit = r.sim.step_no
				ev["%d %s" % [e.who, e.id]] = ev.get("%d %s" % [e.who, e.id], 0) + 1
		won += int(r.sim.winner == 0); steps += r.sim.step_no; first += hit
	print(who, " level ", level, " wins ", won, "/", many, "  s ", steps / many / 60, "  first blow after s ", first / many / 60.0, "  hits ", (ev.get("0 hit",0)+ev.get("0 counter",0)) / float(many), " taken ", (ev.get("1 hit",0)+ev.get("1 counter",0)) / float(many))
	quit()
