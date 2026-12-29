class_name GameMoment
extends Node
## The two moments that pay, made big: a blow thrown back (REPEL) and a dash through one in the last moment (PERFECT). The time goes slowly,
## the room turns blue, and after-images follow him. It only shows and slows: what hurts and what is blocked is decided by the rules.
## The hero's own short slow motion (game/hero.gd) gives way to this one.

const SLOW: Dictionary = {"repel": 56, "perfect": 48}      # steps of real time (60 are a second); the first 8 of a repel stand still
const SPEED: float = 0.25              # of full speed
const EVERY: int = 3                   # steps from one after-image to the next
const FADE: int = 24                   # steps one of them is seen
const TINT: Color = Color(0.05, 0.1, 0.35, 0.34)

var room: GameRoom
var left: int = 0                      # steps the moment still lasts
var said: String = ""                  # the last one, for tests
var _shade := ColorRect.new()
var _images: Array[Sprite2D] = []
var _word := Control.new()


func _ready() -> void:
	var over := CanvasLayer.new()
	over.layer = 0
	add_child(over)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.color = Color.TRANSPARENT
	over.add_child(_shade)
	_word.set_anchors_preset(Control.PRESET_FULL_RECT)
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_word.draw.connect(func() -> void:          # in the letters of the screen around it
		var high := _word.size.y
		SprFont.draw(_word, said.to_upper() + "!", Vector2(_word.size.x / 2.0, high * 0.16), Color("#dff2ff"), {"scale": roundf(high / 80.0), "align": 0.5, "outline": Color("#140c1c")}))
	over.add_child(_word)
	room.hero.parried.connect(func(_from: Node) -> void: start("repel"))
	room.hero.moved.connect(func(what: String, _how: Dictionary) -> void:
		if what == "slip":
			start("perfect"))


func start(what: String) -> void:
	said = what
	left = SLOW[what]
	ActStep.slow(left, SPEED)
	_word.queue_redraw()


## It counts in real time: the slow motion does not slow it.
func _physics_process(_delta: float) -> void:
	for image in _images.duplicate():
		image.modulate.a -= 0.6 / FADE
		if image.modulate.a <= 0.0:
			image.queue_free()
			_images.erase(image)
	left = maxi(left - 1, 0)
	_shade.color = TINT if left > 0 and not ActJuice.calm else Color.TRANSPARENT
	_word.visible = left > 0
	if left > 0 and left % EVERY == 0 and not ActJuice.calm and room.hero.skin is SprSkin:
		var from: Sprite2D = (room.hero.skin as SprSkin).body
		var image := from.duplicate() as Sprite2D
		image.material = null                       # its own colours, tinted
		image.modulate = Color(0.4, 0.9, 1.6, 0.75)
		room.add_child(image)
		room.move_child(image, room.hero.get_index())      # behind him, before the walls
		image.global_transform = from.global_transform
		_images.append(image)
