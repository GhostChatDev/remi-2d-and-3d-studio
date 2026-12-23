extends "job.gd"
## A picture as plain bytes for lib/judge.mjs, and a picture with numbered boxes on it, for the reader.
##   {read: [paths], to: [paths]}          each picture as RGBA bytes; {sizes}
##   {mark: path, boxes: [[x, y, w, h]], numbers, faults, to}  the picture with numbered boxes, a fault pink, a hint yellow; dark round them, so
##                                         that one finds them on every ground; {size, tags}: where each number stands, none on another

const MOST: int = 40000000                     # px, a larger picture is refused
const WIDE: int = 1280                         # px, the marked picture at most


## Beside a picture its bytes: four for each pixel, row by row. "" or why not.
static func keep(image: Image, to: String) -> String:
	var wrong := raw(image, to)
	if wrong != "":
		return wrong
	var code := image.save_png(to)
	return "" if code == OK else "Can not write %s: %s." % [to, error_string(code)]


## Only the bytes, to `to`.raw.
static func raw(image: Image, to: String) -> String:
	image.convert(Image.FORMAT_RGBA8)
	var file := FileAccess.open(to + ".raw", FileAccess.WRITE)
	if file == null:
		return "Can not write %s: %s." % [to, error_string(FileAccess.get_open_error())]
	file.store_buffer(image.get_data())
	file.close()
	return ""


func work(data: Dictionary) -> Variant:
	if data.has("mark"):
		return _mark(data)
	var sizes := []
	for i in data.read.size():
		var image := Image.load_from_file(data.read[i])
		if image == null or image.is_empty():
			return no("%s is no picture that Godot can read." % data.read[i])
		if image.get_width() * image.get_height() > MOST:
			return no("%s has %d x %d pixels, that is too large to be judged. Give a part of it." % [data.read[i], image.get_width(), image.get_height()])
		var wrong := keep(image, data.to[i])
		if wrong != "":
			return no(wrong)
		sizes.append([image.get_width(), image.get_height()])
	return {"sizes": sizes}


func _mark(data: Dictionary) -> Variant:
	var eye: GDScript = load((get_script() as GDScript).resource_path.get_base_dir().path_join("bridge_eye.gd"))
	var image := Image.load_from_file(data.mark)
	image.convert(Image.FORMAT_RGB8)
	var own := Vector2(image.get_size())
	var by := maxf(1.0, floorf(WIDE / own.x)) if own.x <= WIDE else WIDE / own.x
	image.resize(int(own.x * by), int(own.y * by), Image.INTERPOLATE_NEAREST if by >= 1.0 else Image.INTERPOLATE_LANCZOS)
	var all := Rect2i(Vector2i.ZERO, image.get_size())
	var boxes: Array[Rect2i] = []
	var sizes: Array[Vector2i] = []
	for i in data.boxes.size():
		var b: Array = data.boxes[i]
		var box := Rect2i(Vector2i(Vector2(b[0], b[1]) * by), Vector2i((Vector2(b[2], b[3]) * by).ceil())).grow(5).intersection(all)
		while boxes.any(func(there: Rect2i) -> bool: return _alike(there, box)) and box.size.x > 24 and box.size.y > 24:
			box = box.grow(-6)                  # two that lie on each other look like one
		boxes.append(box)
		sizes.append(Vector2i(str(int(data.numbers[i])).length() * 4 + 1, 7) * 3)
	var tags := _tags(boxes, sizes, all)
	for i in boxes.size():
		for ring in 4:                          # black, colour, black
			_rim(image, boxes[i].grow(-ring), Color("ff2bd6" if data.faults[i] else "ffd52b") if ring in [1, 2] else Color.BLACK)
	for i in boxes.size():
		eye.call("_number", image, tags[i].position, str(int(data.numbers[i])))
	image.save_png(data.to)
	return {"size": [image.get_width(), image.get_height()], "tags": tags.map(func(tag: Rect2i) -> Array: return [tag.position.x, tag.position.y, tag.size.x, tag.size.y])}


static func _alike(a: Rect2i, b: Rect2i) -> bool:
	return maxi(absi(a.position.x - b.position.x), absi(a.position.y - b.position.y)) < 5 and maxi(absi(a.end.x - b.end.x), absi(a.end.y - b.end.y)) < 5


## A place for each number at its box: outside if there is room, never on another number, seldom on another box.
static func _tags(boxes: Array[Rect2i], sizes: Array[Vector2i], all: Rect2i) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	for i in boxes.size():
		var box := boxes[i]
		var size := sizes[i]
		var far := box.end - size
		var ways: Array[Vector2i] = [Vector2i(box.position.x, box.position.y - size.y), Vector2i(far.x, box.position.y - size.y), Vector2i(box.position.x, box.end.y), Vector2i(far.x, box.end.y), Vector2i(box.position.x - size.x, box.position.y),
			Vector2i(box.end.x, box.position.y), box.position, Vector2i(far.x, box.position.y), Vector2i(box.position.x, far.y), far]
		for k in 8:
			ways.append(box.position + Vector2i((k + 1) * (size.x + 3), 0))
		var best := Rect2i()
		var least := INF
		for k in ways.size():
			var tag := Rect2i(ways[k].clamp(all.position, all.end - size), size)
			var cost := k * 0.01 + (100.0 if out.any(func(there: Rect2i) -> bool: return there.grow(2).intersects(tag)) else 0.0)
			for j in boxes.size():
				if j != i and boxes[j].intersects(tag) and not boxes[j].encloses(box):
					cost += 1.0
			if cost < least:
				least = cost
				best = tag
		out.append(best)
	return out


static func _rim(image: Image, box: Rect2i, colour: Color) -> void:
	if box.size.x < 1 or box.size.y < 1:
		return
	for r: Rect2i in [Rect2i(box.position, Vector2i(box.size.x, 1)), Rect2i(box.position + Vector2i(0, box.size.y - 1), Vector2i(box.size.x, 1)), Rect2i(box.position, Vector2i(1, box.size.y)), Rect2i(box.position + Vector2i(box.size.x - 1, 0), Vector2i(1, box.size.y))]:
		image.fill_rect(r, colour)
