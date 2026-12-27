extends SceneTree
# the giant wakes and fights, the hero shoots and jumps. Needs --fixed-fps
func _initialize(): _go.call_deferred()
func _go():
	GameMain.settings_file = "user://film.cfg"
	var g = load("res://game/main.tscn").instantiate(); root.add_child(g)
	RenderingServer.render_loop_enabled = false
	for i in 20: await physics_frame
	g.start(); g.room.teaches = false; var h = g.room.hero; var b = null
	for n in g.room.get_children():
		if n is ActBoss: b = n
	print("BOSS ", b != null, " ", b.position if b else "")
	h.hp = 999; h.place(b.position - Vector2(190, 0)); var c := [0]
	h.control = func() -> int:
		c[0] += 1; h.hp = 99
		return (ActInput.SHOOT if c[0] % 9 < 2 else 0) | (ActInput.JUMP if c[0] % 130 > 96 and c[0] % 130 < 118 else 0)
	DirAccess.make_dir_recursive_absolute("res://frb")
	for i in 560:
		await physics_frame
		if i % 4 == 0:
			RenderingServer.render_loop_enabled = true
			await process_frame; await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://frb/%04d.png" % i); RenderingServer.render_loop_enabled = false
	quit()
