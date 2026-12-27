extends SceneTree
# the bot's buttons against each level, only the rules
class R extends RefCounted:
	var sim: FightSim
func _init():
	var Bot = load("res://tests/bot.gd")
	for level in [1,2,3,4,5]:
		var ev := {}; var won := 0; var steps := 0
		for n in 16:
			var r = load("/tmp/claude-0/s/105609512597/scratchpad/fake.gd").new(); r.sim = GameBout.sim(n + 1)
			var bot = Bot.new(r, n + 1); var cpu = FightCpu.new(level, r.sim.rng)
			while r.sim.phase_id != FightSim.OVER and r.sim.step_no < 20000:
				r.sim.step(GameBout.bits(bot.think(), r.sim.fighters[0].meter), cpu.think(r.sim, 1))
				for e in r.sim.events: ev["%d %s" % [e.who, e.id]] = ev.get("%d %s" % [e.who, e.id], 0) + 1
			won += int(r.sim.winner == 0); steps += r.sim.step_no
		print("level ", level, " bot wins ", won, "/16  s ", steps / 16 / 60, "  a duel: his hits ", (ev.get("0 hit",0)+ev.get("0 counter",0)) / 16.0, " guarded ", ev.get("0 block",0) / 16.0, " | rival hits ", (ev.get("1 hit",0)+ev.get("1 counter",0)) / 16.0, " guarded ", ev.get("1 block",0)/16.0, " missed ", ev.get("1 whiff",0)/16.0, " waves ", ev.get("1 shot",0)/16.0, " throws ", ev.get("1 throw",0)/16.0, " super ", ev.get("1 super",0)/16.0)
	quit()
