extends SceneTree
## Films the hero into one picture you can look at: shots/<move>.png. It needs a screen (on Linux without one: xvfb-run -a in front).
##   godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 -s tools/film.gd -- combo        every 2nd step of one move
##   ... -- play          the bot plays the room, a picture every 45 steps
##   ... -- moves         the names of all moves

const ACROSS: int = 6


func _initialize() -> void:
	_film.call_deferred(OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "moves")


func _film(move: String) -> void:
	var game: Node = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var hero: Node = get_first_node_in_group("look")
	var whole := move == "play"
	if not whole and not move in hero.look_moves():
		print("moves: play ", " ".join(hero.look_moves()))
		return quit(0 if move == "moves" else 1)
	game.start()
	hero = get_first_node_in_group("look")
	var bot: RefCounted = load("res://tests/bot.gd").new(game.room)
	if whole:
		hero.control = bot.think
	else:
		hero.look_play(move)
	var size := Vector2i(320, 180) if whole else Vector2i(110, 90)
	var every := 45 if whole else 2
	var shots: Array[Image] = []
	for step in (every * 40 if whole else 60):
		await physics_frame
		await RenderingServer.frame_post_draw
		if step % every == 0:
			var from := Vector2i.ZERO if whole else (Vector2i(hero.position - game.room.camera.position) - Vector2i(55, 70)).clamp(Vector2i.ZERO, Vector2i(320, 180) - size)
			shots.append(game.view.small.get_texture().get_image().get_region(Rect2i(from, size)))
		if whole and game.mode != 1:
			break
	var sheet := Image.create_empty(ACROSS * (size.x + 2), ceili(shots.size() / float(ACROSS)) * (size.y + 2), false, shots[0].get_format())
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(Vector2i.ZERO, size), Vector2i(i % ACROSS, i / ACROSS) * (size + Vector2i(2, 2)))
	if not whole:
		sheet.resize(sheet.get_width() * 2, sheet.get_height() * 2, Image.INTERPOLATE_NEAREST)
	sheet.save_png("res://shots/%s.png" % move)
	print("shots/%s.png: %d pictures" % [move, shots.size()])
	hero.control = Callable()
	game.free()
	await process_frame
	quit()
