class_name InputSetup
extends RefCounted
## Adds every action of the test room to the Input Map from code: keyboard and controller.
## Touch is handled by touch_controls.gd (a move stick and a look pad on screen).

const DEADZONE: float = 0.2

## Action -> [keys, joypad axis, axis sign]
const ACTIONS: Dictionary = {
	"move_left": [[KEY_A, KEY_LEFT], JOY_AXIS_LEFT_X, -1.0],
	"move_right": [[KEY_D, KEY_RIGHT], JOY_AXIS_LEFT_X, 1.0],
	"move_forward": [[KEY_W, KEY_UP], JOY_AXIS_LEFT_Y, -1.0],
	"move_back": [[KEY_S, KEY_DOWN], JOY_AXIS_LEFT_Y, 1.0],
	"look_left": [[KEY_J], JOY_AXIS_RIGHT_X, -1.0],
	"look_right": [[KEY_L], JOY_AXIS_RIGHT_X, 1.0],
	"look_up": [[KEY_I], JOY_AXIS_RIGHT_Y, -1.0],
	"look_down": [[KEY_K], JOY_AXIS_RIGHT_Y, 1.0],
}


## Button actions: action -> [keys, joypad button]
const BUTTONS: Dictionary = {
	"jump": [[KEY_SPACE], JOY_BUTTON_A],
	"interact": [[KEY_E], JOY_BUTTON_X],
	"pause": [[KEY_P], JOY_BUTTON_START],
	"retry": [[KEY_R], JOY_BUTTON_Y],
}


static func setup() -> void:
	for action: String in BUTTONS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var bspec: Array = BUTTONS[action]
		for key: Key in bspec[0]:
			var bk := InputEventKey.new()
			bk.physical_keycode = key
			InputMap.action_add_event(action, bk)
		var bj := InputEventJoypadButton.new()
		bj.device = -1
		bj.button_index = bspec[1]
		InputMap.action_add_event(action, bj)
	for action: String in ACTIONS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, DEADZONE)
		var spec: Array = ACTIONS[action]
		for key: Key in spec[0]:
			var ev_key := InputEventKey.new()
			ev_key.physical_keycode = key
			InputMap.action_add_event(action, ev_key)
		var ev_axis := InputEventJoypadMotion.new()
		ev_axis.device = -1  # all controllers, like the Input Map editor
		ev_axis.axis = spec[1]
		ev_axis.axis_value = spec[2]
		InputMap.action_add_event(action, ev_axis)
