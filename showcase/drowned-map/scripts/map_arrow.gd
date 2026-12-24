class_name MapArrow
extends Control
## A slip of paper at the edge of the picture with a pencil arrow and a name: there somebody waits. MapGuide says when and which way.

const LEAD := Color("#2b2a30")
const HEART := Color("#c4541a")

var screens: TalScreens
var tale: TalGame
var guide: Callable = Callable()          # -> {} or {"way", "who"}
var _seen: float = 0.0
var _now: Dictionary = {}
var _t: int = 0
var _paper: Texture2D = load("res://game/ui/slip.webp")


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


func _physics_process(_delta: float) -> void:
	_t += 1
	var to: Dictionary = guide.call() if guide.is_valid() and screens.top == null else {}
	if not to.is_empty() and (_seen <= 0.0 or to == _now):
		_now = to
		_seen = move_toward(_seen, 1.0, 0.06)
	else:
		_seen = move_toward(_seen, 0.0, 0.08)
	visible = _seen > 0.0
	if visible:
		queue_redraw()


func _draw() -> void:
	if _now.is_empty():
		return
	var u := screens.look.size
	var font := screens.look.theme.default_font
	var word: String = tale.book.t("person." + _now.who) if _now.who != "" else ""
	var w := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u)).x if word != "" else 0.0
	var wide := u * 3.4 + (w + u * 0.5 if word != "" else 0.0)
	var way: float = _now.way
	var knocks := 0.0 if ActJuice.calm else u * 0.35 * maxf(sin(_t * 0.09), 0.0)
	var in_from := (1.0 - _seen) * u * 3.0
	var x := size.x - wide - u * 0.7 + knocks + in_from if way > 0.0 else u * 0.7 - knocks - in_from
	var at := Vector2(x, size.y * 0.40)
	var box := StyleBoxTexture.new()
	box.texture = _paper
	box.set_texture_margin_all(26)
	box.modulate_color.a = _seen
	draw_style_box(box, Rect2(at, Vector2(wide, u * 2.1)))
	var y := at.y + u * 1.05
	var from := at.x + (wide - u * 2.7 if way > 0.0 else u * 2.7)
	var tip := from + way * u * 2.0
	var ink := Color(HEART, _seen)
	draw_polyline(PackedVector2Array([Vector2(from, y + u * 0.10), Vector2((from + tip) * 0.5, y - u * 0.07), Vector2(tip, y)]), ink, u * 0.20, true)
	draw_polyline(PackedVector2Array([Vector2(tip - way * u * 0.62, y - u * 0.52), Vector2(tip + way * u * 0.05, y), Vector2(tip - way * u * 0.70, y + u * 0.50)]), ink, u * 0.20, true)
	if word != "":
		draw_string(font, Vector2(at.x + (u * 0.7 if way > 0.0 else wide - w - u * 0.7), y + u * 0.34), word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u), Color(LEAD, _seen))
