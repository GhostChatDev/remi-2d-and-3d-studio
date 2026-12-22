class_name StrPad
extends RefCounted
## Buttons of both players from keyboard and controllers, as bits of FightInput; every button can be changed.
## The first controller belongs to player 1, the second one to player 2.

signal caught(who: int, action: String)

enum { UP = 1, DOWN = 2, LEFT = 4, RIGHT = 8, OK = 16, BACK = 32, PAUSE = 64, RESET = 128 }
const ACTIONS: Array[String] = ["up", "down", "left", "right", "lp", "hp", "lk", "hk", "lantern", "super", "throw"]
const NAMES: Dictionary = {"up": "UP", "down": "DOWN", "left": "LEFT", "right": "RIGHT", "lp": "LIGHT PUNCH", "hp": "HEAVY PUNCH", "lk": "LIGHT KICK", "hk": "HEAVY KICK", "lantern": "LANTERN", "super": "SUPER", "throw": "THROW"}
const BITS: Dictionary = {"up": 1, "down": 2, "left": 4, "right": 8, "lp": 16, "hp": 32, "lk": 64, "hk": 128, "lantern": 256, "super": 512, "throw": 80}
const TRIGGER: int = 100        # pad numbers from here on are axes, not buttons
const KEYS: Array[Dictionary] = [
	{"up": KEY_W, "down": KEY_S, "left": KEY_A, "right": KEY_D, "lp": KEY_U, "hp": KEY_I, "lk": KEY_J, "hk": KEY_K, "lantern": KEY_O, "super": KEY_L, "throw": KEY_H},
	{"up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT, "lp": KEY_KP_4, "hp": KEY_KP_5, "lk": KEY_KP_1, "hk": KEY_KP_2, "lantern": KEY_KP_6, "super": KEY_KP_3, "throw": KEY_KP_0}]
const PAD: Dictionary = {"up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN, "left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "lp": JOY_BUTTON_X, "hp": JOY_BUTTON_Y,
	"lk": JOY_BUTTON_A, "hk": JOY_BUTTON_B, "lantern": JOY_BUTTON_RIGHT_SHOULDER, "super": TRIGGER + JOY_AXIS_TRIGGER_RIGHT, "throw": JOY_BUTTON_LEFT_SHOULDER}
const STICK: Dictionary = {"up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0], "left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0]}
const MENU: Dictionary = {
	"str_ok": [OK, [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE], [JOY_BUTTON_A, JOY_BUTTON_X]], "str_back": [BACK, [KEY_BACKSPACE], [JOY_BUTTON_B]],
	"str_pause": [PAUSE, [KEY_ESCAPE], [JOY_BUTTON_START]], "str_reset": [RESET, [KEY_R], [JOY_BUTTON_BACK]]}

var pressed: int = 0                     # menu bits that went down in this step; directions repeat
var fresh: Array[int] = [0, 0]           # the same for the fight buttons of each player
var waiting: Array = []                  # [who, action] while a new button is asked for
var typing: bool = false                 # letters are being written: nothing counts as a button
var _changed: Array = [{}, {}]           # who -> action -> [key, pad]
var _was: int = 0
var _was_held: Array[int] = [0, 0]
var _since: int = 0


func _init(saved: Array = [{}, {}]) -> void:
	for who in 2:
		for action in ACTIONS:
			var pair: Variant = saved[who].get(action) if who < saved.size() else null
			if pair is Array and pair.size() == 2:
				_changed[who][action] = [int(pair[0]), int(pair[1])]
			_bind(who, action)
	for id: String in MENU:
		if not InputMap.has_action(id):
			InputMap.add_action(id, 0.5)
			for key: Key in MENU[id][1]:
				InputMap.action_add_event(id, _key(key))
			for button: JoyButton in MENU[id][2]:
				InputMap.action_add_event(id, _pad(button, -1))


static func action_name(who: int, action: String) -> String:
	return "str_p%d_%s" % [who + 1, action]


func binding(who: int, action: String) -> Array:
	return _changed[who].get(action, [KEYS[who][action], PAD[action]])


func _bind(who: int, action: String) -> void:
	var id := action_name(who, action)
	if InputMap.has_action(id):
		InputMap.action_erase_events(id)
	else:
		InputMap.add_action(id, 0.5)
	var pair := binding(who, action)
	InputMap.action_add_event(id, _key(pair[0]))
	InputMap.action_add_event(id, _pad(pair[1], who))
	if STICK.has(action):
		var s := InputEventJoypadMotion.new()
		s.device = who
		s.axis = STICK[action][0]
		s.axis_value = STICK[action][1]
		InputMap.action_add_event(id, s)


static func _key(code: int) -> InputEventKey:
	var k := InputEventKey.new()
	k.physical_keycode = code as Key
	return k


static func _pad(number: int, device: int) -> InputEvent:
	if number >= TRIGGER:
		var m := InputEventJoypadMotion.new()
		m.device = device
		m.axis = (number - TRIGGER) as JoyAxis
		m.axis_value = 1.0
		return m
	var b := InputEventJoypadButton.new()
	b.device = device
	b.button_index = number as JoyButton
	return b


## Gives an action a new key or pad button (-1 = leave as it is). What had it before takes the old one: nothing is lost.
func change(who: int, action: String, key: int, pad: int) -> void:
	var old := binding(who, action).duplicate()
	for w in 2:
		for other in ACTIONS:
			if w == who and other == action:
				continue
			var pair := binding(w, other).duplicate()
			if key >= 0 and pair[0] == key:
				pair[0] = old[0]
			elif w == who and pad >= 0 and pair[1] == pad:
				pair[1] = old[1]
			else:
				continue
			_changed[w][other] = pair
			_bind(w, other)
	_changed[who][action] = [key if key >= 0 else old[0], pad if pad >= 0 else old[1]]
	_bind(who, action)


func reset(who: int) -> void:
	_changed[who] = {}
	for action in ACTIONS:
		_bind(who, action)
	for action in ACTIONS:          # a key the other player had taken comes back; the other one gets his own again
		for other in ACTIONS:
			if binding(1 - who, other)[0] == KEYS[who][action]:
				_changed[1 - who].erase(other)
				_bind(1 - who, other)


## The text is finished. The key that ended it is still down and must not count as OK on the page below.
func stop_typing() -> void:
	typing = false
	_was = -1
	_was_held = [-1, -1]


func to_save() -> Array:
	return _changed


func catch_event(event: InputEvent) -> void:
	if waiting.is_empty() or event.is_echo() or not (event.is_pressed() or event is InputEventJoypadMotion and event.axis_value > 0.7):
		return
	var who: int = waiting[0]
	var action: String = waiting[1]
	if event is InputEventKey:
		if event.physical_keycode != KEY_ESCAPE and event.keycode != KEY_ESCAPE:
			change(who, action, event.physical_keycode if event.physical_keycode != 0 else event.keycode, -1)
	elif event is InputEventJoypadButton and event.button_index != JOY_BUTTON_START:
		change(who, action, -1, event.button_index)
	elif event is InputEventJoypadMotion and event.axis >= JOY_AXIS_TRIGGER_LEFT:
		change(who, action, -1, TRIGGER + event.axis)
	else:
		return
	waiting = []
	caught.emit(who, action)


static func key_name(key: int) -> String:
	return OS.get_keycode_string(key as Key).to_upper().replace("KP ", "NUM ")


static func pad_name(number: int) -> String:
	if number >= TRIGGER:
		return "LT" if number == TRIGGER + JOY_AXIS_TRIGGER_LEFT else "RT"
	var names := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
		JOY_BUTTON_DPAD_UP: "PAD ↑", JOY_BUTTON_DPAD_DOWN: "PAD ↓", JOY_BUTTON_DPAD_LEFT: "PAD ←", JOY_BUTTON_DPAD_RIGHT: "PAD →", JOY_BUTTON_BACK: "BACK"}
	return names.get(number, "BUTTON %d" % number)


func held(who: int) -> int:
	var bits := 0
	for action in ACTIONS:
		if Input.is_action_pressed(action_name(who, action)):
			bits |= BITS[action]
	return bits


## Once a step, before anything reads `pressed`.
func step() -> void:
	var now := 0
	for id: String in MENU:
		if Input.is_action_pressed(id):
			now |= MENU[id][0]
	for who in 2:
		var bits := held(who)
		fresh[who] = bits & ~_was_held[who]
		_was_held[who] = bits
		now |= bits & 15
		if bits & FightInput.LP:
			now |= OK
	if not waiting.is_empty() or typing:
		now = 0
		fresh = [0, 0]
	pressed = now & ~_was
	_since = 0 if now & 15 != _was & 15 else _since + 1
	if _since >= 18 and _since % 5 == 0:
		pressed |= now & 15
	_was = now
