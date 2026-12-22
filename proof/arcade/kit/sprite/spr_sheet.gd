class_name SprSheet
extends RefCounted
## A baked sheet: PNG + JSON {"clips": {clip: {phase: [[x, y, w, h, feet x, feet y], ...]}}, "times": {clip: {phase: [0..1, ...]}},
## "ways": {clip: [[when, tip x, tip y, hand x, hand y], ...]}}.
##   var art := SprSheet.open("res://art/hero")
##   art.show_on(sprite, "jab_l", "active", 0.5, looks_left)      a Sprite2D whose position is the feet
##   art.draw(canvas_item, "idle", "loop", 0.2, feet)             or straight from _draw

const NAMES: String = "res://kit/action/act_clips.gd"      # if that kit is there, it knows which clip stands in for one that was not baked

var texture: Texture2D
var clips: Dictionary = {}
var times: Dictionary = {}             # clip -> phase -> the place 0..1 of each frame, where they do not lie evenly: more of them where much moves
var ways: Dictionary = {}              # clip -> where the blade is from the wind-up (-1..0) to the end of the blow (0..1), 0 is the contact
var palette: PackedColorArray = []
var height_px: int = 0
var problems: Array[String] = []
var _atlas: Dictionary = {}

static var _open: Dictionary = {}
static var _names: GDScript = load(NAMES) if ResourceLoader.exists(NAMES) else null


## Path without an ending. The same sheet is read only once.
static func open(path: String) -> SprSheet:
	if _open.has(path):
		return _open[path]
	var sheet := SprSheet.new()
	var json: Variant = JSON.parse_string(FileAccess.get_file_as_string(path + ".json")) if FileAccess.file_exists(path + ".json") else null
	if not json is Dictionary or not json.has("clips"):
		sheet.problems.append("%s.json is missing or has no clips" % path)
		return sheet
	sheet.clips = json.clips
	sheet.times = json.get("times", {})
	sheet.ways = json.get("ways", {})
	sheet.height_px = json.get("height_px", 0)
	sheet.palette = SprPalette.colors(json.get("palette", []))
	var png := path + ".png"
	if ResourceLoader.exists(png):
		sheet.texture = load(png)
	elif FileAccess.file_exists(png):       # baked a moment ago, not imported yet
		sheet.texture = ImageTexture.create_from_image(Image.load_from_file(png))
	else:
		sheet.problems.append("%s is missing" % png)
		return sheet
	var size := Rect2i(Vector2i.ZERO, Vector2i(sheet.texture.get_size()))
	for clip: String in sheet.clips:
		for phase: String in sheet.clips[clip]:
			var frames: Array = sheet.clips[clip][phase]
			if frames.is_empty() or not frames.all(func(f: Array) -> bool: return f.size() == 6 and size.encloses(Rect2i(f[0], f[1], f[2], f[3]))):
				sheet.problems.append("%s: %s %s has a frame outside the picture, or none" % [path, clip, phase])
	_open[path] = sheet
	return sheet


func has(clip: String, phase: String = "") -> bool:
	return clips.has(clip) and (phase == "" or clips[clip].has(phase))


func count(clip: String, phase: String) -> int:
	return clips[clip][phase].size() if has(clip, phase) else 0


## The clip, or the one that stands in for it here: run for start, land for land_hard ... (ActClips).
func known(clip: String) -> String:
	return clip if _names == null or clips.has(clip) else _names.known(clip, has)


## The numbers of a frame: x, y, w, h, feet x, feet y. A phase that was not baked shows the clip's nearest one,
## a clip that was not baked and has no other shows the first clip of the sheet, so a fighter is never invisible.
func numbers(clip: String, phase: String, t: float) -> Array:
	if clips.is_empty():
		return [0, 0, 1, 1, 0, 0]
	clip = known(clip)
	var phases: Dictionary = clips.get(clip, clips.values()[0])
	var frames: Array = phases.get(phase, phases.values()[-1 if phase == "recovery" or phase == "stun" else 0])
	return frames[which(clip, phase, t, frames.size())]


## Which of `n` frames is shown at t: the nearest place, or the even share. For everything that is written down per frame.
func which(clip: String, phase: String, t: float, n: int) -> int:
	var when: Array = times.get(clip, {}).get(phase, [])
	if when.size() != n:
		return clampi(int(t * n + 0.0001), 0, n - 1)
	var i := 0
	while i < n - 1 and t >= (when[i] + when[i + 1]) * 0.5:
		i += 1
	return i


## Where in the phase, 0..1, the frame lies that is shown at t.
func place(clip: String, phase: String, t: float) -> float:
	var n := count(clip, phase)
	if n == 0:
		return t
	var when: Array = times.get(clip, {}).get(phase, [])
	var i := which(clip, phase, t, n)
	return when[i] if when.size() == n else SprBake.places(phase, n)[i]


## [tip, hand] of the blade, px from the feet, looking right, at a moment of "ways". Between two of them it turns round the hand.
func blade(clip: String, when: float) -> PackedVector2Array:
	var way: Array = ways.get(clip, [])
	if way.is_empty():
		return PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
	var i := 0
	while i < way.size() - 2 and when > way[i + 1][0]:
		i += 1
	var a: Array = way[i]
	var b: Array = way[mini(i + 1, way.size() - 1)]
	var k := clampf((when - a[0]) / maxf(b[0] - a[0], 0.0001), 0.0, 1.0)
	var steel_a := Vector2(a[1] - a[3], a[2] - a[4])
	var steel_b := Vector2(b[1] - b[3], b[2] - b[4])
	var hand := Vector2(a[3], a[4]).lerp(Vector2(b[3], b[4]), k)
	return PackedVector2Array([hand + Vector2.from_angle(lerp_angle(steel_a.angle(), steel_b.angle(), k)) * lerpf(steel_a.length(), steel_b.length(), k), hand])


func region(clip: String, phase: String, t: float) -> Rect2:
	var n := numbers(clip, phase, t)
	return Rect2(n[0], n[1], n[2], n[3])


## The feet inside the frame, px from its top left corner.
func pivot(clip: String, phase: String, t: float) -> Vector2:
	var n := numbers(clip, phase, t)
	return Vector2(n[4], n[5])


func frame(clip: String, phase: String, t: float) -> AtlasTexture:
	var r := region(clip, phase, t)
	if not _atlas.has(r):
		var a := AtlasTexture.new()
		a.atlas = texture
		a.region = r
		a.filter_clip = true
		_atlas[r] = a
	return _atlas[r]


## Shows a frame on a Sprite2D so that the sprite's position is between the feet. Frames look right; flip looks left.
func show_on(sprite: Sprite2D, clip: String, phase: String, t: float, flip: bool = false) -> void:
	var n := numbers(clip, phase, t)
	sprite.texture = texture
	sprite.region_enabled = true
	sprite.region_rect = Rect2(n[0], n[1], n[2], n[3])
	sprite.centered = false
	sprite.flip_h = flip
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.offset = Vector2(n[4] - n[2] if flip else -n[4], -n[5])


func draw(on: CanvasItem, clip: String, phase: String, t: float, feet: Vector2, flip: bool = false, tint: Color = Color.WHITE) -> void:
	var n := numbers(clip, phase, t)
	var at := feet.floor() + Vector2(n[4] - n[2] if flip else -n[4], -n[5])
	on.draw_texture_rect_region(texture, Rect2(at, Vector2(-n[2] if flip else n[2], n[3])), Rect2(n[0], n[1], n[2], n[3]), tint)


## A material that shows this sheet in the colours of another palette (a name, or 16 colours).
func costume(to: Variant) -> ShaderMaterial:
	return SprPalette.swap_material(palette, SprPalette.colors(to))
