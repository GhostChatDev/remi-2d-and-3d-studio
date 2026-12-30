extends SceneTree
## A film of a duel between two computers:
##   xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution 960x540 --write-movie duel.avi -s kit/duel/tools/film.gd -- left=remi right=toll_keeper stage=toll seconds=20
## row=120:LK,200:RIGHT+LK        a planned row of buttons for the left one (step:buttons, each held 3 steps); idle=1: the right one only stands there
## Quick pictures instead of a film: out=<folder> every=6 from=100 to=300      (without --write-movie; only these steps are painted)
func _initialize() -> void:
	if not TduBook.open_by_words():
		return quit(1)
	_go.call_deferred()


func _go() -> void:
	var how := {"left": TduBook.ORDER[0], "right": TduBook.ORDER[-1], "stage": TduBook.STAGES.keys()[0], "level": 3, "left_level": 4, "number": 5, "seconds": 20}
	for a in OS.get_cmdline_user_args():
		how[a.get_slice("=", 0)] = a.get_slice("=", 1)
	for key: String in ["level", "left_level", "number", "seconds"]:
		how[key] = int(how[key])
	if not TduBook.STAGES.has(how.stage) or not TduBook.PEOPLE.has(how.left) or not TduBook.PEOPLE.has(how.right):
		print("END no such place or fighter: ", how)
		quit(1)
		return
	var s := TduStage.of(how)
	root.add_child(s)
	var row := {}
	for part in str(how.get("row", "")).split(",", false):
		var bits := 0
		for word in part.get_slice(":", 1).split("+", false):
			bits |= {"LEFT": 4, "RIGHT": 8, "UP": 1, "DOWN": 2, "GUARD": TduFight.GUARD}.get(word, FightInput.NAMES.get(word, 0))
		for k in 3:
			row[int(part.get_slice(":", 0)) + k] = bits
	if not row.is_empty():
		s.control[0] = func() -> int: return row.get(s.sim.step_no + 1, 0)
	if how.has("idle"):
		s.control[1] = func() -> int: return 0
	var meter: Variant = how.get("meter")
	if meter != null:
		for f in s.sim.fighters:
			f.meter = int(meter)
	var out: String = how.get("out", "")
	var every := int(how.get("every", 6))
	var from := int(how.get("from", 0))
	var to := int(how.get("to", 99999))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
		RenderingServer.render_loop_enabled = false
		Engine.max_fps = 0
		how.seconds = mini(how.seconds, to / 60 + 1)
	var n := 0
	while n < int(how.seconds) * 60 and not s._done:
		await physics_frame
		n += 1
		if how.has("full"):
			for f in s.sim.fighters:
				f.meter = int(meter)
		if out != "" and n >= from and n <= to and n % every == 0:
			await process_frame
			RenderingServer.force_draw(true)
			RenderingServer.force_draw(true)
			var shot := s.view.small.get_texture().get_image() if how.has("bare") else root.get_texture().get_image()
			shot.resize(roundi(shot.get_width() * 540.0 / shot.get_height()), 540, Image.INTERPOLATE_BILINEAR)
			shot.save_jpg(out.path_join("%05d.jpg" % n), 0.85)
		for e in s.sim.events:
			if e.id != "whiff" and ActStep.running():
				print("STEP %d %s %d %s" % [n, e.id, e.who, e.get("move", "")])
	print("END ", s.counted, " hp ", s.sim.fighters.map(func(b: FightBody) -> int: return b.hp), " wins ", s.sim.wins)
	quit()
