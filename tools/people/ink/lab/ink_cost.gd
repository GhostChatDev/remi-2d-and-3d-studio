extends "res://inklab/ink_play.gd"
## What the look costs: the still "fight" drawn again and again. Prints triangles, draw calls and milliseconds, with and without the men.


func _go() -> void:
	opt.play = "fight"
	RigClips.add(InkPoses.CLIPS)
	view = SubViewport.new()
	view.size = Vector2i(int(opt.size.get_slice("x", 0)), int(opt.size.get_slice("x", 1)))
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	stage = InkStage.make(opt.stage)
	view.add_child(stage)
	eye = Camera3D.new()
	view.add_child(eye)
	await still("fight", "user://cost.png")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var men_: Array = men.values()
	await _tell("two men")
	men_[1].body.visible = false
	await _tell("one man")
	men_[0].body.visible = false
	await _tell("nobody")
	var t := Time.get_ticks_usec()
	for i in 60:
		men_[0].body.pose("ink_cross", "startup", i / 60.0)
		men_[0].redraw()
		RigInk.together(men_)
	print("one drawing of one man on the processor: %.2f ms" % ((Time.get_ticks_usec() - t) / 60000.0))
	quit()


func _tell(what: String) -> void:
	for i in 3:
		await process_frame
	var t := Time.get_ticks_usec()
	for i in 12:
		await process_frame
	var ms: float = (Time.get_ticks_usec() - t) / 12000.0
	var id: RID = view.get_viewport_rid()
	var info := func(k: int) -> int: return RenderingServer.viewport_get_render_info(id, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, k)
	print("%s: %d triangles drawn, %d draw calls, %.0f ms a picture (%s)" % [what, info.call(RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), info.call(RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), ms, opt.size])
