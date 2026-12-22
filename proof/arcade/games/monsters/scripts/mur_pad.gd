class_name MurPad
extends RefCounted
## Buttons of Murmur Vale as bits, from keyboard and controller. The actions are added when they are missing.

const UP: int = 1
const DOWN: int = 2
const LEFT: int = 4
const RIGHT: int = 8
const A: int = 16        # talk, choose, go on
const B: int = 32        # back, run
const START: int = 64    # menu
const DIRS: Dictionary = {UP: "up", DOWN: "down", LEFT: "left", RIGHT: "right"}
const ACTIONS: Dictionary = {
	"mur_up": [UP, [KEY_UP, KEY_W], JOY_BUTTON_DPAD_UP], "mur_down": [DOWN, [KEY_DOWN, KEY_S], JOY_BUTTON_DPAD_DOWN],
	"mur_left": [LEFT, [KEY_LEFT, KEY_A], JOY_BUTTON_DPAD_LEFT], "mur_right": [RIGHT, [KEY_RIGHT, KEY_D], JOY_BUTTON_DPAD_RIGHT],
	"mur_a": [A, [KEY_Z, KEY_ENTER, KEY_SPACE], JOY_BUTTON_A], "mur_b": [B, [KEY_X, KEY_BACKSPACE, KEY_SHIFT], JOY_BUTTON_B],
	"mur_start": [START, [KEY_ESCAPE, KEY_C], JOY_BUTTON_START]}
const STICK: Dictionary = {"mur_up": [JOY_AXIS_LEFT_Y, -1.0], "mur_down": [JOY_AXIS_LEFT_Y, 1.0], "mur_left": [JOY_AXIS_LEFT_X, -1.0], "mur_right": [JOY_AXIS_LEFT_X, 1.0]}


static func add_actions() -> void:
	for id: String in ACTIONS:
		if InputMap.has_action(id):
			continue
		InputMap.add_action(id, 0.5)
		for key: Key in ACTIONS[id][1]:
			var k := InputEventKey.new()
			k.physical_keycode = key
			InputMap.action_add_event(id, k)
		var j := InputEventJoypadButton.new()
		j.button_index = ACTIONS[id][2]
		InputMap.action_add_event(id, j)
		if STICK.has(id):
			var s := InputEventJoypadMotion.new()
			s.axis = STICK[id][0]
			s.axis_value = STICK[id][1]
			InputMap.action_add_event(id, s)


static func held() -> int:
	var bits := 0
	for id: String in ACTIONS:
		if Input.is_action_pressed(id):
			bits |= ACTIONS[id][0]
	return bits
