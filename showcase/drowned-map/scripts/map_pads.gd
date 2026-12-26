class_name MapPads
extends RefCounted
## Controllers of every make: what is printed on their buttons, what an unknown one is taken for, and which one was used last.
##   MapPads.begin()                      once at the start: knows them from then on, also one that comes later
##   MapPads.name_of(JOY_BUTTON_A)        "Cross" on a DualShock 4 or DualSense, "A" on an Xbox pad, "B" on a Switch pad (the button at that place)
##   MapPads.make = "ps"                  tests, and whoever wants other names
## The engine knows most of them by itself and puts their buttons in the same places. A Bluetooth pad that it does not know gets the order that most of them have (GUESS).

signal gone                                # the one that was used has lost its connection

const NAMES: Dictionary = {
	"xbox": {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_BACK: "Back", JOY_BUTTON_START: "Start"},
	"ps": {JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle", JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle", JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1", JOY_BUTTON_BACK: "Share", JOY_BUTTON_START: "Options"},
	"switch": {JOY_BUTTON_A: "B", JOY_BUTTON_B: "A", JOY_BUTTON_X: "Y", JOY_BUTTON_Y: "X", JOY_BUTTON_LEFT_SHOULDER: "L", JOY_BUTTON_RIGHT_SHOULDER: "R", JOY_BUTTON_BACK: "-", JOY_BUTTON_START: "+"}}
const ALL: Dictionary = {JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_DPAD_LEFT: "<", JOY_BUTTON_DPAD_RIGHT: ">", JOY_BUTTON_DPAD_UP: "Up", JOY_BUTTON_DPAD_DOWN: "Down", JOY_BUTTON_TOUCHPAD: "Pad"}
const PULLS: Dictionary = {"xbox": ["LT", "RT"], "ps": ["L2", "R2"], "switch": ["ZL", "ZR"]}
const WORDS: Dictionary = {
	"ps": ["playstation", "dualshock", "dualsense", "sony", "ps3", "ps4", "ps5", "wireless controller"],
	"switch": ["nintendo", "switch", "joy-con", "joycon", "pro controller"]}
const GUESS: String = "a:b0,b:b1,x:b2,y:b3,leftshoulder:b4,rightshoulder:b5,back:b6,start:b7,leftstick:b8,rightstick:b9,dpup:h0.1,dpright:h0.2,dpdown:h0.4,dpleft:h0.8,leftx:a0,lefty:a1,lefttrigger:a2,rightx:a3,righty:a4,righttrigger:a5,"
const WARM := Color("#ff8a2a")             # the lamp of a DualShock 4 burns like his scarf, and red when he is nearly beaten
const LOW := Color("#ff1a10")

static var one := MapPads.new()
static var make: String = "xbox"
static var last: int = -1
static var _begun: bool = false
static var _lamp: Color = Color.BLACK


static func begin() -> void:
	if not _begun:
		_begun = true
		Input.joy_connection_changed.connect(_changed)
	for id in Input.get_connected_joypads():
		_changed(id, true)


static func _changed(id: int, here: bool) -> void:
	_lamp = Color.BLACK
	if here:
		if not Input.is_joy_known(id) and Input.get_joy_guid(id) != "" and not OS.has_feature("web"):
			Input.add_joy_mapping("%s,%s,%s" % [Input.get_joy_guid(id), Input.get_joy_name(id).replace(",", " "), GUESS], true)
		if last < 0:
			used(id)
	elif id == last:
		last = -1
		one.gone.emit()


## From the event of a button: this one is in somebody's hands.
static func used(id: int) -> void:
	if id == last:
		return
	last = id
	make = make_of(Input.get_joy_name(id))


## The browser says "Wireless Controller (STANDARD GAMEPAD Vendor: 054c Product: 09cc)"; 054c is Sony, 057e Nintendo.
static func make_of(called: String) -> String:
	var low := called.to_lower()
	if "054c" in low:
		return "ps"
	if "057e" in low:
		return "switch"
	if "xbox" in low or "x-box" in low or "045e" in low:
		return "xbox"
	for kind: String in WORDS:
		if WORDS[kind].any(func(w: String) -> bool: return w in low):
			return kind
	return "xbox"


static func name_of(code: int) -> String:
	if code == JOY_BUTTON_PADDLE1:                 # no button of its own: the two shoulders at once (thumbs have one of their own)
		return "%s+%s" % [name_of(JOY_BUTTON_LEFT_SHOULDER), name_of(JOY_BUTTON_RIGHT_SHOULDER)]
	if code >= TchLayout.AXIS:
		return PULLS[make][1 if code == TchLayout.AXIS + JOY_AXIS_TRIGGER_RIGHT else 0]
	return NAMES[make].get(code, ALL.get(code, "%d" % code))


## The lamp of the controller, where there is one: 1.0 is whole.
static func lamp(health: float) -> void:
	if last < 0 or not Input.has_joy_light(last):
		return
	var c := LOW.lerp(WARM, smoothstep(0.15, 0.5, health))
	if not c.is_equal_approx(_lamp):
		_lamp = c
		Input.set_joy_light(last, c)
