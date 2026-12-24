class_name StrStage
extends Node2D
## A stage in layers that slide past each other, and a floor whose rows slide by their distance, so it lies flat in depth.
##   var s := StrStage.build("market");  s.look(camera_x, camera_y);  s.live(step, excitement)
## The layers are painted by stages/*.gd (tools/make_stages.gd keeps them as PNG); what moves is drawn between them.

const VIEW: Vector2i = Vector2i(480, 270)
const SPARE: int = 34              # rows above the picture, seen when the camera follows a jump
const RANGE: int = 158             # px the camera may go to each side
const FLOOR_TOP: int = 204         # px, where the floor begins in the picture
const FEET: int = 244              # px, the line the fighters stand on
const FAR_FACTOR: float = 0.70     # how fast the far edge of the floor moves; the line of the feet has 1.0
const PAINTERS: Dictionary = {"market": preload("res://games/street/stages/market.gd"), "quarry": preload("res://games/street/stages/quarry.gd"), "glass": preload("res://games/street/stages/glass.gd")}
const FOLDER: String = "res://games/street/stages/"

var id: String = ""
var cam := Vector2.ZERO
var step: int = 0
var heat: float = 0.0              # 0..1 how much the crowd cheers
var dark: float = 0.0              # 0..1 for a super
var calm: bool = false
var lit: float = 0.0               # 0..1 the lamp in the tower, only at the end of the story
var _layers: Array[Texture2D] = []


static func ids() -> Array[String]:
	var out: Array[String] = []
	out.assign(PAINTERS.keys())
	return out


static func title(which: String) -> String:
	return PAINTERS[which].TITLE


static func build(which: String) -> StrStage:
	var s := StrStage.new()
	s.id = which
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in PAINTERS[which].LAYERS.size():
		var path := file(which, i)
		s._layers.append(load(path) if ResourceLoader.exists(path) else ImageTexture.create_from_image(paint(which, i)))
	return s


static func file(which: String, layer: int) -> String:
	return "%s%s_%s.png" % [FOLDER, which, PAINTERS[which].LAYERS[layer][0]]


static func width(factor: float) -> int:
	return VIEW.x + ceili(2.0 * RANGE * factor)


static func paint(which: String, layer: int) -> Image:
	var entry: Array = PAINTERS[which].LAYERS[layer]
	var c := SprCanvas.new(width(entry[1] if entry[0] != "floor" else row_factor(VIEW.y)), VIEW.y + SPARE if entry[0] != "floor" else VIEW.y - FLOOR_TOP, 11 + layer)
	c.solid_sides = true
	PAINTERS[which].paint(entry[0], c)
	return c.image(SprPalette.colors(Array((PAINTERS[which].COLORS as String).split(" "))))


## How fast a row of the floor moves against the camera: nearer rows faster, in a straight line, as flat ground does.
static func row_factor(y: int) -> float:
	return FAR_FACTOR + (1.0 - FAR_FACTOR) * (y - FLOOR_TOP) / float(FEET - FLOOR_TOP)


func look(x: float, y: float) -> void:
	cam = Vector2(clampf(x, -RANGE, RANGE), clampf(y, 0.0, SPARE))
	queue_redraw()


func live(now: int, excitement: float) -> void:
	step = now
	heat = excitement


## Left upper corner of a layer in the picture.
func corner(factor: float) -> Vector2:
	return Vector2(-ceilf(RANGE * factor) - floorf(cam.x * factor), -SPARE + floorf(cam.y * clampf(factor, 0.15, 1.0)))


func _draw() -> void:
	var painter: GDScript = PAINTERS[id]
	for i in _layers.size():
		var entry: Array = painter.LAYERS[i]
		if entry[0] == "floor":
			_floor(_layers[i])
		else:
			draw_texture(_layers[i], corner(entry[1]))
		painter.live(self, entry[0], corner(entry[1]))
	if dark > 0.0:
		draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.02, 0.0, 0.07, dark))


func _floor(t: Texture2D) -> void:
	var half := t.get_width() / 2.0
	var down := floorf(cam.y)
	for y in t.get_height():
		var f := row_factor(FLOOR_TOP + y)
		var from := floorf(half - VIEW.x / 2.0 + cam.x * f)
		draw_texture_rect_region(t, Rect2(0, FLOOR_TOP + y + down, VIEW.x, 1), Rect2(from, y, VIEW.x, 1))


## A soft round light in rings, for lamps and fire.
func light(at: Vector2, r: float, color: Color, strength: float) -> void:
	for k in 4:
		draw_circle(at, floorf(r * (1.0 - k * 0.23)), Color(color, strength * 0.25))


const CROWD: String = "res://games/street/art/crowd_"
static var _crowd: Dictionary = {}


## The people of a stage stand in its air: every colour is pulled toward HAZE, so the fighters are never lost among them.
static func people(who: String, which: String) -> SprSheet:
	var key := which + " " + who
	if not _crowd.has(key):
		var plain := SprSheet.open(CROWD + who)
		if not plain.problems.is_empty():
			return plain
		var image := plain.texture.get_image()
		image.convert(Image.FORMAT_RGBA8)
		var air := Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
		air.fill(PAINTERS[which].HAZE)
		image.blend_rect_mask(air, image.duplicate(), Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO)
		var sheet := SprSheet.new()
		sheet.clips = plain.clips
		sheet.times = plain.times
		sheet.height_px = plain.height_px
		sheet.texture = ImageTexture.create_from_image(image)
		_crowd[key] = sheet
	return _crowd[key]


## A person of the crowd: bobs while nothing happens, jumps and waves when it gets hot.
func person(who: String, feet: Vector2, offset: int, flip: bool) -> void:
	var sheet := people(who, id)
	if not sheet.problems.is_empty():
		return
	var cheers := heat > 0.25 + 0.5 * absf(sin(offset * 1.7))
	var clip := "win" if cheers else "talk" if offset % 3 == 0 else "idle"
	var speed := 34.0 if cheers else 96.0
	var hop := -absf(sin((step + offset * 7) * 0.16)) * 5.0 * heat if cheers and not calm else 0.0
	draw_rect(Rect2(feet + Vector2(-11, -1), Vector2(22, 2)), Color(0.05, 0.02, 0.08, 0.35))
	sheet.draw(self, clip, "loop", fmod((step + offset * 13) / speed, 1.0), feet + Vector2(0, roundf(hop)), flip)
