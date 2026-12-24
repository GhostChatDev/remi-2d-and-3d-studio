extends SceneTree
## Measures the heaviest places of the island: draw calls, triangles, the time of one step of the game. Needs a screen (or xvfb-run):
##   godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 -s games/warden/tools/war_measure.gd

const PLACES: Array = [["beach", Vector3(-1.6, WarSpots.G, 30.0), 0.0], ["court", Vector3(1.5, WarSpots.G, 14.0), 0.0], ["hall", Vector3(-4.0, WarSpots.C, -58.0), -100.0], ["high court", Vector3(-3.0, WarSpots.G, -112.0), 0.0], ["crown, far view", Vector3(0.0, WarSpots.G, -128.0), 180.0]]

var game: WarGame


func _initialize() -> void:
	_run()


func _run() -> void:
	WarSave.path = "user://war_measure.json"
	game = (load("res://games/warden/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	while game.mode == WarGame.Mode.LOADING:
		await physics_frame
	print("ready in %d ms, longest picture while warming up %.0f ms" % [game.ready_ms, WarWarm.worst_ms])
	game.play(true)
	for level: String in OS.get_cmdline_user_args() if not OS.get_cmdline_user_args().is_empty() else PackedStringArray(["low", "medium", "high"]):
		game.save.options.quality = level
		WarQuality.apply(game)
		for p: Array in PLACES:
			await _place(level, p)
	quit()


func _place(level: String, p: Array) -> void:
	var h: WarHero = game.hero
	h.hp = h.hp_most
	h.enter("free")
	game.set_mode(WarGame.Mode.PLAY)
	h.global_position = WarSpots.place(p[1]) + Vector3(0, 0.2, 0)
	h.yaw = deg_to_rad(p[2])
	game.camera.jump_to(h)
	game.world.mood.jump_to(WarIsle.place(h.global_position))
	var awake: int = 0
	for f: WarActor in game.fight.foes:
		if f.global_position.distance_to(h.global_position) < 18.0:
			(f as WarFoe).notice()
			awake += 1
	await physics_frame
	await physics_frame
	RenderingServer.render_loop_enabled = false
	var times: Array[int] = []
	game.set_physics_process(false)
	for i in 180:
		h.hp = h.hp_most
		var from: int = Time.get_ticks_usec()
		game._physics_process(1.0 / 60.0)
		times.append(Time.get_ticks_usec() - from)
		await physics_frame
	game.set_physics_process(true)
	times.sort()
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	print("%-7s %-16s draws %4d  triangles %6d  foes awake %d  step %.2f ms, worst of 180 %.2f ms" % [level, p[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), awake, times[90] / 1000.0, times[179] / 1000.0])
