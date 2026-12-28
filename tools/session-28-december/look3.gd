extends SceneTree
# pictures of hero, foe and land, near; needs --fixed-fps 60
func _initialize(): _go.call_deferred()
func _go():
	RenderingServer.render_loop_enabled = false
	GameData.LAND = GameData.ISLES.village.land; GameData.THINGS = GameData.ISLES.village.things
	var g = load("res://game/main.tscn").instantiate(); g.no_stop = true; root.add_child(g)
	for i in 40: await physics_frame
	g.start()
	for i in 30: await physics_frame
	var cam := Camera3D.new(); cam.fov = 35; root.add_child(cam); cam.make_current()
	var foe = root.get_tree().get_nodes_in_group("foes")[0]
	var h = GameMain.hero
	var shots := [[h, Vector3(0.6, 1.5, 2.0), 1.35], [h, Vector3(1.6, 1.5, 4.2), 0.95], [foe, Vector3(1.6, 1.5, 4.2), 0.95], [h, Vector3(9, 7, 13), 1.0]]
	for i in shots.size():
		var s: Array = shots[i]
		var f: Vector3 = s[0].model.global_basis.z.normalized() if i < 3 else Vector3.BACK
		cam.global_position = s[0].global_position + Basis(Vector3.UP, atan2(f.x, f.z)) * s[1]; cam.look_at(s[0].global_position + Vector3(0, s[2], 0))
		RenderingServer.render_loop_enabled = true
		for k in 4: cam.make_current(); await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://look_%d.png" % i)
		RenderingServer.render_loop_enabled = false
	quit()
