extends SceneTree
## A land, looked at: from high above, and as the player sees it when he begins. Needs a screen (server: xvfb-run -a in front).
##   godot --rendering-driver opengl3 --resolution 1280x720 -s tools/land.gd -- isle=tower to=/tmp/tower.png       one picture, both views below each other


func _initialize() -> void:
	var said := {"isle": GameData.ISLE, "to": "res://shots/land.png"}
	for word in OS.get_cmdline_user_args():
		if "=" in word:
			said[word.get_slice("=", 0)] = word.trim_prefix(word.get_slice("=", 0) + "=")
	if not GameData.ISLES.has(said.isle):
		printerr("There is no land %s. There is: %s" % [said.isle, ", ".join(GameData.ISLES.keys())])
		quit(1)
		return
	GameData.ISLE = said.isle
	GameData.LAND = GameData.ISLES[said.isle].land
	GameData.THINGS = GameData.ISLES[said.isle].things
	GameData.SKY = GameData.ISLES[said.isle].get("sky", GameData.SKY)
	_go.call_deferred(said.to)


func _go(to: String) -> void:
	var game: GameMain = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	for layer in game.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	for i in 40:
		await process_frame
	var below := await _shot()
	var wide: float = GameData.LAND[0].length() * GameData.TILE
	var deep: float = GameData.LAND.size() * GameData.TILE
	var eye := Camera3D.new()
	eye.fov = 34.0
	eye.far = 400.0
	root.add_child(eye)
	var far := maxf(wide / 1.5, deep * 0.85) + 4.0
	eye.look_at_from_position(Vector3(wide * 0.5, far * 1.22, deep * 0.5 + far * 1.02), Vector3(wide * 0.5, 0, deep * 0.5))
	eye.make_current()
	game.process_mode = Node.PROCESS_MODE_DISABLED              # or its own camera takes over again
	for i in 3:
		await process_frame
	var above := await _shot()
	var all := Image.create_empty(above.get_width(), above.get_height() + below.get_height() + 8, false, Image.FORMAT_RGB8)
	all.blit_rect(above, Rect2i(Vector2i.ZERO, above.get_size()), Vector2i.ZERO)
	all.blit_rect(below, Rect2i(Vector2i.ZERO, below.get_size()), Vector2i(0, above.get_height() + 8))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(to).get_base_dir())
	all.save_png(to)
	print("land: ", to)
	quit()


func _shot() -> Image:
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	return picture
