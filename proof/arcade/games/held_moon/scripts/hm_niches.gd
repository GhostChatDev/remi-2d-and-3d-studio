class_name HmNiches
extends Node2D
## The niches of the hall, in which stone porters stand asleep: painted ones (hall.gd). Who wakes is taken out of the painting here: his niche is empty.

const FIRST: int = 314                 # px of their layer, as hall.gd has them
const EVERY: int = 372
const COUNT: int = 4
const BARE: int = 2                    # this one is painted empty (hall.gd, NICHE): who stands there is real from the beginning
const DEPTH: float = 0.85
const FEET: int = 127                  # y of the feet of who stands in one

var room: StgRoom
var camera: ActCamera
var empty: Array[int] = []


## Hangs itself into the room, right before the painted ones.
static func of(room_: StgRoom, camera_: ActCamera) -> HmNiches:
	var n := HmNiches.new()
	n.room = room_
	n.camera = camera_
	n.process_physics_priority = 201       # after the room
	room_.back.add_child(n)
	room_.back.move_child(n, room_.back.get_node("porters").get_index() + 1)
	return n


func x_of(i: int) -> float:
	return FIRST + EVERY * i + _off(camera.corner.x)


## The full niche in the picture that is nearest to x; -1: none.
func nearest(x: float) -> int:
	var best := -1
	for i in COUNT:
		if i not in empty and absf(x_of(i) - camera.corner.x - 240) < 215 and (best < 0 or absf(x_of(i) - x) < absf(x_of(best) - x)):
			best = i
	return best


func _physics_process(_delta: float) -> void:
	position.x = _off(room.view.position.x) - _off(camera.corner.x)         # when the picture shakes, the hole stays in its wall
	queue_redraw()


func _off(left: int) -> int:
	return left - roundi(left * DEPTH)


func _draw() -> void:
	for i in empty:
		draw_rect(Rect2(x_of(i) - 25, 27, 50, 101), Color("#0a0818"))
