class_name DuelTalk
extends Node2D
## Short words over the head of somebody, written by hand on a slip of paper that is there at once and goes softly. The words stand in data/duel_words.json.
##   var talk := DuelTalk.of(foe, "odo");  talk.says("begins")      talk.says("repel", 2)       talk.hush()

const FONT: String = "res://game/ui/remi_hand.ttf"
const BOOK: String = "res://game/data/duel_words.json"
const PAPER: Color = Color("#f7ecd0")
const INK: Color = Color("#2b2730")
const SIZE: int = 34
const STAYS: int = 100

static var _book: Dictionary = {}

var body: ActBody
var who: String
var words: String = ""
var left: int = 0
var on: float = 0.0
var _font: Font


static func of(whom: ActBody, name: String) -> DuelTalk:
	var t := DuelTalk.new()
	t.body = whom
	t.who = name
	t.top_level = true
	t.z_index = 30
	t._font = load(FONT)
	whom.add_child(t)
	return t


static func word(whose: String, what: String, nth: int = 0) -> String:
	if _book.is_empty():
		_book = JSON.parse_string(FileAccess.get_file_as_string(BOOK))
	var w: Variant = (_book.get(whose, {}) as Dictionary).get(what, "")
	return String(w[clampi(nth, 0, w.size() - 1)]) if w is Array else String(w)


func says(what: String, nth: int = 0, steps: int = STAYS) -> void:
	var w := word(who, what, nth)
	if w == "":
		return
	if w != words:
		on = 0.0
	words = w
	left = steps


func hush() -> void:
	left = mini(left, 6)


func _physics_process(_delta: float) -> void:
	left = maxi(left - 1, 0)
	if body is CmbFoe and body.st in ["warn", "attack"] and not body.duel.n.get("teacher", false):
		left = mini(left, 4)                  # now he needs his eyes for something else
	on = move_toward(on, float(left > 0), 0.16 if left > 0 else 0.07)
	visible = on > 0.0
	if visible:
		queue_redraw()


func _draw() -> void:
	var wide := _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE)
	var at := body.drawn_at() - Vector2(0, body.size.y * 1.05 + 0.62 * 240.0 - 10.0 * on)
	var half := Vector2(wide.x * 0.5 + 24.0, 28.0)
	var tilt := Vector2(0, 3.0)
	var slip := PackedVector2Array([at - half + tilt, at + Vector2(half.x, -half.y) - tilt, at + half + tilt * 0.4, at + Vector2(14, half.y), at + Vector2(0, half.y + 16), at + Vector2(-10, half.y), at + Vector2(-half.x, half.y) - tilt * 0.4])
	var shade := slip.duplicate()
	for i in shade.size():
		shade[i] += Vector2(4, 6)
	draw_colored_polygon(shade, Color(INK, 0.35 * on))
	draw_colored_polygon(slip, Color(PAPER, on))
	draw_string(_font, at + Vector2(-wide.x * 0.5, 12.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(INK, on))
