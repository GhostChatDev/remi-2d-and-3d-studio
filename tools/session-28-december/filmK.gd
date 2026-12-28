extends SceneTree
# the bot plays; pictures are drawn only in the steps that are kept (render loop off between them; needs --fixed-fps 60)
func _initialize(): _go.call_deferred()
func _go():
	GameMain.settings_file = "user://film.cfg"
	if OS.get_environment("ARM"): GameData.WEAPON = OS.get_environment("ARM")
	var g = load("res://game/main.tscn").instantiate(); root.add_child(g)
	RenderingServer.render_loop_enabled = false
	for i in 20: await physics_frame
	if OS.get_environment("ARM"): pass
	g.start()
	var bot = load("res://tests/bot.gd").new(g.room) if OS.get_environment("DUEL") == "" else load("res://tests/bot.gd").new(g.room, 2)
	g.room.hero.control = bot.think
	var from := int(OS.get_environment("FROM")); var to := int(OS.get_environment("TO")); var every := int(OS.get_environment("EVERY"))
	DirAccess.make_dir_recursive_absolute("res://fr_d")
	for i in to:
		RenderingServer.render_loop_enabled = i >= from and i % every == 0
		await physics_frame; await process_frame
		if RenderingServer.render_loop_enabled:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://fr_d/%05d.png" % i)
	quit()
