extends SceneTree
## The bench picture of the kit: six kinds of blast, eight pictures of each, the smoke and the flame that go round, and below them what the arcade
## had before. One command, needs no screen:
##   godot --headless -s kit/bang/tests/board.gd                    writes kit/bang/tests/board.png
## What still looks wrong: all kinds share one light from the upper left, and the smoke of a metal blast is as solid as that of a fuel blast.

const KINDS: Array[String] = ["fuel", "ground", "air", "metal", "water", "small"]
const TONES: Array[String] = ["ffffff", "fff2a0", "ffd048", "f8982c", "e05c24", "a83428", "6c2830", "3c2838", "5c5468", "484056", "343044", "241e30"]
const AGES: Array = [[4, 3, 2, 0], [5, 4, 3, 1], [6, 5, 4, 2], [7, 6, 5, 3], [11, 7, 6, 4], [11, 10, 9, 6], [11, 10, 9, 8], [10, 9, 8, 8]]


func _init() -> void:
	var cell := 128
	var out := Image.create_empty(cell * 8, cell * 8, false, Image.FORMAT_RGBA8)
	for y in out.get_height():
		for x in out.get_width():
			out.set_pixel(x, y, Color("#2c3450") if (x / cell + y / cell) % 2 else Color("#30395a"))
	for row in KINDS.size():
		var s := BngSheet.find(KINDS[row], "pixel", BngKinds.ALL[KINDS[row]].size)
		var im := s.texture.get_image()
		im.convert(Image.FORMAT_RGBA8)
		for i in 8:
			var frame := roundi(i * (s.steps.size() - 2.0) / 7.0) + int(i > 0)
			var to := Vector2i(i * cell, row * cell) + Vector2i.ONE * (cell - s.side) / 2
			out.blend_rect(im, Rect2i(s.region(mini(frame, s.steps.size() - 1), i % 4)), to)
	for i in 8:
		var s := BngSheet.find("plume" if i < 5 else "burn", "pixel", 64)
		var im := s.texture.get_image()
		im.convert(Image.FORMAT_RGBA8)
		out.blend_rect(im, Rect2i(s.region(i * 2, i % 4)), Vector2i(i * cell + 64 - s.size, 7 * cell - s.side))
	for i in 8:
		_before(out, Vector2(i * cell + 64, 7 * cell + 76), 46.0, 0.03 + i / 7.6)
	out.resize(out.get_width() * 2, out.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var file := "res://kit/bang/tests/board.png"
	out.save_png(file)
	print("BANG: %s. next: look at it at full size" % file)
	quit()


## The clouds of round discs that the machines of the arcade blew up in until now.
func _before(im: Image, at: Vector2, r: float, k: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	if k < 0.07:
		return _disc(im, at, r * 0.5, 0)
	var grow := 1.0 - pow(1.0 - minf(k / 0.45, 1.0), 2.4)
	var clouds: Array[Vector4] = []
	for i in 13:
		var a := TAU * i / 13 + dice.randf_range(-0.3, 0.3)
		var far := (0.25 + 0.75 * dice.randf()) if i % 3 else 0.12
		var own := clampf(k * dice.randf_range(0.85, 1.25), 0.0, 1.0)
		var p := at + Vector2(cos(a), sin(a) * 0.86) * r * 0.66 * far * grow + Vector2(0, -own * own * r * 0.42)
		clouds.append(Vector4(p.x, p.y, r * dice.randf_range(0.3, 0.46) * (0.35 + 0.75 * grow) * (1.0 - 0.45 * clampf((own - 0.6) / 0.4, 0.0, 1.0)), own))
	for ring in 4:
		for c in clouds:
			_disc(im, Vector2(c.x, c.y) - Vector2(0.9, 1.1) * c.z * 0.1 * ring, c.z * [1.1, 1.0, 0.72, 0.42][ring], AGES[mini(int(c.w * 8), 7)][ring])


func _disc(im: Image, at: Vector2, r: float, tone: int) -> void:
	for y in range(int(at.y - r), int(at.y + r) + 1):
		for x in range(int(at.x - r), int(at.x + r) + 1):
			if Vector2(x, y).distance_to(at) <= r:
				im.set_pixel(clampi(x, 0, im.get_width() - 1), clampi(y, 0, im.get_height() - 1), Color(TONES[tone]))
