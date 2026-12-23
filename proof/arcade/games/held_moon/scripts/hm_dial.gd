class_name HmDial
extends Node2D
## The far dial with its one hand, and the drowned city under it (painted in hall.gd). With each turn of the key the hand goes on, windows light
## up and gold comes nearer over the lake; when the hand stands at twelve, the dial is lit from behind.

const AT: Vector2i = Vector2i(684, 98)           # px of the layer "far"
const FROM: float = -62.0              # degrees the hand has always shown
const WINDOWS: Array[Vector2i] = [Vector2i(410, 156), Vector2i(449, 150), Vector2i(488, 144), Vector2i(491, 144), Vector2i(528, 156), Vector2i(567, 150), Vector2i(646, 156), Vector2i(764, 156), Vector2i(775, 152), Vector2i(781, 152),
	Vector2i(787, 152), Vector2i(803, 150)]
const EVERY: int = 5                   # steps from window to window
const SHORE: int = 178                 # y at which the lake begins, and at which it ends before her
const LINE: int = HmTitle.LINE         # above it the water is painted, below it mirrors
const HERE: int = 229

var room: StgRoom
var turned: float = 0.0                # 0 to 1, to twelve
var lit: int = -1                      # steps since it stands there, -1: not yet
var _shown: float = 0.0
var _faces: Dictionary = {}
var _path := Node2D.new()              # the gold on the lake lies on the water, the dial itself is mirrored in it
var _windows: int = 0                  # steps they have been lighting up
var _clock: int = 0


static func of(room_: StgRoom) -> HmDial:
	var d := HmDial.new()
	d.room = room_
	d.process_physics_priority = 201       # after the room: when the picture shakes, the face stays on its tower
	room_.back.add_child(d)
	room_.back.move_child(d, room_.back.get_node("moon").get_index() + 1)
	d._path.draw.connect(func() -> void: d._gold(d._path, LINE, HERE))
	room_.back.add_child(d._path)
	room_.back.move_child(d._path, room_.back.get_node("lake").get_index() + 1)
	return d


func _physics_process(_delta: float) -> void:
	_shown = move_toward(_shown, turned, 0.012)
	if lit >= 0:
		lit += 1
	_clock += 1
	_windows = 0 if turned <= 0.0 else mini(_windows + 1, roundi(turned * WINDOWS.size()) * EVERY)
	position.x = room.view.position.x - roundi(room.view.position.x * HmThings.PLACE.DIAL_DEPTH)
	_path.position = position
	queue_redraw()
	_path.queue_redraw()


func _draw() -> void:
	if turned <= 0.0:
		return
	_gold(self, SHORE, LINE)
	var key := [snappedf(FROM * (1.0 - _shown), 4.0), lit >= 0]
	if not _faces.has(key):
		_faces[key] = HmThings.picture(room, HmThings.PLACE.dial(key[0], key[1]), Vector2i(80, 80))
	draw_texture(_faces[key], AT - Vector2i(40, 40))
	for i in _windows / EVERY:
		draw_rect(Rect2(WINDOWS[i], Vector2(2, 5)), room.colour(5 if _windows < i * EVERY + 11 else 4, 1))


## Short strokes of light from the shore under the dial to her feet, wider the nearer they are; the water never holds them still.
func _gold(on: Node2D, from: int, to: int) -> void:
	for y in range(from, to, 2):
		var k := (y - SHORE) / float(HERE - SHORE)
		if k > _shown + 0.02:
			return
		for i in 3:
			var chance := fposmod(sin((y * 7 + i * 31) * 12.9898 + (_clock / 9 + i) * 78.233) * 43758.5453, 1.0)
			var wide := lerpf(3.0, 34.0, k) * chance * (1.0 if lit >= 0 else 0.6)
			if wide >= 2.0:
				var x := roundf(AT.x + (chance * 7.0 - 3.5) * lerpf(1.0, 7.0, k) + (i - 1) * lerpf(4.0, 22.0, k) - wide * 0.5)
				on.draw_rect(Rect2(x, y, roundf(wide), 1), room.colour((5 if chance > 0.7 else 4) if lit >= 0 else 3, 1))
