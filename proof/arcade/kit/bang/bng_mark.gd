class_name BngMark
extends Node2D
## The burnt mark a blast leaves on the floor: soot that lies in the ground, with sparks in it that go out. The oldest goes when there are too many.
##   BngMark.on_floor(world, place, 40.0)           half its width in px. Only where there is a floor, and only as far as it goes

const MOST: int = 20
const STAYS: int = 900                 # steps
const GLOWS: int = 80

static var _all: Array[BngMark] = []

var bars: Array[Vector3] = []          # x, depth, when its spark goes out
var unit: float = 1.0                  # px of one pixel of it
var _t: int = 0


static func on_floor(world: Node, place: Vector2, half: float) -> BngMark:
	var y := int(place.y)
	while y < place.y + 6 * ActJuice.unit() and not _floor(int(place.x), y):
		y += 1
	if not _floor(int(place.x), y):
		return null
	var m := BngMark.new()
	m.position = Vector2(place.round().x, y)
	m.z_index = 1
	m.unit = maxf(ActJuice.unit() * 0.5, 1.0) if is_instance_valid(ActWorld.camera) and ActWorld.camera.smooth else 1.0
	var dice := RandomNumberGenerator.new()
	for i in range(int(-half / m.unit), int(half / m.unit) + 1):
		var x := i * m.unit
		if _floor(int(m.position.x + x), y):
			var deep := (1.0 - pow(absf(x) / half, 2.0)) * 4.0 + dice.randf_range(-1.2, 1.2)
			if deep >= 0.6:
				m.bars.append(Vector3(x, ceilf(deep), dice.randf_range(0.2, 1.0) * GLOWS if dice.randf() < 0.3 else 0.0))
	world.add_child(m)
	_all.append(m)
	if _all.size() > MOST:
		_all.pop_front().queue_free()
	return m


static func _floor(x: int, y: int) -> bool:
	return (ActWorld.solid(Rect2i(x, y, 1, 1)) and not ActWorld.solid(Rect2i(x, y - 1, 1, 1))) or ActWorld.one_way(y, x, x + 1)


func _exit_tree() -> void:
	_all.erase(self)


func _physics_process(_delta: float) -> void:
	if ActStep.running():
		_t += 1
		if _t <= GLOWS and _t % 4 == 0 or _t > STAYS - 40 and _t % 8 == 0:
			queue_redraw()
		if _t > STAYS:
			queue_free()


func _draw() -> void:
	var there := clampf((STAYS - _t) / 40.0, 0.0, 1.0)
	for b in bars:
		var deep := ceilf(b.y * there)
		draw_rect(Rect2(b.x, 0, unit, deep * unit), Color("#1c1420"))
		if b.y > 2.0:
			draw_rect(Rect2(b.x, 0, unit, unit), Color("#35262c"))
		if b.z > _t:
			draw_rect(Rect2(b.x, 0, unit, unit), Color("#ffb038") if b.z - _t > GLOWS * 0.4 else Color("#d84a24"))
