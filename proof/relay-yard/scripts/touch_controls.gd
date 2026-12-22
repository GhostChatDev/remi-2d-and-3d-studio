class_name TouchControls
extends CanvasLayer
## Touch input: the left half of the screen is a move stick, the right half drags the view.
## Shown only on a touch screen.

const STICK_RADIUS: float = 80.0      # px for a full push
const LOOK_SENS: float = 0.005        # rad per px dragged

var player: YardPlayer
var rig: CameraRig
var move_finger: int = -1
var move_origin: Vector2 = Vector2.ZERO
var look_finger: int = -1
var hint: Label


func _init(p_player: YardPlayer, p_rig: CameraRig) -> void:
	player = p_player
	rig = p_rig


func _ready() -> void:
	visible = DisplayServer.is_touchscreen_available()
	hint = Label.new()
	hint.text = "Left: move   Right: look"
	hint.position = Vector2(16.0, 16.0)
	add_child(hint)


func _input(event: InputEvent) -> void:
	var half := get_viewport().get_visible_rect().size.x * 0.5
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event
		if t.pressed:
			if t.position.x < half and move_finger == -1:
				move_finger = t.index
				move_origin = t.position
			elif t.position.x >= half and look_finger == -1:
				look_finger = t.index
		else:
			if t.index == move_finger:
				move_finger = -1
				player.touch_move = Vector2.ZERO
			elif t.index == look_finger:
				look_finger = -1
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		if d.index == move_finger:
			player.touch_move = ((d.position - move_origin) / STICK_RADIUS).limit_length(1.0)
		elif d.index == look_finger:
			rig.look(-d.relative.x * LOOK_SENS * rig.sensitivity, -d.relative.y * LOOK_SENS * rig.sensitivity)
