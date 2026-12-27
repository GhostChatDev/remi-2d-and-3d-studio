extends SceneTree
# walks as a beginner: right, jump when stuck. When does the first thing happen?
func _initialize(): _go.call_deferred()
func _go():
	GameMain.settings_file = "user://first.cfg"
	var g = load("res://game/main.tscn").instantiate(); root.add_child(g)
	for i in 20: await physics_frame
	g.start(); var r = g.room; var said := {}; var t := [0]
	var last := [0.0, 0]
	r.hero.control = func():
		var x: float = r.hero.position.x
		if absf(x - last[0]) < 0.5: last[1] += 1
		else: last[1] = 0
		last[0] = x
		return ActInput.RIGHT | (ActInput.JUMP if last[1] % 40 in range(6, 26) else 0) | (ActInput.ATTACK if t[0] % 24 < 3 else 0)
	r.hero.moved.connect(func(w, h): 
		if w in ["hit", "hurt", "jump"] and not said.has(w): said[w] = t[0] / 60.0)
	for i in 1800:
		await physics_frame; t[0] = i
		if not said.has("coin") and r.get("coins") != null and r.coins.has() > 0: said["coin"] = i / 60.0
		if not said.has("foe seen") and r.foes.any(func(f): return is_instance_valid(f) and absf(f.position.x - r.hero.position.x) < GameData.PICTURE.x * 0.5): said["foe seen"] = i / 60.0
	print("FIRST ", said); quit()
