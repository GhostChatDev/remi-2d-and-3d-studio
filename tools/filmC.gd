extends SceneTree
# rows of light and heavy on one foe, then a blow thrown back:  ROWS=LLH,LHH,HHH godot --fixed-fps 60 -s filmC.gd
var room; var hero; var foe
func _initialize(): _go.call_deferred()
func _go():
	GameMain.settings_file = "user://film.cfg"
	var rows := OS.get_environment("ROWS").split(",")
	var g = load("res://game/main.tscn").instantiate(); root.add_child(g)
	RenderingServer.render_loop_enabled = false
	for i in 20: await physics_frame
	g.start(); room = g.room; hero = room.hero; room.teaches = false
	foe = room.foes[1]
	for f in room.foes:
		if f != foe: f.queue_free()
	room.foes.assign([foe])
	DirAccess.make_dir_recursive_absolute("res://fr_combo")
	var k := 0
	for row: String in rows:
		var guard: bool = row == "G" or row == "B"
		foe.data = foe.data.merged({"hp": 60, "sight": 104 if guard else -1}, true); foe.hp = 60
		var y: float = room.map.spawn("P").y
		foe.place(Vector2(960, y)); hero.place(Vector2(880 if not guard else 900, y)); hero.facing = 1; hero.vel = Vector2.ZERO; hero.row = ""
		for i in 14: await physics_frame
		var n := [0, 0]
		hero.control = func() -> int:
			n[0] += 1
			if guard:
				if foe.st == "warn" and int(foe.pattern.warn) - foe.t in ([3, 4, 5] if row == "G" else range(0, 28)) or (row == "B" and foe.st == "attack"): return ActInput.SPECIAL
				if foe.st == "dizzy" and foe.t > 6: return ActInput.SHOOT if n[0] % 5 < 2 else 0
				return 0
			if hero.row == row.left(n[1] + 1) and hero.st == "attack" and n[1] < row.length(): n[1] += 1
			if n[0] < 3: return ActInput.RIGHT
			if n[1] >= row.length() or n[0] % 4 > 1: return 0
			return ActInput.ATTACK if row[n[1]] == "L" else ActInput.SHOOT
		for i in (96 if not guard else 130):
			RenderingServer.render_loop_enabled = i % 2 == 0
			await physics_frame; await process_frame
			if i % 2 == 0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://fr_combo/%04d_%s.png" % [k, row]); k += 1
	quit()
