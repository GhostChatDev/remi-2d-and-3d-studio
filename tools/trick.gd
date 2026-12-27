extends SceneTree
# ID, V "startup,active,recovery,advhit,advblock"   16 duels per place
func _init():
	var id := OS.get_environment("ID"); var out := []
	var v := OS.get_environment("V").split(",", false)
	for level in [2, 3]:
		for plus in [-80, 200, 500]:
			var won := 0
			for n in 12:
				var d: Dictionary = GameBout.PEOPLE[0].duplicate(true)
				d.merge({"kind": "classic_2d", "moves": GameBout.MOVES.duplicate(true), "combos": GameBout.COMBOS.duplicate(true)}, true)
				if v.size() == 5: d.moves[id].frames = [int(v[0]), int(v[1]), int(v[2])]; d.moves[id].adv = [int(v[3]), int(v[4])]
				var sim := FightSim.new(GameBout.rules(), FightData.from_dict(d), GameBout.fighter(1), n + 1)
				var m: FightMove = sim.fighters[0].data.get_move(id)
				var mind := FightCpu.new(level, sim.rng); var wait := 0
				while sim.phase_id != FightSim.OVER and sim.step_no < 15000:
					var me := sim.fighters[0]
					var on := FightInput.RIGHT if me.looks_right else FightInput.LEFT
					var down := FightInput.DOWN if m.dir == 2 else 0
					wait -= 1
					var near: bool = sim.gap < m.reach(sim.rules.hurt_radius) + plus
					if near and wait <= 0: wait = 8
					sim.step((m.buttons | down if wait > 5 else down) if near else on, mind.think(sim, 1))
				won += int(sim.winner == 0)
			out.append(won)
	print(id, " ", OS.get_environment("V"), "  level 2, 3 at -80 +200 +500, of 12: ", out)
	quit()
