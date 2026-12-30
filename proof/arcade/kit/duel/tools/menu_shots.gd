extends SceneTree
## Pictures of the menus, and one whole way through them: xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution 960x540 -s kit/duel/tools/menu_shots.gd -- <folder>
var out: String
func _initialize() -> void:
	if not TduBook.open_by_words():
		return quit(1)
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
	out = OS.get_cmdline_user_args()[-1]
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	TduSave.path = "user://duel_shots.json"          # nobody's own settings
	var g := TduGame.new()
	root.add_child(g)
	await _steps(190)
	await _shot("1_title")
	g._chosen(TduGame.DUEL)
	await _steps(20)
	await _shot("2_you")
	g._chosen(TduBook.ORDER[1])
	g.menu.at = TduBook.ORDER.size()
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
	g._title()
	g._chosen(TduGame.SETTINGS)
	await _steps(15)
	await _shot("6_settings")
	g._duel({"left": TduBook.ORDER[0], "right": TduBook.ORDER[-1], "stage": TduBook.STAGES.keys()[0], "level": 2}, true)
	await _steps(9)
	await _shot("7_versus_a")
	await _steps(40)
	await _shot("7_versus_b")
	g._lessons()
	while g.stage.sim.phase_id != FightSim.FIGHT:
		await _steps(1)
	await _steps(30)
	await _shot("8_learn")
	g.learn.at = 2
	g.learn.done = 1
	await _steps(60)
	await _shot("8_learn_b")
	g.you = TduBook.ORDER[1]
	g._word("THE END")
	await _steps(170)
	await _shot("9_the_end")
	quit()
