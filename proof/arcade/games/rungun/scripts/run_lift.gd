class_name RunLift
extends ActSolid
## Lifts and presses with their pictures. A press comes down fast, rests, and goes up slowly; who is under it is flat.

const GUIDE: Color = Color("#2a2f42")

var press: bool = false
var top: float = 0.0


## spec: [column, row, columns, px x, px y, steps, wait]
static func lift(spec: Array) -> RunLift:
	var l := RunLift.new()
	l.size = Vector2i(spec[2] * 16, 8)
	l.one_way = true
	l.position = Vector2(spec[0] * 16, spec[1] * 16)
	l.z_index = 1
	l.travel(Vector2i(spec[3], spec[4]), spec[5], spec[6])
	return l


## spec: [x, y of its low edge at rest, px down, steps, wait]
static func stamp(spec: Array) -> RunLift:
	var l := RunLift.new()
	l.press = true
	l.size = Vector2i(34, 40)
	l.position = Vector2(spec[0], spec[1] - 40)
	l.z_index = 1
	l.travel(Vector2i(0, spec[2]), spec[3], spec[4])
	return l


func _physics_process(delta: float) -> void:
	var before := clock
	super(delta)
	if not press or not ActStep.running():
		return
	var lap := clock % (2 * (steps + wait))
	if lap < steps and clock != before:
		clock += 2                            # three times as fast on its way down
	if lap >= steps and lap < steps + 3 and before % (2 * (steps + wait)) < steps and ActWorld.view().grow(20).intersects(rect()):
		SndBox.play("run_big_stomp", position)
		ActJuice.shake(0.4)
		RunFx.dust(position + Vector2(-4, size.y))
		RunFx.dust(position + Vector2(size.x + 4, size.y), true)
	queue_redraw()


func _draw() -> void:
	if not press:
		draw_rect(Rect2(0, 0, size.x, 8), Color("#15121c"))
		draw_rect(Rect2(1, 1, size.x - 2, 4), Color("#c98a34"))
		draw_rect(Rect2(1, 1, size.x - 2, 1), Color("#ffe39a"))
		for x in range(3, size.x - 3, 8):
			draw_line(Vector2(x, 5), Vector2(x + 4, 2), Color("#3a2a20"), 2.0)
		draw_rect(Rect2(size.x / 2 - 4, 8, 8, 3), Color("#5d6a7e"))
		return
	draw_rect(Rect2(size.x / 2 - 7, -200, 14, 200), GUIDE)
	draw_rect(Rect2(size.x / 2 - 5, -200, 3, 200), Color("#76889c"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("#15121c"))
	draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Color("#5d6a7e"))
	draw_rect(Rect2(2, 2, size.x - 4, 2), Color("#c4d0d6"))
	draw_rect(Rect2(3, 6, 3, size.y - 18), Color("#9fb0b8"))
	for x in range(1, size.x - 1):
		for y in range(size.y - 10, size.y - 1):
			if posmod(x + y, 12) < 6:
				draw_rect(Rect2(x, y, 1, 1), Color("#ffc23a"))
			else:
				draw_rect(Rect2(x, y, 1, 1), Color("#15121c"))
