class_name MapLetter
extends Control
## The letter after a won fight, stamped on the picture for a moment, with the gold under it.

const COLOURS: Array[Color] = [Color("#8a7b6a"), Color("#3f7f8c"), Color("#c4541a"), Color("#e0a020")]
const STAYS: int = 130

var look: TalLook
var what: Dictionary
var words: String
var t: int = 0


static func stamps(g: MapGame, result: Dictionary) -> MapLetter:
	var l := MapLetter.new()
	l.look = g.screens.look
	l.what = result
	l.words = g.tale.book.t("map_ui.rank_new" if result.new else "map_ui.rank_gold", {"n": result.gold})
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.set_anchors_preset(PRESET_FULL_RECT)
	g.layer.add_child(l)
	MapSounds.play("done" if result.rank >= 2 else "get")
	return l


func _physics_process(_delta: float) -> void:
	t += 1
	queue_redraw()
	if t > STAYS:
		queue_free()


func _draw() -> void:
	var font: Font = look.theme.default_font
	var into := clampf(t / 9.0, 0.0, 1.0)
	var fade := (1.0 - smoothstep(STAYS - 24.0, float(STAYS), t)) * into
	var px := int(look.size * 5.2 * lerpf(2.1, 1.0, into * into))
	var letter: String = MapRank.LETTERS[what.rank]
	var c := Color(COLOURS[what.rank], fade)
	var at := Vector2(size.x * 0.5, size.y * 0.30)
	draw_set_transform(at, -0.10)
	draw_arc(Vector2.ZERO, px * 0.62, 0.3, TAU + 0.1, 48, c, px * 0.055, true)
	draw_arc(Vector2(2, 1), px * 0.70, 0.9, TAU - 0.4, 48, Color(c, 0.5 * fade), px * 0.025, true)
	var wide := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string_outline(font, Vector2(-wide * 0.5, px * 0.34), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(px / 7, 5), Color(0.98, 0.94, 0.84, 0.92 * fade))
	draw_string(font, Vector2(-wide * 0.5, px * 0.34), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)
	draw_set_transform(Vector2.ZERO)
	var small := int(look.size * 1.25)
	var long := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	var low := at + Vector2(-long * 0.5, look.size * 5.0)
	draw_string_outline(font, low, words, HORIZONTAL_ALIGNMENT_LEFT, -1, small, maxi(small / 4, 4), Color(0.12, 0.07, 0.10, 0.8 * fade))
	draw_string(font, low, words, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color(1.0, 0.94, 0.80, fade))
