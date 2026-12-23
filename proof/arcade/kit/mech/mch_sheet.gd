class_name MchSheet
extends RefCounted
## All pictures of a machine on one sheet: every part in every condition, turned to each side it can aim, each step of its legs or belts, broken,
## burnt. Painting them takes seconds, so a game bakes them once (tools/mech.gd): crab.json, beside it crab.webp and crab_sheet.json.
##   var s := MchSheet.of(MchMachine.read("res://game/crab.json"))          baked, or painted now if nobody baked it
##   s.look("gun", "1", 4)          part, condition 0..2, "hang", "stump" or "burnt", number of the picture ->
##                                {"from": Rect2, "middle": where its joint is in it, "box": the same Rect2 seen from its joint}

const AIMS: int = 9                    # pictures from the lowest to the highest aim
const PHASES: int = 8
const SHOWN: int = 5                   # the aim that whole() shows
const MOST: int = 4096                 # px, the widest picture that every phone can load
const HANGS: int = 9                   # pictures of a part that swings on its last bolt, from -60 to 60 degrees

var texture: Texture2D
var image: Image
var scale: float = 1.0
var pictures: Dictionary = {}          # "gun/1/4" -> [x, y, w, h, middle x, middle y]
var wounds: Array = []                 # of the main part, from its joint, in the px of the data: here smoke comes out

static var _known: Dictionary = {}


static func of(data: Dictionary) -> MchSheet:
	var key := JSON.stringify(data)
	if not _known.has(key):
		var base: String = data.get("file", "").trim_suffix(".json")
		var s := MchSheet.new()
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(base + "_sheet.json")) if FileAccess.file_exists(base + "_sheet.json") else null
		if j is Dictionary and j.made == mark(data):
			s.pictures = j.pictures
			s.wounds = j.wounds
			s.scale = j.scale
			s.texture = BngSheet.picture(base + ".webp")
		else:
			if base != "":
				push_warning("MchSheet: %s changed since it was baked, or never was; it is painted now and that takes long. next: godot --headless -s kit/mech/tools/mech.gd -- machine=%s.json" % [data.name, base])
			s.paint(data)
			s.texture = ImageTexture.create_from_image(s.image)
		_known[key] = s
	return _known[key]


## Changes when something of the machine changes that its pictures show. Its strength, smoke and seat may change without a new sheet.
static func mark(data: Dictionary) -> String:
	var seen := {"ramps": data.ramps, "tilt": data.get("wreck", {}).get("tilt", 5.0)}
	seen.parts = data.parts.map(func(p: Dictionary) -> Array: return [p.id, p.has("on"), p.has("hp"), p.get("joint"), p.get("aims"), p.get("breaks") == "hangs", p.get("leaves"), p.shape])
	if data.get("wreck", {}).has("dents"):
		seen.wreck = data.wreck.dents
	seen.states = data.get("states", []).map(func(s: Dictionary) -> Array: return [s.get("dents", 0), s.get("tilt", 0.0)])
	return JSON.stringify(seen).md5_text().left(12)


func look(id: String, condition: String, number: int = 0) -> Dictionary:
	var p: Array = pictures.get("%s/%s/%d" % [id, condition, number], [])
	if p.is_empty():
		return {}
	return {"from": Rect2(p[0], p[1], p[2], p[3]), "middle": Vector2(p[4], p[5]), "box": Rect2(-p[4], -p[5], p[2], p[3])}


static func main_part(data: Dictionary) -> Dictionary:
	for p: Dictionary in data.parts:
		if not p.has("on"):
			return p
	return {}


static func moves(p: Dictionary) -> bool:
	return p.shape.any(func(s: Array) -> bool: return s[0] in ["wheel", "track", "leg"])


## Large enough for a painted game: soft steps, and it is drawn smooth.
func smooth() -> bool:
	return scale >= 2.0


## Which picture shows this angle, and which angle it shows.
static func aim_number(p: Dictionary, degrees: float) -> int:
	return roundi(clampf(inverse_lerp(p.aims[0], p.aims[1], degrees), 0.0, 1.0) * (AIMS - 1)) if p.has("aims") else 0


static func aim_angle(p: Dictionary, number: int) -> float:
	return deg_to_rad(lerpf(p.aims[0], p.aims[1], number / (AIMS - 1.0))) if p.has("aims") else 0.0


## The angle at which a part hangs straight down from its joint.
static func down(p: Dictionary) -> float:
	var middle := Vector2.ZERO
	for s: Array in p.shape:
		middle += Vector2(s[2][0], s[2][1])
		if s[0] == "tube":
			middle += Vector2(s[2][-3], s[2][-2]) * 2.0
	return PI * 0.5 - middle.angle()


## What stays at the joint, in the second ramp, or the only one.
static func _stump(data: Dictionary) -> Dictionary:
	var ramp: int = mini(1, data.ramps.size() - 1)
	return {"shape": [["ball", ramp, [0, 0, 6]], ["ball", ramp, [0, -1, 3.5]]]}


## What is to be painted: [key, part, words for MchPaint, wounds, burnt, stump].
static func _jobs(data: Dictionary) -> Array:
	var jobs := []
	var main := main_part(data)
	for p: Dictionary in data.parts:
		var hurt: Array = data.get("states", []) if p == main else ([{}, {}] if p.has("hp") and not moves(p) else [])          # what moves is whole or broken
		for c in hurt.size() + 1:
			var tilt := deg_to_rad(hurt[c - 1].get("tilt", 0.0)) if c > 0 else 0.0
			var words := {"angle": tilt, "bent": 0.45 if c == 2 and p != main and p.has("aims") else 0.0}
			var many: int = 0 if c == 0 else (hurt[c - 1].get("dents", 0) if p == main else c)
			for i in (AIMS if p.has("aims") else (PHASES if moves(p) else 1)):
				jobs.append(["%s/%d/%d" % [p.id, c, i], p, words.merged({"angle": aim_angle(p, i)} if p.has("aims") else ({"phase": float(i) / PHASES} if moves(p) else {}), true), many, false])
		var worst: int = (data.get("wreck", {}).get("dents", hurt[-1].get("dents", 0) + 2) if p == main and not hurt.is_empty() else 2) if not moves(p) else 0
		jobs.append(["%s/burnt/0" % p.id, p, {"angle": deg_to_rad(data.get("wreck", {}).get("tilt", 5.0)) if p == main else aim_angle(p, 6), "out": true, "bent": 0.45 if p.has("aims") else 0.0}, worst, true])
		if p.get("breaks") == "hangs":
			for i in HANGS:
				jobs.append(["%s/hang/%d" % [p.id, i], p, {"angle": down(p) + deg_to_rad(-60.0 + 120.0 * i / (HANGS - 1)), "bent": 0.3, "out": true}, 2, false])
		if p.get("leaves") == "stump":
			jobs.append(["%s/stump/0" % p.id, _stump(data), {}, 2, false])
	return jobs


func paint(data: Dictionary, scale_: float = 1.0) -> void:
	scale = scale_
	var jobs := _jobs(data)
	var ramps := MchPaint.ramps(data)
	var main := main_part(data)
	var belts := _belts(data)
	var grain := maxi(int(scale_), 1)
	var parts: Array = data.parts.map(func(p: Dictionary) -> Dictionary: return p) + [_stump(data)]
	var plain: Array[Dictionary] = []
	plain.resize(parts.size())
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void:
		plain[i] = MchPaint.part(parts[i], ramps, {"scale": scale_, "angle": aim_angle(parts[i], AIMS / 2)}), parts.size(), -1, true))
	var i_main: int = parts.find(main)
	var all := Image.create_empty(plain[i_main].image.get_width(), plain[i_main].image.get_height(), false, Image.FORMAT_RGBA8)
	for i in data.parts.size():
		var at := place(data, parts[i], func(p: Dictionary) -> float: return aim_angle(p, AIMS / 2)).origin
		all.blend_rect(plain[i].image, Rect2i(Vector2i.ZERO, plain[i].image.get_size()), Vector2i((plain[i_main].middle - plain[i].middle + (at - joint(main)) * scale_).round()))
	var places: Array = []
	for i in parts.size():
		places.append(MchWound.places(plain[i].image, plain[i].middle, (parts[i].get("id", "") as String).hash() % 1000, 14, all if i == i_main else null, grain))
	var done: Array[Dictionary] = []
	done.resize(jobs.size())
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void:
		var j: Array = jobs[i]
		var one := MchPaint.part(j[1], ramps, (j[2] as Dictionary).merged({"scale": scale_, "room": 10.0 if j[3] > 0 else 0.0}))
		if j[3] > 0:
			MchWound.tear(one.image, one.middle, places[parts.find(j[1])].slice(0, j[3]), ramps, j[2].get("angle", 0.0) - aim_angle(j[1], AIMS / 2), j[3] > 3, grain)
		if j[4]:
			MchWound.burn(one.image, (j[0] as String).hash() % 1000, grain)
			if j[1] == main and not belts:
				MchWound.crush(one.image)
		if smooth():
			MchPaint.melt(one.image)
		done[i] = one, jobs.size(), -1, true))
	_pack(jobs, done)
	wounds = places[data.parts.find(main)].map(func(w: Vector3) -> Array: return [w.x / scale, w.y / scale])


## Cut to what is painted, the highest first, in rows, on a sheet about as wide as high.
func _pack(jobs: Array, done: Array[Dictionary]) -> void:
	var cut: Array[Rect2i] = []
	var area := 0.0
	var wide := 0
	for one in done:
		cut.append((one.image as Image).get_used_rect())
		area += (cut[-1].size.x + 1) * (cut[-1].size.y + 1)
		wide = maxi(wide, cut[-1].size.x + 1)
	wide = maxi(wide, ceili(sqrt(area * 1.08) / 16.0) * 16)
	var order := range(jobs.size())
	order.sort_custom(func(a: int, b: int) -> bool: return cut[a].size.y > cut[b].size.y or cut[a].size.y == cut[b].size.y and a < b)
	var at := Vector2i.ZERO
	var row := 0
	for i: int in order:
		if at.x + cut[i].size.x > wide:
			at = Vector2i(0, at.y + row)
			row = 0
		row = maxi(row, cut[i].size.y + 1)             # a clear line between two, or a smooth picture shows its neighbour
		var middle: Vector2 = done[i].middle - Vector2(cut[i].position)
		pictures[jobs[i][0]] = [at.x, at.y, cut[i].size.x, cut[i].size.y, middle.x, middle.y]
		at.x += cut[i].size.x + 1
	image = Image.create_empty(wide, at.y + row, false, Image.FORMAT_RGBA8)
	for i in jobs.size():
		var p: Array = pictures[jobs[i][0]]
		image.blit_rect(done[i].image, cut[i], Vector2i(p[0], p[1]))


## Beside the data: crab.webp and crab_sheet.json.
func save(data: Dictionary) -> String:
	var base: String = data.file.trim_suffix(".json")
	image.save_webp(base + ".webp", smooth(), 0.9)
	FileAccess.open(base + "_sheet.json", FileAccess.WRITE).store_string(JSON.stringify({"made": mark(data), "scale": scale, "wounds": wounds, "pictures": pictures}, "", true) + "\n")
	return base + ".webp"


## Where a part sits, in px of the data from the feet, with everything it sits on turned: `turned`: func(part) -> radians. One for the game and the
## tool. What touches the ground, wheels and legs on the hull, does not tilt with it. `lift` moves all but them.
static func place(data: Dictionary, p: Dictionary, turned: Callable, lift: Vector2 = Vector2.ZERO) -> Transform2D:
	if not p.has("on"):
		return Transform2D(turned.call(p), joint(p) + lift)
	var on: Dictionary = data.parts.filter(func(other: Dictionary) -> bool: return other.id == p.on)[0]
	if moves(p) and not on.has("on"):
		return Transform2D(0.0, joint(p))
	var under := place(data, on, turned, lift)
	var by: float = turned.call(on) if on.has("on") else 0.0
	return Transform2D(under.get_rotation(), under * joint(p).rotated(by))


## The whole machine as it stands: conditions "0", "1", "2", or "burnt". For pictures and tests. `without`: parts that are gone.
## All of one machine are of one size, large enough for each, and its feet are at feet().
func whole(data: Dictionary, condition: int, without: Array = []) -> Image:
	var paper := _paper(data)
	var out := Image.create_empty(int(paper.size.x), int(paper.size.y), false, Image.FORMAT_RGBA8)
	for one: Array in _stands(data, condition, without):
		out.blend_rect(_image(), Rect2i(one[0].from), Vector2i((one[1] - one[0].middle - paper.position).round()))
	return out


func feet(data: Dictionary) -> Vector2:
	return -_paper(data).position


## What is seen of it, back to front: [look, where its joint is].
func _stands(data: Dictionary, condition: int, without: Array = []) -> Array:
	var states: Array = data.get("states", [])
	var burnt := condition > states.size()
	var tilt: float = data.get("wreck", {}).get("tilt", 5.0) if burnt else (states[condition - 1].get("tilt", 0.0) if condition > 0 else 0.0)
	var turned := func(p: Dictionary) -> float: return aim_angle(p, SHOWN) if p.has("on") else deg_to_rad(tilt)
	var out := []
	for p: Dictionary in data.parts:
		var main: bool = not p.has("on")
		var there: bool = not p.id in without and (not burnt or main or stays(data, p))
		var how := "" if burnt else "stump"
		if there:
			how = "burnt" if burnt else str(condition if main else (mini(condition, 2) if p.has("hp") and not moves(p) else 0))
		var l := look(p.id, how, SHOWN if p.has("aims") and there and not burnt else 0)
		if not l.is_empty():
			out.append([l, place(data, p, turned, Vector2(0, sinks(data) / scale) if burnt else Vector2.ZERO).origin * scale])
	return out


## The rectangle around the feet that holds the machine in every state.
func _paper(data: Dictionary) -> Rect2:
	var all := Rect2(-1, -1, 2, 2)
	for condition: int in data.get("states", []).size() + 2:
		for one: Array in _stands(data, condition):
			all = all.merge(Rect2(one[1] + one[0].box.position, one[0].box.size))
	return Rect2(all.position.floor(), all.size.ceil()).grow(6 * scale)


## How many px the burnt machine lies lower than it stood: without its legs it falls on its belly. On belts it stays.
func sinks(data: Dictionary) -> float:
	var main := main_part(data)
	if _belts(data):
		return 0.0
	return -(look(main.id, "burnt").box as Rect2).end.y - joint(main).y * scale


## What the wreck keeps when all else flies off: its belts, and the parts named in "keeps".
static func stays(data: Dictionary, p: Dictionary) -> bool:
	return p.shape[0][0] == "track" or p.id in data.get("wreck", {}).get("keeps", [])


static func _belts(data: Dictionary) -> bool:
	return data.parts.any(func(p: Dictionary) -> bool: return p.shape[0][0] == "track")


static func joint(p: Dictionary) -> Vector2:
	return Vector2(p.joint[0], p.joint[1]) if p.has("joint") else Vector2.ZERO


func _image() -> Image:
	if image == null:
		image = texture.get_image()
		image.convert(Image.FORMAT_RGBA8)
	return image
