extends TestKit
## The ground of a map as one picture: no two places alike, only the colours of the ramps, feet on its lip, a calm wall behind, painted once.

const PLACE: GDScript = preload("stg_place.gd")
const SMALL: Array = [
	"####################",
	"#       ##         #",
	"#   --             #",
	"#         /##\\     #",
	"#H P ,'########',  #",
	"#H,'#############%##",
	"#######  ^^  #### ##",
	"####################"]


func run() -> void:
	StgGround.folder = "user://test_grounds"
	_forget()
	_all()
	_sizes()
	_big()
	_feet()
	_deadly()
	_calm()
	_room()
	_faults()
	_forget()


func _forget() -> void:
	for f in DirAccess.get_files_at(StgGround.folder) if DirAccess.dir_exists_absolute(StgGround.folder) else PackedStringArray():
		DirAccess.remove_absolute(StgGround.folder + "/" + f)


## A land of caves and hills, 120 x 34 tiles, the same each time.
func _land(cols: int = 120, rows: int = 34) -> ActMap:
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.07
	var lines: Array = []
	for y in rows:
		var line := ""
		for x in cols:
			var edge := x == 0 or y == 0 or x == cols - 1 or y >= rows - 2
			line += "#" if edge or noise.get_noise_2d(x, y * 1.7) > 0.02 else " "
		lines.append(line)
	for y in range(1, rows):                               # a slope where a step of one is
		for x in range(1, cols - 1):
			if lines[y][x] == " " and lines[y + 1 if y < rows - 1 else y][x] == "#" and lines[y - 1][x] == " ":
				if lines[y][x + 1] == "#" and lines[y - 1][x + 1] == " " and lines[y][x - 1] == " ":
					lines[y][x] = "/"
				elif lines[y][x - 1] == "#" and lines[y - 1][x - 1] == " " and lines[y][x + 1] == " ":
					lines[y][x] = "\\"
	return ActMap.make(lines)


func _all() -> void:
	var map := ActMap.make(SMALL)
	check(ActMap.problems(SMALL).is_empty(), "the small map is in order %s" % [ActMap.problems(SMALL)])
	check(StgGround.names().size() == 8, "there are eight grounds: %s" % ", ".join(StgGround.names()))
	for name in StgGround.names():
		var g := StgGround.make(map, name, 3, true)
		g.paint()
		check(g.problems.is_empty(), "%s paints without a fault %s" % [name, g.problems])
		var wrong := 0
		for im: Image in [g.ground, g.before, g.wall]:
			for v in im.get_data():
				if v != StgInk.EMPTY and (v & 15) >= 10 or v != StgInk.EMPTY and v >= 48:
					wrong += 1
		check(wrong == 0, "%s has only steps of the ramps, %d others" % [name, wrong])
	map.free()


## Walls fill tiles of every size a game may have: no row of px stays empty, but for a joint between two courses.
func _sizes() -> void:
	var rows: Array = ["            ", "  P         "] + range(8).map(func(_i: int) -> String: return "############")
	for tile: int in [16, 24, 32]:
		var map := ActMap.make(rows, tile)
		for name in StgGround.names():
			var g := StgGround.make(map, name, 7)
			g.about.merge({"fade": 1000.0, "hint": 3.0, "inside": []}, true)
			g.paint()
			var empty := 0
			var most := 0
			var in_row := 0
			for y in range(3 * tile, 9 * tile):
				var dark := 0
				for x in range(tile, 11 * tile):
					dark += int(g.ground.get_pixel(x, y).r8 == 0)
				in_row = in_row + 1 if dark > tile * 9 else 0
				most = maxi(most, in_row)
				empty += int(in_row > 0)
			check(most <= 2 and empty <= 6 * tile / 6, "%s fills tiles of %d px: %d of %d rows are joints" % [name, tile, empty, 6 * tile])
		map.free()


## What kills is seen before it kills: spikes have a colour that no plant and no wall has, bright points, and a dark line round them.
func _deadly() -> void:
	var map := ActMap.make(["##vv##", "      ", "      ", " ^^^  ", "######"])
	for name in StgGround.names():
		var g := StgGround.make(map, name, 7)
		g.paint()
		var bright := 0
		var dark := 0
		var warm := 0
		var plants := 0
		var ramp := StgGround.blood()
		for y in range(3 * 16, 4 * 16 - 2):
			for x in range(16, 4 * 16):
				var v := g.ground.get_pixel(x, y).r8
				if v == StgInk.EMPTY:
					continue
				plants += int(v >> 4 != g.harm and v != 0)
				dark += int(v == 0 or v == g.harm * 16)
				bright += int(v >> 4 == g.harm and ramp[v & 15].get_luminance() > 0.7)
				warm += int(v >> 4 == g.harm and ramp[v & 15].r > ramp[v & 15].b * 1.6)
		check(bright > 70 and dark > 100 and warm > 30 and plants == 0, "%s: spikes have bright points (%d px), a dark line (%d) and blood (%d), and nothing grows on them (%d)" % [name, bright, dark, warm, plants])
		check(g.ground.get_pixel(2 * 16 + 4, 6).r8 != StgInk.EMPTY, "and those of the ceiling hang down")
	map.free()


## Shares of tiles with a picture on them that are found again within 30 tiles.
func _again(im: Image, map: ActMap) -> float:
	var where: Dictionary = {}
	var all := 0
	var twice := 0
	for i in map.cells.size():
		if map.cells[i] == ActMap.AIR:
			continue
		var at := Vector2i(i % map.cols, i / map.cols)
		var block := im.get_region(Rect2i(at * 16, Vector2i(16, 16))).get_data()
		var flat := true
		for k in range(3, block.size(), 3):
			flat = flat and block[k] == block[0]
		if flat:
			continue
		all += 1
		var key := hash(block)
		for o: Vector2i in where.get(key, []):
			if maxi(absi(o.x - at.x), absi(o.y - at.y)) <= 30:
				twice += 1
				break
		where.get_or_add(key, []).append(at)
	return 100.0 * twice / maxi(all, 1)


func _big() -> void:
	var map := _land()
	for name: String in ["gilded_marble", "bone_gravel"]:
		var g: StgGround
		var took := INF
		for turn in 3:                                     # others work on this machine too: the best of three
			_forget()
			g = StgGround.make(map, name, 7, true)
			g.paint()
			took = minf(took, g.took_ms / maxf(1.0, slower()))
			if took < 4000.0:
				break
		check(g.took_ms > 0 and took < 4000.0, "%s: 120 x 34 tiles with the wall behind are painted in %d ms of a machine that is left alone" % [name, took])
		var share := _again(g.ground, map)
		check(share < 4.0, "%s: %.2f %% of the tiles are found again within 30 tiles" % [name, share])
		var again := StgGround.make(map, name, 7, true)
		again.paint()
		check(again.took_ms == 0 and again.ground.get_data() == g.ground.get_data() and again.wall.get_data() == g.wall.get_data(), "the second time it is taken from the file, the same picture")
		var other := StgGround.make(map, name, 8, true)
		other.paint()
		check(other.took_ms > 0 and other.ground.get_data() != g.ground.get_data(), "another seed is another wall")
	if ResourceLoader.exists("res://kit/sprite/spr_tiles.gd"):
		var tiles: GDScript = load("res://kit/sprite/spr_tiles.gd")
		var paint: GDScript = load("res://kit/sprite/spr_paint.gd")
		var from: Image = tiles.texture("castle").get_image()
		from.convert(Image.FORMAT_RGB8)
		var im := Image.create_empty(map.cols * 16, map.rows * 16, false, Image.FORMAT_RGB8)
		var solid := func(x: int, y: int) -> bool: return map.kind(x, y) == ActMap.SOLID
		for i in map.cells.size():
			if map.cells[i] == ActMap.SOLID:
				im.blit_rect(from, Rect2i(tiles.region(tiles.ground(paint.mask(solid, i % map.cols, i / map.cols)))), Vector2i(i % map.cols, i / map.cols) * 16)
		check(_again(im, map) > 50.0, "tiles from a set fail this: %.0f %%" % _again(im, map))
	map.free()


## Where the feet are the lip begins: not a px lower, not a px higher, on the flat and on every slope.
func _feet() -> void:
	DirAccess.make_dir_recursive_absolute(StgGround.folder)
	var f := FileAccess.open(StgGround.folder + "/plain.json", FileAccess.WRITE)
	f.store_string('{"stone": {"kind": "row", "courses": [[16]], "w": [16, 30]}, "edge": {"rows": [6, 5]}}')
	f.close()
	var map := ActMap.make(SMALL)
	map.position = Vector2(-48, 32)
	var g := StgGround.make(map, StgGround.folder + "/plain.json", 2)
	g.paint()
	var wrong: Array = []
	var seen := 0
	for y in range(1, map.rows):
		for x in map.cols * 16:
			var here := map.kind(x / 16, y)
			var over := map.kind(x / 16, y - 1)
			if over == ActMap.AIR and (here == ActMap.SOLID or here >= ActMap.RISE and here < ActMap.STAIR):
				var top := map.floor_at(x - 48, y * 16 + 32) - 32
				seen += 1
				if g.ground.get_pixel(x, top).r8 != 6 or g.ground.get_pixel(x, top - 1).r8 != StgInk.EMPTY:
					wrong.append(Vector2i(x, top))
	check(seen > 200 and wrong.is_empty(), "the lip begins where feet stand, at all %d px of ground: %s" % [seen, wrong.slice(0, 4)])
	map.free()


## Who stands before the wall must be seen: two heads above every ground the wall has hardly more than one tone, and never the light ones.
func _calm() -> void:
	var map := _land(60, 24)
	for name in StgGround.names():
		var g := StgGround.make(map, name, 7, true)
		g.paint()
		var steps := PackedInt32Array()
		steps.resize(256)
		var n := 0
		for c in map.cells.size():
			var x := c % map.cols
			var y := c / map.cols
			if y > 3 and map.kind(x, y) != ActMap.AIR and map.kind(x, y - 1) == ActMap.AIR and map.kind(x, y - 2) == ActMap.AIR and map.kind(x, y - 3) == ActMap.AIR:
				for i in 16 * 48:
					steps[g.wall.get_pixel(x * 16 + i % 16, y * 16 - 1 - i / 16).r8] += 1
					n += 1
		var calm := steps[2] + steps[3] + steps[4]
		check(calm > n * 0.93, "%s: %.1f %% of the wall behind a hero are steps 2 to 4" % [name, 100.0 * calm / n])
	map.free()


func _room() -> void:
	var room := StgRoom.make(PLACE.place())
	root.add_child(room)
	var map := ActMap.make(SMALL)
	map.position = Vector2(16, -8)
	map.weak_hp = 1
	root.add_child(map)
	var g := StgGround.make(map, "mossy_brick", 7, true)
	room.wear(g)
	check(g.own == 2 and g.harm == 3 and room.ramps.size() == 4 and room.colours.get_height() == 4, "its own colours and those of the spikes are two more ramps of the room")
	var names: Array = room.layers.map(func(l: Dictionary) -> String: return l.name)
	check("behind" in names and "ground" in names and "before" in names, "wall, ground and what stands before the feet are layers of the room")
	room.at_camera(Rect2(50, 0, 200, 120))
	var l: Dictionary = room.layers.filter(func(o: Dictionary) -> bool: return o.name == "ground")[0]
	check(l.shift == Vector2i(34, 8), "it lies where the map lies: %s" % l.shift)
	var wall := Rect2i(17 * 16, 5 * 16, 16, 16)
	check(g.ground.get_pixelv(wall.get_center()).r8 != StgInk.EMPTY, "a weak wall is painted")
	map.strike(Rect2i(Rect2(Vector2(wall.position) + map.position, wall.size)), 1)
	check(g.ground.get_region(wall).get_data() == _empty(), "and when it breaks it is gone from the picture (from the screen too: test_stg_lamps.gd looks at one)")
	map.free()
	room.free()


func _empty() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(16 * 16 * 3)
	out.fill(StgInk.EMPTY)
	return out


func _faults() -> void:
	var map := ActMap.make(["   ", "###"])
	var g := StgGround.make(map, "cheese")
	check(g.problems.size() == 1 and "mossy_brick" in g.problems[0], "a wrong name is told, with the names there are")
	map.free()
