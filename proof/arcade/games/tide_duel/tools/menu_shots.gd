extends SceneTree
## Pictures of the menus, and one whole way through them: xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution 960x540 -s games/tide_duel/tools/menu_shots.gd -- <folder>
var out: String
func _initialize() -> void:
	_go.call_deferred()
func _shot(name_: String) -> void:
	await process_frame
	RenderingServer.force_draw(true)
	RenderingServer.force_draw(true)
	root.get_texture().get_image().save_jpg(out.path_join(name_ + ".jpg"), 0.9)
func _steps(n: int) -> void:
	for i in n:
		await physics_frame
func _go() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	var g := TduGame.new()
	root.add_child(g)
	await _steps(190)
	await _shot("1_title")
	g._chosen(TduGame.DUEL)
	await _steps(20)
	await _shot("2_you")
	g._chosen("nerin")
	g.menu.at = 5
	await _steps(20)
	g.menu.take()
	await _steps(40)
	await _shot("3_random")
	await _steps(60)
	print("place ", g.place, " ", g._how)
	await _steps(150)
	g._pause()
	await _steps(15)
	await _shot("4_pause")
	g._word("GO ON")
	g.rung = 0
	g._ended(0)
	await _steps(15)
	await _shot("5_next")
	quit()
