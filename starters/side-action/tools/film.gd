extends SceneTree
## Films the hero into one picture you can look at: shots/<move>.png. It needs a screen (on Linux without one: xvfb-run -a in front).
##   godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 -s tools/film.gd -- combo        every 2nd step of one move
##   ... -- play          the bot plays the room, a picture every 45 steps
##   ... -- moves         the names of all moves; every blow has its own

const ACROSS: int = 6


func _initialize() -> void:
	_film.call_deferred(OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "moves")


func _film(move: String) -> void:
	var whole := move == "play"
	var game: Node = load("res://game/main.tscn").instantiate() if whole else load("res://tools/look_stage.gd").new()
	if not whole:
		game.look_for(move)
	root.add_child(game)
	await process_frame
	if whole:
		game.start()
	var hero: Node = get_first_node_in_group("look")
	if not whole and not move in hero.look_moves():
		print("moves: play ", " ".join(hero.look_moves()))
		return quit(0 if move == "moves" else 1)
	var bot: RefCounted = load("res://tests/bot.gd").new(game.room)
	if whole:
		hero.control = bot.think
	else:
		hero.look_play(move)
	var seen := Vector2i(root.size) if whole else Vector2i(110, 90)
	var every := 45 if whole else 2
	var shots: Array[Image] = []
	for step in (every * 40 if whole else 160):
		await physics_frame
		await RenderingServer.frame_post_draw
		if step % every == 0:
			var picture: Image = game.view.small.get_texture().get_image()
			var from := Vector2i(hero.position - game.room.camera.position) - Vector2i(55, 70)
			seen = seen.min(picture.get_size())
			shots.append(picture.get_region(Rect2i(Vector2i.ZERO if whole else from.clamp(Vector2i.ZERO, picture.get_size() - seen), seen)))
		if game.mode != 1 if whole else step > 40 and not hero.look_busy():
			break
	var sheet := Image.create_empty(ACROSS * (seen.x + 2), ceili(shots.size() / float(ACROSS)) * (seen.y + 2), false, shots[0].get_format())
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(Vector2i.ZERO, seen), Vector2i(i % ACROSS, i / ACROSS) * (seen + Vector2i(2, 2)))
	if not whole:
		sheet.resize(sheet.get_width() * 2, sheet.get_height() * 2, Image.INTERPOLATE_NEAREST)
	sheet.save_png("res://shots/%s.png" % move)
	print("shots/%s.png: %d pictures" % [move, shots.size()])
	hero.control = Callable()
	game.free()
	root.get_node("SndBox").free()                     # or Godot complains about sounds that still play
	await process_frame
	OS.delay_msec(200)
	quit()
