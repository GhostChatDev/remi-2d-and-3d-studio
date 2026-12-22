class_name BlaPlace
extends Node2D
## The far view of a stage: four painted layers that slide past each other, also a little up and down in tall stages.
##   var back := BlaPlace.build("foundry"); world.add_child(back); each step: back.follow(camera.corner, map height)
## Painted by BlaPainter, kept as art/place_<name>.png (tools/paint.gd makes them).

const VIEW: Vector2i = Vector2i(320, 180)
const EDGE: int = 8                 # px painted outside the picture
const WIDE: int = 640               # px until a layer comes again
const HIGH: int = 228               # px of a layer: more than the picture, for looking up and down
const FACTORS: Array[float] = [0.0, 0.16, 0.36, 0.62]
const NAMES: Array[String] = ["foundry", "spires", "garden", "dusk"]

static var _pictures: Dictionary = {}

var place: String = ""
var texture: Texture2D
var steps: int = 0
var layers: int = FACTORS.size()     # fewer for a calm picture behind letters
var _at: Vector2 = Vector2.ZERO
var _camera: ActCamera = null
var _high: float = 0.0
var _down: float = 0.0              # 0 top of the stage .. 1 bottom


static func file(which: String) -> String:
	return "res://games/blade/art/place_%s.png" % which


static func build(which: String) -> BlaPlace:
	var p := BlaPlace.new()
	p.place = which
	p.z_index = -100
	p.texture = picture(which)
	return p


static func picture(which: String) -> Texture2D:
	if not _pictures.has(which):
		_pictures[which] = load(file(which)) if ResourceLoader.exists(file(which)) else ImageTexture.create_from_image(BlaPainter.place(which))
	return _pictures[which]


## Goes with a camera by itself, after it has moved: no step late, no gap at the edge.
func ride(camera: ActCamera, high: float) -> void:
	process_physics_priority = 101
	_camera = camera
	_high = high


func _physics_process(_delta: float) -> void:
	if _camera != null:
		follow(Vector2(_camera.corner), _high)


func follow(corner: Vector2, high: float) -> void:
	position = corner.floor()
	_at = corner
	_down = clampf(corner.y / maxf(high - VIEW.y, 1.0), 0.0, 1.0)
	steps += 1
	queue_redraw()


## How far a layer is moved to the left, whole px.
func shift(i: int) -> int:
	var drift := steps * 0.12 if place in ["spires", "dusk"] and i == 1 and not ActJuice.calm else 0.0     # clouds go by themselves
	return posmod(floori(_at.x * FACTORS[i] + drift), WIDE)


func _draw() -> void:
	draw_rect(Rect2(-EDGE, -EDGE, VIEW.x + EDGE * 2, VIEW.y + EDGE * 2), Color("#120a16"))
	var wide := VIEW.x + EDGE * 2            # a little more than the picture: the camera may shake
	for i in layers:
		var from := posmod((shift(i) if i > 0 else 0) - EDGE, WIDE)
		var top := roundf((HIGH - VIEW.y) * _down * (0.35 + 0.65 * i / 3.0)) if i > 0 else 0.0
		var first := mini(wide, WIDE - from)
		var high := minf(VIEW.y + EDGE, HIGH - top)
		draw_texture_rect_region(texture, Rect2(-EDGE, 0, first, high), Rect2(from, i * HIGH + top, first, high))
		if first < wide:
			draw_texture_rect_region(texture, Rect2(first - EDGE, 0, wide - first, high), Rect2(0, i * HIGH + top, wide - first, high))
