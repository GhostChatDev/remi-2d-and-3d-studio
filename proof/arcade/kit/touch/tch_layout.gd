class_name TchLayout
extends RefCounted
## Where the thumbs go: turns a short list of buttons into places on the screen, for any screen and only by maths.
## A layout: {"move": "cross" | "cross4" | "stick" | "", "shape": "diamond" | "square", "buttons": [["A", "JUMP"], ...], "look": bool, "tap": bool}
## Every button is a button of a controller, so it does what the same button does there, also after the player changed the buttons.

const AXIS: int = 100                    # numbers from here on are axes (triggers), not buttons
const CODES: Dictionary = {"A": JOY_BUTTON_A, "B": JOY_BUTTON_B, "X": JOY_BUTTON_X, "Y": JOY_BUTTON_Y, "LB": JOY_BUTTON_LEFT_SHOULDER, "RB": JOY_BUTTON_RIGHT_SHOULDER,
	"LT": AXIS + JOY_AXIS_TRIGGER_LEFT, "RT": AXIS + JOY_AXIS_TRIGGER_RIGHT, "L3": JOY_BUTTON_LEFT_STICK, "R3": JOY_BUTTON_RIGHT_STICK, "UP": JOY_BUTTON_DPAD_UP, "DOWN": JOY_BUTTON_DPAD_DOWN, "BACK": JOY_BUTTON_BACK, "START": JOY_BUTTON_START}
const SHAPES: Dictionary = {
	"diamond": {"A": Vector2(0, 1.5), "B": Vector2(1.5, 0), "X": Vector2(-1.5, 0), "Y": Vector2(0, -1.5)},
	"square": {"X": Vector2(-1.1, -1.1), "Y": Vector2(1.1, -1.1), "A": Vector2(-1.1, 1.1), "B": Vector2(1.1, 1.1)}}
const RING: Array[float] = [195.0, 225.0, 255.0, 285.0, 165.0]     # degrees of the extra buttons round the four
const RING_FAR: float = 3.6
const BIG: float = 30.0                  # radius of a main button in points (a point is 1/160 inch or so, a px of a web page)
const SMALL: float = 0.78                # an extra button, in parts of BIG
const TOP: float = 0.74                  # pause and map
const PAD: float = 1.95                  # the cross or stick
const REACH: float = 2.9                 # a thumb this near the middle of the cross still means it


static func problems(layout: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if not layout.get("move", "cross") in ["cross", "cross4", "stick", ""]:
		out.append("move is \"cross\", \"cross4\", \"stick\" or \"\"")
	if not SHAPES.has(layout.get("shape", "diamond")):
		out.append("shape is \"diamond\" or \"square\"")
	var ring := 0
	var seen: Array[String] = []
	for b: Variant in layout.get("buttons", []):
		if not (b is Array and b.size() == 2 and CODES.has(b[0]) and b[1] is String):
			out.append("a button is [name, word], for example [\"A\", \"JUMP\"]: %s" % str(b))
			continue
		if b[0] in seen:
			out.append("%s is there twice" % b[0])
		seen.append(b[0])
		if (b[1] as String).length() > 8:
			out.append("\"%s\" is too long for a button" % b[1])
		ring += int(not SHAPES.diamond.has(b[0]) and not b[0] in ["START", "BACK"])
	if ("UP" in seen or "DOWN" in seen) and layout.get("move", "cross") in ["cross", "cross4"]:
		out.append("UP and DOWN are the cross itself; as buttons they need \"move\": \"stick\" or \"\"")
	if ring > RING.size():
		out.append("at most %d extra buttons" % RING.size())
	return out


## view: size of the picture; point: how many of its units make one point. Gives {"pad": {"at", "r"} or {}, "buttons": [{"name", "code", "word", "at", "r"}]}
static func place(layout: Dictionary, view: Vector2, point: float) -> Dictionary:
	var u := BIG * point
	var edge := minf(0.35 * u, view.x * 0.02)
	var shape: String = layout.get("shape", "diamond")
	var middle := view - Vector2.ONE * (edge + (2.6 if shape == "diamond" else 2.25) * u)
	var buttons: Array[Dictionary] = []
	var ring := 0
	var top := 0
	for b: Array in layout.get("buttons", []) + [["START", ""]]:
		var at: Vector2
		var r := u
		if SHAPES[shape].has(b[0]):
			at = middle + SHAPES[shape][b[0]] * u
		elif b[0] in ["START", "BACK"]:
			r = u * TOP
			at = Vector2(view.x - edge - r - (0.0 if b[0] == "START" else 2.3 * r), edge + r)
			top += 1
		else:
			r = u * SMALL
			at = middle + Vector2.from_angle(deg_to_rad(RING[ring])) * RING_FAR * u
			ring += 1
		buttons.append({"name": b[0], "code": CODES[b[0]], "word": b[1], "at": at, "r": r})
	var pad := {}
	if layout.get("move", "cross") != "":
		pad = {"at": Vector2(edge + (PAD + 0.45) * u, view.y - edge - (PAD + 0.45) * u), "r": PAD * u}
	return {"pad": pad, "buttons": buttons}


## Which way a thumb points, as names of the cross: eight ways, or four. Nothing near the middle.
static func ways(from_middle: Vector2, r: float, four: bool) -> Array[String]:
	var out: Array[String] = []
	if from_middle.length() < r * 0.24:
		return out
	var d := from_middle.normalized()
	var least := 0.7071 if four else 0.3827          # cos 45, sin 22.5
	if absf(d.x) > least and not (four and absf(d.y) > absf(d.x)):
		out.append("right" if d.x > 0 else "left")
	if absf(d.y) > least and out.size() < (1 if four else 2):
		out.append("down" if d.y > 0 else "up")
	return out
