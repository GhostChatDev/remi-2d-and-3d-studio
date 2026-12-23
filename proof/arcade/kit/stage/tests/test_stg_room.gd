extends TestKit
## The room as a node: layers go by their depth, a blow is felt, the baked files are the same each time, faults are told.

const PLACE: GDScript = preload("stg_place.gd")

var room: StgRoom


func run() -> void:
	room = StgRoom.make(PLACE.place())
	root.add_child(room)
	check(room.back.z_index < 0 and room.front.z_index > 0 and room.back.get_child_count() == 6 and room.front.get_child_count() == 1, "actors with z 0 stand between back and front")
	_depth()
	await _camera()
	await _answer()
	_high()
	_files()
	_faults()
	room.free()


func _depth() -> void:
	room.at_camera(Rect2(100, 0, 200, 120))
	check(_layer("far").shift.x == 50 and _layer("wall").shift.x == 100 and _layer("near").shift.x == 150, "layers move by their depth: 50, 100 and 150 px for 100")
	var whole := true
	var steady := true
	var light_at: Vector2 = room.light.on_layer(0.5)
	for x in 200:
		var before: int = _layer("far").shift.x
		room.at_camera(Rect2(100 + x, 0, 200, 120))
		var by: int = _layer("far").shift.x - before
		whole = whole and by in ([0, 1] if x > 0 else [0])
		steady = steady and room.light.on_layer(0.5) == light_at
	check(whole, "in a slow pan a layer never goes back and never jumps")
	check(steady, "the light stays where it is on a wall while the camera goes: nothing crawls")
	room.at_camera(Rect2(100, 0, 200, 120))
	check(room.place_of("far", Vector2(60, 9)) == Vector2(110, 9) and room.place_of("wall", Vector2(60, 9)) == Vector2(60, 9), "and it says where a px of a layer is seen in the world")
	room.at_camera(Rect2(100.6, 0.4, 200, 120))
	check(room.view.position == Vector2i(100, 0) and room.back.get_child(0).position == Vector2(100, 0), "it stands on whole pixels")


func _camera() -> void:
	var other := StgRoom.make(PLACE.place())
	var cam := Camera2D.new()
	cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	root.add_child(cam)
	root.add_child(other)
	cam.position = Vector2(300, 0)
	cam.force_update_scroll()
	await frames(2)
	check(absi(other.view.get_center().x - int(cam.get_screen_center_position().x)) <= 1, "it follows the camera of the picture by itself")
	other.free()
	cam.free()


func _answer() -> void:
	room.at_camera(Rect2(0, 0, 200, 120))
	await frames(3)
	var lamp: StgHang = _layer("lamps").node
	var dust: StgDust = _layer("dust").node
	var still: float = absf(lamp.things[0].turn[-1])
	room.answer(Vector2(20, 60), 0.0)
	check(room._pulse == Vector4.ZERO, "strength 0 is no blow")
	room.answer(Vector2(NAN, 60), 1.0)
	check(room._pulse == Vector4.ZERO, "a place that is none is no blow")
	room.answer(Vector2(20, 60), 1.0)
	check(room._pulse.w > 0.0, "a blow lights the stones round it")
	var push := 0.0
	for v in dust.speeds:
		push = maxf(push, v.length())
	check(push > 1.0, "the dust flies: %.1f px a step" % push)
	var most := 0.0
	var seen := false
	for i in 20:
		await physics_frame
		most = maxf(most, lamp.things[0].turn[-1])
		seen = seen or room._pulse.z > 20.0
	check(most > still + 0.15 and most < 1.0, "the lamp swings away from it: %.2f" % most)
	check(seen and room._pulse == Vector4.ZERO, "the light on the stones grows and is over after %d steps" % StgRoom.PULSE)
	await frames(600)
	check(absf(lamp.things[0].turn[-1]) < 0.09, "the lamp comes to rest: %.3f" % lamp.things[0].turn[-1])
	room.light.power = 0.0
	dust.queue_redraw()
	check(room.colour(99) == room.ramps[0][-1] and room.colour(-4) == room.ramps[0][0], "a step out of the ramp is its end")
	room.light.power = 1.0


## A room of two pictures, one above the other: each layer is painted down to the lowest px that one ever sees of it.
func _high() -> void:
	var p: Dictionary = PLACE.place()
	p.size = [600, 240]
	p.layers[0].strokes.append({"rect": [0, 170, 400, 10], "tone": 7})       # the last rows: 120 + 120 * 0.5
	p.layers[-1].strokes = [{"rect": [0, 290, 800, 10], "tone": 6}]            # 120 + 120 * 1.5
	var high := StgRoom.make(p)
	root.add_child(high)
	var sizes: Array = ["far", "wall", "near"].map(func(name_: String) -> int: return high.layers.filter(func(l: Dictionary) -> bool: return l.name == name_)[0].texture.get_height())
	check(sizes == [180, 240, 300], "far, wall and near layer are as high as their depth asks: %s" % [sizes])
	high.at_camera(Rect2(0, 0, 200, 120))
	var above := StgView.picture(high, Rect2i(0, 90, 30, 30))
	high.at_camera(Rect2(0, 120, 200, 120))
	var below := StgView.picture(high, Rect2i(0, 90, 30, 30))
	check(below.get_pixel(4, 25) != below.get_pixel(4, 15) and above.get_pixel(4, 25) == above.get_pixel(4, 15), "from below one sees the floor of the near layer, and nothing is smeared over the rows above it")
	high.free()


func _files() -> void:
	var out := "user://stg_test/place"
	var bytes: Array[Array] = []
	for turn in 2:
		var files := StgBake.save(StgBake.bake(PLACE.place()), out)
		check(files.size() == 5, "four pictures and the words are written: %d" % files.size())
		bytes.append(files.map(func(f: String) -> PackedByteArray: return FileAccess.get_file_as_bytes(f)))
	check(bytes[0] == bytes[1] and bytes[0][0].size() > 50, "baking twice gives the same files")


func _faults() -> void:
	var p: Dictionary = PLACE.place()
	p.layers[0].strokes.append({"rect": [0, 0, 1, 1], "tone": "gold 1"})
	p.layers[1].deep = 3
	p.layers[1].name = "far"
	var told: Array = StgBake.bake(p).problems
	check(told.size() == 3 and told.any(func(t: String) -> bool: return "gold" in t) and told.any(func(t: String) -> bool: return "deep" in t) and told.any(func(t: String) -> bool: return "two layers" in t), "faults of a place are told in words: %s" % [told])
	var wood := StgBake.bake((load("res://kit/stage/places/wood.gd") as GDScript).call("place"))
	check(wood.problems.is_empty() and wood.images.size() == 7, "the wood, the example to begin from, has no faults: %s" % [wood.problems])
	check(StgBake.bake({}).problems.size() == 4, "an empty place says what it lacks")


func _layer(name_: String) -> Dictionary:
	return room.layers.filter(func(l: Dictionary) -> bool: return l.name == name_)[0]
