extends WldBench
## No line across the picture, in no size of the pictures. That needs a screen (or xvfb-run); without one only the rule itself is tried.

const AT: String = "res://kit/world/places/"
const PLACES: Array[String] = ["meadow", "village", "tower"]


const HILL: String = "wide: 5760\nstart: 300\nground: 0 0, 5760 700"          # no flat deck in it: that is a line that is meant
var where: int = 0                   # y of the worst row


func run() -> void:
	await _lines()


## In the smaller mode a line across the whole picture came from half a px at the edge of a layer. A row that differs from both of its neighbours is such a line. (2 gray steps: without the mend it was 3 to 4.4.)
func _lines() -> void:
	var by_rule := _worst_row(_with_line())
	check(by_rule > 2.0, "the rule can be red: %.1f" % by_rule)
	if DisplayServer.get_name() == "headless":
		print("NOT CHECKED: lines across the picture need a screen: xvfb-run -a godot --rendering-driver opengl3 -s kit/world/tests/test_wld_lines.gd")
		return
	for name_ in PLACES:
		for smaller in [1, 2, 3]:
			var v := SubViewport.new()
			v.size = Vector2i(1920, 1080)
			v.render_target_update_mode = SubViewport.UPDATE_DISABLED
			root.add_child(v)
			var p := WldPlace.open(v, AT + name_, {"smaller": smaller, "weather": "clear", "level": WldLevel.of_text(HILL)})
			p.corner = Vector2(1300, 0)
			await frames(2)
			v.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := v.get_texture().get_image()
			var worst := _worst_row(img)
			check(worst <= 2.0, "%s, smaller %d: no line across the picture, worst row %d with %.1f gray steps" % [name_, smaller, where, worst])
			v.free()


func _with_line() -> Image:
	var img := Image.create_empty(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		img.fill_rect(Rect2i(0, y, 256, 1), Color.from_hsv(0, 0, 0.3 + y / 1000.0 - (0.03 if y == 90 else 0.0)))
	return img


## The worst row: how far its px lie on the mean from the rows above and below, both on the same side. Only a line has that; a painted edge has the light on one side and the dark on the other.
func _worst_row(img: Image) -> float:
	var worst := 0.0
	var step := 6
	var wide := img.get_width() / step
	var rows: Array[PackedFloat32Array] = []
	for y in img.get_height():
		var row := PackedFloat32Array()
		row.resize(wide)
		for x in wide:
			row[x] = WldSee.bright(img.get_pixel(x * step, y)) * 255.0
		rows.append(row)
	for y in range(1, rows.size() - 1):
		var sum := 0.0
		for x in wide:
			var a := rows[y][x] - rows[y - 1][x]
			var b := rows[y][x] - rows[y + 1][x]
			if a * b > 0.0:
				sum += minf(absf(a), absf(b)) * signf(a)
		if absf(sum) / wide > worst:
			worst = absf(sum) / wide
			where = y
	return worst
