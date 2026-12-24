class_name RunPad
extends RefCounted
## The buttons of one or two players, for keyboard and controllers, as bits of ActInput (throw is SPECIAL).
## Alone you have both halves of the keyboard and every controller; with two, each has one half and one controller.

const THROW: int = ActInput.SPECIAL
const DEADZONE: float = 0.4
const NAMES: Dictionary = {"left": ActInput.LEFT, "right": ActInput.RIGHT, "up": ActInput.UP, "down": ActInput.DOWN,
	"jump": ActInput.JUMP, "fire": ActInput.SHOOT, "throw": THROW, "aim": ActInput.AIM}
const ALONE: Dictionary = {"left": [KEY_LEFT, KEY_A], "right": [KEY_RIGHT, KEY_D], "up": [KEY_UP, KEY_W], "down": [KEY_DOWN, KEY_S],
	"jump": [KEY_Z, KEY_SPACE, KEY_K], "fire": [KEY_X, KEY_J], "throw": [KEY_C, KEY_L], "aim": [KEY_SHIFT, KEY_V]}
const FIRST: Dictionary = {"left": [KEY_A], "right": [KEY_D], "up": [KEY_W], "down": [KEY_S], "jump": [KEY_G, KEY_SPACE], "fire": [KEY_F], "throw": [KEY_H], "aim": [KEY_R]}
const SECOND: Dictionary = {"left": [KEY_LEFT], "right": [KEY_RIGHT], "up": [KEY_UP], "down": [KEY_DOWN], "jump": [KEY_L, KEY_KP_2], "fire": [KEY_K, KEY_KP_1], "throw": [KEY_SEMICOLON, KEY_KP_3], "aim": [KEY_O, KEY_KP_5]}
const BUTTONS: Dictionary = {"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN,
	"jump": JOY_BUTTON_A, "fire": JOY_BUTTON_X, "throw": JOY_BUTTON_B, "aim": JOY_BUTTON_RIGHT_SHOULDER}
const STICK: Dictionary = {"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0], "up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0]}
const MENU: Dictionary = {"run_up": [KEY_UP, KEY_W, JOY_BUTTON_DPAD_UP], "run_down": [KEY_DOWN, KEY_S, JOY_BUTTON_DPAD_DOWN], "run_left": [KEY_LEFT, KEY_A, JOY_BUTTON_DPAD_LEFT],
	"run_right": [KEY_RIGHT, KEY_D, JOY_BUTTON_DPAD_RIGHT], "run_ok": [KEY_ENTER, KEY_SPACE, KEY_Z, KEY_X, JOY_BUTTON_A], "run_pause": [KEY_ESCAPE, KEY_P, JOY_BUTTON_START]}


static func setup(two: bool) -> void:
	for action: String in MENU:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, DEADZONE)
		for i in MENU[action].size():
			if i == MENU[action].size() - 1:
				_button(action, MENU[action][i], -1)
			else:
				_key(action, MENU[action][i])
		var way: String = action.trim_prefix("run_")
		if STICK.has(way):
			_axis(action, STICK[way], -1)
	var pads := Input.get_connected_joypads().size()
	for who in 2:
		var keys: Dictionary = (FIRST if who == 0 else SECOND) if two else (ALONE if who == 0 else {})
		var pad := -1 if not two else (who if pads > 1 else who - 1)     # one controller for two people: the second gets it
		for id: String in NAMES:
			var action := name_of(who, id)
			if not InputMap.has_action(action):
				InputMap.add_action(action, DEADZONE)
			InputMap.action_erase_events(action)
			for key: Key in keys.get(id, []):
				_key(action, key)
			if (not two and who == 0) or (two and pad >= 0):
				_button(action, BUTTONS[id], pad)
				if STICK.has(id):
					_axis(action, STICK[id], pad)


static func name_of(who: int, id: String) -> String:
	return "run%d_%s" % [who + 1, id]


static func _key(action: String, code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	InputMap.action_add_event(action, e)


static func _button(action: String, button: JoyButton, device: int) -> void:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = button
	InputMap.action_add_event(action, e)


static func _axis(action: String, axis: Array, device: int) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = device
	e.axis = axis[0]
	e.axis_value = axis[1]
	InputMap.action_add_event(action, e)


## The buttons one player holds in this step.
static func read(who: int) -> int:
	var bits := 0
	for id: String in NAMES:
		var action := name_of(who, id)
		if Input.is_action_pressed(action) or Input.is_action_just_pressed(action):
			bits |= NAMES[id]
	return bits
