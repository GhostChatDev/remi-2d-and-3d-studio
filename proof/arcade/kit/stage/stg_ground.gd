class_name StgGround
extends StgEdges
## The ground of an ActMap as one picture that never repeats: stones, edges, cracks and plants are laid over the whole land by place and by dice,
## not tile by tile. It is told in steps of ramps like everything in a StgRoom, so the light of the room and its lamps run over it.
##   room.wear(StgGround.make(map, "mossy_brick", 7))        7 is the seed: another number, another wall. `true` after it: also the wall behind
##   StgGround.names()                                       the grounds there are: kit/stage/grounds/<name>.json. A ground of your own: a path
## It paints what stands in the map: hills, stairs, planks (-), ladders, spikes, weak walls. The first time takes a second or two, then the picture
## is kept in StgGround.folder. To ship it with the game, set the folder to res://art/grounds while you build.
## Words of a ground (all but "stone" and "edge" may be left out):
##   "accent": ["#..", ...]   colours of its own for moss, gold, snow; as light as the steps of the first ramp. They are mixed a little with those of the room
##   "light": 4.4, "fade": 11     tone of the stones at the edge, and px deep into the ground for one tone less; "hint": how much is seen in the dark
##   "stone": {"kind": "row", "courses": [[9, 7], [16]], "w": [14, 26]}     walls, boards, plates: heights that fill a tile, and lengths
##            {"kind": "cell", "size": [30, 24]}                            rocks, gravel, ice; "round": 1 pebbles
##            {"kind": "loose", "size": [30, 20]}                           earth with single stones and layers
##            "loose": part of them that lie deeper, "face": what is on them: "", "grain", "rivets", "veins", "chips", "shine"
##   "edge": {"rows": [6, 5, 4], "drip": 5, "wave": 6, "slab": [18, 30]}    the lip feet stand on: tones from above, tongues that hang down, joints;
##            "worn": 0.4 how many of its slabs have sunk, lost a piece or their gold
##   "inside": [motif, ...], "top": [motif, ...], "under": [motif, ...]     strokes (StgStrokes) in the deep, on the ground and under ceilings:
##            {"every": 160, "size": [40, 30], "strokes": [...]}            about so many px apart; 0, 0 is the middle, the foot or the hook
##   "plank": [6, 4, 3, 1], "wall": {...}                                   what one can stand on from below; the wall behind, see _paint_wall
## A tone of a stroke may be "own 5": step 5 of the accent.

const KEEP: int = 40
const PLACE: String = "res://kit/stage/grounds/"
const HARM: Array[String] = ["#0a0610", "#2e0e1a", "#64182a", "#a02a30", "#cc4a3c", "#a8968e", "#cdbfb2", "#eee4d4", "#fffaf0", "#ffffff"]     # blood and iron
const VERSION: int = 2                 # of the way it paints: a new one paints again

static var folder: String = "user://grounds"

var own: int = 1                       # number of the ramp with the accent; room.wear() sets it
var walled: bool = false
var ground: Image
var before: Image                      # blades and pebbles before his feet
var wall: Image                        # behind it, if wanted
var took_ms: int = 0                   # to paint it, 0: it was kept
var texture: ImageTexture              # what a room shows of it


static func make(map_: ActMap, name: String, seed_number: int = 1, with_wall: bool = false) -> StgGround:
	var g := StgGround.new()
	g.map = map_
	g.seed_ = seed_number
	g.walled = with_wall
	var path := name if "/" in name else PLACE + name + ".json"
	var json: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not json is Dictionary or not json.has("stone") or not json.has("edge"):
		g.problems.append("there is no ground '%s', only %s" % [name, ", ".join(names())])
		json = {"stone": {"kind": "row", "courses": [[16]], "w": [16, 32]}, "edge": {"rows": [6, 5]}}
	g.about = {"accent": [], "light": 4.4, "fade": 11.0, "hint": 0.5, "inside": [], "top": [], "under": [], "plank": [6, 4, 3, 1], "wall": {}}.merged(json, true)
	return g


static func names() -> Array[String]:
	var out: Array[String] = []
	for f in ResourceLoader.list_directory(PLACE) if DirAccess.dir_exists_absolute(PLACE) else PackedStringArray():
		if f.ends_with(".json"):
			out.append(f.get_basename())
	return out


## Paints it, or takes the picture that was kept.
func paint() -> void:
	var key := "%s/%x" % [folder, hash([VERSION, map.cells, map.cols, map.tile, about, seed_, own, harm, walled])]
	var kept := load(key + ".res") as Image if ResourceLoader.exists(key + ".res") else null
	if kept != null:
		_cut_up(kept.duplicate())
		return
	var start := Time.get_ticks_msec()
	_w = map.cols * map.tile
	_h = map.rows * map.tile
	_dice.seed = seed_ * 7919 + 13
	_noise.seed = seed_
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	_noise.frequency = 1.0
	_begin()
	_fill()
	_measure()
	match about.stone.kind:
		"row": _rows()
		"cell": _cells()
		"loose": _loose()
		_: problems.append("a stone is a row, a cell or loose, not '%s'" % about.stone.kind)
	_inside()
	_outside()
	_things()
	var all := _ink.image().get_data()
	all.append_array(_blades())
	if walled:
		_paint_wall()
		all.append_array(_ink.image().get_data())
	var made := Image.create_from_data(_w, all.size() / _w / 3, false, Image.FORMAT_RGB8, all)
	_cut_up(made)
	_ink = null
	took_ms = Time.get_ticks_msec() - start
	keep(made, key + ".res")


## A shipped game can not write into res://, but reads what was kept there before.
static func keep(what: Resource, file: String) -> void:
	if folder.begins_with("user://") or OS.has_feature("editor"):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
		ResourceSaver.save(what, file, ResourceSaver.FLAG_COMPRESS)
		_tidy()


## While a map is being built every change is a new picture: only the last ones are kept, in user:// only.
static func _tidy() -> void:
	var all := Array(DirAccess.get_files_at(folder)).filter(func(f: String) -> bool: return f.ends_with(".res"))
	if folder.begins_with("user://") and all.size() > KEEP:
		all.sort_custom(func(a: String, b: String) -> bool: return FileAccess.get_modified_time(folder + "/" + a) < FileAccess.get_modified_time(folder + "/" + b))
		for f: String in all.slice(0, all.size() - KEEP):
			DirAccess.remove_absolute(folder + "/" + f)


## One file holds them one below the other.
func _cut_up(all: Image) -> void:
	var size := Vector2i(map.cols, map.rows) * map.tile
	ground = all.get_region(Rect2i(Vector2i.ZERO, size))
	before = all.get_region(Rect2i(Vector2i(0, size.y), size))
	wall = all.get_region(Rect2i(Vector2i(0, size.y * 2), size)) if walled else null


## Into a room, right behind the heroes, with its own colours: StgRoom.wear() calls this.
func put_into(room: StgRoom) -> void:
	own = 0
	if not about.accent.is_empty():
		var row := PackedColorArray()
		for i in about.accent.size():
			row.append(Color(about.accent[i]).lerp(room.colour(i), 0.3))
		own = one_more_ramp(room, row)
	harm = one_more_ramp(room, blood()) if ActMap.SPIKES in map.cells or ActMap.SPIKES_DOWN in map.cells else own + 1
	paint()
	var size := Vector2i(map.cols, map.rows) * map.tile
	if size.x < room.view.size.x or size.y < room.view.size.y or size.x > 8192 or size.y > 5400:
		problems.append("a map can be painted from the size of the picture up to 8192 x 5400 px, not %s" % size)
	for p in problems:
		push_warning("StgGround: " + p)
	if walled:
		_hang_up(room, "behind", wall, room.back)
	texture = _hang_up(room, "ground", ground, room.back)
	_hang_up(room, "before", before, room.front)
	map.painter = func(_canvas: Node2D, _map: ActMap, _cell: Vector2i, _kind: int, _at: Vector2) -> bool: return true
	for m in map.movers:
		m.colour = room.colour(5)
	map.broke.connect(_broken)


static func blood() -> PackedColorArray:
	return PackedColorArray(HARM.map(func(c: String) -> Color: return Color(c)))


## A room learns more colours: the number of the new ramp.
static func one_more_ramp(room: StgRoom, row: PackedColorArray) -> int:
	room.ramps.append(row)
	var im := Image.create_empty(16, room.ramps.size(), false, Image.FORMAT_RGB8)
	for i in 16 * room.ramps.size():
		im.set_pixel(i % 16, i / 16, room.colour(i % 16, i / 16))
	room.colours.set_image(im)
	return room.ramps.size() - 1


func _hang_up(room: StgRoom, name: String, im: Image, into: Node2D) -> ImageTexture:
	var l := {"name": name, "depth": 1.0, "top": 5 if name == "behind" else 7, "low": -1, "pool": [], "drift": 0.0, "takes": {"glow": true, "ray": false}, "still": true, "shift": Vector2i.ZERO, "off": Vector2i(map.position), "texture": ImageTexture.create_from_image(im)}
	l.ground = self                    # the room keeps it, or nobody would hear a wall break
	l.node = room._picture(l)
	l.node.name = name
	into.add_child(l.node)
	room.layers.append(l)
	room.light.changed = true
	return l.texture


## A weak wall is gone, and its picture with it.
func _broken(cell: Vector2i) -> void:
	var t := map.tile
	ground.fill_rect(Rect2i(cell * t, Vector2i(t, t)), Color.WHITE)
	texture.update(ground)


## What stands before his feet: a few blades and pebbles, dark, so that a foot is in the ground and not on a line.
func _blades() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(_w * _h * 3)
	out.fill(StgInk.EMPTY)
	var b: Array = about.get("before", [])
	if b.is_empty():
		return out
	for c in _tops:
		if _noise.get_noise_2d(c.x / 9.0 + 70.0, c.y) < 0.12 or _dice.randf() > float(b[1]) or map.kind(c.x / map.tile, (c.y - 1) / map.tile) == ActMap.SPIKES:
			continue
		var tall := _dice.randi_range(1, int(b[2]))
		var lean := _dice.randf_range(-0.6, 0.6)
		for i in tall:
			var x := c.x + int(lean * i)
			if x >= 0 and x < _w and c.y - i >= 0:
				var at := ((c.y - i) * _w + x) * 3
				out[at] = _shift(_brush._tone(b[0]).x, int(i == tall - 1))
				out[at + 1] = out[at]
	return out


func _begin() -> void:
	_ink = StgInk.new(_w, _h)
	var names_: Array = []
	names_.resize(own + 1)
	names_.fill("-")
	names_[0] = "room"
	names_[own] = "own"
	_brush = StgStrokes.new(_ink, names_)
