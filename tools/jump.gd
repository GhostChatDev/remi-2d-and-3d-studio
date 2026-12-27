extends SceneTree
func _init():
	var s := GameBout.sim(1)
	while s.phase_id != FightSim.FIGHT: s.step(0,0)
	s.fighters[0].x = -1300; s.fighters[1].x = 1300; s.fighters[0].meter = 1000
	for i in 90:
		var up: bool = s.shots.any(func(q): return s.fighters[1].x - q.x < 1100)
		s.step(FightInput.LK if i < 3 else 0, FightInput.UP if up else 0)
		if i % 3 == 0 or not s.events.is_empty():
			print(i, " ", s.shots.map(func(q): return [q.x, q.y, q.life]), " y ", s.fighters[1].y, " ", FightBody.STATE_NAMES[s.fighters[1].state], " ", s.events.map(func(e): return e.id), " hurt_low ", s.fighters[1].hurt_low())
	quit()
