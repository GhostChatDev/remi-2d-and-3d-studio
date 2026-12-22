class_name CasScene
extends Node2D
## What stands behind a room: three painted layers that follow the camera at different speeds. In a tall room the wall and
## the pillars come again for each storey. Without the word "moon" the windows look into the dark.

const SPEED: Array[float] = [0.0, 0.35, 0.7]
const HIGH: int = 192                 # px of a storey; the pictures are 180 high and the rest is a beam

var back: Texture2D
var tall: int = 1
var moon: bool = true
var clock: int = 0


static func make(zone: String, storeys: int, with_moon: bool) -> CasScene:
	var s := CasScene.new()
	s.back = load("res://games/castle/art/%s_back.png" % zone)
	s.tall = storeys
	s.moon = with_moon
	s.z_index = -10
	s.process_physics_priority = 110   # after the camera
	return s


func _physics_process(_delta: float) -> void:
	clock += 1
	queue_redraw()


func _draw() -> void:
	var view := ActWorld.camera.view() if is_instance_valid(ActWorld.camera) else Rect2i(0, 0, 320, 180)
	var at := Vector2(view.position)
	draw_texture_rect_region(back, Rect2(at, Vector2(320, 180)), Rect2(0, 0, 320, 180), Color(1.75, 1.75, 1.6) if moon else Color(0.75, 0.75, 0.8))
	for layer: int in [1, 2]:
		var x := -fposmod(at.x * SPEED[layer], 640.0)
		for storey in tall:
			var y := storey * HIGH + 12.0
			if y > at.y + 180 or y + 180 < at.y - 12:
				continue
			for i in 2:
				if x + i * 640.0 < 320.0:
					draw_texture_rect_region(back, Rect2(at.x + roundf(x + i * 640.0), y, 640, 180), Rect2(0, 180 * layer, 640, 180), Color.WHITE if layer == 1 else Color(0.8, 0.8, 0.86))
