class_name WarInput
extends RefCounted
## Buttons of the game, keyboard with mouse and controller. A press is remembered for some steps, also while the world stands still
## for a hit, so a blow asked for a little early still comes.

const ACTIONS: Dictionary = {
	"war_up": [[KEY_W], []], "war_down": [[KEY_S], []], "war_left": [[KEY_A], []], "war_right": [[KEY_D], []],
	"war_look_up": [[KEY_UP], []], "war_look_down": [[KEY_DOWN], []], "war_look_left": [[KEY_LEFT], []], "war_look_right": [[KEY_RIGHT], []],
	"war_jump": [[KEY_SPACE], [JOY_BUTTON_A]], "war_roll": [[KEY_SHIFT], [JOY_BUTTON_B]],
	"war_light": [[KEY_J], [JOY_BUTTON_X], MOUSE_BUTTON_LEFT], "war_heavy": [[KEY_K], [JOY_BUTTON_Y], MOUSE_BUTTON_RIGHT],
	"war_parry": [[KEY_F, KEY_L], [JOY_BUTTON_LEFT_SHOULDER]], "war_use": [[KEY_E], [JOY_BUTTON_RIGHT_SHOULDER]],
	"war_drink": [[KEY_R], [JOY_BUTTON_DPAD_UP]], "war_lock": [[KEY_Q, KEY_TAB], [JOY_BUTTON_RIGHT_STICK], MOUSE_BUTTON_MIDDLE],
	"war_pause": [[KEY_ESCAPE], [JOY_BUTTON_START]],
	"war_menu_up": [[KEY_UP, KEY_W], [JOY_BUTTON_DPAD_UP]], "war_menu_down": [[KEY_DOWN, KEY_S], [JOY_BUTTON_DPAD_DOWN]],
	"war_menu_left": [[KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT]], "war_menu_right": [[KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT]],
	"war_ok": [[KEY_ENTER, KEY_SPACE, KEY_E], [JOY_BUTTON_A], MOUSE_BUTTON_LEFT], "war_back": [[KEY_ESCAPE, KEY_BACKSPACE], [JOY_BUTTON_B]],
}
const STICKS: Dictionary = {
	"war_left": [JOY_AXIS_LEFT_X, -1.0], "war_right": [JOY_AXIS_LEFT_X, 1.0], "war_up": [JOY_AXIS_LEFT_Y, -1.0], "war_down": [JOY_AXIS_LEFT_Y, 1.0],
	"war_look_left": [JOY_AXIS_RIGHT_X, -1.0], "war_look_right": [JOY_AXIS_RIGHT_X, 1.0], "war_look_up": [JOY_AXIS_RIGHT_Y, -1.0], "war_look_down": [JOY_AXIS_RIGHT_Y, 1.0],
	"war_menu_left": [JOY_AXIS_LEFT_X, -1.0], "war_menu_right": [JOY_AXIS_LEFT_X, 1.0], "war_menu_up": [JOY_AXIS_LEFT_Y, -1.0], "war_menu_down": [JOY_AXIS_LEFT_Y, 1.0]}
const BUFFERED: Array[String] = ["war_jump", "war_roll", "war_light", "war_heavy", "war_parry", "war_use", "war_drink", "war_lock"]
const DEAD_ZONE: float = 0.22

var on: bool = true                  ## false: no hand on the hero (talk, menu, end)
var pad: bool = false                ## the last thing used was a controller: the hints show its buttons
var _left: Dictionary[String, int] = {}


static func add_actions() -> void:
	for id: String in ACTIONS:
		if InputMap.has_action(id):
			continue
		InputMap.add_action(id, DEAD_ZONE if STICKS.has(id) and not id.begins_with("war_menu") else 0.5)
		var a: Array = ACTIONS[id]
		for key: Key in a[0]:
			var k := InputEventKey.new()
			k.physical_keycode = key
			InputMap.action_add_event(id, k)
		for button: JoyButton in a[1]:
			var j := InputEventJoypadButton.new()
			j.button_index = button
			j.device = -1
			InputMap.action_add_event(id, j)
		if a.size() > 2:
			var m := InputEventMouseButton.new()
			m.button_index = a[2]
			InputMap.action_add_event(id, m)
		if STICKS.has(id):
			var s := InputEventJoypadMotion.new()
			s.axis = STICKS[id][0]
			s.axis_value = STICKS[id][1]
			s.device = -1
			InputMap.action_add_event(id, s)


## Once per physics step. `frozen`: the world stands still; presses are taken but do not grow old.
func step(frozen: bool) -> void:
	for id: String in BUFFERED:
		if on and Input.is_action_just_pressed(id):
			_left[id] = int(WarData.HERO.buffer)
		elif not frozen and _left.get(id, 0) > 0:
			_left[id] -= 1


func forget() -> void:
	_left.clear()


## True once for one press.
func take(id: String) -> bool:
	if not on or _left.get(id, 0) <= 0:
		return false
	_left[id] = 0
	return true


func waits(id: String) -> bool:
	return on and _left.get(id, 0) > 0


func held(id: String) -> bool:
	return on and Input.is_action_pressed(id)


## The stick or the four keys, length 0..1.
func stick() -> Vector2:
	return Input.get_vector("war_left", "war_right", "war_up", "war_down", DEAD_ZONE) if on else Vector2.ZERO


func look() -> Vector2:
	return Input.get_vector("war_look_left", "war_look_right", "war_look_up", "war_look_down", DEAD_ZONE) if on else Vector2.ZERO


## The name of a button on the thing in the player's hands.
func hint(id: String) -> String:
	const PAD: Dictionary = {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_START: "Start"}
	var a: Array = ACTIONS[id]
	if TchPad.on() and not a[1].is_empty():
		var word := TchPad.word_of(a[1][0], "menu" if id == "war_ok" else "play")
		if word != "":
			return word
	if pad:
		return PAD.get(a[1][0], "?") if not a[1].is_empty() else "Stick"
	if a.size() > 2:
		return ["", "Left click", "Right click", "Middle click"][a[2]]
	return OS.get_keycode_string(a[0][0])
