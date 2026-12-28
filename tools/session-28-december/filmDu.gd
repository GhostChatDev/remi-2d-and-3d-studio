extends SceneTree
# hero and rival each do these moves in turn: KEYS as bits of the hero; drawing is off between the kept steps; needs --fixed-fps
var A = ActInput
func _initialize(): _go.call_deferred()
func _go():
	GameMain.settings_file = "user://film.cfg"; var g = load("res://game/main.tscn").instantiate(); root.add_child(g); RenderingServer.render_loop_enabled = false
	for i in 20: await physics_frame
	g.start(); var r = g.room; var acts := {"wheel": [[2, 5, A.UP], [16, 20, A.SHOOT]], "sweep": [[2, 8, A.DOWN], [5, 8, A.SHOOT]], "shove": [[2, 8, A.LEFT], [5, 8, A.SHOOT]], "drawn": [[2, 8, A.LEFT], [5, 8, A.DASH]]}
	r.mind = null; r.control_rival = func() -> int: return 0
	for i in 110: await physics_frame
	for w in acts:
		r.sim.fighters[0].x = -550; r.sim.fighters[1].x = 550
		var n := [0]; r.hero.control = func() -> int:
			n[0] += 1; var all := 0
			for k in acts[w]: if n[0] >= k[0] and n[0] < k[1]: all |= k[2]
			return all
		DirAccess.make_dir_recursive_absolute("res://fd_" + w)
		for i in 60:
			RenderingServer.render_loop_enabled = i % 3 == 0
			await physics_frame; await process_frame
			if i % 3 == 0: await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("res://fd_%s/%04d.png" % [w, i])
		r.hero.control = func() -> int: return 0
		for i in 90: await physics_frame
	quit()
