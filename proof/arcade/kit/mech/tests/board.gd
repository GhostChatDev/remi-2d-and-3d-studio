extends SceneTree
## The bench picture of the kit, in two commands from the project folder:
##   godot --headless -s kit/mech/tests/board.gd                                                     both machines in four states, no screen needed
##   xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 -s kit/mech/tests/board.gd -- film  the same, and below them the last ten hits
## Both write kit/mech/tests/board.png.
## What still looks wrong: the torn edges have one style on every machine, and a hanging part swings a little stiffly.

const FILE: String = "res://kit/mech/tests/board.png"
const WIDE: Vector2i = Vector2i(200, 130)
const TWO: Array[String] = ["kettle_crab", "lantern_toad"]

var view: SubViewport
var board: Image


func _init() -> void:
	seed(4)
	board = Image.create_empty(WIDE.x * 4, WIDE.y * 2, false, Image.FORMAT_RGBA8)
	board.fill(Color("#46587a"))
	for m in 2:
		var data := MchMachine.read("res://kit/mech/machines/%s.json" % TWO[m])
		var s := MchSheet.of(data)
		for i in 4:
			var im := s.whole(data, i)
			board.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(i * WIDE.x, m * WIDE.y) + Vector2i(WIDE.x / 2, WIDE.y - 8) - Vector2i(s.feet(data)))
	if "film" in OS.get_cmdline_user_args():
		_film.call_deferred()
	else:
		_save()


func _save() -> void:
	board.resize(board.get_width() * 2, board.get_height() * 2, Image.INTERPOLATE_NEAREST)
	board.save_png(FILE)
	print("MECH: %s. next: look at it at full size" % FILE)
	quit()


## One hit every 12 steps until ten are done, then the end; twelve moments of it.
func _film() -> void:
	view = SubViewport.new()
	view.size = Vector2i(400, 225)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var world := Node2D.new()
	view.add_child(world)
	for band: Array in [["#3a3048", 0, 225], ["#4c3a4c", 90, 135], ["#6a4a4c", 130, 95], ["#2c2638", 196, 40], ["#8a7a78", 196, 3]]:
		var r := ColorRect.new()
		r.color = Color(band[0])
		r.position = Vector2(0, band[1])
		r.size = Vector2(400, band[2])
		world.add_child(r)
	world.add_child(ActJuice.new())
	world.add_child(ActSolid.make(Rect2i(-200, 196, 1000, 40)))
	var m := MchMachine.make(MchMachine.read("res://kit/mech/machines/kettle_crab.json"))
	world.add_child(m)
	m.place(Vector2(190, 196))
	await process_frame
	m.take({"at": m.middle(), "dir": 1, "damage": 24, "weight": 2})
	var frames: Array[Image] = []
	var shots: Array[int] = [14, 38, 62, 74, 98, 122, 136, 152, 163, 172, 200, 330]
	for t in 340:
		if t % 12 == 0 and t < 120 and not m.gone:
			var gun := t / 12 in [1, 2, 3, 6]
			var at := Vector2(m.parts.gun.box.rect().get_center()) if gun else m.middle() + Vector2(randf_range(-26, 26), randf_range(-20, 10))
			m.take({"at": at, "dir": 1, "damage": 5 if gun else 6, "weight": 2, "name": str(t)})
		await process_frame
		if t in shots:
			await RenderingServer.frame_post_draw
			frames.append(view.get_texture().get_image().get_region(Rect2i(90, 66, WIDE.x, 159 - 14)))
	var out := Image.create_empty(WIDE.x * 4, WIDE.y * 2 + 145 * 3, false, Image.FORMAT_RGBA8)
	out.blit_rect(board, Rect2i(Vector2i.ZERO, board.get_size()), Vector2i.ZERO)
	for i in frames.size():
		frames[i].convert(Image.FORMAT_RGBA8)
		out.blit_rect(frames[i], Rect2i(Vector2i.ZERO, frames[i].get_size()), Vector2i(i % 4 * WIDE.x, WIDE.y * 2 + i / 4 * 145))
	board = out
	_save()
