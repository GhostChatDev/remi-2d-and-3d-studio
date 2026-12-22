extends SceneTree
## Looks at the empty island from given places:  godot ... -s games/warden/tools/war_photo.gd -- out_folder name x y z  tx ty tz [mood] ...


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	SndBox.add("war_thunder", null)
	var w := WarWorld.new()
	root.add_child(w)
	var from := Time.get_ticks_msec()
	await w.build()
	print("built in %d ms, ways in %d ms, polygons %d, pieces %d, meshes %d" % [Time.get_ticks_msec() - from, w.bake_ms, w.walk.navigation_mesh.get_polygon_count(), w.ruins.pieces, w.stones.size()])
	var cam := Camera3D.new()
	cam.fov = 62.0
	root.add_child(cam)
	cam.far = 400.0
	for i in range(1, a.size() - 7, 8):
		var at := Vector3(float(a[i + 1]), float(a[i + 2]), float(a[i + 3]))
		cam.look_at_from_position(at, Vector3(float(a[i + 4]), float(a[i + 5]), float(a[i + 6])))
		w.mood.jump_to(a[i + 7])
		w.mood.step(at, a[i + 7])
		for f in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [a[0], a[i]])
		print(a[i], " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
