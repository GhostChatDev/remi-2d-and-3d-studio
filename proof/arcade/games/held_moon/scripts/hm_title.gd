class_name HmTitle
extends Sprite2D
## The name of the game stands in the lake under the moon, and the lake mirrors it. When she lands, it sinks.

const LINE: int = 200                  # y of the water
const DEEP: int = 34

var sinks: bool = false
var _t: int = 0


static func of(room: StgRoom) -> HmTitle:
	var t := HmTitle.new()
	t.texture = HmThings.picture(room, HmThings.PLACE.title(), Vector2i(360, 30), true)
	t.centered = false
	room.back.add_child(t)
	room.back.move_child(t, room.back.get_node("lake").get_index())
	return t


func stand(x: int) -> void:
	position = Vector2(x, LINE - 29)
	sinks = false
	visible = true


func _physics_process(_delta: float) -> void:
	_t = _t + 1 if sinks else 0
	if _t > 0 and visible:
		position.y = LINE - 29 + int(DEEP * pow(_t / 50.0, 2.0))
		visible = _t < 50
