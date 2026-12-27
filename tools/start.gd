extends SceneTree
func _initialize(): _go.call_deferred()
func _go():
	GameMain.settings_file = "user://film.cfg"
	var g = load("res://game/main.tscn").instantiate(); root.add_child(g)
	for i in 10: await physics_frame
	g.start()
	for i in 130:
		await physics_frame; await process_frame
		if i % 13 == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://st_%03d.png" % i)
	quit()
