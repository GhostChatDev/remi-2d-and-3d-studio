extends SceneTree
# env GRAY=1: stick figures. pictures at the steps of T
func _initialize(): _go.call_deferred()
func _go():
	GameMain.settings_file = "user://shot.cfg"
	GameRing.number = int(OS.get_environment("N")) if OS.get_environment("N") != "" else 1
	var g = load("res://game/main.tscn").instantiate(); root.add_child(g)
	RenderingServer.render_loop_enabled = false       # needs --fixed-fps; only the pictures below are drawn
	for i in 20: await physics_frame
	var n := 0
	await _shot(0)
	g.start()
	var bot = load("res://tests/bot.gd").new(g.room, 1); g.room.hero.control = bot.think
	if OS.get_environment("GRAY") != "":
		g.room.hero.set_skin(null); g.room.rival.set_skin(null)
		for a in [g.room.hero, g.room.rival]: a.has_clip = Callable()
	var want := {}
	for i in 60 * 100:
		await physics_frame
		var f: Array = g.room.sim.fighters
		var key := ""
		for who in 2:
			key = "%d %s" % [who, f[who].move().id if f[who].state == FightBody.State.ATTACK and f[who].t == f[who].move().startup + 1 else (FightBody.STATE_NAMES[f[who].state] if f[who].t == 8 else "")]
			if key.length() > 2 and not want.has(key) and want.size() < 23:
				want[key] = true
				n += 1
				await _shot(n)
				print(n, " ", key, " step ", i)
		if g.mode != GameMain.Mode.PLAY: break
	for i in 20: await physics_frame
	n += 1; await _shot(n); print("end ", n, " ", g.mode)
	quit()
func _shot(n: int):
	RenderingServer.render_loop_enabled = true
	await process_frame; await process_frame; await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://d%02d.png" % n)
	RenderingServer.render_loop_enabled = false
