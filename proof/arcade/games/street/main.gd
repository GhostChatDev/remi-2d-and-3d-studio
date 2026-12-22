class_name StrMain
extends Control
## The window round the 480 x 270 picture of Lantern Row. The picture fills any window; its pixels stay sharp.

const SIZE: Vector2i = Vector2i(480, 270)

var game: StrGame
var _view: SubViewport
var _picture: TextureRect


func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color("#07050d")
	back.set_anchors_preset(PRESET_FULL_RECT)
	add_child(back)
	_view = SubViewport.new()
	_view.size = SIZE
	_view.disable_3d = true
	_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	game = StrGame.new()
	game.left.connect(func() -> void: get_tree().change_scene_to_file.call_deferred(Launcher.MAIN))
	_view.add_child(game)
	_picture = TextureRect.new()
	_picture.texture = _view.get_texture()
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var sharp := ShaderMaterial.new()
	sharp.shader = preload("res://games/street/scripts/sharp.gdshader")
	_picture.material = sharp
	add_child(_picture)
	get_viewport().size_changed.connect(_fit)
	_fit()
	StrOnline.words(game, OS.get_cmdline_user_args())


func _fit() -> void:
	var window := Vector2(get_window().size)
	var stretch := window / get_viewport_rect().size
	var big := (Vector2(SIZE) * minf(window.x / SIZE.x, window.y / SIZE.y)).floor()
	_picture.size = big / stretch
	_picture.position = ((window - big) * 0.5).floor() / stretch


func _input(event: InputEvent) -> void:
	game.pad.catch_event(event)
	game.typed(event)


func _physics_process(_delta: float) -> void:
	game.step()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and game != null:
		game.lost_focus()
