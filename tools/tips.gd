extends SceneTree
func _init():
	for who in 2:
		var art := SprSheet.open("res://art/" + ["hero","foe"][who])
		var out := []
		for m in GameBout.fighter(who).moves:
			if m.shot_speed > 0 or m.level == FightMove.Level.THROW: continue
			var far := 0.0; var y := 0.0
			for i in 5:
				var p: Vector2 = art.points(GameBout.CLIPS.get(m.clip, m.clip), "active", i / 4.0).get("tip", Vector2.ZERO)
				if p.x > far: far = p.x; y = p.y
			out.append("%s box %d tip %d mm at %d high -> far %d" % [m.id, m.far, far / GameBout.PX, -y / GameBout.PX, far / GameBout.PX - 260])
		print(who, " ", "\n  ".join(out))
	quit()
