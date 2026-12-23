class_name ReedYardPicture
extends Node2D
## The gray yard behind the fight: evening sky, a low sun, far reeds in three rows that move with the camera, a fence. Placeholder until it is painted.

const GROUND: Dictionary = {"wall": Color("#3d3730"), "edge": Color("#d9b679"), "deep": Color("#26221f"), "wood": Color("#8a6844"), "spike": Color("#d5dbe8"), "weak": Color("#6b5a6e")}
const ROWS: Array = [[0.75, 330.0, "#8c7f6c", 26.0], [0.5, 250.0, "#6d6455", 34.0], [0.25, 170.0, "#4d473d", 44.0]]     # part it goes along, height, colour, distance

var _t: int = 0


func _init() -> void:
	z_index = -50
	process_physics_priority = 110


func _physics_process(_delta: float) -> void:
	_t += 1
	queue_redraw()


func _draw() -> void:
	var cam: ActCamera = ActWorld.camera
	var mid := Vector2(1472, 600) if not is_instance_valid(cam) else cam.position + Vector2(960, 540)
	var floor_y := 17.0 * 64.0
	for i in 18:
		draw_rect(Rect2(mid.x - 1100, floor_y - 1500 + i * 84, 2200, 85), Color("#4a5160").lerp(Color("#d8b083"), pow(i / 17.0, 1.5)))
	draw_rect(Rect2(mid.x - 1100, floor_y, 2200, 700), GROUND.deep)        # also past the end of the map, when the picture shakes
	draw_circle(Vector2(mid.x * 0.92 + 420, floor_y - 330), 120, Color("#f6dcae"))
	for row: Array in ROWS:
		_reeds(mid, floor_y, row[0], row[1], Color(row[2]), row[3])
	for i in 24:
		var x := i * 140.0 + 30
		if absf(x - mid.x) < 1100:
			draw_rect(Rect2(x, floor_y - 130, 14, 130), Color("#3a342c"))
	draw_rect(Rect2(mid.x - 1100, floor_y - 104, 2200, 10), Color("#3a342c"))


func _reeds(mid: Vector2, floor_y: float, part: float, high: float, colour: Color, apart: float) -> void:
	var shift := mid.x * part
	var first := int((mid.x - 1000 - shift) / apart)
	for i in range(first, first + int(2000 / apart) + 2):
		var x := i * apart + shift
		var tall := high * (0.75 + 0.35 * absf(sin(i * 12.9898)))
		var lean := sin(i * 7.7) * 14.0 + sin(_t * 0.018 + i * 0.35) * 7.0
		var top := Vector2(x + lean, floor_y - tall)
		draw_line(Vector2(x, floor_y), top, colour, 5.0)
		draw_line(top - Vector2(lean * 0.12, -34), top, colour.darkened(0.12), 11.0)
