extends SceneTree
func _init() -> void:
	for who in 2:
		var f := GameBout.fighter(who)
		for p in f.problems(): print(f.id, ": ", p)
	for pair in [[1,2],[2,2],[3,2],[2,3],[3,3],[4,4],[5,2],[2,5]]:
		var w := [0,0,0]; var steps := 0; var ev := {}
		for n in 24:
			var s := GameBout.sim(n + 1)
			var a := FightCpu.new(pair[0], n * 7 + 1); var b := FightCpu.new(pair[1], n * 5 + 3)
			while s.phase_id != FightSim.OVER and s.step_no < 20000:
				s.step(a.think(s, 0), b.think(s, 1))
				for e in s.events: ev[e.id] = ev.get(e.id, 0) + 1
			w[s.winner if s.winner >= 0 else 2] += 1; steps += s.step_no
		ev = {"time": ev.get("time",0), "ko": ev.get("ko",0), "round": ev["round"], "shot": ev.shot, "hit": ev.hit, "block": ev.block, "throw": ev.get("throw",0), "super": ev.get("super",0)}
		print(pair, " wins ", w, " s a match ", steps / 24 / 60, " ", ev)
	for wall in [false, true]:
		var r = FightLab.new(GameBout.fighter(0), GameBout.fighter(1)).search({"width": 8, "wall": wall, "meter": wall, "counter": wall})
		print("worst combo wall+meter+counter ", wall, " ", r.path, " hits ", r.hits, " part of a bar ", r.damage / 660.0)
	quit()
