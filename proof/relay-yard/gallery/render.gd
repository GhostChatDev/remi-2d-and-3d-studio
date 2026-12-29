extends SceneTree
## Draws the 3D style pictures of the handbook. Needs a screen (or xvfb-run on Linux).
## Run from proof/relay-yard:  godot -s gallery/render.gd --resolution 1920x1080 -- ../../design/styles-3d [name part]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for id: String in Style3D.STYLES:
		if args.size() > 1 and not id.contains(args[1]):
			continue
		var scene := Gallery.new()
		scene.style = id
		root.add_child(scene)
		for i in 6:
			await process_frame
		root.get_texture().get_image().save_webp("%s/%s.webp" % [args[0], id], true, 0.88)
		print("%s: %d triangles of scenery" % [id, scene.triangles])
		scene.free()
	quit()
