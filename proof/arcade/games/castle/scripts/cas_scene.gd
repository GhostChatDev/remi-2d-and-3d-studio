class_name CasScene
extends Node2D
## What stands behind a room: three painted layers that follow the camera at different speeds. In a tall room the wall and
## the pillars come again for each storey. Every room starts at another place of the picture and has a mood of its own. Without the word "moon" the windows look into the dark.

const SPEED: Array[float] = [0.0, 0.35, 0.7]
const MOODS: Array[Color] = [Color(0.82, 0.82, 0.84), Color(0.92, 0.76, 0.68), Color(0.68, 0.84, 0.86), Color(0.84, 0.72, 0.90)]      # as it is, by the fire, in the draught, late
const HIGH: int = 192                 # px of a storey; the pictures are 180 high and the rest is a beam

var back: Texture2D
var tall: int = 1
var moon: bool = true
var clock: int = 0
var shift: float = 0.0                # px the wall begins further on in this room
var tint: Color = MOODS[0]


static func make(zone: String, storeys: int, with_moon: bool, room: String = "") -> CasScene:
	var s := CasScene.new()
	s.back = load("res://games/castle/art/%s_back.png" % zone)
	s.tall = storeys
	s.moon = with_moon
	var n := absi(hash(room))
	s.shift = n % 8 * 80.0
	s.tint = MOODS[n / 8 % MOODS.size()]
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
		var x := -fposmod(at.x * SPEED[layer] + shift, 640.0)
		for storey in tall:
			var y := storey * HIGH + 12.0
			if y > at.y + 180 or y + 180 < at.y - 12:
				continue
			for i in 2:
				if x + i * 640.0 < 320.0:
					draw_texture_rect_region(back, Rect2(at.x + roundf(x + i * 640.0), y, 640, 180), Rect2(0, 180 * layer, 640, 180), tint if layer == 1 else tint * Color(0.86, 0.86, 0.92))
