class_name RunArt
extends RefCounted
## Draws the finished pictures: things.png (machines, fire, pieces) by name and frame, and the baked people.

const FOLDER: String = "res://games/rungun/art/"
const WHITE_HOT: Color = Color(5, 5, 5)      # a tint above 1 lights a picture up for a hit

static var _things: Texture2D
static var _frames: Dictionary = {}


static func ready() -> void:
	if _things == null:
		_things = load(FOLDER + "things.png")
		_frames = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "things.json"))


static func has(id: String) -> bool:
	ready()
	return _frames.has(id)


static func count(id: String) -> int:
	ready()
	return _frames[id].size()


static func size(id: String) -> Vector2:
	ready()
	return Vector2(_frames[id][0][2], _frames[id][0][3])


## `at` is where the pivot of the picture goes; angle in radians, turned round the pivot. Pictures look right.
static func draw(on: CanvasItem, id: String, frame: int, at: Vector2, flip: bool = false, angle: float = 0.0, tint: Color = Color.WHITE, scale: float = 1.0) -> void:
	ready()
	var all: Array = _frames[id]
	var f: Array = all[clampi(frame, 0, all.size() - 1)]
	var from := Rect2(f[0], f[1], f[2], f[3])
	at = at.round()
	if angle == 0.0 and scale == 1.0:
		var corner := at + Vector2(f[4] - f[2] if flip else -f[4], -f[5])
		on.draw_texture_rect_region(_things, Rect2(corner, Vector2(-f[2] if flip else f[2], f[3])), from, tint)
		return
	on.draw_set_transform(at, angle, Vector2(-scale if flip else scale, scale))
	on.draw_texture_rect_region(_things, Rect2(-f[4], -f[5], f[2], f[3]), from, tint)
	on.draw_set_transform(Vector2.ZERO)


## A picture that points along `way`, never upside down.
static func along(on: CanvasItem, id: String, frame: int, at: Vector2, way: Vector2, tint: Color = Color.WHITE) -> void:
	var left := way.x < -0.01
	draw(on, id, frame, at, left, way.angle() if not left else (way.angle() - PI if way.y >= 0.0 else way.angle() + PI), tint)


static func person(on: CanvasItem, sheet: String, clip: String, phase: String, t: float, feet: Vector2, left: bool, tint: Color = Color.WHITE) -> void:
	SprSheet.open(FOLDER + sheet).draw(on, clip, phase, t, feet, left, tint)
