class_name BngSheet
extends RefCounted
## A baked kind of blast: one picture with its throws below each other and the steps of each side by side, and sheets.json beside it, which says how to read it.
##   var s := BngSheet.find("fuel", "pixel", 64)        the sheet whose size is nearest
##   BngSheet.also("res://art/bang")                    sheets of the game, made with tools/bake.gd, go before those of the kit

const HOME: String = "res://kit/bang/sheets"
const WIDEST: int = 4096               # px, wider pictures are not shown by many phones
const PAINTED: int = 48                # px, the size of painted sheets: they are drawn at any size

var kind: String
var look: String                       # pixel, painted
var size: int                          # px from the middle of a picture to its edge
var side: int
var middle: Vector2                    # where it goes off, in a picture
var steps: PackedInt32Array            # how long each picture stays
var throws: int
var loop: bool
var texture: Texture2D

static var _folders: Array[String] = [HOME]
static var _open: Dictionary = {}      # folder -> [BngSheet]


static func also(folder: String) -> void:
	if not folder in _folders:
		_folders.push_front(folder)


## The nearest in size, from the first folder that has the kind in this look. Null: nobody baked it.
static func find(kind_: String, look_: String, size_: int) -> BngSheet:
	for folder in _folders:
		var best: BngSheet = null
		for s: BngSheet in _of(folder):
			if s.kind == kind_ and s.look == look_ and (best == null or absf(log(float(s.size) / size_)) < absf(log(float(best.size) / size_))):
				best = s
		if best != null:
			if best.texture == null:
				best.texture = picture(folder.path_join(best._file()))
			return best
	return null


## Which picture is shown after so many steps, and how far it is on its way to the next. -1: it is over.
func frame_at(step: int) -> Vector2:
	var all := 0
	for n in steps:
		all += n
	step = step % all if loop else step
	for i in steps.size():
		if step < steps[i]:
			return Vector2(i, float(step) / steps[i])
		step -= steps[i]
	return Vector2(-1, 0)


func length() -> int:
	return Array(steps).reduce(func(a: int, b: int) -> int: return a + b, 0)


func region(frame: int, number: int) -> Rect2:
	var row := beside()
	return Rect2(frame % row * side, (number * rows() + frame / row) * side, side, side)


## So many pictures beside each other. A large kind needs more than one row for a throw.
func beside() -> int:
	return mini(steps.size(), WIDEST / side)


func rows() -> int:
	return ceili(float(steps.size()) / beside())


func _file() -> String:
	return "%s_%s.webp" % [kind, "px%d" % size if look == "pixel" else look]


static func _of(folder: String) -> Array:
	if not _open.has(folder):
		var list := []
		var json: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("sheets.json"))) if FileAccess.file_exists(folder.path_join("sheets.json")) else null
		if not json is Dictionary:
			push_error("BngSheet: %s/sheets.json is missing. next: godot --headless -s kit/bang/tools/bake.gd -- out=%s" % [folder, folder])
			json = {}
		for id: String in json:
			var j: Dictionary = json[id]
			var s := BngSheet.new()
			s.kind = j.kind
			s.look = j.look
			s.size = j.size
			s.side = s.size * 2
			s.middle = Vector2(j.middle[0], j.middle[1])
			s.steps = PackedInt32Array(j.steps)
			s.throws = j.throws
			s.loop = j.loop
			list.append(s)
		_open[folder] = list
	return _open[folder]


## A picture, also one that was baked a moment ago and is not imported yet.
static func picture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	return ImageTexture.create_from_image(Image.load_from_file(path))


## Paints a sheet and writes it down. Every picture is a job of its own, so all cores help.
static func bake(folder: String, kind_: String, size_: int, look_: String, many: int, ramps: Array) -> String:
	var of: Dictionary = BngKinds.ALL[kind_]
	var s := BngSheet.new()
	s.kind = kind_
	s.size = size_
	s.look = look_
	var wide: int = of.steps.size()
	var clouds: Array[BngCloud] = []
	for number in many:
		clouds.append(BngCloud.throw(of, size_, number))
	var made: Array[Image] = []
	made.resize(wide * many)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void:
		var c := clouds[i / wide].own()
		made[i] = BngInk.picture(c, i % wide, ramps) if look_ == "pixel" else BngInk.data(c, i % wide), made.size(), -1, true))
	s.side = size_ * 2
	s.steps = PackedInt32Array(of.steps)
	var end := Rect2(s.region(0, 0))
	for i in made.size():
		end = end.merge(s.region(i % wide, i / wide))
	var sheet := Image.create_empty(int(end.size.x), int(end.size.y), false, Image.FORMAT_RGBA8)
	for i in made.size():
		sheet.blit_rect(made[i], Rect2i(0, 0, s.side, s.side), Vector2i(s.region(i % wide, i / wide).position))
	var file := folder.path_join(s._file())
	if look_ == "pixel":
		sheet.save_webp(file)
	else:
		sheet.save_webp(file, true, 0.5)
	var list := folder.path_join("sheets.json")
	var json: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(list)) if FileAccess.file_exists(list) else {}
	json[file.get_file().get_basename()] = {"kind": kind_, "look": look_, "size": size_, "middle": [clouds[0].middle.x, clouds[0].middle.y], "steps": of.steps, "throws": many, "loop": of.get("loop", false)}
	FileAccess.open(list, FileAccess.WRITE).store_string(JSON.stringify(json, "\t") + "\n")
	_open.erase(folder)
	return file
