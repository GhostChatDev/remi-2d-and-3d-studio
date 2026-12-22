class_name BlaKeys
extends RefCounted
## Names of the buttons as the player sees them, for keyboard or controller, whichever was used last.

static var pad: bool = false
const NAMES: Dictionary = {"move": ["ARROWS", "STICK"], "jump": ["Z", "A"], "blade": ["X", "X"], "dash": ["C", "B"], "shot": ["V", "Y"], "special": ["F", "LB"], "pause": ["ESC", "START"]}


static func setup() -> void:
	ActInput.setup()
	if InputMap.has_action("bla_pause"):
		return
	InputMap.add_action("bla_pause")
	var k := InputEventKey.new()
	k.physical_keycode = KEY_ESCAPE
	InputMap.action_add_event("bla_pause", k)
	var b := InputEventJoypadButton.new()
	b.device = -1
	b.button_index = JOY_BUTTON_START
	InputMap.action_add_event("bla_pause", b)
	InputMap.add_action("bla_ok")
	k = InputEventKey.new()
	k.physical_keycode = KEY_ENTER
	InputMap.action_add_event("bla_ok", k)


static func seen(event: InputEvent) -> void:
	if event is InputEventKey:
		pad = false
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		pad = true


static func of(what: String) -> String:
	return NAMES[what][int(pad)]


static func ok() -> bool:
	return Input.is_action_just_pressed("act_jump") or Input.is_action_just_pressed("act_attack") or Input.is_action_just_pressed("bla_ok")


static func way(a: String, b: String) -> int:
	return int(Input.is_action_just_pressed(b)) - int(Input.is_action_just_pressed(a))
