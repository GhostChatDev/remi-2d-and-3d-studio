extends SceneTree
# draw calls and triangles of each land while the bot plays; needs a screen (xvfb)
func _initialize(): _go.call_deferred()
func _go():
	for isle in [OS.get_environment("ISLE")]:
		GameData.ISLE = isle; GameData.LAND = GameData.ISLES[isle].land; GameData.THINGS = GameData.ISLES[isle].things
		var g = load("res://game/main.tscn").instantiate(); g.no_stop = true; root.add_child(g)
		for i in 30: await physics_frame
		g.start(); var bot = load("res://tests/bot.gd").new(g); GameMain.hero.control = bot.think; var d := 0; var t := 0; var o := 0; var n := 0; var sum := 0
		RenderingServer.render_loop_enabled = false   # drawn only when it is counted
		for i in 420:
			RenderingServer.render_loop_enabled = i % 60 == 0
			await physics_frame; await process_frame
			if i % 60 == 0:
				await RenderingServer.frame_post_draw
				var a := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME); var b := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME); d = maxi(d, a); t = maxi(t, b); n += 1; sum += b
			if g.mode != "play": break
		print("LOAD %s: at most %d draw calls, %d triangles, on average %d; texture memory %d MB" % [isle, d, t, sum / maxi(n, 1), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576]); g.queue_free(); RenderingServer.render_loop_enabled = true
		for i in 4: await process_frame
	quit()
