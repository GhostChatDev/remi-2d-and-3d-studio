extends SceneTree
func _initialize(): _go.call_deferred()
func _go():
	GameMain.settings_file = "user://film.cfg"; GameRing.number = int(OS.get_environment("N"))
	var g = load("res://game/main.tscn").instantiate(); root.add_child(g)
	RenderingServer.render_loop_enabled = false
	for i in 20: await physics_frame
	g.start(); var ring = g.room
	for k in ["cut","heavy","repel","sway","finish","throw"]: ring.learned[k] = true
	var bot = load("res://tests/bot.gd").new(ring, int(OS.get_environment("N"))); ring.hero.control = bot.think
	var from := int(OS.get_environment("FROM"))
	while ring.sim.step_no < from: await physics_frame
	DirAccess.make_dir_recursive_absolute("res://fr")
	RenderingServer.render_loop_enabled = true
	for i in int(OS.get_environment("LEN")):
		await physics_frame; await process_frame; await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://fr/%04d.png" % i)
		if not ring.sim.events.is_empty(): print(i, " ", ring.sim.events.map(func(e): return "%d %s" % [e.who, e.id]))
	quit()
