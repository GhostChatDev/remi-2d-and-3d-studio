extends TestKit
## The two sheets baked from the test figure: every frame asked for is there, in few colours, feet in one place.


func run() -> void:
	for name: String in ["runner", "guard"]:
		_sheet(name)
	var art := SprSheet.open("res://kit/sprite/tests/runner")
	check(art.region("run", "loop", 0.0) != art.region("run", "loop", 0.5) and art.region("run", "loop", 0.999) == art.region("run", "loop", 0.9), "t picks the frame")
	check(art.region("ko", "stun", 1.0) == art.region("ko", "stun", 0.99), "t = 1 is the last frame, not one after it")
	check(art.frame("jab", "active", 0.5) == art.frame("jab", "active", 0.5) and art.frame("jab", "active", 0.0).region == art.region("jab", "active", 0.0), "an AtlasTexture is made once")
	check(art.region("nothing", "loop", 0.0) == art.region("idle", "loop", 0.0) and art.region("jab", "loop", 0.0).size.x > 0, "what is missing still shows a frame")
	# The same feet place, looking right and left.
	var s := Sprite2D.new()
	art.show_on(s, "kick", "active", 0.5)
	var right := _body(art, s, false)
	art.show_on(s, "kick", "active", 0.5, true)
	var left := _body(art, s, true)
	check(right.position.x == -left.end.x and right.end.x == -left.position.x and right.position.y == left.position.y, "flipped about the feet: %s and %s" % [right, left])
	check(right.end.x > 25 and right.end.x > absi(right.position.x) + 5, "the kick reaches to the right, where the body looks")
	s.free()
	check(SprSheet.open("res://kit/sprite/tests/none").problems.size() == 1, "a missing sheet is a problem in words")
	check(SprBake.places("loop", 4) == PackedFloat32Array([0.0, 0.25, 0.5, 0.75]) and SprBake.places("startup", 3) == PackedFloat32Array([0.0, 0.5, 1.0])
		and SprBake.places("active", [0.3]) == PackedFloat32Array([0.3]), "where in a phase frames are taken")
	var images: Array[Image] = []
	for i in 30:
		images.append(Image.create_empty(5 + i % 7, 9 + i % 5, false, Image.FORMAT_RGBA8))
	var packed := SprBake.pack(images, 64)
	var clean := true
	for i in 30:
		clean = clean and Rect2i(Vector2i.ZERO, packed.image.get_size()).encloses(packed.rects[i]) and packed.rects[i].size == images[i].get_size()
		for k in i:
			clean = clean and not packed.rects[i].grow(1).intersects(packed.rects[k])
	check(clean, "packed cells lie inside and apart")


func _sheet(name: String) -> void:
	var path := "res://kit/sprite/tests/" + name
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path + "_job.json"))
	var art := SprSheet.open(path)
	check(art.problems.is_empty(), "%s opens: %s" % [name, art.problems])
	var missing := 0
	for view: String in job.get("views", {"": 0}):
		for clip: String in job.clips:
			for phase: String in job.clips[clip]:
				if art.count(clip + ("_" + view if view != "" else ""), phase) != int(job.clips[clip][phase]):
					missing += 1
	check(missing == 0, "%s: every clip, phase and view of the job has its frames" % name)
	var image := Image.load_from_file(path + ".png")
	var allowed := {}
	for c in art.palette:
		allowed[c.to_rgba32()] = 0
	var wrong := 0
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.a > 0.0:
				if allowed.has(c.to_rgba32()):
					allowed[c.to_rgba32()] += 1
				else:
					wrong += 1
	check(wrong == 0 and art.palette.size() <= 16, "%s: only colours of its palette of %d" % [name, art.palette.size()])
	# Feet: while a foot is on the ground the lowest pixel stays where the pivot is, give or take one.
	for clip: String in art.clips:
		if clip.begins_with("ko"):
			continue
		var lows: Array[int] = []
		for phase: String in art.clips[clip]:
			for f: Array in art.clips[clip][phase]:
				lows.append(int(f[3] - f[5]))
				check(f[4] >= 0 and f[4] <= f[2], "%s %s: the feet are under the body" % [name, clip]) if clip.begins_with("idle") else null
		if not clip.begins_with("run"):
			check(lows.max() - lows.min() <= 1 and absi(lows.max()) <= 3, "%s %s: lowest pixel to the feet point %s" % [name, clip, lows])
	var tall: float = art.region(art.clips.keys()[0], "loop", 0.0).size.y
	near(tall, job.height_px, job.height_px * 0.12 + 2.0, "%s: height in px" % name)


## Where the drawn body lies in the world when the feet are at 0, 0.
func _body(art: SprSheet, s: Sprite2D, flip: bool) -> Rect2i:
	var image := art.texture.get_image()
	image.decompress() if image.is_compressed() else null
	var cell := image.get_region(Rect2i(s.region_rect))
	if flip:
		cell.flip_x()
	var used := cell.get_used_rect()
	return Rect2i(used.position + Vector2i(s.offset), used.size)
