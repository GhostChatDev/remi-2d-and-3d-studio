extends SceneTree
## The bench of grounds, lamps and words: four rooms from four sentences with a hero in each; below them the same map in tiles of a set, and one room
## with its great light turned down, so that only the lamps shine.
##   xvfb-run -a godot --fixed-fps 60 --rendering-driver opengl3 --audio-driver Dummy --resolution 480x270 -s kit/stage/tests/rooms4.gd -- out=rooms4.png
## hero=<path of a sheet without its ending, as for SprSheet.open()>: how he looks, else he is a box. words="a cave, two torches" ground=... seed=... big=3: only this room. power=0.4
## film=folder: he runs through the first room (or that of `words`), a picture every second step.

const SENTENCES: Array[String] = [
	"a flooded library at night, two tall windows, a huge moon, chandeliers, dust, two torches",
	"a cold cave, blue crystals, icicles, a sun, three blue torches, dust",
	"an old forge, a huge furnace, three gears, chains, pipes, two fires, dust",
	"an overgrown ruin at dusk, trees, a huge moon, vines, fog, two violet lanterns"]
const MAP: Array = [
	"##############################",
	"####                      ####",
	"##                          ##",
	"#                            #",
	"#                            #",
	"#                            #",
	"#           -----            #",
	"#                            #",
	"#                       ---- #",
	"#                            #",
	"#        ,'##',              #",
	"#      /########\\          ,'#",
	"#    ,'##########',      /####",
	"#P ,'##############\\   ,'#####",
	"##############################",
	"##############################",
	"##############################"]

var args: Dictionary = {}
var small: SubViewport


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	small = SubViewport.new()
	small.size = StgWords.PICTURE
	small.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	small.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	small.snap_2d_transforms_to_pixel = true
	root.add_child(small)
	if args.has("hero") and not FileAccess.file_exists(args.hero + ".json"):
		push_error("rooms4: there is no sheet %s.json, the hero is a box" % args.hero)
		args.erase("hero")
	elif not args.has("hero"):
		print("no hero=... was given, so he is a box")
	var out: String = args.get("out", "res://kit/stage/tests/rooms4.png")
	if args.has("film"):
		await _film(args.film)
	elif args.has("words"):
		_save(await _room(args.words, int(args.get("seed", "7")), float(args.get("power", "-1"))), out, int(args.get("big", "3")))
	else:
		var sheet := Image.create_empty(960, 810, false, Image.FORMAT_RGB8)
		for i in 6:
			var im := await _tiles() if i == 4 else await _room(SENTENCES[i % 5], 7 + i % 5, 0.35 if i == 5 else -1.0)
			sheet.blit_rect(im, Rect2i(0, 0, 480, 270), Vector2i(i % 2 * 480, i / 2 * 270))
		_save(sheet, out, 2)
	quit()


func _save(im: Image, path: String, big: int) -> void:
	im.resize(im.get_width() * big, im.get_height() * big, Image.INTERPOLATE_NEAREST)
	im.save_png(path)
	print("%s, %s" % [path, im.get_size()])


func _room(words: String, seed_number: int, power: float) -> Image:
	var map := ActMap.make(MAP)
	var place := StgWords.place(words, {"map": map, "seed": seed_number})
	if args.has("ground"):
		place.ground = args.ground
	var start := Time.get_ticks_msec()
	var room := StgWords.room(place, map, seed_number)
	print("%s: %s, not understood: %s, %d ms %s" % [words, place.heard.place, place.unheard, Time.get_ticks_msec() - start, room.problems])
	if power >= 0.0:
		room.light.power = power
	small.add_child(room)
	small.add_child(map)
	var hero := _hero(map, Vector2(232, 100))
	room.light_on(hero)
	room.at_camera(Rect2(0, 0, 480, 270))
	var im := await _seen()
	hero.visible = false
	print("   the edge of the hero differs by two steps or more from what is behind him at %d %%" % _stands_out(im, await _seen(), room.ramps[0]))
	hero.free()
	room.free()
	map.free()
	return im


## Of the px at his edge those that are at least two steps of the room lighter or darker than the px beside them.
func _stands_out(with: Image, without: Image, ramp: PackedColorArray) -> int:
	var step := func(c: Color) -> int:
		var best := 0
		for i in ramp.size():
			if absf(ramp[i].get_luminance() - c.get_luminance()) < absf(ramp[best].get_luminance() - c.get_luminance()):
				best = i
		return best
	var all := 0
	var good := 0
	for y in range(1, 269):
		for x in range(1, 479):
			if with.get_pixel(x, y) == without.get_pixel(x, y):
				continue
			for o: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
				var beside := with.get_pixel(x + o.x, y + o.y)
				if beside == without.get_pixel(x + o.x, y + o.y):
					all += 1
					good += int(absi(step.call(beside) - step.call(with.get_pixel(x, y))) >= 2)
					break
	return 100 * good / maxi(all, 1)


func _hero(map: ActMap, at: Vector2) -> ActHero:
	var hero := ActHero.new()
	hero.feel = ActFeel.preset("blade").scaled(1.6)
	hero.control = func() -> int: return 0
	small.add_child(hero)
	hero.place(Vector2(at.x, map.floor_at(int(at.x), int(at.y))))
	if args.has("hero"):
		load("res://kit/sprite/spr_skin.gd").wear(hero, load("res://kit/sprite/spr_sheet.gd").open(args.hero))
	return hero


func _seen() -> Image:
	for i in 20:
		await physics_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var im := small.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	return im


## How it looked before: the same map in tiles of a set, on their own wall.
func _tiles() -> Image:
	var map := ActMap.make(MAP)
	var made := Image.create_empty(480, 270, false, Image.FORMAT_RGB8)
	if ResourceLoader.exists("res://kit/sprite/spr_tiles.gd"):
		var tiles: GDScript = load("res://kit/sprite/spr_tiles.gd")
		var paint: GDScript = load("res://kit/sprite/spr_paint.gd")
		var from: Image = tiles.texture("castle").get_image()
		from.convert(Image.FORMAT_RGBA8)
		made.convert(Image.FORMAT_RGBA8)
		made.fill(Color("#1b2348"))
		var solid := func(x: int, y: int) -> bool: return map.kind(x, y) not in [ActMap.AIR, ActMap.ONE_WAY]
		for i in map.cells.size():
			var at := Vector2i(i % map.cols, i / map.cols)
			if solid.call(at.x, at.y):
				made.blend_rect(from, Rect2i(tiles.region(tiles.ground(paint.mask(solid, at.x, at.y)))), at * 16)
	var back := Sprite2D.new()
	back.texture = ImageTexture.create_from_image(made)
	back.centered = false
	small.add_child(back)
	map.painter = func(_canvas: Node2D, _map: ActMap, _cell: Vector2i, _kind: int, _at: Vector2) -> bool: return true
	small.add_child(map)
	var hero := _hero(map, Vector2(232, 100))
	var im := await _seen()
	hero.free()
	back.free()
	map.free()
	return im


## He runs over the hills from left to right.
func _film(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var lines: Array = []
	for i in MAP.size():                                    # three rooms long, one hill after the other
		var line: String = MAP[i].replace("P", " ")
		var open := line.substr(1, 21) + " ".repeat(8) if i > 2 and i < 14 else line.substr(1, 29)
		lines.append("#" + open + open.substr(0, 28).lpad(30, open[0]) + open.substr(0, 28) + "##")
	var map := ActMap.make(lines)
	var place := StgWords.place(args.get("words", SENTENCES[0]), {"map": map, "seed": int(args.get("seed", "7"))})
	var room := StgWords.room(place, map, 7)
	small.add_child(room)
	small.add_child(map)
	var hero := _hero(map, Vector2(40, 200))
	hero.control = func() -> int: return ActInput.RIGHT
	room.light_on(hero)
	var x := 0.0
	for i in 420:
		await physics_frame
		x = lerpf(x, clampf(hero.position.x - 200.0, 0.0, map.cols * 16 - 480.0), 0.12)
		small.canvas_transform = Transform2D(0.0, Vector2(-roundf(x), 0))
		room.at_camera(Rect2(roundf(x), 0, 480, 270))
		if i % 2 == 0:
			await RenderingServer.frame_post_draw
			var im := small.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(960, 540, Image.INTERPOLATE_NEAREST)
			im.save_jpg("%s/%04d.jpg" % [folder, i / 2], 0.92)
	print("film in %s, he came to %d" % [folder, hero.position.x])
