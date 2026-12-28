extends SceneTree
# presses on the hero of any start, on a place where he stands, foe beside him: KEYS="2-40:256,26-29:8" AWAY=52 N=70 NAME=duck (drawing is off between the kept steps; needs --fixed-fps)
func _initialize(): _go.call_deferred()
func _go():
	GameMain.settings_file = "user://film.cfg"
	if OS.get_environment("ARM"): GameData.WEAPON = OS.get_environment("ARM")
	var g = load("res://game/main.tscn").instantiate(); root.add_child(g); RenderingServer.render_loop_enabled = false
	for i in 20: await physics_frame
	g.start(); var room = g.room; var hero = room.hero; var foe = null
	if OS.get_environment("AWAY"):
		for f in room.foes: f.queue_free()
		room.foes.clear()
		foe = GameFoe.make_at(hero.position + Vector2(float(OS.get_environment("AWAY")), 0)); room.add_child(foe); foe.data = foe.data.merged({"hp": 90, "sight": -1}, true); foe.hp = 90; foe.facing = -1
		if OS.get_environment("OPEN"): foe.lose_balance.call_deferred(100)
	hero.facing = 1; var keys := []
	for k in OS.get_environment("KEYS").split(","): var p = k.split(":"); var q = p[0].split("-"); keys.append([int(q[0]), int(q[1]), int(p[1])])
	var n := [0]; hero.control = func() -> int:
		n[0] += 1; var all := 0
		for k in keys: if n[0] >= k[0] and n[0] < k[1]: all |= k[2]
		return all
	var out := "res://fp_" + OS.get_environment("NAME"); DirAccess.make_dir_recursive_absolute(out)
	for i in int(OS.get_environment("N")):
		RenderingServer.render_loop_enabled = i % 3 == 0
		await physics_frame; await process_frame
		if i % 3 == 0: await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(out + "/%04d.png" % i)
	quit()
