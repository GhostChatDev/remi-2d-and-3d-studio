class_name NdPad
extends RefCounted
## Keys and controllers to button bits. Player 1: W A S D and U I J K (O, L extra). Player 2: arrows and the number pad 4 5 1 2 (6, 3).
## Who plays alone may use either side. Controllers: stick or cross, X Y A B, shoulders for the extra two.

const NAMES: Array[String] = ["up", "down", "left", "right", "lp", "rp", "lk", "rk", "aux1", "aux2"]
const KEYS: Array = [
	[KEY_W, KEY_S, KEY_A, KEY_D, KEY_U, KEY_I, KEY_J, KEY_K, KEY_O, KEY_L],
	[KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_KP_4, KEY_KP_5, KEY_KP_1, KEY_KP_2, KEY_KP_6, KEY_KP_3]]
const PADS: Array = [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]
const STICK: Array = [[JOY_AXIS_LEFT_Y, -1.0], [JOY_AXIS_LEFT_Y, 1.0], [JOY_AXIS_LEFT_X, -1.0], [JOY_AXIS_LEFT_X, 1.0]]
const OTHERS: Dictionary = {"nd_pause": [KEY_ESCAPE, JOY_BUTTON_START], "nd_panel": [KEY_N, JOY_BUTTON_BACK], "nd_both": [KEY_T, JOY_BUTTON_RIGHT_STICK]}


static func setup() -> void:
	for player in 2:
		for i in NAMES.size():
			var action := "nd%d_%s" % [player + 1, NAMES[i]]
			if InputMap.has_action(action):
				continue
			InputMap.add_action(action, 0.45)
			_key(action, KEYS[player][i])
			_button(action, PADS[i], player)
			if i < 4:
				var stick := InputEventJoypadMotion.new()
				stick.device = player
				stick.axis = STICK[i][0]
				stick.axis_value = STICK[i][1]
				InputMap.action_add_event(action, stick)
	for action: String in OTHERS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			_key(action, OTHERS[action][0])
			_button(action, OTHERS[action][1], -1)


static func _key(action: String, code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	InputMap.action_add_event(action, e)


static func _button(action: String, which: JoyButton, device: int) -> void:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = which
	InputMap.action_add_event(action, e)


## Buttons of player 0 or 1; with `alone` both sets of keys count. A press shorter than a step is not missed.
static func bits(player: int, alone: bool) -> int:
	var out: int = 0
	for p in 2:
		if p != player and not alone:
			continue
		for i in NAMES.size():
			var action := "nd%d_%s" % [p + 1, NAMES[i]]
			if Input.is_action_pressed(action) or Input.is_action_just_pressed(action):
				out |= 1 << i
	return out
