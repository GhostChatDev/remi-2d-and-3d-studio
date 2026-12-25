extends SceneTree
## The pictures of the first page (index.html beside this file): the landing at the feast, and Remi who strolls and who stands with his pencil wheeling, each one round.
## Runs in a laid-out project with a real picture:  godot -s res://pictures.gd -- <folder>     then sheets.py <folder>
const N := 42
func _initialize() -> void: go.call_deferred()
func go() -> void:
	ActInput.setup()
	var out := OS.get_cmdline_user_args()[0] + "/"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(64, 36)
	var view := ActPixelView.new(Vector2i(1920, 1400)); root.add_child(view)
	await process_frame
	var stage := MapStage.make(view.world, "landing", {"hour": 19.6, "calm": false})
	stage.remi.control = func() -> int: return 0
	stage.remi.place(stage.stands(3900.0))
	ActWorld.camera.follow(stage.remi)
	stage.scene.mote.visible = false
	if is_instance_valid(stage.signs): stage.signs.visible = false
	for i in 30: await physics_frame
	stage.remi.visible = false
	await process_frame
	await RenderingServer.frame_post_draw
	view.small.get_texture().get_image().save_png(out + "landing.png")
	print("FEET ", stage.remi.get_global_transform_with_canvas().origin)
	stage.remi.visible = true
	view.small.transparent_bg = true
	for c in view.world.get_children():
		if c is CanvasItem and c != stage.remi: c.visible = false
	stage.place.visible = false
	var remi := stage.remi
	remi.control = func() -> int: return 0
	remi.place(stage.stands(3900.0)); remi.facing = 1; remi.strolls = true
	ActWorld.camera.follow(remi)
	for i in 30: await physics_frame
	var m: PntFrogMoves = stage.skin.moves
	m.struts = true
	for c in remi.get_children():
		if c is RemiFeel: c.visible = false
	remi.set_physics_process(false)
	for part in ["walk", "stand"]:
		for i in N * 4:
			m.wheels += 2.0 / N
			if part == "walk": remi.position.x += PntFrogActs.STROLLS.x * 240.0 / N
			remi.vel.x = 4.6 if part == "walk" else 0.0
			var s: Dictionary = remi.state(); s.clip = "walk"; s.state = "stand"; s.phase = "loop"; s.t = 0.0
			ActWorld.camera.follow(remi)
			stage.skin.show_state(s)
			await physics_frame
			if i < N * 3 or i % 2 == 1: continue
			await RenderingServer.frame_post_draw
			var im := view.small.get_texture().get_image()
			var at: Vector2 = remi.get_global_transform_with_canvas().origin
			im = im.get_region(Rect2i(int(at.x) - 230, int(at.y) - 400, 500, 440))
			im.save_png(out + "%s_%02d.png" % [part, (i - N * 3) / 2])
	print("STRUT ok")
	quit()
