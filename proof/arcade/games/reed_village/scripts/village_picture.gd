class_name VillagePicture
extends Node2D
## The gray stage behind the village: sky, reeds in three rows, roofs in the street. A placeholder until it is painted.
##   world.add_child(VillagePicture.new(area_colour, floor_row))

const GROUND: Dictionary = {"wall": Color("#3d3730"), "edge": Color("#d9b679"), "deep": Color("#26221f"), "wood": Color("#8a6844"), "spike": Color("#d5dbe8"), "weak": Color("#6b5a6e")}
const ROWS: Array = [[0.75, 330.0, 0.15, 26.0], [0.5, 250.0, -0.1, 34.0], [0.25, 170.0, -0.35, 44.0]]     # part it goes along, height, how light, distance

var colour: Color
var floor_y: float
var _t: int = 0


func _init(area: Color, floor_row: int) -> void:
	colour = area
	floor_y = floor_row * 64.0
	z_index = -50
	process_physics_priority = 110


func _physics_process(_delta: float) -> void:
	_t += 1
	queue_redraw()


func _draw() -> void:
	var cam: ActCamera = ActWorld.camera
	var mid := Vector2(960, 540) if not is_instance_valid(cam) else cam.position + Vector2(960, 540)
	var low := colour.lerp(Color("#f2ddb4"), 0.55)
	var high := colour.lerp(Color("#4a5a70"), 0.7)
	for i in 18:
		draw_rect(Rect2(mid.x - 1100, floor_y - 1500 + i * 84, 2200, 85), high.lerp(low, pow(i / 17.0, 1.4)))
	draw_rect(Rect2(mid.x - 1100, floor_y, 2200, 700), GROUND.deep)
	draw_circle(Vector2(mid.x * 0.92 + 420, floor_y - 430), 110, Color("#f8e8c4"))
	for row: Array in ROWS:
		var c := colour.darkened(0.35)
		_reeds(mid, row[0], row[1], c.lightened(row[2]) if row[2] > 0 else c.darkened(-row[2]), row[3])


func _reeds(mid: Vector2, part: float, high: float, c: Color, apart: float) -> void:
	var shift := mid.x * part
	var first := int((mid.x - 1000 - shift) / apart)
	for i in range(first, first + int(2000 / apart) + 2):
		var x := i * apart + shift
		var tall := high * (0.75 + 0.35 * absf(sin(i * 12.9898)))
		var sway := 0.0 if ActJuice.calm else sin(_t * 0.018 + i * 0.35) * 7.0
		var top := Vector2(x + sin(i * 7.7) * 14.0 + sway, floor_y - tall)
		draw_line(Vector2(x, floor_y), top, c, 5.0)
		draw_line(top + Vector2(0, 34), top, c.darkened(0.12), 11.0)
