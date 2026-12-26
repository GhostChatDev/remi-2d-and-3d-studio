class_name MapKeys
extends RefCounted
## The buttons as the player wants them: each move may get another key and another button of the controller. Kept in one small file.
##   MapKeys.read()                              once at the start, before anybody reads the buttons
##   MapKeys.put("act_jump", KEY_N)              if another move had that key, the two change places
##   MapKeys.put("act_jump", JOY_BUTTON_Y, true)     the same for the controller
##   MapKeys.name_of("act_jump", false) -> "N"

const FILE: String = "user://drowned_map_keys.cfg"
const MOVES: Array[String] = ["act_left", "act_right", "act_up", "act_down", "act_jump", "act_attack", "act_dash", "act_guard", "act_shoot", "act_special", "act_aim", "skill_1", "skill_2", "skill_3", "swap"]
const SKILLS: Dictionary = {"skill_1": [0, [KEY_1], TchLayout.AXIS + JOY_AXIS_TRIGGER_RIGHT], "skill_2": [0, [KEY_2], JOY_BUTTON_RIGHT_STICK], "skill_3": [0, [KEY_3], JOY_BUTTON_LEFT_STICK], "swap": [0, [KEY_5], JOY_BUTTON_TOUCHPAD]}       # also on the whirl held, with stroke, spark and leap
## A controller is laid out as for a fight with a sword: R1 strikes, L1 turns a blow aside, L1 held and R1 is the whirl, L2 the tongue (as a hook), Square drinks, Triangle talks and opens.
const PADS: Dictionary = {"act_attack": JOY_BUTTON_RIGHT_SHOULDER, "act_guard": JOY_BUTTON_LEFT_SHOULDER, "act_aim": TchLayout.AXIS + JOY_AXIS_TRIGGER_LEFT, "act_special": JOY_BUTTON_PADDLE1}
const NERIN: String = "nerin"
const SWAP: String = "swap"                # also L1 and R1 together
const TAKEN: Array[int] = [KEY_ESCAPE, KEY_TAB, KEY_ENTER, KEY_KP_ENTER, KEY_Q, KEY_M, KEY_R]     # what the menus and the potions need
const SHORT: Dictionary = {"Left": "<", "Right": ">", "Escape": "Esc", "Control": "Ctrl", "Semicolon": ";", "Comma": ",", "Period": ".", "Slash": "/", "Minus": "-", "Equal": "="}

static var file: String = FILE
static var own: Dictionary = {}                 # action -> {"key": 90, "pad": 0}: only what was changed


static func read() -> void:
	own = {}
	var cfg := ConfigFile.new()
	if cfg.load(file) == OK:
		for action in MOVES:
			for kind: String in ["key", "pad"]:
				var v: Variant = cfg.get_value(kind, action, -1)
				if v is int and v >= 0:
					_own(action)[kind] = v
	apply()


static func save() -> void:
	var cfg := ConfigFile.new()
	for action: String in own:
		for kind: String in own[action]:
			cfg.set_value(kind, action, own[action][kind])
	cfg.save(file)


static func _own(action: String) -> Dictionary:
	if not own.has(action):
		own[action] = {}
	return own[action]


## [bit, keys, button] as they are at first. The guard is no move of kit action: CmbGuard knows its button.
static func _usual(action: String) -> Array:
	if SKILLS.has(action):
		return SKILLS[action]
	var row: Array = [CmbGuard.BIT, CmbGuard.KEYS, TchLayout.AXIS + JOY_AXIS_TRIGGER_LEFT] if action == CmbGuard.ACTION else ActInput.ACTIONS[action]
	return [row[0], row[1], PADS[action]] + row.slice(3) if PADS.has(action) else row


## All keys of a move: its own one, or the usual ones that no other move took.
static func keys(action: String) -> Array:
	if own.get(action, {}).has("key"):
		return [own[action].key]
	return (_usual(action)[1] as Array).filter(func(k: int) -> bool: return not own.keys().any(func(a: String) -> bool: return a != action and own[a].get("key", -1) == k))


static func pad(action: String) -> int:
	return own.get(action, {}).get("pad", _usual(action)[2])


## false: that button belongs to the menus.
static func put(action: String, code: int, of_pad: bool = false) -> bool:
	if not action in MOVES or not of_pad and code in TAKEN or of_pad and code in [JOY_BUTTON_START, JOY_BUTTON_BACK]:
		return false
	var before: int = pad(action) if of_pad else (keys(action)[0] if not keys(action).is_empty() else KEY_NONE)
	for other in MOVES:
		if other == action:
			continue
		if of_pad and pad(other) == code:
			_own(other)["pad"] = before
		elif not of_pad and code in keys(other):
			if keys(other)[0] == code:
				_own(other)["key"] = before
	_own(action)["pad" if of_pad else "key"] = code
	apply()
	save()
	return true


static func usual() -> void:
	own = {}
	apply()
	save()


## Gives them to the engine.
static func apply() -> void:
	ActInput.setup()
	CmbGuard.setup()
	for action: String in SKILLS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, ActInput.DEADZONE)
	if not InputMap.has_action(NERIN):                 # on a controller and for thumbs it is the whirl held and the roll
		InputMap.add_action(NERIN, ActInput.DEADZONE)
		var four := InputEventKey.new()
		four.physical_keycode = KEY_4
		InputMap.action_add_event(NERIN, four)
	for action in MOVES:
		for e in InputMap.action_get_events(action):
			if e is InputEventKey or e is InputEventJoypadButton or e is InputEventJoypadMotion and (e as InputEventJoypadMotion).axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
				InputMap.action_erase_event(action, e)
		for key: int in keys(action):
			var k := InputEventKey.new()
			k.physical_keycode = key as Key
			InputMap.action_add_event(action, k)
		if pad(action) >= TchLayout.AXIS:
			var pull := InputEventJoypadMotion.new()
			pull.device = -1
			pull.axis = (pad(action) - TchLayout.AXIS) as JoyAxis
			pull.axis_value = 1.0
			InputMap.action_add_event(action, pull)
			continue
		var b := InputEventJoypadButton.new()
		b.device = -1
		b.button_index = pad(action) as JoyButton
		InputMap.action_add_event(action, b)
	MapScreens.frees_sticks()


## What stands on the key, short enough for a small painted key.
static func name_of(action: String, of_pad: bool) -> String:
	if of_pad:
		return MapPads.name_of(pad(action))
	var all := keys(action)
	if all.is_empty():
		return "?"
	var word := OS.get_keycode_string(all[0])
	return SHORT.get(word, word)
