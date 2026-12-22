class_name MurUi
extends RefCounted
## The look of all windows, bars and lists, and the one place that asks for a sound.

const INK := Color("#33294a")
const SHADE := Color("#dccfae")
const PAPER := Color("#fbf4dc")
const DARK := Color("#241c38")
const GOLD := Color("#c9943c")
const FAINT := Color("#a3977f")
const LIGHT := Color("#fbf8ee")
const TYPES: Dictionary = {"plain": Color("#9a9088"), "flame": Color("#e8602c"), "moss": Color("#58a040"), "stone": Color("#a08050"),
	"frost": Color("#68a8dc"), "rain": Color("#3c70c0"), "spark": Color("#dca418"), "gale": Color("#58a8a0")}
const STATUS: Dictionary = {"burn": Color("#d8502c"), "chill": Color("#4c94cc"), "sleep": Color("#8878a0"), "thorn": Color("#68883c")}

static var _box: Variant = null      # the sound box of the sound kit, false when there is none
static var heard: Dictionary = {}    # how often each sound was asked for; tests read it


## Plays a sound by name when the sound kit is there, and does nothing when it is not.
static func sound(id: String) -> void:
	heard[id] = heard.get(id, 0) + 1
	if _box == null:
		_box = false
		for c in ProjectSettings.get_global_class_list():
			if c["class"] == "SndBox":
				_box = load(c["path"])
	if _box is Script:
		_box.call("play", id)


static func panel(c: CanvasItem, r: Rect2) -> void:
	c.draw_rect(Rect2(r.position + Vector2(1, 0), r.size - Vector2(2, 0)), DARK)
	c.draw_rect(Rect2(r.position + Vector2(0, 1), r.size - Vector2(0, 2)), DARK)
	c.draw_rect(r.grow(-1), GOLD)
	c.draw_rect(r.grow(-2), DARK)
	c.draw_rect(r.grow(-3), PAPER)
	for corner: Vector2 in [Vector2(3, 3), Vector2(r.size.x - 4, 3), Vector2(3, r.size.y - 4), Vector2(r.size.x - 4, r.size.y - 4)]:
		c.draw_rect(Rect2(r.position + corner, Vector2.ONE), GOLD)


static func text(c: CanvasItem, x: float, y: float, t: String, ink: Color = INK, shown: int = -1) -> void:
	MurFont.write(c, Vector2(x, y), t, ink, shown, SHADE if ink != LIGHT else Color(DARK, 0.7))


static func text_right(c: CanvasItem, x: float, y: float, t: String, ink: Color = INK) -> void:
	text(c, x - MurFont.width(t), y, t, ink)


static func text_mid(c: CanvasItem, x: float, y: float, t: String, ink: Color = INK) -> void:
	text(c, roundf(x - MurFont.width(t) * 0.5), y, t, ink)


## The small hand that points at a line; it moves a little.
static func hand(c: CanvasItem, x: float, y: float, frame: int) -> void:
	var dx := float((frame / 16) % 2)
	for n in 4:
		c.draw_rect(Rect2(x + dx + n, y + n, 1, 7 - n * 2), Color("#c8402c"))


static func bar(c: CanvasItem, r: Rect2, share: float, colour: Color) -> void:
	c.draw_rect(r.grow(1), DARK)
	c.draw_rect(r, Color("#5c5470"))
	var w := ceilf(r.size.x * clampf(share, 0.0, 1.0))
	c.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), colour)
	c.draw_rect(Rect2(r.position, Vector2(w, 1)), colour.lerp(Color.WHITE, 0.45))


static func health(c: CanvasItem, r: Rect2, hp: float, most: int) -> void:
	var share := hp / maxf(most, 1.0)
	bar(c, r, share, Color("#48b04c") if share > 0.5 else (Color("#e0a828") if share > 0.2 else Color("#d8442c")))


static func tag(c: CanvasItem, x: float, y: float, t: String, colour: Color) -> float:
	var w := MurFont.width(t) + 6.0
	c.draw_rect(Rect2(x + 1, y, w - 2, 10), colour)
	c.draw_rect(Rect2(x, y + 1, w, 8), colour)
	MurFont.write(c, Vector2(x + 3, y + 1), t, LIGHT)
	return w


## Moves a cursor in a list that goes round. Returns the new place.
static func move(at: int, count: int, pressed: int, less: int = MurPad.UP, more: int = MurPad.DOWN) -> int:
	if count < 1:
		return 0
	var to := at
	if pressed & less:
		to = posmod(at - 1, count)
	elif pressed & more:
		to = posmod(at + 1, count)
	if to != at:
		sound("select")
	return to
