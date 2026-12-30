class_name TduPads
extends RefCounted
## Two people at one device: the buttons of each as bits of ActInput. Two controllers: one for each. One controller: the right one has it, the left one the keyboard. None: both share the keyboard.

const KEYS: Array[Dictionary] = [
	{ActInput.LEFT: [KEY_A], ActInput.RIGHT: [KEY_D], ActInput.DOWN: [KEY_S], ActInput.JUMP: [KEY_W], ActInput.ATTACK: [KEY_F], ActInput.SHOOT: [KEY_G], ActInput.SPECIAL: [KEY_R], ActInput.AIM: [KEY_T], ActInput.DASH: [KEY_C]},
	{ActInput.LEFT: [KEY_LEFT], ActInput.RIGHT: [KEY_RIGHT], ActInput.DOWN: [KEY_DOWN], ActInput.JUMP: [KEY_UP], ActInput.ATTACK: [KEY_J, KEY_KP_1], ActInput.SHOOT: [KEY_K, KEY_KP_2], ActInput.SPECIAL: [KEY_U, KEY_KP_4], ActInput.AIM: [KEY_I, KEY_KP_5],
		ActInput.DASH: [KEY_L, KEY_KP_3]}]
const PAD: Dictionary = {ActInput.LEFT: JOY_BUTTON_DPAD_LEFT, ActInput.RIGHT: JOY_BUTTON_DPAD_RIGHT, ActInput.DOWN: JOY_BUTTON_DPAD_DOWN, ActInput.JUMP: JOY_BUTTON_A, ActInput.ATTACK: JOY_BUTTON_X, ActInput.SHOOT: JOY_BUTTON_Y,
	ActInput.SPECIAL: JOY_BUTTON_LEFT_SHOULDER, ActInput.AIM: JOY_BUTTON_RIGHT_SHOULDER, ActInput.DASH: JOY_BUTTON_B}
const SAYS: Array[String] = ["left: A D S W, cut F, heavy G, guard R, dodge C, skill T", "right: arrows, cut J, heavy K, guard U, dodge L, skill I"]


## what one does -> the key, and the button of a controller by the place where it lies
const DOES: Dictionary = {"CUT": ["X", JOY_BUTTON_X], "HEAVY": ["V", JOY_BUTTON_Y], "JUMP": ["Z", JOY_BUTTON_A], "DODGE": ["C", JOY_BUTTON_B], "GUARD": ["F", JOY_BUTTON_LEFT_SHOULDER], "SKILL": ["G", JOY_BUTTON_RIGHT_SHOULDER]}
const NAMES: Dictionary = {
	"xbox": {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB"},
	"playstation": {JOY_BUTTON_A: "CROSS", JOY_BUTTON_B: "CIRCLE", JOY_BUTTON_X: "SQUARE", JOY_BUTTON_Y: "TRIANGLE", JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1"}}

static var last: int = -1              ## the controller that was used last, -1: the keyboard


static func family(joy_name: String) -> String:
	var low := joy_name.to_lower()
	for word: String in ["ps5", "ps4", "ps3", "dualsense", "dualshock", "sony", "playstation"]:
		if word in low:
			return "playstation"
	return "playstation" if low == "wireless controller" else "xbox"        # so a DualShock or DualSense calls itself on some machines


## What stands on the button that does it, on whatever the player holds.
static func name_of(does: String, pad: int = last) -> String:
	return DOES[does][0] if pad < 0 else NAMES[family(Input.get_joy_name(pad))][DOES[does][1]]


## The two triggers are guard and skill too: L2, R2, LT, RT.
static func triggers(pad: int) -> int:
	if pad < 0:
		return 0
	return (ActInput.SPECIAL if Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT) > 0.35 else 0) | (ActInput.AIM if Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT) > 0.35 else 0)


## Which controller this one has, -1: none.
static func pad_of(who: int, pads: Array[int]) -> int:
	if pads.size() >= 2:
		return pads[who]
	return pads[0] if pads.size() == 1 and who == 1 else -1


static func read(who: int) -> int:
	var out := 0
	for bit: int in KEYS[who]:
		for key: Key in KEYS[who][bit]:
			if Input.is_physical_key_pressed(key):
				out |= bit
	var pad := pad_of(who, Input.get_connected_joypads())
	if pad >= 0:
		for bit: int in PAD:
			if Input.is_joy_button_pressed(pad, PAD[bit]):
				out |= bit
		var x := Input.get_joy_axis(pad, JOY_AXIS_LEFT_X)
		out |= ActInput.LEFT if x < -0.4 else ActInput.RIGHT if x > 0.4 else 0
		out |= ActInput.DOWN if Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y) > 0.5 else 0
	return out | triggers(pad)
