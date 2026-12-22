extends Control
## The window around the small 240 x 160 picture of Murmur Vale: whole-number scaling, sharp pixels, buttons in.

const SIZE := Vector2i(240, 160)

var game: MurGame
var _view: SubViewport
var _picture: TextureRect


func _ready() -> void:
	MurPad.add_actions()
	var back := ColorRect.new()
	back.color = Color("#120e1c")
	back.set_anchors_preset(PRESET_FULL_RECT)
	add_child(back)
	_view = SubViewport.new()
	_view.size = SIZE
	_view.disable_3d = true
	_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_view.snap_2d_transforms_to_pixel = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	game = MurGame.new()
	game.left.connect(func() -> void: get_tree().change_scene_to_file.call_deferred(Launcher.MAIN))
	_view.add_child(game)
	_picture = TextureRect.new()
	_picture.texture = _view.get_texture()
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(_picture)
	get_viewport().size_changed.connect(_fit)
	_fit()


## The biggest whole number of window pixels per small pixel; the window may itself be stretched.
func _fit() -> void:
	var window := Vector2(get_window().size)
	var stretch := window / get_viewport_rect().size
	var times := maxi(1, mini(int(window.x) / SIZE.x, int(window.y) / SIZE.y))
	_picture.size = Vector2(SIZE * times) / stretch
	_picture.position = ((window - Vector2(SIZE * times)) * 0.5).floor() / stretch


func _physics_process(_delta: float) -> void:
	game.step(MurPad.held())
