extends SceneTree
# the test player plays; a picture every time he strikes or shoots with a foe near. Needs --fixed-fps
func _initialize(): _go.call_deferred()
func _go():
	GameMain.settings_file = "user://film.cfg"
	var g = load("res://game/main.tscn").instantiate(); root.add_child(g)
	RenderingServer.render_loop_enabled = false
	for i in 20: await physics_frame
	g.start(); var bot = load("res://tests/bot.gd").new(g.room); g.room.hero.control = bot.think; g.room.teaches = false
	var n := 0; var last := -99
	for i in 2600:
		await physics_frame
		if g.mode != GameMain.Mode.PLAY: break
		var h = g.room.hero; var near := false
		for f in g.room.foes:
			if is_instance_valid(f) and f.get("st") != "dead" and f.position.distance_to(h.position) < h.size.y * 2.6: near = true
		if near and h.state().clip != "hurt" and i - last > 9 and n < 24:
			RenderingServer.render_loop_enabled = true
			await process_frame; await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://pk_%02d.png" % n); n += 1; last = i
			RenderingServer.render_loop_enabled = false
	print("PICKED ", n); quit()
