extends TestKit
## The baked sheets of the kit: they fit the kinds, their colours are those of the ramps, no throw is like another, they are small.

const SIX: Array[String] = ["ground", "air", "fuel", "metal", "water", "small"]


func run() -> void:
	var bytes := 0
	for file in DirAccess.get_files_at(BngSheet.HOME):
		if file.get_extension() in ["webp", "json"]:
			bytes += FileAccess.get_file_as_bytes(BngSheet.HOME.path_join(file)).size()
	check(bytes < 2500 * 1024, "all sheets together have %d KB" % (bytes / 1024))
	for kind: String in BngKinds.ALL:
		for look: String in ["pixel", "painted"]:
			_sheet(kind, look, BngKinds.ALL[kind].size)
		for size: int in BngKinds.ALL[kind].get("also", []):
			_sheet(kind, "pixel", size)
	for kind in SIX:
		_colours(kind)
	_own_size()
	_wide()


## A large kind is laid in more rows, so that every phone can load it.
func _wide() -> void:
	var s := BngSheet.new()
	s.side = 200
	s.steps = PackedInt32Array(BngKinds.QUICK)
	var seen := {}
	var end := Rect2()
	for number in 4:
		for frame in s.steps.size():
			seen[s.region(frame, number).position] = true
			end = end.merge(s.region(frame, number))
	check(seen.size() == 96 and end.size.x <= 4096 and end.size.y <= 4096, "96 pictures of 200 px fit on a sheet of %d x %d px" % [end.size.x, end.size.y])
	s.kind = "fuel"
	s.throws = 4
	var paint := BngBlast.paint(s, "bng_paint.gdshader")
	check(paint.get_shader_parameter("cells") * 200.0 == end.size and paint.get_shader_parameter("rows") == 2.0, "and the painted look finds them there, %s beside and above each other" % paint.get_shader_parameter("cells"))


func _sheet(kind: String, look: String, size: int) -> void:
	var of: Dictionary = BngKinds.ALL[kind]
	var s := BngSheet.find(kind, look, size)
	if s == null or look == "pixel" and s.size != size:
		return check(false, "%s has a sheet for %s of %d px" % [kind, look, size])
	var fits := s.texture.get_size() == Vector2(s.side * s.steps.size(), s.side * s.throws)
	check(fits and s.side <= 128 and s.steps.size() <= 24 and s.throws == 4 and Array(s.steps) == of.steps, "%s, %s: %d throws of %d pictures of %d px, %d steps" % [kind, look, s.throws, s.steps.size(), s.side, s.length()])
	check(s.frame_at(0).x == 0 and (s.frame_at(s.length()).x == 0 if s.loop else s.frame_at(s.length()).x == -1), "%s, %s: it begins with the first picture and %s" % [kind, look, "goes round" if s.loop else "ends"])


func _colours(kind: String) -> void:
	var s := BngSheet.find(kind, "pixel", BngKinds.ALL[kind].size)
	var im := s.texture.get_image()
	im.convert(Image.FORMAT_RGBA8)
	var allowed := {}
	for ramp: Array in BngKinds.ramps_of(kind):
		for c: String in ramp:
			allowed[Color(c).to_abgr32()] = true
	var strange := {}
	var least := 1.0
	for frame: int in [2, s.steps.size() / 3, s.steps.size() / 2]:
		var cells: Array[PackedInt32Array] = []
		for number in s.throws:
			cells.append(im.get_region(Rect2i(s.region(frame, number))).get_data().to_int32_array())
			for c in cells[-1]:
				if c >> 24 & 255 != 0 and not allowed.has(c & 0xffffffff):          # what is clear may have any colour, the import fills it
					strange[c] = true
		for a in s.throws:
			for b in a:
				var other := 0
				var there := 0
				for i in cells[a].size():
					if (cells[a][i] | cells[b][i]) >> 24 & 255 != 0:
						there += 1
						other += int(cells[a][i] != cells[b][i])
				least = minf(least, float(other) / maxi(there, 1))
	check(strange.is_empty(), "%s: only colours of its ramps, and no half-clear pixel (%d others)" % [kind, strange.size()])
	check(least > 0.2, "%s: two throws side by side differ in %d %% of their pixels at least" % [kind, int(least * 100)])


## A game bakes its own size and colours, and gets them instead of those of the kit.
func _own_size() -> void:
	var out := "user://bang_own"
	DirAccess.make_dir_recursive_absolute(out)
	var ramps := BngKinds.ramps_of("small")
	ramps[0] = ["ffffff", "c8fff0", "80f0c0", "40d090", "28a070", "1c7058", "164c44", "122e34"]
	var start := Time.get_ticks_msec()
	BngSheet.bake(out, "small", 18, "pixel", 2, ramps)
	var before := BngSheet.find("small", "pixel", 18)
	BngSheet.also(out)
	var s := BngSheet.find("small", "pixel", 18)
	check(before.size == 16 and s.size == 18 and s.throws == 2, "a sheet of the game goes before that of the kit (%d ms to bake)" % (Time.get_ticks_msec() - start))
	var green := false
	var im := s.texture.get_image()
	for x in im.get_width():
		green = green or im.get_pixel(x, 20).is_equal_approx(Color("40d090"))
	check(green, "and burns in the colours of the game")
	BngSheet.bake(out, "small", 20, "pixel", 1, ramps)
	var b := BngBlast.at(root, Vector2(60, 60), {"kind": "small", "size": 20, "look": "pixel"})
	check(b != null and b.sheet.throws == 1 and b.number == 0 and BngBlast.at(root, Vector2.ZERO, {"kind": "small", "size": 20, "look": "pixel", "number": 3}).number == 0, "a sheet of a single throw is enough for a blast")
