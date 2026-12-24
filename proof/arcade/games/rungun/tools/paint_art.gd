extends SceneTree
## Paints all machines, fire, things and pieces into art/things.png + things.json: {"name": [[x, y, w, h, pivot x, pivot y], ...]}.
## No screen needed. From proof/arcade:  godot --headless -s games/rungun/tools/paint_art.gd      then: godot --headless --import

const Brush := preload("res://games/rungun/tools/run_brush.gd")
const PARTS: Array[GDScript] = [preload("res://games/rungun/tools/art_fire.gd"), preload("res://games/rungun/tools/art_things.gd"), preload("res://games/rungun/tools/art_machines.gd"), preload("res://games/rungun/tools/art_bosses.gd")]
const OUT: String = "res://games/rungun/art/things"

var names: Array[String] = []
var images: Array[Image] = []
var pivots: Array[Vector2i] = []


func _initialize() -> void:
	for part in PARTS:
		part.paint(self)
	var cells: Array[Image] = []
	for i in images.size():
		var used := images[i].get_used_rect()
		if used.size == Vector2i.ZERO:
			used = Rect2i(0, 0, 1, 1)
		cells.append(images[i].get_region(used))
		pivots[i] -= used.position
	var packed := SprBake.pack(cells, 1024)
	var json := {}
	for i in names.size():
		var r: Rect2i = packed.rects[i]
		(json.get_or_add(names[i], []) as Array).append([r.position.x, r.position.y, r.size.x, r.size.y, pivots[i].x, pivots[i].y])
	packed.image.save_png(OUT + ".png")
	var f := FileAccess.open(OUT + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify(json) + "\n")
	print("%d pictures of %d things in %s" % [names.size(), json.size(), packed.image.get_size()])
	quit()


## Takes a painted frame. Frames with the same name are one after the other an animation.
func add(name_: String, c: SprCanvas, pivot: Vector2i) -> void:
	names.append(name_)
	images.append(c.image(Brush.palette()))
	pivots.append(pivot)
