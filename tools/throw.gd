extends SceneTree
func _initialize(): _go.call_deferred()
func _go():
	GameMain.settings_file = "user://shot.cfg"; GameRing.number = 1
	var g = load("res://game/main.tscn").instantiate(); root.add_child(g)
	RenderingServer.render_loop_enabled = false       # needs --fixed-fps
	for i in 10: await physics_frame
	g.start(); var r = g.room; r.mind = null
	while r.sim.phase_id != FightSim.FIGHT: await physics_frame
	r.sim.fighters[0].x = -350; r.sim.fighters[1].x = 350
	var held := [ActInput.SPECIAL]; r.hero.control = func() -> int: return held[0]
	for i in 3: await physics_frame
	held[0] = 0; var n := 0
	for i in 110:
		await physics_frame
		if i % 11 == 3:
			RenderingServer.render_loop_enabled = true
			await process_frame; await process_frame; await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://t%02d.png" % n); n += 1
			RenderingServer.render_loop_enabled = false
	quit()
