extends TestKit
## Lamps beside the one great light: their words get into the shaders, six of them shine, they waver slowly, and on a real screen the wall near
## one is lighter and of its colour, only in colours of the ramps. Like test_stg_screen.gd it starts itself again in a program that draws.

const PLACE: GDScript = preload("stg_place.gd")

var room: StgRoom
var lamps: StgLamps


func run() -> void:
	var place: Dictionary = PLACE.place()
	place.layers[0].depth = 0.3
	place.layers.insert(1, {"name": "half", "depth": 0.5, "strokes": [{"rect": [0, 0, 400, 120], "tone": 3}]})
	room = StgRoom.make(place)
	if DisplayServer.get_name() != "headless":
		await _seen()
		return
	root.add_child(room)
	room.at_camera(Rect2(0, 0, 200, 120))
	lamps = StgLamps.of(room)
	check(StgLamps.of(room) == lamps, "a room has its lamps once")
	_words()
	await _which()
	await _waver()
	_time()
	room.free()
	await _swings()
	if OS.execute("sh", ["-c", "command -v xvfb-run"]) != 0:
		print("NOT CHECKED: no xvfb-run here, so nobody saw a lamp shine")
		check(OS.get_environment("CI") == "", "the build machine must have xvfb-run")
		return
	var said := []
	OS.execute("xvfb-run", ["-a", OS.get_executable_path(), "--path", ProjectSettings.globalize_path("res://"), "--rendering-driver", "opengl3", "--audio-driver", "Dummy", "--resolution", "200x120", "-s", get_script().resource_path], said, true)
	print(said[0])
	check("RESULT: PASS" in said[0] and not "ERROR" in said[0] and not "FAIL:" in said[0], "the program that draws found all well")


## A chandelier of the place takes its light and flames along.
func _swings() -> void:
	room = StgRoom.make({"size": [208, 128], "picture": [200, 120], "ramps": {"night": StgWords.MOODS.night, "fire": StgWords.FLAMES.fire}, "light": {},
		"layers": [{"name": "hang", "depth": 1.0, "hang": [{"kind": "lamp", "at": [60, 0], "long": 50}, {"kind": "chain", "at": [120, 0], "long": 50}]}]})
	root.add_child(room)
	room.at_camera(Rect2(0, 0, 200, 120))
	var l := StgLamps.of(room).add(Vector2(60, 50), {"shows": "candles"})
	var still := StgLamps.of(room).add(Vector2(120, 50), {"shows": "torch"})
	await frames(3)
	check(absf(l.at.x - 60.0) < 2.0 and l.by.thing.at[0] == 60, "the light hangs on the chandelier where it was put")
	room.answer(Vector2(20, 50), 3.0)
	await frames(12)
	var thing: Dictionary = l.by.thing
	check(l.at.x > 64.0 and l.at == StgHang.line_of(thing, l.by.node.world_of(thing))[-1] and still.at == Vector2(120, 50), "and swings with it: it is at %s" % l.at)
	room.free()


func _words() -> void:
	for path: String in ["res://kit/stage/stg_layer.gdshader", "res://kit/stage/stg_actor.gdshader"]:
		var code := StgLamps.lit(load(path)).code
		check(code.count("lamp_at(") == 1 and "stg_lamps.gdshaderinc" in code, "%s got the words of the lamps" % path.get_file())
	var l := lamps.add(Vector2(20, 60), {"ramp": "warm", "reach": 40, "shows": ""})
	check(l.ramp == 1, "a ramp by its name")
	var row: int = lamps._row(1)
	var fits := true
	for k in StgLamps.WARM.size():
		for i in room.ramps[0].size():
			fits = fits and absf(room.ramps[row + k][i].get_luminance() - room.ramps[0][i].get_luminance()) < 0.06
	check(fits and lamps._row(1) == row and room.colours.get_height() == room.ramps.size(), "what it lights is as light as the steps of the room, only in another colour, and the room knows these colours once")
	check(room.ramps[row][4].r - room.ramps[row][4].b < room.ramps[row + 2][4].r - room.ramps[row + 2][4].b, "and warmer the nearer it is")
	lamps.add(Vector2.ZERO, {"ramp": "green"})
	check(room.problems.size() == 1 and "warm" in room.problems[0], "a ramp the place has not is told: %s" % [room.problems])
	room.problems.clear()
	lamps.lamps.clear()


func _which() -> void:
	for i in 9:
		lamps.add(Vector2(i * 40, 60), {"ramp": 1, "reach": 30, "flicker": 0.0})
	lamps.lamps[2].on = false
	await frames(3)
	var m: ShaderMaterial = room.layers.filter(func(l: Dictionary) -> bool: return l.name == "wall")[0].node.material
	var at: Array = Array(m.get_shader_parameter("lamps")).map(func(v: Vector4) -> int: return int(v.x))
	at.sort()
	check(at == [0, 40, 120, 160, 200], "those that shine into the picture, not the one that is out: %s" % [at])
	for i in 9:
		lamps.lamps[i].reach = 200
	lamps.lamps[2].on = true
	await frames(8)
	at = Array(m.get_shader_parameter("lamps")).map(func(v: Vector4) -> int: return int(v.x))
	at.sort()
	check(at == [0, 40, 80, 120, 160, 200], "never more than six, those nearest to the middle of the picture: %s" % [at])
	var far: ShaderMaterial = room.layers.filter(func(l: Dictionary) -> bool: return l.name == "far")[0].node.material
	check(far.get_shader_parameter("lamps") == null, "a layer far behind gets nothing")
	var half: ShaderMaterial = room.layers.filter(func(l: Dictionary) -> bool: return l.name == "half")[0].node.material
	check(half.get_shader_parameter("lamp_less") == 1 and m.get_shader_parameter("lamp_less") == 0, "a wall half as deep gets one ring less than the wall behind the heroes")
	lamps.lamps.clear()
	await frames(2)
	check(m.get_shader_parameter("n_lamps") == 0, "and with no lamp the wall is dark again")


func _waver() -> void:
	var l := lamps.add(Vector2(100, 60), {"reach": 100, "flicker": 0.2})
	var sizes: Array = []
	var turns := 0
	for i in 60:
		await frames(1)
		sizes.append(l.now)
	var last := 0.0
	for i in range(1, 60):
		var d: float = sizes[i] - sizes[i - 1]
		if d * last < 0.0:
			turns += 1
		last = d if d != 0.0 else last
	check(sizes.max() > sizes.min() and sizes.max() <= 121.0 and sizes.min() >= 79.0 and turns <= 3, "it wavers slowly, %d to %d px, %d turns in a second" % [sizes.min(), sizes.max(), turns])
	ActJuice.calm = true
	await frames(10)
	check(l.now == 100.0, "and stands still when the player wants calm")
	ActJuice.calm = false


func _time() -> void:
	for i in 6:
		lamps.add(Vector2(i * 30, 60))
	var t := Time.get_ticks_usec()
	for i in 200:
		lamps._physics_process(0.016)
	var each := (Time.get_ticks_usec() - t) / 200.0
	check(each < 600.0, "six lamps take %d microseconds a step" % each)


func _seen() -> void:
	var small := SubViewport.new()
	small.size = Vector2i(200, 120)
	small.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	small.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(small)
	await _on_stones(small)
	await _on_a_wall(small)
	await _broken(small)
	small.free()


func _on_stones(small: SubViewport) -> void:
	small.add_child(room)
	for l in room.layers:
		if l.has("node"):
			l.node.visible = l.name == "wall"
	room.at_camera(Rect2(0, 0, 200, 120))
	var dark := await _shot(small)
	lamps = StgLamps.of(room)
	lamps.add(Vector2(40, 15), {"ramp": "warm", "reach": 60, "flicker": 0.0, "shows": ""})
	var lit := await _shot(small)
	var far := 0
	var others := 0
	var ramps: Array = []
	for r in room.ramps:
		for c in r:
			ramps.append(c.to_rgba32())
	for y in 30:
		for x in 200:
			others += int(not lit.get_pixel(x, y).to_rgba32() in ramps)
			far += int(Vector2(x - 40, y - 15).length() > 70.0 and dark.get_pixel(x, y) != lit.get_pixel(x, y))
	check(far == 0, "beyond its reach nothing changes: %d px" % far)
	check(others == 0, "and every px is a colour of a ramp, %d are not" % others)
	room.free()


## Light on a calm wall is no ball of one colour: it gets weaker in rings, warm only near the flame, the last ring is hardly more than the wall itself,
## and no ring ends in a hard line.
func _on_a_wall(small: SubViewport) -> void:
	for case: Array in [[3, 1.0], [5, 1.0], [3, 0.5]]:
		var step: int = case[0]
		room = StgRoom.make({"size": [200, 120], "picture": [200, 120], "ramps": {"night": StgWords.MOODS.night, "fire": StgWords.FLAMES.fire}, "light": {"pivot": [100, -900], "long": 10.0},
			"layers": [{"name": "wall", "depth": case[1], "takes": [], "strokes": [{"rect": [0, 0, 200, 120], "tone": step}]}, {"name": "heroes", "actors": true}]})
		small.add_child(room)
		room.at_camera(Rect2(0, 0, 200, 120))
		var own := (await _shot(small)).get_pixel(5, 5)
		StgLamps.of(room).add(Vector2(60, 60), {"ramp": "fire", "reach": 90, "flicker": 0.0, "shows": ""})
		var im := await _shot(small)
		var seen: Array[Color] = []
		var falls := true
		var last := 99.0
		for d in range(1, 90, 4):
			var sum := Color.BLACK
			for k in 64:
				var at := Vector2(60, 60) + Vector2.from_angle(k * TAU / 512.0 - PI / 8.0) * (d + (k & 3))
				sum += im.get_pixelv(Vector2i(at)) / 64.0
			var warm := sum.r - sum.b
			falls = falls and sum.get_luminance() + warm < last + 0.02
			last = sum.get_luminance() + warm
			if seen.is_empty() or _apart(seen[-1], im.get_pixel(60 + d, 60)) > 0.02:
				seen.append(im.get_pixel(60 + d, 60))
		check(falls and seen.size() >= 4, "on a wall of step %d its light falls from the flame outwards, in %d rings" % [step, seen.size()])
		check(seen[0].r > seen[0].b * 1.5 and _apart(seen[0], own) > 0.2, "warm at the flame, and on a wall far behind there is a small warm spot too: %s" % seen[0])
		var rim := _apart(seen[-2], own)
		var a_step := _apart(room.ramps[0][step], room.ramps[0][step + 1])
		check(rim > 0.0 and rim < a_step + 0.1, "and at its rim the wall keeps its own colour, only a step lighter: %.2f, a step is %.2f" % [rim, a_step])
		var hard := 0
		for y in range(1, 119):
			for x in range(61, 199):
				hard += int(im.get_pixel(x, y) != im.get_pixel(x - 1, y) and im.get_pixel(x, y - 1) == im.get_pixel(x, y) and im.get_pixel(x, y + 1) == im.get_pixel(x, y) and im.get_pixel(x - 1, y - 1) == im.get_pixel(x - 1, y) and im.get_pixel(x - 1, y + 1) == im.get_pixel(x - 1, y))
		check(hard < 40, "no ring ends in a hard line: %d px of one" % hard)
		if step == 3:
			await _on_him(small)
		room.free()


## The ground of a map on the same screen: a weak wall is seen, and when it breaks it is seen no more.
func _broken(small: SubViewport) -> void:
	StgGround.folder = "user://test_lamps"
	room = StgRoom.make({"size": [208, 128], "picture": [200, 120], "ramps": {"night": StgWords.MOODS.night}, "light": {}, "layers": [{"name": "heroes", "actors": true}]})
	small.add_child(room)
	var map := ActMap.make(["             ", "             ", "             ", "             ", "     %       ", "     %       ", "#############", "#############"])
	map.weak_hp = 1
	small.add_child(map)
	room.wear(StgGround.make(map, "mossy_brick", 7))
	room.at_camera(Rect2(0, 0, 200, 120))
	var before := (await _shot(small)).get_region(Rect2i(80, 66, 16, 24))
	map.strike(Rect2i(80, 66, 16, 24), 1)
	var after := (await _shot(small)).get_region(Rect2i(80, 66, 16, 24))
	var empty := func(im: Image) -> int: return Array(range(16 * 24)).filter(func(i: int) -> bool: return im.get_pixel(i % 16, i / 16) == after.get_pixel(0, 0)).size()
	check(empty.call(before) == 0 and empty.call(after) == 16 * 24, "a weak wall that breaks is gone from the screen: %d px of nothing before, %d after" % [empty.call(before), empty.call(after)])
	room.free()
	map.free()
	for f in DirAccess.get_files_at(StgGround.folder):
		DirAccess.remove_absolute(StgGround.folder + "/" + f)


## An actor beside a lamp has its colour on the side where it hangs, and not on the other.
func _on_him(small: SubViewport) -> void:
	var im := Image.create_empty(20, 30, false, Image.FORMAT_RGBA8)
	im.fill_rect(Rect2i(4, 4, 12, 22), Color("#707070"))
	var who := Sprite2D.new()
	who.texture = ImageTexture.create_from_image(im)
	who.centered = false
	who.position = Vector2(84, 50)
	small.add_child(who)
	room.light_on(who)
	var seen := await _shot(small)
	var left := seen.get_pixel(88, 62)
	var right := seen.get_pixel(99, 62)
	check(left.r > left.b * 1.3 and left.get_luminance() > right.get_luminance() + 0.2, "his edge shines in the colour of the lamp on its side: %s, the other is %s" % [left.to_html(false), right.to_html(false)])
	who.free()


static func _apart(a: Color, b: Color) -> float:
	return Vector3(a.r, a.g, a.b).distance_to(Vector3(b.r, b.g, b.b))


func _shot(small: SubViewport) -> Image:
	await frames(3)
	await RenderingServer.frame_post_draw
	var im := small.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	return im
