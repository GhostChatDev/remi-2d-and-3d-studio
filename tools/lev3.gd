extends SceneTree
# simple hero heads against each level, rules only.  WHO=two|guard|none|good LV=.. N=..
func _initialize():
	var who := OS.get_environment("WHO"); var n0 := int(OS.get_environment("N")) if OS.get_environment("N") != "" else 20
	for lv in [1, 2, 3, 4, 5]:
		var won := 0; var steps := 0; var rounds := 0; var c := {}
		for n in n0:
			var sim := GameBout.sim(n + 1, lv); var mind := GameMind.new(lv, sim.rng)
			var good := GameMind.new(int(who.trim_prefix("m")) if who.begins_with("m") else 3, 99 + n)
			var dice := RandomNumberGenerator.new(); dice.seed = n; var seen := false; var g := 0
			while sim.phase_id != FightSim.OVER and sim.step_no < 20000:
				var me := sim.fighters[0]; var foe := sim.fighters[1]
				var on := FightInput.RIGHT if me.looks_right else FightInput.LEFT
				var h := 0
				if who == "two": h = on if sim.gap > 1400 else 0; h |= (FightInput.LP if (sim.step_no / 14) % 5 else FightInput.RP) if sim.gap < 1900 and sim.step_no % 14 < 3 else 0
				elif who == "guard":       # cut and guard: holds guard when a blow comes (60 %), else cuts
					var comes := foe.state == FightBody.State.ATTACK and foe.t < foe.move().startup + 3
					if comes and not seen: g = int(dice.randf() < 0.6)
					seen = comes
					h = GameFight.GUARD if comes and g else (on if sim.gap > 1400 else FightInput.LP if sim.step_no % 12 < 3 else 0)
				elif who.begins_with("m"): h = good.think(sim, 0)
				sim.step(h, mind.think(sim, 1))
				for e in sim.events: c["%d %s" % [e.who, e.id]] = c.get("%d %s" % [e.who, e.id], 0) + 1
			won += int(sim.winner == 0); steps += sim.step_no; rounds += sim.round
		for k in c.keys(): c[k] = snappedf(c[k] / float(rounds), 0.1)
		for k in ["0 land", "1 land", "0 combo", "1 combo", "0 round"]: c.erase(k)
		print(who, " level ", lv, ": ", won, " of ", n0, ", round %.0f s " % (steps / 60.0 / rounds), c)
	quit()
