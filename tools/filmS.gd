extends SceneTree
var room; var hero; var foe
func _initialize(): _go.call_deferred()
func _go():
	GameMain.settings_file = "user://film.cfg"
	var what := OS.get_environment("SCENE")
	var g = load("res://game/main.tscn").instantiate(); root.add_child(g)
	RenderingServer.render_loop_enabled = false
	for i in 20: await physics_frame
	g.start(); room = g.room; hero = room.hero; room.teaches = OS.get_environment("HINT") != ""
	foe = room.foes[1] if what != "win" else room.foes[0]
	for f in room.foes:
		if f != foe: f.queue_free()
	room.foes.assign([foe])
	if what == "win": hero.place(Vector2(room.goal.x + 90, room.goal.y))
	else:
		foe.place(Vector2(1000, room.map.spawn("P").y)); hero.place(Vector2(880, room.map.spawn("P").y))
	var t := [0]; var st := [0]
	if what == "lose": hero.hp = 1
	hero.control = func() -> int:
		t[0] += 1; var n: int = t[0]
		match what:
			"row": return (ActInput.RIGHT if n < 16 else 0) | (ActInput.ATTACK if n > 14 and n % 5 < 2 and n < 60 else 0)
			"guard":
				if foe.st == "warn" and int(foe.pattern.warn) - foe.t in [3, 4, 5]: return ActInput.SPECIAL
				if foe.st == "dizzy" and foe.t > 6: return ActInput.ATTACK if n % 5 < 2 else 0
			"dash":
				if foe.st == "warn" and int(foe.pattern.warn) - foe.t in [2, 3]: st[0] = 1; return ActInput.DASH | ActInput.RIGHT
				if st[0] == 1 and hero.st == "stand": return (ActInput.LEFT if foe.position.x < hero.position.x else ActInput.RIGHT) | (ActInput.ATTACK if n % 5 < 2 else 0)
			"lose": return ActInput.RIGHT if n < 20 else 0
			"win": return ActInput.LEFT if n > 10 and not room.reached() and g.mode == GameMain.Mode.PLAY else 0
		return 0
	DirAccess.make_dir_recursive_absolute("res://fr_"+what)
	for i in int(OS.get_environment("LEN")):
		# every second picture is drawn; needs --fixed-fps
		RenderingServer.render_loop_enabled = i % 2 == 0
		await physics_frame; await process_frame
		if i % 2 == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://fr_%s/%04d.png" % [what, i])
		print(i, " ", hero.st, " ", hero.state().clip, " edge ", hero.edge, " | foe ", foe.st, " hp ", foe.hp)
	quit()
