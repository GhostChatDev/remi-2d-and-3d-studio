class_name ArnPad
extends RefCounted
## Keys and pads. Two players at one keyboard, or a pad each. Every action is made by code and every key can be changed.
## A binding is a word: "k65" a key, "b0" a button of the pad, "a5+" an axis of the pad.

const MOVES: Array[String] = ["up", "down", "left", "right", "lp", "rp", "lk", "rk", "lamp", "super", "throw"]
const BITS: Dictionary = {"up": 1, "down": 2, "left": 4, "right": 8, "lp": 16, "rp": 32, "lk": 64, "rk": 128, "lamp": 256, "super": 512, "throw": 80}
const LABELS: Dictionary = {"up": "Up / jump / step in", "down": "Down / crouch / step out", "left": "Left", "right": "Right", "lp": "1  left hand", "rp": "2  right hand", "lk": "3  left leg", "rk": "4  right leg",
	"lamp": "L  lantern", "super": "S  super", "throw": "Throw  (1 and 3)"}
const KEYS: Array[Dictionary] = [
	{"up": KEY_W, "down": KEY_S, "left": KEY_A, "right": KEY_D, "lp": KEY_U, "rp": KEY_I, "lk": KEY_J, "rk": KEY_K, "lamp": KEY_O, "super": KEY_L, "throw": KEY_H},
	{"up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT, "lp": KEY_KP_4, "rp": KEY_KP_5, "lk": KEY_KP_1, "rk": KEY_KP_2, "lamp": KEY_KP_6, "super": KEY_KP_3, "throw": KEY_KP_0},
]
const PAD: Dictionary = {"up": "b11", "down": "b12", "left": "b13", "right": "b14", "lp": "b2", "rp": "b3", "lk": "b0", "rk": "b1", "lamp": "b10", "super": "a5+", "throw": "b9"}
const STICK: Dictionary = {"up": "a1-", "down": "a1+", "left": "a0-", "right": "a0+"}
const EXTRA: Dictionary = {"pause": ["k%d" % KEY_ESCAPE, "k%d" % KEY_P, "b6"], "yes": ["k%d" % KEY_ENTER, "k%d" % KEY_SPACE, "k%d" % KEY_KP_ENTER, "b0"], "no": ["k%d" % KEY_BACKSPACE, "k%d" % KEY_ESCAPE, "b1"],
	"reset": ["k%d" % KEY_R, "b4"], "record": ["k%d" % KEY_T, "b7"], "play": ["k%d" % KEY_Y, "b8"], "boxes": ["k%d" % KEY_B]}


const TOUCH_KIT: String = "res://kit/touch/tch_pad.gd"     ## buttons on the glass, if this build has them
const THUMBS: Dictionary = {"up": "Up", "down": "Down", "left": "Left", "right": "Right", "lp": "HAND L", "rp": "HAND R", "lk": "LEG L", "rk": "LEG R", "lamp": "LAMP", "super": "SUPER", "throw": "THROW"}

static var pretend_thumbs: bool = false                     ## for tests


## Does the player use the buttons on the glass? Then hints may not name keys.
static func thumbs() -> bool:
	return pretend_thumbs or (ResourceLoader.exists(TOUCH_KIT) and load(TOUCH_KIT).on())


## What the first player presses for a move, in the words he sees: a key or a button on the glass.
static func word_for(move: String) -> String:
	return THUMBS[move] if thumbs() else label(binding(0, move))


static func action(player: int, move: String) -> String:
	return "arn_p%d_%s" % [player + 1, move]


static func ready_up() -> void:
	for p in 2:
		for move in MOVES:
			var id: String = action(p, move)
			_fresh(id)
			InputMap.action_add_event(id, event_of(binding(p, move)))
			var device: int = p if ArnSave.data.pad_first == 1 else 1 - p
			InputMap.action_add_event(id, event_of(binding(2, move), device))
			if STICK.has(move):
				InputMap.action_add_event(id, event_of(STICK[move], device))
	for word: String in EXTRA:
		_fresh("arn_" + word)
		for b: String in EXTRA[word]:
			InputMap.action_add_event("arn_" + word, event_of(b, -1))


static func _fresh(id: String) -> void:
	if not InputMap.has_action(id):
		InputMap.add_action(id, 0.45)
	InputMap.action_erase_events(id)


## set: 0 and 1 the two halves of the keyboard, 2 the pad (the same for both).
static func binding(set_no: int, move: String) -> String:
	var kept: Variant = ArnSave.data.keys.get("%d_%s" % [set_no, move])
	if kept is String and event_of(kept) != null:
		return kept
	return PAD[move] if set_no == 2 else "k%d" % KEYS[set_no][move]


## A key that is already in use changes places with the old one, so nothing is ever lost.
static func bind(set_no: int, move: String, word: String) -> void:
	var old: String = binding(set_no, move)
	for s in ([2] if set_no == 2 else [0, 1]):
		for other in MOVES:
			if binding(s, other) == word and not (s == set_no and other == move):
				ArnSave.data.keys["%d_%s" % [s, other]] = old
	ArnSave.data.keys["%d_%s" % [set_no, move]] = word
	ready_up()


static func unbind_all() -> void:
	ArnSave.data.keys = {}
	ready_up()


static func event_of(word: String, device: int = -1) -> InputEvent:
	if word.length() < 2:
		return null
	var number: int = word.substr(1).to_int()
	match word[0]:
		"k":
			var e := InputEventKey.new()
			e.physical_keycode = number as Key
			return e
		"b":
			var e := InputEventJoypadButton.new()
			e.button_index = number as JoyButton
			e.device = device
			return e
		"a":
			var e := InputEventJoypadMotion.new()
			e.axis = number as JoyAxis
			e.axis_value = -1.0 if word.ends_with("-") else 1.0
			e.device = device
			return e
	return null


## The word for something that was just pressed, "" if it cannot be used.
static func word_of(e: InputEvent, for_pad: bool) -> String:
	if not for_pad and e is InputEventKey and e.pressed and not e.echo:
		var code: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		return "" if code in [KEY_ESCAPE, KEY_ENTER, KEY_P, 0] else "k%d" % code
	if for_pad and e is InputEventJoypadButton and e.pressed and e.button_index != JOY_BUTTON_START:
		return "b%d" % e.button_index
	if for_pad and e is InputEventJoypadMotion and absf(e.axis_value) > 0.7 and e.axis >= JOY_AXIS_TRIGGER_LEFT:
		return "a%d%s" % [e.axis, "+" if e.axis_value > 0 else "-"]
	return ""


static func label(word: String) -> String:
	var number: int = word.substr(1).to_int()
	match word[0]:
		"k":
			return OS.get_keycode_string(number).replace("Kp ", "Num ")
		"b":
			return {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 7: "Stick L", 8: "Stick R", 9: "LB", 10: "RB", 11: "Pad up", 12: "Pad down", 13: "Pad left", 14: "Pad right"}.get(number, "Button %d" % number)
	return {4: "LT", 5: "RT"}.get(number, "Axis %d" % number)


## The buttons of one player as bits for FightSim. Left and right together are nothing, so are up and down.
static func bits(player: int) -> int:
	var out: int = 0
	for move in MOVES:
		if Input.is_action_pressed(action(player, move)):
			out |= BITS[move]
	if out & 3 == 3:
		out &= ~3
	if out & 12 == 12:
		out &= ~12
	return out


static func hit(word: String) -> bool:
	return Input.is_action_just_pressed("arn_" + word)


## Menus listen to both players: the first punch or kick also means yes.
static func menu(player: int = -1) -> Dictionary:
	var out := {"x": 0, "y": 0, "yes": player < 0 and hit("yes"), "no": player < 0 and hit("no")}
	for p: int in ([0, 1] if player < 0 else [player]):
		out.x += int(Input.is_action_just_pressed(action(p, "right"))) - int(Input.is_action_just_pressed(action(p, "left")))
		out.y += int(Input.is_action_just_pressed(action(p, "down"))) - int(Input.is_action_just_pressed(action(p, "up")))
		out.yes = out.yes or Input.is_action_just_pressed(action(p, "lp"))
		out.no = out.no or Input.is_action_just_pressed(action(p, "rp"))
	return out
