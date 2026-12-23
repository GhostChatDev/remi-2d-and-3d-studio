class_name HmDial
extends Node2D
## The far dial with its one hand, and the drowned city under it (painted in hall.gd). The key turns the hand; when it stands at twelve,
## the dial is lit from behind and the windows of the city light up, one after the other.

const AT: Vector2i = Vector2i(684, 98)           # px of the layer "far"
const FROM: float = -62.0              # degrees the hand has always shown
const WINDOWS: Array[Vector2i] = [Vector2i(410, 156), Vector2i(449, 150), Vector2i(488, 144), Vector2i(491, 144), Vector2i(528, 156), Vector2i(567, 150), Vector2i(646, 156), Vector2i(764, 156), Vector2i(775, 152), Vector2i(781, 152),
	Vector2i(787, 152), Vector2i(803, 150)]
const EVERY: int = 15                  # steps from window to window: half a beat

var room: StgRoom
var camera: ActCamera
var turned: float = 0.0                # 0 to 1, to twelve
var lit: int = -1                      # steps since it stands there, -1: not yet
var _shown: float = 0.0
var _faces: Dictionary = {}


static func of(room_: StgRoom, camera_: ActCamera) -> HmDial:
	var d := HmDial.new()
	d.room = room_
	d.camera = camera_
	room_.back.add_child(d)
	room_.back.move_child(d, room_.back.get_node("far").get_index() + 1)
	return d


func _physics_process(_delta: float) -> void:
	_shown = move_toward(_shown, turned, 0.012)
	if lit >= 0:
		lit += 1
	position = Vector2(camera.corner.x - roundi(camera.corner.x * HmThings.PLACE.DIAL_DEPTH), 0)
	queue_redraw()


func _draw() -> void:
	if turned <= 0.0:
		return
	var key := [snappedf(FROM * (1.0 - _shown), 4.0), lit >= 0]
	if not _faces.has(key):
		_faces[key] = HmThings.picture(room, HmThings.PLACE.dial(key[0], key[1]), Vector2i(80, 80))
	draw_texture(_faces[key], AT - Vector2i(40, 40))
	for i in WINDOWS.size():
		if lit > (i + 2) * EVERY:
			draw_rect(Rect2(WINDOWS[i], Vector2(2, 5)), room.colour(5 if lit < (i + 2) * EVERY + 6 else 4, 1))
