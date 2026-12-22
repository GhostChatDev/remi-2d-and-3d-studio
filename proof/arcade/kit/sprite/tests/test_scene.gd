extends TestKit
## The six backgrounds: few colours, layers that come again without a seam and slide at their own speed.


func run() -> void:
	check(SprScene.names().size() == 6, "six places")
	for place in SprScene.names():
		for view in SprScene.SIZES:
			_place(place, view)
	_sliding()
	await _in_tree()


func _place(place: String, view: Vector2i) -> void:
	var what := "%s %d x %d" % [place, view.x, view.y]
	var layers: Array = SprScene.PLACES[place].LAYERS
	var img := SprScene.paint(place, view)
	var kept := (load(SprScene.file(place, view)) as Texture2D).get_image()
	kept.convert(Image.FORMAT_RGBA8)
	check(preload("res://kit/sprite/tests/test_tiles.gd")._same(kept, img), "%s: the file on disk is what the code paints" % what)
	var allowed := {}
	for c in SprPalette.colors(place):
		allowed[c.to_rgba32()] = true
	var seen := {}
	var holes := 0
	var data := img.get_data()
	for i in range(0, data.size(), 4):
		if data[i + 3] > 0:
			seen[data[i] << 24 | data[i + 1] << 16 | data[i + 2] << 8 | data[i + 3]] = true
	for y in view.y:
		for x in view.x:
			holes += 1 if img.get_pixel(x, y).a < 1.0 else 0
	var strange := seen.keys().filter(func(c: int) -> bool: return not allowed.has(c))
	check(strange.is_empty() and seen.size() >= 12, "%s: %d colours, all from its palette" % [what, seen.size()])
	check(layers[0][1] == 0.0 and holes == 0, "%s: the still layer fills the whole view" % what)
	var speeds := layers.map(func(l: Array) -> float: return l[1])
	var sorted := speeds.duplicate()
	sorted.sort()
	check(layers.size() >= 3 and speeds == sorted and speeds[-1] < 1.0, "%s: %d layers, far ones slower" % [what, layers.size()])
	# A seam would show as a column step at the end that is larger than any usual one inside the layer.
	for i in range(1, layers.size()):
		var steps: Array[int] = []
		var wide := view.x * SprScene.WIDE
		for x in wide:
			var n := 0
			for y in range(i * view.y, (i + 1) * view.y):
				n += 1 if img.get_pixel(x, y) != img.get_pixel((x + 1) % wide, y) else 0
			steps.append(n)
		var seam := steps[-1]
		steps.sort()
		check(seam <= steps[int(steps.size() * 0.97)], "%s layer %s: the end meets the start (%d px change, 97%% of columns have up to %d)" % [what, layers[i][0], seam, steps[int(steps.size() * 0.97)]])


func _sliding() -> void:
	var s := SprScene.build("harbour")
	s.follow(Vector2(1000.7, 30.2))
	check(s.position == Vector2(1000, 30), "the background stands at the picture's corner in whole px")
	for i in s.factors.size():
		check(s.shift(i) == posmod(floori(1000.7 * s.factors[i]), 640), "layer %d is moved by %d px" % [i, s.shift(i)])
	s.follow(Vector2(-10, 0))
	check(s.shift(s.factors.size() - 1) > 600, "left of the start it runs round")
	s.free()


func _in_tree() -> void:
	var odd := SprScene.build("desert", Vector2i(256, 144))
	root.add_child(odd)
	await frames(2)
	check(odd.texture.get_size() == Vector2(512, 144 * odd.factors.size()), "a size that is not on disk is painted at the start")
	odd.queue_free()
