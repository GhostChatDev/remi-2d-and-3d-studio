extends SceneTree
## The faces of the bars, the menus and the card, painted from the very figures that fight, as they stand: head and shoulders, all equally large, nothing put together by hand.
##   xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 -s kit/duel/tools/faces.gd -- [who,who] [folder]      without a folder: into art/<who>/face.webp

const PX: int = 512
## his `face` in PEOPLE: what is seen: its middle from the joint of the head, ahead and up, and how high it is, all in body heights; and at which step he is caught
const FACE: Array = [0.02, 0.05, 0.54, 200]


func _initialize() -> void:
	if not TduBook.open_by_words():
		return quit(1)
	_go.call_deferred()


func _go() -> void:
	RenderingServer.render_loop_enabled = false
	var words := Array(OS.get_cmdline_user_args()).filter(func(w: String) -> bool: return not w.begins_with("book="))
	for id: String in (words[0].split(",") if words.size() > 0 else PackedStringArray(TduBook.ORDER)):
		var seen: Array = TduBook.PEOPLE[id].get("face", FACE)
		var view := SubViewport.new()
		view.size = Vector2i(PX, PX)
		view.transparent_bg = true
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var who := Node2D.new()
		view.add_child(who)
		var tall := PX / float(seen[2])
		var skin := PntSkin.wear(who, TduBook.ART + str(TduBook.PEOPLE[id].art), tall)
		skin.watches = false
		skin.fears = false
		skin.calm = true
		skin.clip = "idle"
		skin.body.blinks = false
		skin.body.sharp = 1.0
		skin.body.fit()
		for i in 30:
			await physics_frame
		var head := PntSolve.seen(skin.body.solve.place("head")) * tall
		var middle := Vector2(seen[0], seen[1])
		who.position = Vector2(PX, PX) * 0.5 - head - Vector2(middle.x, -middle.y) * tall
		for i in int(seen[3]):                     # cloth and hair come to rest after that leap
			await physics_frame
		await process_frame
		RenderingServer.force_draw(true)
		RenderingServer.force_draw(true)
		var out := ProjectSettings.globalize_path(TduBook.ART + "%s/face.webp" % TduBook.PEOPLE[id].art) if words.size() < 2 else words[1].path_join(id + ".webp")
		var picture := view.get_texture().get_image()
		picture.convert(Image.FORMAT_RGBA8)
		picture.save_webp(out, true, 0.9)
		print(id, " ", out)
		view.queue_free()
		await process_frame
	quit()
