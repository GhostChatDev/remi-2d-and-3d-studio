extends SceneTree
func _init():
	for v in [[[15,4,26],[1,-10]],[[15,4,28],[1,-14]],[[16,4,30],[0,-16]],[[17,3,30],[0,-16]]]:
		var out := []
		for walk in [38, 44]:
			var won := 0; var bl := 0; var hi := 0
			for n in 32:
				var d: Dictionary = GameBout.PEOPLE[0].duplicate(true)
				d.merge({"kind": "classic_2d", "moves": GameBout.MOVES.duplicate(true), "combos": GameBout.COMBOS.duplicate(true)}, true)
				d.walk_f = walk; d.moves.heavy.frames = v[0]; d.moves.heavy.adv = v[1]
				var sim := FightSim.new(GameBout.rules(), FightData.from_dict(d), GameBout.fighter(1), n + 1)
				var m: FightMove = sim.fighters[0].data.get_move("heavy")
				var mind := FightCpu.new(3, sim.rng); var wait := 0
				while sim.phase_id != FightSim.OVER and sim.step_no < 15000:
					var me := sim.fighters[0]
					var on := FightInput.RIGHT if me.looks_right else FightInput.LEFT
					wait -= 1
					var near: bool = sim.gap < m.reach(sim.rules.hurt_radius) - 80
					if near and wait <= 0: wait = 8
					sim.step((m.buttons if wait > 5 else 0) if near else on, mind.think(sim, 1))
					for e in sim.events:
						if e.who == 0 and e.id == "block": bl += 1
						if e.who == 0 and e.id in ["hit","counter"]: hi += 1
				won += int(sim.winner == 0)
			out.append([won, hi / 32.0, bl / 32.0])
		print("heavy ", v, " wins of 32 at walk 38, 44: ", out)
	quit()
