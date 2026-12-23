class_name BngBits
extends RefCounted
## The pictures of the loose bits: shells, splinters, plates, clods, drops, sparks. Each is a small form of a few corners, turned in eight steps,
## lit from the upper left. They are grey and take the colour the storm gives them; only the shell is of brass. bits_pixel.webp and bits_painted.webp.
##   BngBits.bake("res://kit/bang/sheets")          tools/bake.gd calls it

const TURNS: int = 8
const CELL: Dictionary = {"pixel": 12, "painted": 40}
## Corners in px of a small picture. The first ones are the bits that the storm knows by name.
const FORMS: Dictionary = {
	"casing": [-2.6, -1.1, 2.6, -1.1, 2.6, 1.1, -2.6, 1.1],
	"cartridge": [-3.8, -1.6, 3.0, -1.6, 3.8, -0.9, 3.8, 0.9, 3.0, 1.6, -3.8, 1.6],
	"shard": [-2.6, 1.0, -0.6, -1.7, 2.7, -0.4, 0.6, 1.4],
	"splinter": [-4.0, 0.6, -0.8, -1.0, 4.0, -0.5, 0.5, 0.9],
	"plate": [-3.9, 1.6, -3.2, -1.5, -0.4, -2.4, 0.4, -1.3, 3.6, -2.0, 4.0, 0.8, 1.2, 2.4, 0.4, 1.4],
	"clod": [-2.3, 0.9, -1.8, -1.5, 0.5, -2.2, 2.2, -0.9, 2.0, 1.2, -0.2, 2.0],
	"drop": [-1.5, 0.7, -1.0, -0.8, 2.4, 0.0, -1.0, 1.2],
	"spark": [-4.2, 0.0, 0.8, -0.8, 1.9, 0.0, 0.8, 0.8]}
const BRASS: Array[String] = ["5c3a2c", "b07830", "e8b848", "fff0a8"]
const GREY: Array[String] = ["30303a", "8c8c94", "c8c8cc", "ffffff"]


static func bake(folder: String) -> void:
	for look: String in CELL:
		var cell: int = CELL[look]
		var im := Image.create_empty(cell * TURNS, cell * FORMS.size(), false, Image.FORMAT_RGBA8)
		for row in FORMS.size():
			for turn in TURNS:
				_paint(im, FORMS.keys()[row], turn, Vector2i(turn, row) * cell, cell, look == "painted")
		im.save_webp(folder.path_join("bits_%s.webp" % look))


## `soft`: 3.2 times as large and with a smooth edge.
static func _paint(im: Image, form: String, turn: int, to: Vector2i, cell: int, soft: bool) -> void:
	var scale := 3.2 if soft else 1.0
	var line := PackedVector2Array()
	for i in range(0, FORMS[form].size(), 2):
		line.append(Vector2(FORMS[form][i], FORMS[form][i + 1]).rotated(TAU * turn / TURNS) * scale)
	var ramp: Array = (BRASS if form in ["casing", "cartridge"] else GREY).map(func(c: String) -> Color: return Color(c))
	var sun := Vector2(-0.5, -0.86)
	for y in cell:
		for x in cell:
			var p := Vector2(x + 0.5 - cell * 0.5, y + 0.5 - cell * 0.5)
			var near := INF
			var side := Vector2.ZERO
			for i in line.size():
				var on := Geometry2D.get_closest_point_to_segment(p, line[i], line[(i + 1) % line.size()])
				if p.distance_to(on) < near:
					near = p.distance_to(on)
					side = (line[(i + 1) % line.size()] - line[i]).orthogonal().normalized()
			var inside := Geometry2D.is_point_in_polygon(p, line)
			if form in ["spark", "drop"]:                  # they shine: no dark line
				if inside or near < (1.0 if soft else 0.5):
					im.set_pixel(to.x + x, to.y + y, Color(ramp[3], 1.0 if inside else 1.0 - near))
				continue
			var lit := side.dot(sun) * (1.0 if near < 1.3 * scale else 0.2) + 0.1
			var c: Color = ramp[3 if lit > 0.6 else (2 if lit > -0.1 else 1)]
			if inside:
				im.set_pixel(to.x + x, to.y + y, c.lerp(ramp[0], clampf(1.2 - near, 0.0, 1.0)) if soft else c)
			elif near < (2.0 if soft else 0.75):
				im.set_pixel(to.x + x, to.y + y, Color(ramp[0], clampf(2.0 - near, 0.0, 1.0) if soft else 1.0))
