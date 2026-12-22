class_name ActCamera
extends Camera2D
## A camera that only stands on whole pixels. It holds the hero hard and lets a small look-ahead drift by 1 px a step,
## so the hero never trembles on the picture. Rooms: it stays inside the room of the hero and slides over to the next one.
## `position` is the top left corner of the picture.

signal room_changed(index: int)

const SIZE: Vector2i = Vector2i(320, 180)
const LOOK: int = 28               # px it looks ahead
const LOOK_WAIT: int = 12          # steps the hero must face that way first
const ROOM_STEPS: int = 32         # steps to slide into the next room
const TALL: int = 34               # px the hero may rise before the picture follows
const RISE_SPEED: int = 4          # px a step it moves to the height of a new floor

var size: Vector2i = SIZE
var target: ActBody = null
var rooms: Array[Rect2i] = []      # empty: `limits` alone
var room: int = -1
var limits: Rect2i = Rect2i()      # no size: the area of all maps
var freeze_rooms: bool = true      # everyone waits while the picture slides
var lock: Rect2i = Rect2i()        # with a size: stays inside this, for a boss room
var corner: Vector2i = Vector2i.ZERO   # where it stands without the shake
var _look: int = 0
var _faced: int = 0
var _last_face: int = 1
var _y: int = 0
var _slide: int = 0
var _from: Vector2i


func _init() -> void:
	anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	process_physics_priority = 100


func _enter_tree() -> void:
	ActWorld.camera = self
	_look_through.call_deferred()


## Inside a physics step the engine forgets a new camera when the old one went in the same step: nobody looks through it
## and the picture stays at the corner of the world. So it says so itself, once the step is over.
func _look_through() -> void:
	if is_inside_tree() and enabled and ActWorld.camera == self:
		make_current()
		_show()


func _exit_tree() -> void:
	if ActWorld.camera == self:
		ActWorld.camera = null


func view() -> Rect2i:
	return Rect2i(corner, SIZE)


## Follows this hero from now on, at once.
func follow(body: ActBody) -> void:
	target = body
	_look = 0
	_y = int(body.position.y)
	_slide = 0
	room = _room_of(body)
	corner = _wanted()
	_show()


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(target):
		_show()
		return
	var into := _room_of(target)
	if into != room and into >= 0:
		room = into
		_from = corner
		_slide = ROOM_STEPS
		_y = int(target.position.y)
		if freeze_rooms:
			ActStep.freeze(ROOM_STEPS - 2)
		room_changed.emit(room)
	if ActStep.running():
		_follow_step()
	var goal := _wanted()
	if _slide > 0:
		_slide -= 1
		var k := 1.0 - float(_slide) / ROOM_STEPS
		goal = _from + Vector2i((Vector2(goal - _from) * (k * k * (3.0 - 2.0 * k))).round())
	corner = goal
	_show()


func _follow_step() -> void:
	_faced = _faced + 1 if target.facing == _last_face else 0
	_last_face = target.facing
	if _faced >= LOOK_WAIT:
		_look = move_toward(_look, target.facing * LOOK, 1)
	var y := int(target.position.y)
	if target.on_floor:
		_y = int(move_toward(_y, y, RISE_SPEED))
	else:
		_y = clampi(_y, y - 8, y + TALL)


func _wanted() -> Vector2i:
	var at := Vector2i(int(target.position.x) + _look - SIZE.x / 2, _y - 116)
	var inside := lock if lock.has_area() else (rooms[room] if room >= 0 else _limits())
	if inside.has_area():
		at.x = clampi(at.x, inside.position.x, maxi(inside.end.x - SIZE.x, inside.position.x))
		at.y = clampi(at.y, inside.position.y, maxi(inside.end.y - SIZE.y, inside.position.y))
	return at


func _limits() -> Rect2i:
	if limits.has_area():
		return limits
	var all := Rect2i()
	for m in ActWorld.maps:
		all = all.merge(m.area()) if all.has_area() else m.area()
	return all


## The room with the middle of the body; the old one while it is between rooms.
func _room_of(body: ActBody) -> int:
	var at := Vector2i(body.middle())
	if room >= 0 and room < rooms.size() and rooms[room].has_point(at):
		return room
	for i in rooms.size():
		if rooms[i].has_point(at):
			return i
	return room


func _show() -> void:
	position = corner + (ActJuice.current.offset if ActJuice.current != null else Vector2i.ZERO)
	if is_inside_tree():
		# A camera made in the same step in which the last one was freed can be passed over by the engine: nobody is the camera then.
		if enabled and get_viewport().get_camera_2d() == null:
			make_current()
		force_update_scroll()
