extends SceneTree
# the real bot (late eyes) and two simple heads against each level, rules only
class Fake extends RefCounted:
	var sim
func _initialize():
	var n0 := int(OS.get_environment("N")) if OS.get_environment("N") != "" else 20
	var who := OS.get_environment("WHO")
	for lv in [1, 2, 3, 4, 5]:
		var won := 0; var steps := 0; var rounds := 0; var c := {}; var first := 0
		for n in n0:
			var sim := GameBout.sim(n + 1, lv); var mind := GameMind.new(lv, sim.rng)
			var ring := GameRing.new(); ring.sim = sim
			var bot := DuelBot.new(ring, n + 1)
			var f := 0
			while sim.phase_id != FightSim.OVER and sim.step_no < 24000:
				var on := ActInput.RIGHT if sim.fighters[0].x < sim.fighters[1].x else ActInput.LEFT
				var h := 0
				match who:
					"bot": h = bot.think()
					"two": h = (on if sim.gap > 1400 else 0) | ((ActInput.ATTACK if (sim.step_no / 14) % 5 else ActInput.DASH) if sim.gap < 1900 and sim.step_no % 14 < 3 else 0)
					"cuts": h = on if sim.gap > 1500 else (ActInput.ATTACK if sim.step_no % 10 < 3 else 0)
					"tap": h = (on if sim.gap > 1500 else 0) | (ActInput.SPECIAL if sim.step_no % 8 < 3 else 0)
					"hold": h = ActInput.SPECIAL
				sim.step(GameBout.bits(h), mind.think(sim, 1))
				for e in sim.events: c["%d %s" % [e.who, e.id]] = c.get("%d %s" % [e.who, e.id], 0) + 1
				if f == 0 and sim.events.any(func(e): return e.id in ["hit","counter","block","repel"]): f = sim.step_no
			won += int(sim.winner == 0); steps += sim.step_no; rounds += sim.round; first = maxi(first, f); ring.free()
		var out := ""
		for k in ["0 hit","1 hit","0 repel","1 repel","0 block","1 block","0 sway","1 sway","1 broken","0 finish","0 broken","1 finish","0 throw","1 throw", "0 time"]: out += "%s %.1f, " % [k, c.get(k, 0) / float(rounds)]
		print("%s L%d: %d of %d, round %.0f s, first %.1f s | %s" % [who, lv, won, n0, steps / 60.0 / rounds, first / 60.0, out])
	quit()
