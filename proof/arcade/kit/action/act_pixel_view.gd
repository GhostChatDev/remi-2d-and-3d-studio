class_name ActPixelView
extends Node
## A sharp 320 x 180 picture inside any window: every small pixel becomes a square of n x n window pixels, the rest is a dark edge.
##   var view := ActPixelView.new(); add_child(view); view.world.add_child(hero)
## `world` moves with the camera, `hud` stands still.

const SIZE: Vector2i = Vector2i(320, 180)

var world: Node2D
var hud: CanvasLayer
var small: SubViewport
var edge: Color = Color("#07070c")
var _layer: CanvasLayer
var _back: ColorRect
var _picture: TextureRect


func _init() -> void:
	small = SubViewport.new()
	small.size = SIZE
	small.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	small.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	small.snap_2d_transforms_to_pixel = true
	small.handle_input_locally = false
	add_child(small)
	world = Node2D.new()
	world.name = "World"
	small.add_child(world)
	hud = CanvasLayer.new()
	hud.layer = 10
	small.add_child(hud)
	_layer = CanvasLayer.new()
	_layer.layer = -1
	add_child(_layer)
	_back = ColorRect.new()
	_back.color = edge
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_back)
	_picture = TextureRect.new()
	_picture.texture = small.get_texture()
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_picture)


func _ready() -> void:
	get_viewport().size_changed.connect(fit)
	fit()


## How many window pixels one small pixel gets in a window of this size.
static func scale_for(window: Vector2i) -> int:
	return maxi(mini(window.x / SIZE.x, window.y / SIZE.y), 1)


func fit() -> void:
	var win := get_window().size
	var stretch := get_viewport().get_screen_transform().get_scale()   # the project stretches its canvas; take that back
	if stretch.x <= 0.0:
		stretch = Vector2.ONE
	var px := Vector2(SIZE * scale_for(win))
	var at := ((Vector2(win) - px) * 0.5).floor()
	_picture.size = px / stretch
	_picture.position = at / stretch


## Buttons and own _input code inside the small picture get the events too, the mouse in small pixels.
func _unhandled_input(event: InputEvent) -> void:
	var inner := event
	if event is InputEventMouse:
		inner = event.xformed_by(Transform2D(0.0, Vector2(SIZE) / _picture.size, 0.0, -_picture.position * Vector2(SIZE) / _picture.size))
	small.push_input(inner, true)
